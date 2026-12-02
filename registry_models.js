// Read-only look at the Testnet model registry: every registered model, and which
// registered models a miner serves (modelsByMiner). The CLI accepts a model hash in
// place of a slug, which is the way to name one registry entry when a slug is ambiguous.
// Usage: node E:\flop\registry_models.js [miner-ss58 ...]
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const miners = process.argv.slice(2);
const hex = (u8a) => '0x' + Buffer.from(u8a).toString('hex');

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = await api.rpc.chain.getHeader();
  console.log('head', head.number.toString());

  for (const [key, raw] of await api.query.modelRegistry.models.entries()) {
    if (!raw.isSome) continue;
    const hash = hex(key.args[0]);
    const entry = raw.unwrap().toJSON ? raw.unwrap().toJSON() : raw.unwrap();
    const policies = await api.query.modelRegistry.allowedDecodePolicies(hash);
    const roots = [];
    for (const precision of entry.supportedPrecisions || []) {
      const root = await api.query.modelRegistry.measuredRoots(hash, precision);
      roots.push(String(precision) + '=' + (root.isSome ? 'root' : 'none'));
    }
    console.log('MODEL', hash, '|', entry.modelName, '| v', entry.version, '|', entry.status,
      '| policies', policies.isSome ? policies.unwrap().length : 'none', '| roots', roots.join(' '),
      '| miners', entry.registeredMiners, 'online', entry.onlineMinerCount, '| minVramGb', entry.minVramGb);
  }

  for (const miner of miners) {
    const value = await api.query.modelRegistry.modelsByMiner(miner);
    console.log('MINER', miner.slice(0, 8), 'modelsByMiner', JSON.stringify(value.toJSON ? value.toJSON() : value).slice(0, 600));
  }
  await api.disconnect();
})().catch((error) => {
  console.error('error', error.message);
  process.exit(1);
});
