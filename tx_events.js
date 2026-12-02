// Read-only: the events of one extrinsic, by block hash and index (one RPC call).
// Usage: node E:\flop\tx_events.js <block hash> <extrinsic index>
// Used to read the dispatch error behind an ExtrinsicFailed event; the reader
// (https://testnet-reader.flop.network/api/transactions/<hash>) names the block and the
// index (the trailing numbers of its event ids) but drops the error itself.
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const [blockHash, index] = [process.argv[2], Number(process.argv[3] || 0)];

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const records = await api.query.system.events.at(blockHash);
  let shown = 0;
  for (const record of records) {
    const phase = record.phase.toJSON();
    if (phase.ApplyExtrinsic !== index) continue;
    const event = record.event;
    console.log(event.section + '.' + event.method, JSON.stringify(event.toHuman()).slice(0, 1500));
    if (event.section === 'system' && event.method === 'ExtrinsicFailed') {
      const error = event.data[0];
      if (error.isModule) {
        const meta = api.findMetaError(error.asModule);
        console.log('  dispatch error:', meta.section + '.' + meta.name, '-', meta.docs.join(' ').slice(0, 400));
      } else {
        console.log('  dispatch error:', error.type, error.toString(), JSON.stringify(error.toHuman()));
      }
    }
    shown += 1;
  }
  if (!shown) console.log('no events for extrinsic', index, 'in this block (pruned or wrong index)');
  await api.disconnect();
})().catch((error) => {
  console.error('error', error.message);
  process.exit(1);
});
