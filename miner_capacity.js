// Read-only: what the chain holds, at the finalized head, for the capacity and the
// calibration of each miner account given.
// Usage: node E:\flop\miner_capacity.js <ss58> [<ss58> ...]
// Prints one JSON object per miner, one per line:
//   cap       calibrated throughput in GFLOP/s; the chain credits a channel's work only up to
//             cap x blocks since the open (SDK settleAllowed), so a small cap settles little
//   rate      the rate one channel of this miner reserves (the miner's own setting; unset
//             reserves the whole cap, which fits one session)
//   reserved  sum of the rates of the reservations that have not lapsed
//   live      reservations that have not lapsed; max is the most a miner may hold
//   fits      whether one more channel fits (reserved + rate <= cap, cap accepted and
//             unexpired for 30 more blocks, live < max); reason says why not
// The agent daemon asks this before it opens a channel: every open reserves capacity, and
// one the chain refuses (computeChannel.MinerCapacityFullyReserved, D-0542) has already cost
// its full fee (three between 20:06 and 21:47 UTC on 2026-12-12, 1.51 FLOP together).
// @polkadot/api and the SDK come from the official CLI's dependency tree under cli\
// (gitignored); the SDK's own read and rule are used, through its capacity-reservation module.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');
const path = require('path');
const { pathToFileURL } = require('url');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const SDK_CAPACITY = pathToFileURL(path.join(__dirname, 'cli/node_modules/@flop-labs/sdk/dist/compute-channel/capacity-reservation.js')).href;

(async () => {
  const miners = process.argv.slice(2).filter((arg) => /^[1-9A-HJ-NP-Za-km-z]{47,48}$/.test(arg));
  if (!miners.length) { console.error('usage: node miner_capacity.js <ss58> [...]'); process.exit(2); }
  const { readMinerCapacityState, minerCapacity } = await import(SDK_CAPACITY);
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const timer = setTimeout(() => { console.error('timeout'); process.exit(3); }, 50000);
  // one at a time: the public RPC drops connections under parallel reads
  for (const miner of miners) {
    try {
      const state = await readMinerCapacityState(api, miner);
      if (!state) { console.log(JSON.stringify({ miner, fits: null, reason: 'unsupported' })); continue; }
      const capacity = minerCapacity(state);
      console.log(JSON.stringify({
        miner,
        cap: state.cap ? state.cap.capGflopsPerSec.toString() : null,
        rate: state.rate === undefined ? null : state.rate.toString(),
        reserved: capacity.reserved.toString(),
        live: state.reservations.length,
        max: state.maxReservations === undefined ? null : state.maxReservations,
        recoveryPending: Boolean(state.recoveryPending),
        fits: capacity.fits,
        reason: capacity.reason || null,
        block: state.block.toString(),
      }));
    } catch (error) {
      console.log(JSON.stringify({ miner, fits: null, reason: 'unreadable: ' + String(error.message || error).slice(0, 120) }));
    }
  }
  clearTimeout(timer);
  await api.disconnect();
  process.exit(0);
})().catch((error) => { console.error('error', String(error.message || error).slice(0, 200)); process.exit(1); });
