// Print the on-chain state of our Testnet compute channels (read-only).
// Usage: node E:\flop\channel_state.js [agent-ss58]
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
// A settled channel shows state {"closed":...}; a timeout refund also ends in "closed",
// so read the CLI's settle_tx / "cooperative" flag to tell them apart.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const AGENT = process.argv[2] || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = await api.rpc.chain.getHeader();
  const finalizedHead = await api.rpc.chain.getHeader(await api.rpc.chain.getFinalizedHead());
  const account = await api.query.system.account(AGENT);
  const entries = await api.query.computeChannel.channels.entries();
  const ours = entries.filter(([, value]) => {
    const channel = value.toJSON();
    return channel && channel.agent === AGENT;
  });
  console.log(JSON.stringify({
    head: head.number.toString(),
    finalized: finalizedHead.number.toString(),
    spec: api.runtimeVersion.specVersion.toString(),
    nonce: account.nonce.toString(),
    freePlanck: account.data.free.toString(),
    channels: ours.map(([key, value]) => {
      const channel = value.toJSON();
      return {
        id: key.args[0].toString(),
        miner: channel.miner,
        openedAt: channel.openedAt,
        state: channel.state,
        escrowPlanck: BigInt(channel.escrow).toString(),
      };
    }),
  }, null, 1));
  await api.disconnect();
})().catch((error) => { console.error('ERR', error.message); process.exit(1); });
