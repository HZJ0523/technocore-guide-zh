// Read-only Testnet state for the daily check.
// Usage: node E:\flop\channel_state.js [agent-ss58] [--channels]
//   default  : runtime, finalized lag, voucher campaign state, agent voucher balance,
//              network counts, wallet
//   --channels: also list the agent's compute channels (reads the whole channel map,
//               which took more than two minutes on 2026-11-29; run it in the background)
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
// Agent vouchers are an asset: since block 448,897 every cooperatively settled session
// issues units equal to its escrow to the channel's agent.
// A settled channel and a timeout refund both end in state "closed"; tell them apart
// by the CLI output (settle_tx / cooperative) or the balance change.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const args = process.argv.slice(2);
const AGENT = args.find((arg) => !arg.startsWith('--')) || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const WITH_CHANNELS = args.includes('--channels');
const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const AGENT_VOUCHER = '0x9eeb574d95c5fec6786b691f65a4b78ca519c5241883113a15418f44f7f076ee';

const count = async (query) => (await query.entries()).length;
const plain = async (query) => {
  const value = await query();
  return value && value.toJSON ? value.toJSON() : value;
};

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = await api.rpc.chain.getHeader();
  const finalizedHead = await api.rpc.chain.getHeader(await api.rpc.chain.getFinalizedHead());
  const account = await api.query.system.account(AGENT);
  const campaign = await plain(api.query.campaign.campaign);
  const voucherAccount = (await api.query.assets.account(AGENT_VOUCHER, AGENT)).toJSON();
  const state = {
    head: head.number.toString(),
    finalized: finalizedHead.number.toString(),
    spec: api.runtimeVersion.specVersion.toString(),
    inferenceFeeStatus: await plain(api.query.validators.inferenceFeeStatus),
    campaign: campaign ? Object.keys(campaign)[0] : null,
    campaignExpiresAt: campaign && campaign.active ? new Date(Number(campaign.active.expiresAt)).toISOString() : null,
    agentVouchers: voucherAccount ? Number(BigInt(voucherAccount.balance)) / 1e18 : 0,
    miners: await count(api.query.minerStaking.miners),
    validatorsActive: (await api.query.validators.activeValidators()).length,
    nonce: account.nonce.toString(),
    freeFlop: Number(account.data.free) / 1e18,
  };
  if (WITH_CHANNELS) {
    const entries = await api.query.computeChannel.channels.entries();
    state.channelsTotal = entries.length;
    state.ours = entries
      .filter(([, value]) => {
        const channel = value.toJSON();
        return channel && channel.agent === AGENT;
      })
      .map(([key, value]) => {
        const channel = value.toJSON();
        return {
          id: key.args[0].toString(),
          miner: channel.miner,
          openedAt: channel.openedAt,
          state: channel.state,
          escrowFlop: Number(BigInt(channel.escrow)) / 1e18,
        };
      });
  }
  console.log(JSON.stringify(state, null, 1));
  await api.disconnect();
})().catch((error) => { console.error('ERR', error.message); process.exit(1); });
