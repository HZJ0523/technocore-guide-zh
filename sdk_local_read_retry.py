"""Puts the local read retry back into the SDK's direct-session-chain.js.

A reinstall or an upgrade of the CLI brings the published file back, and the SDK tries no
read of the chain twice: on 31 December 2026 and 1 January 2027 the one paid session a day
ended with an unclassified error and a recovery that stopped at its first read, which is
what one dropped socket does. With the patch in, and FLOP_LOCAL_READ_RETRY set to a number
of seconds by the daemon, a read that throws is tried again until that long has passed; a
call that submits, and a subscription, is sent once.

Usage: python -I sdk_local_read_retry.py <direct-session-chain.js>
The file is cli/node_modules/@flop-labs/sdk/dist/compute-channel/direct-session-chain.js
under the repository (not in git: node_modules is ignored). Both anchors must be found
exactly once and the patch must not be in the file yet; nothing is written otherwise and
the exit code is 2. The sha256 of what was read and of what was written is printed.
agent_daily_selftest.sh runs this on a copy with the patch taken out and looks for the
installed file again. Published file of sdk 0.20.0:
sha256 a459bf88f1542d61dbbbadc91fd30659a8ed1afdc96fd8622912bc50e19eb7d9
"""
import hashlib
import sys

BLOCK = '''/**
 * LOCAL CHANGE (2027-01-01, not in the published package; the wallet owner's standing word
 * of that day is to follow the recommendations without asking).
 * With FLOP_LOCAL_READ_RETRY set to a number of seconds, a read of the chain that throws is
 * tried again every second until that long has passed since its first failure. Without the
 * variable nothing changes. On 31 December 2026 and 1 January 2027 the one paid session a
 * day ended the same way: an unclassified error in the session and a recovery that stopped
 * at its first read. Every read of a session goes through the provider's send, and a read
 * throws at once while the socket is down ("WebSocket is not connected"): the public RPC's
 * socket dropped once in 24 minutes on 1 January 2027 and was back three seconds later, but
 * the session had failed by then and its recovery with it, since the SDK tries no read
 * twice. Only reads are tried again: a call that submits, and a subscription, is sent once,
 * as before.
 * Published file: sha256 a459bf88f1542d61dbbbadc91fd30659a8ed1afdc96fd8622912bc50e19eb7d9
 */
const LOCAL_READ_RETRY = Symbol("flop.local.readRetry");
export function installLocalReadRetry(provider) {
    const budgetMs = Number(process.env.FLOP_LOCAL_READ_RETRY) * 1_000;
    if (!provider || !(budgetMs > 0) || provider[LOCAL_READ_RETRY])
        return;
    if (typeof provider.send !== "function") {
        console.warn("FLOP_LOCAL_READ_RETRY is set, but the provider of this chain connection was not found; reads are not tried again");
        return;
    }
    const send = provider.send.bind(provider);
    provider[LOCAL_READ_RETRY] = true;
    provider.send = async (method, params, isCacheable, subscription) => {
        let failedAt = 0;
        for (;;) {
            try {
                return await send(method, params, isCacheable, subscription);
            }
            catch (error) {
                if (method.startsWith("author_") || subscription)
                    throw error;
                failedAt ||= Date.now();
                if (Date.now() - failedAt >= budgetMs)
                    throw error;
                await new Promise(resolve => setTimeout(resolve, 1_000));
            }
        }
    };
}
'''
BEFORE = "async function beforeDeadline(operation, deadline) {"
API_LINE = "    const api = o.api;\n"
HOOK_LINE = "    installLocalReadRetry(api._options?.provider ?? api._rpcCore?.provider);\n"
MARKER = "export function installLocalReadRetry(provider) {"


def digest(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def refuse(message: str) -> None:
    print(message, file=sys.stderr)
    raise SystemExit(2)


def main() -> None:
    if len(sys.argv) != 2:
        refuse("usage: python -I sdk_local_read_retry.py <direct-session-chain.js>")
    with open(sys.argv[1], encoding="utf-8", newline="") as handle:
        text = handle.read()
    print("read    sha256", digest(text))
    for name, anchor in (("the function beforeDeadline", BEFORE), ("the line that takes the api", API_LINE)):
        if text.count(anchor) != 1:
            refuse(f"{name} was found {text.count(anchor)} times; nothing written")
    if MARKER in text or HOOK_LINE in text:
        refuse("the patch is in the file already; nothing written")
    text = text.replace(BEFORE, BLOCK + BEFORE).replace(API_LINE, API_LINE + HOOK_LINE)
    with open(sys.argv[1], "w", encoding="utf-8", newline="") as handle:
        handle.write(text)
    print("written sha256", digest(text))


if __name__ == "__main__":
    main()
