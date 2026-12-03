// Read-only Testnet state for the daily check and for the agent daemon's RPC gate.
// Usage: node E:\flop\channel_state.js        (FLOP_AGENT=<ss58> for another wallet)
// Prints runtime, finalized lag, voucher campaign state, agent voucher balance,
// network counts, the wallet's free balance and nonce, and a few chain switches.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
// Agent vouchers are an asset: since block 448,897 every cooperatively settled session
// issues units equal to its escrow to the channel's agent.
// The option that listed the wallet's channels by reading the whole channel map was
// removed on 2026-12-02: the map outgrew the public RPC (minutes, then disconnects).
// One channel by id: channel_lookup.js.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const AGENT = process.env.FLOP_AGENT || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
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
    // Values a privileged call can change without a runtime upgrade. The daily check
    // compares them with the 2026-12-03 baseline false / false / 0 / 0; the last is what
    // the block-reward pallet has paid to miners in total (the miner block-reward voucher
    // leg was still at a supply of 0, so any change here is the first sign of it).
    legacySpotRateEligible: await plain(api.query.computeChannel.legacySpotRateEligibilityEnabled),
    legacyTariffEligible: await plain(api.query.computeChannel.legacyTariffEligibilityEnabled),
    emergencyPauses: await plain(api.query.emergencyPause.pausedCount),
    minerBlockRewardsPaid: await plain(api.query.blockRewards.totalMinerRewards),
  };
  console.log(JSON.stringify(state, null, 1));
  await api.disconnect();
})().catch((error) => { console.error('ERR', error.message); process.exit(1); });
