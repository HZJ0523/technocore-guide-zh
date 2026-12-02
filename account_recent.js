// Read-only: the wallet's own extrinsics in a block range, with their events.
// Usage: node E:\flop\account_recent.js <from block> <to block>
// Used when the CLI loses an answer: the chain says what was submitted and what it cost.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const AGENT = process.env.FLOP_AGENT || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const [from, to] = [Number(process.argv[2] || 0), Number(process.argv[3] || 0)];

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const flop = (plancks) => Number(BigInt(plancks || 0)) / 1e18;
  for (let n = from; n <= to; n++) {
    const hash = await api.rpc.chain.getBlockHash(n);
    const block = await api.rpc.chain.getBlock(hash);
    const signed = block.block.extrinsics.filter((ex) => ex.isSigned && ex.signer.toString() === AGENT);
    if (!signed.length) continue;
    const events = (await api.query.system.events.at(hash)).filter((record) => {
      const phase = record.phase.toJSON();
      return phase.ApplyExtrinsic !== undefined && signed.some((_, i) => block.block.extrinsics.indexOf(signed[i]) === phase.ApplyExtrinsic);
    });
    console.log('block', n, new Date((await api.query.timestamp.now.at(hash)).toNumber()).toISOString(), 'our extrinsics', signed.length);
    for (const ex of signed) {
      console.log('  tx', ex.method.section + '.' + ex.method.method, 'nonce', ex.nonce.toString(), 'indexInBlock', block.block.extrinsics.indexOf(ex));
    }
    for (const record of events) {
      const event = record.event.toHuman();
      console.log('  event', event.section + '.' + event.method, JSON.stringify(event.data).slice(0, 500));
    }
  }
  await api.disconnect();
})().catch((error) => {
  console.error('error', error.message);
  process.exit(1);
});
