# One settled testnet spend with the stored keystore password (DPAPI blob).
# Used to satisfy the faucet's rollover gate and to earn vouchers in the scored phase.
# Independent miner; never our own.
# -MaxFlop is what the session costs: a cooperative settle pays the miner all of it
# (observed: minerPaid = 0.85 x escrow) and the agent is issued that many vouchers.
# The wallet needs more than the escrow: a forceOpen pays a fee of 0.01 to 0.075 FLOP
# (2026-12-02) and must keep the 0.01 existential deposit, or the open is refused on
# chain and only the fee is gone.
# -Via force: open without asking; the escrow is locked until the miner acknowledges
#             (--max-duration below 1200 s made the attestation stale).
# -Via offer: open against a signed offer the miner published to the official mailbox;
#             the miner has consented and the offer supplies the channel's window.
# The caller passes the miner, endpoint and model every time; the defaults are the
# miner that welcomed outside buyers in flop-labs/network#1338 on 2026-11-26, which
# stopped acknowledging reliably by 2026-12-02.
param(
    [string]$Miner = '5E7UL5m78rSv2wkbijywrbCL94sE1NswpVCTtYT4dRZZtEA5',
    [string]$Endpoint = 'https://antju2.5-am.fr',
    [string]$Model = 'qwen/qwen3-14b',
    [string]$MaxFlop = '3.5',
    [int]$MaxTokens = 32,
    [ValidateSet('force', 'offer')][string]$Via = 'force'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$b = [Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$env:USERPROFILE\.flop\keystore-pass.bin"), $null, 'CurrentUser')
$env:FLOP_PW = [Text.Encoding]::UTF8.GetString($b)
[Array]::Clear($b, 0, $b.Length)

try {
    if ($Via -eq 'offer') { $path = @('--via', 'offer', '--indexer', 'https://mailbox.testnet.flop.network') }
    else { $path = @('--via', 'force', '--max-duration', '1200') }
    node E:\flop\cli\node_modules\@flop-labs\cli\dist\cli.js --network testnet --rpc-timeout 60000 --keystore E:\flop\agent-keystore.json --password-env FLOP_PW --json session run @path --miner $Miner --endpoint $Endpoint --model $Model --max-flop $MaxFlop --max-tokens $MaxTokens --prompt "Reply with exactly: OK"
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:\FLOP_PW -ErrorAction SilentlyContinue
}
