// Read-only: the on-chain fee multiplier at fixed steps into the past.
// Usage: node E:\flop\fee_history.js [hours back] [step minutes]   (default 26 15)
// Prints one line per sample: block, time (UTC, to the minute), multiplier; the last line
// is the lowest reading. For the hours the agent daemon was not running: fee_summary.py
// only knows the multiplier through what the daemon logged, and the troughs of
// 2026-12-17 fell in such hours. About two seconds per sample on the public RPC.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
// WsProvider is created without the autoConnect argument: with it set to false the
// provider never connects here and the process exits without output.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const PER_BLOCK_MS = 2100;

process.on('unhandledRejection', (error) => { console.error('error ' + (error && error.message)); process.exit(1); });

(async () => {
  const hours = Number(process.argv[2] || 26);
  const stepMinutes = Number(process.argv[3] || 15);
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = (await api.rpc.chain.getHeader()).number.toNumber();
  let low = Infinity;
  let lowAt = '';
  let samples = 0;
  for (let minutes = 0; minutes <= hours * 60; minutes += stepMinutes) {
    const block = head - Math.round((minutes * 60000) / PER_BLOCK_MS);
    if (block < 0) break;
    try {
      const hash = (await api.rpc.chain.getBlockHash(block)).toHex();
      const at = await api.at(hash);
      const raw = await at.query.transactionPayment.nextFeeMultiplier();
      const ts = Number((await at.query.timestamp.now()).toString());
      const value = Number(BigInt(raw.toString())) / 1e18;
      const time = new Date(ts).toISOString().slice(0, 16);
      console.log(block, time, value.toFixed(3));
      if (value < low) { low = value; lowAt = time; }
      samples += 1;
    } catch (error) {
      console.log(block, 'ERR', String(error && error.message).slice(0, 80));
    }
  }
  console.log('lowest', samples ? low.toFixed(3) : 'NA', samples ? lowAt : '', samples + ' samples');
  await api.disconnect();
  process.exit(0);
})();
