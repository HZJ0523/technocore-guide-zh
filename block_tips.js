// Read-only: the tips and the lifetimes of the signed extrinsics in the latest finalized
// blocks, by call.
// Usage: node E:\flop\block_tips.js [blocks=15]
// Since 2026-12-25 a transaction without a tip is not included while the blocks are full,
// and the official SDK signs without one, so the daemon tips its own transactions
// (TIP_FLOP in agent_daily.sh; 2026-12-27). This read tells each day whether that is still
// needed and whether the tip still holds: "untipped" counts the signed extrinsics without
// a tip that were included, and a lowest tip among the included opens that is higher than
// TIP_FLOP would mean the daemon's tip is no longer enough. The last line is the one for
// the daily record.
// Since 2027-01-01 the tenth, twenty-fifth, fiftieth and seventy-fifth percentile of the
// tipped ones are printed too, since the lowest and the highest tip alone misled: on that
// day the lowest tip of forceOpen read 0.055 while half of them carried 0.36 or more, and
// the daemon's timeout with a tip of 0.12 was not included within 180 s at 12:19:24 UTC.
// A mortal era of period P and phase φ, included at block N, has been valid for about φ
// blocks and has P - 1 - φ left, so φ is roughly how long the transaction waited. The
// transactions that expired in the pool are not in any block and are not counted.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const N = Number(process.argv[2] || 15);
const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const FLOP = 1e18;
// the calls an agent sends; the rest are listed too, after these
const AGENT_CALLS = ['forceOpen', 'openChannel', 'openChannelWithOffer', 'openChannelWithProfiledOffer', 'timeout', 'expireForceOpen'];
const median = (values) => { const s = [...values].sort((a, b) => a - b); return s.length ? s[Math.floor(s.length / 2)] : null; };
const share = (sorted, p) => (sorted.length ? sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))] : null);

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true, timeout: 60000 });
  const last = (await api.rpc.chain.getHeader(await api.rpc.chain.getFinalizedHead())).number.toNumber();
  const byCall = {};
  let signed = 0;
  let untipped = 0;
  for (let n = last - N + 1; n <= last; n += 1) {
    const block = await api.rpc.chain.getBlock(await api.rpc.chain.getBlockHash(n));
    for (const tx of block.block.extrinsics) {
      if (!tx.isSigned) continue;
      signed += 1;
      const key = tx.method.section + '.' + tx.method.method;
      const tip = Number(tx.tip.toBigInt()) / FLOP;
      if (tip === 0) untipped += 1;
      const mortal = tx.era.toHuman()?.MortalEra;
      const period = mortal ? Number(mortal.period) : 0;
      const row = byCall[key] || (byCall[key] = { n: 0, untipped: 0, tipMin: Infinity, tipMax: 0, tips: [], periods: {}, waited: [] });
      row.n += 1;
      if (tip === 0) row.untipped += 1;
      else row.tips.push(tip);
      row.tipMin = Math.min(row.tipMin, tip);
      row.tipMax = Math.max(row.tipMax, tip);
      row.periods[period] = (row.periods[period] || 0) + 1;
      if (mortal) row.waited.push(Number(mortal.phase));
    }
  }
  const agent = (key) => AGENT_CALLS.includes(key.split('.')[1]);
  const rows = Object.entries(byCall).sort((a, b) => (agent(b[0]) - agent(a[0])) || (b[1].n - a[1].n));
  for (const [key, row] of rows) {
    const waited = median(row.waited);
    const tips = [...row.tips].sort((a, b) => a - b);
    const at = (p) => { const value = share(tips, p); return value === null ? '-' : value.toFixed(4); };
    console.log(key.padEnd(44), String(row.n).padStart(5), 'untipped', String(row.untipped).padStart(4),
      'tip', row.tipMin.toFixed(4), '-', row.tipMax.toFixed(4),
      'p10', at(0.1), 'p25', at(0.25), 'p50', at(0.5), 'p75', at(0.75), 'era', JSON.stringify(row.periods),
      'waited', waited === null ? '-' : waited);
  }
  console.log(`untipped ${untipped} of ${signed} signed extrinsics in blocks ${last - N + 1} to ${last}`);
  process.exit(0);
})().catch((error) => { console.log(JSON.stringify({ error: String(error.message || error) })); process.exit(1); });
