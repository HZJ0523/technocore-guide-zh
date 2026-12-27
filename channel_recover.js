// Recover one stuck compute channel: sign a permissionless recovery call with the
// agent's keystore and wait for the result.
// Usage: node channel_recover.js <expireForceOpen|timeout> <channel id 0x...>
//   expireForceOpen: a force-opened channel whose PendingAck deadline passed (the miner
//                    never acknowledged); the escrow is refunded.
//   timeout:         an opened channel past its maxDuration that produced no settle;
//                    the escrow is refunded (the CLI does this itself after a failed run).
// The password comes from FLOP_PW (channel_recover.ps1 fills it from the DPAPI blob).
// FLOP_TIP (FLOP) and FLOP_ERA (blocks, a power of two from 4 to 65536) are optional.
// Without them the call carries no tip and the library's default lifetime of 64 blocks.
// Since 2026-12-27 every signed extrinsic in the finalized blocks carries a tip (1,685 of
// 1,685 in 15 blocks read at 12:44 UTC; flop-labs/network#4398), and an untipped call was
// not included within 180 s. Among calls at the maximum tip the pool takes the one that
// expires first, so the lifetime is short as well (#4361).
// @polkadot/api and @polkadot/keyring come from the official CLI's dependency tree.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');
const { Keyring } = require('./cli/node_modules/@polkadot/keyring');
const fs = require('fs');

const [call, channelId] = process.argv.slice(2);
const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const KEYSTORE = process.env.FLOP_KEYSTORE || 'E:/flop/agent-keystore.json';
const password = process.env.FLOP_PW;
if (!call || !channelId || !/^0x[0-9a-fA-F]{64}$/.test(channelId)) {
  console.log(JSON.stringify({ ok: false, code: 'USAGE', message: 'node channel_recover.js <expireForceOpen|timeout> <0x channel id>' }));
  process.exit(2);
}
if (!password) {
  console.log(JSON.stringify({ ok: false, code: 'NO_PASSWORD', message: 'FLOP_PW is not set' }));
  process.exit(2);
}

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true, timeout: 60000 });
  const txBuilder = api.tx.computeChannel[call];
  if (!txBuilder) {
    console.log(JSON.stringify({ ok: false, code: 'NO_CALL', message: 'no such call: ' + call }));
    process.exit(2);
  }
  const keyring = new Keyring({ type: 'sr25519', ss58Format: 42 });
  const pair = keyring.addFromJson(JSON.parse(fs.readFileSync(KEYSTORE, 'utf8')));
  try {
    pair.decodePkcs8(password);
  } catch (error) {
    console.log(JSON.stringify({ ok: false, code: 'WRONG_PASSWORD', message: String(error.message || error) }));
    process.exit(2);
  }
  const before = (await api.query.computeChannel.channels(channelId)).toJSON();
  if (!before) {
    console.log(JSON.stringify({ ok: false, code: 'NOT_ON_CHAIN', message: 'channel not on chain' }));
    process.exit(1);
  }
  const tx = txBuilder(channelId);
  const options = {};
  if (process.env.FLOP_ERA) options.era = Number(process.env.FLOP_ERA);
  if (process.env.FLOP_TIP) options.tip = BigInt(Math.round(Number(process.env.FLOP_TIP) * 1e18));
  const signed = { tip: process.env.FLOP_TIP || '0', era: process.env.FLOP_ERA || 'default' };
  let done = false;
  const unsub = await tx.signAndSend(pair, options, ({ status, events, dispatchError }) => {
    if (dispatchError) {
      let detail = dispatchError.toString();
      if (dispatchError.isModule) {
        const decoded = api.registry.findMetaError(dispatchError.asModule);
        detail = decoded.section + '.' + decoded.name + ': ' + decoded.docs.join(' ');
      }
      console.log(JSON.stringify({ ok: false, code: 'REFUSED', message: detail, ...signed }));
      done = true; unsub(); process.exit(1);
    }
    if (status.isInBlock || status.isFinalized) {
      const seen = [];
      for (const { event } of events) {
        const name = event.method;
        if (/Refunded|Refused|Expired|Closed|Settled|Paid|Deposit|Withdraw/i.test(name)) {
          seen.push({ section: event.section, method: name, data: event.data.toJSON() });
        }
      }
      console.log(JSON.stringify({ ok: true, call, channel: channelId, at: status.isFinalized ? 'finalized' : 'inBlock', txHash: tx.hash.toHex(), events: seen, ...signed }));
      done = true; unsub(); process.exit(0);
    }
  });
  setTimeout(() => { if (!done) { console.log(JSON.stringify({ ok: false, code: 'TIMEOUT', message: 'no block seen in 180 s', ...signed })); process.exit(1); } }, 180000);
})().catch((error) => {
  console.log(JSON.stringify({ ok: false, code: 'FAILED', message: String(error.message || error) }));
  process.exit(1);
});
