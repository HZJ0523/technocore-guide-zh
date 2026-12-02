// Read-only: the on-chain state of compute channels by id, and the wallet's balances.
// Usage: node E:\flop\channel_lookup.js <channel id 0x...> [...]   (no id: wallet only)
// Used after "open submission outcome unknown": the CLI lost the answer, and only the
// chain says whether the channel exists and whether its escrow is still locked.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const AGENT = process.env.FLOP_AGENT || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const ids = process.argv.slice(2);

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = await api.rpc.chain.getHeader();
  console.log('head', head.number.toString());
  const account = (await api.query.system.account(AGENT)).toJSON();
  const flop = (plancks) => Number(BigInt(plancks || 0)) / 1e18;
  console.log('wallet', AGENT.slice(0, 8), 'free', flop(account.data.free), 'reserved', flop(account.data.reserved),
    'miscFrozen', flop(account.data.miscFrozen), 'feeFrozen', flop(account.data.feeFrozen), 'nonce', account.nonce);
  // An escrow that would leave less than the existential deposit is refused on chain
  // (two forceOpen extrinsics failed that way on 2026-12-02), so the largest escrow
  // is the free balance minus the deposit and a transaction fee.
  const deposit = api.consts.balances.existentialDeposit;
  console.log('existentialDeposit', deposit.toString(), '(', flop(deposit.toString()), 'FLOP )');
  for (const id of ids) {
    const raw = await api.query.computeChannel.channels(id);
    if (!raw.isSome) {
      console.log('channel', id.slice(0, 10), 'not on chain');
      continue;
    }
    const channel = raw.unwrap().toJSON ? raw.unwrap().toJSON() : raw.unwrap();
    const out = {};
    for (const [key, value] of Object.entries(channel)) {
      out[key] = typeof value === 'string' && /^\d{12,}$/.test(value) ? value + ' (' + flop(value) + ' FLOP)' : value;
    }
    console.log('channel', id, JSON.stringify(out));
  }
  await api.disconnect();
})().catch((error) => {
  console.error('error', error.message);
  process.exit(1);
});
