// Read-only Testnet state for the daily check and for the agent daemon's RPC gate.
// Usage: node E:\flop\channel_state.js        (FLOP_AGENT=<ss58> for another wallet)
//        node E:\flop\channel_state.js --quick  the same without the miner count
// Prints runtime, finalized lag, voucher campaign state, agent voucher balance,
// network counts, the wallet's free balance and nonce, a few chain switches, and what
// a session open and a session recovery cost in transaction fees right now.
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

// --quick prints null for the miner count. That count reads a map of about 11,700 entries
// and took 23 of the 36 seconds of a full read on 2026-12-12; the agent daemon runs this
// script on every cycle for the balance, the finalized lag and the two fees only, up to
// twelve times per cycle, and that morning two full reads in ten minutes came back empty
// on the public RPC.
const QUICK = process.argv.includes('--quick');
const count = async (query) => (await query.entries()).length;
const plain = async (query) => {
  const value = await query();
  return value && value.toJSON ? value.toJSON() : value;
};
// Transaction fees. The chain's fee multiplier was about 58 times its base on
// 2026-12-04 (a forceOpen cost 0.5365 FLOP) and moved between 119 and 780 times within
// minutes on 2026-12-05, so the daemon prices an open before it pays one. paymentInfo
// signs with a dummy signature and sends nothing. The open is shaped like the one the
// CLI sends; its refTime weight came out 6.6 percent below the CLI's real one
// (1,687,228,000 on 2026-12-04), so the estimate is scaled up to cover it. The recovery
// is a timeout, the dearer of the two recovery calls.
const HASH = '0x' + 'ab'.repeat(32);
const CHANNEL = '0x' + '11'.repeat(32);
const OPEN_WEIGHT_MARGIN = 1.07;
const estimate = async (tx, nonce) => Number(BigInt((await tx.paymentInfo(AGENT, { nonce })).partialFee.toString())) / 1e18;

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = await api.rpc.chain.getHeader();
  const finalizedHead = await api.rpc.chain.getHeader(await api.rpc.chain.getFinalizedHead());
  const account = await api.query.system.account(AGENT);
  const nonce = account.nonce.toNumber();
  const multiplier = await api.query.transactionPayment.nextFeeMultiplier();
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
    miners: QUICK ? null : await count(api.query.minerStaking.miners),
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
    feeMultiplier: Number(BigInt(multiplier.toString())) / 1e18,
    forceOpenFee: OPEN_WEIGHT_MARGIN * await estimate(api.tx.computeChannel.forceOpen(
      AGENT, HASH, HASH, HASH, 'BF16', '0x' + 'cd'.repeat(32),
      { maxTurns: 1, maxDuration: 1200, reattestEvery: 1 }, '10000000000000000000', 7), nonce),
    timeoutFee: await estimate(api.tx.computeChannel.timeout(CHANNEL), nonce),
  };
  console.log(JSON.stringify(state, null, 1));
  await api.disconnect();
})().catch((error) => { console.error('ERR', error.message); process.exit(1); });
