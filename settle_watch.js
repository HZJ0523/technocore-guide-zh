// Read-only: print the compute-channel events of this wallet as their blocks are finalized,
// with the compute a settlement paid for (Settled.aggregateGn), which the channel record
// itself does not hold.
// Usage: node E:\flop\settle_watch.js [--since-blocks N] [--minutes M]
//   --since-blocks  finalized blocks to read once at start for events that already happened
//                   (default 60, about six minutes)
//   --minutes       how long to watch after that (default 60)
// The channel is learned from the wallet's own ChannelOpened / ForceOpenRequested event,
// so a session that was started before this script still shows its settlement as long as
// its open is within --since-blocks.
// Prints one JSON object per line: block, method, data. A "watching" line every ten
// minutes shows the block reached. The public RPC is asked for the events of each
// finalized block, one read every few seconds, for the time given only.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const AGENT = process.env.FLOP_AGENT || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const arg = (name, fallback) => {
  const index = process.argv.indexOf(name);
  return index > 0 && process.argv[index + 1] ? Number(process.argv[index + 1]) : fallback;
};
const SINCE_BLOCKS = arg('--since-blocks', 60);
const MINUTES = arg('--minutes', 60);

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const mine = new Set();
  const emit = (block, method, data) => console.log(JSON.stringify({ block, method, data }));

  const read = async (hash, block) => {
    const events = await (await api.at(hash)).query.system.events();
    for (const { event } of events) {
      if (event.section !== 'computeChannel') continue;
      const data = event.data.toHuman();
      if (event.method === 'ChannelOpened' || event.method === 'ForceOpenRequested') {
        const agent = Array.isArray(data) ? null : data.agent;
        const id = Array.isArray(data) ? data[0] : data.channelId;
        if (agent === AGENT && id) { mine.add(id); emit(block, event.method, data); }
        continue;
      }
      const text = JSON.stringify(data);
      for (const id of mine) {
        if (text.includes(id)) { emit(block, event.method, data); break; }
      }
    }
  };

  const last = await api.rpc.chain.getFinalizedHead();
  const lastNumber = (await api.rpc.chain.getHeader(last)).number.toNumber();
  for (let number = Math.max(0, lastNumber - SINCE_BLOCKS); number <= lastNumber; number++) {
    const hash = await api.rpc.chain.getBlockHash(number);
    await read(hash, number);
  }
  const started = Date.now();
  console.log(JSON.stringify({ watching: lastNumber, channels: mine.size }));
  let nextReport = started + 10 * 60 * 1000;
  await api.rpc.chain.subscribeFinalizedHeads(async (head) => {
    try {
      await read(head.hash, head.number.toNumber());
    } catch (error) {
      console.log(JSON.stringify({ readError: String(error.message || error).slice(0, 160), block: head.number.toString() }));
    }
    if (Date.now() >= nextReport) { nextReport += 10 * 60 * 1000; console.log(JSON.stringify({ watching: head.number.toNumber(), channels: mine.size })); }
  });
  setTimeout(async () => { await api.disconnect(); process.exit(0); }, MINUTES * 60 * 1000 + 1000);
})().catch((error) => { console.error('error', error.message); process.exit(1); });
