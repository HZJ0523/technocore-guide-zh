// Read-only: distribution of Testnet campaign vouchers (weekly check).
// Usage: node E:\flop\voucher_stats.js [agent-ss58]
// Prints, per campaign instrument, the total supply and holder count; for the agent
// instrument also the top holders, the top-10 share, a balance histogram and where the
// given wallet ranks. @polkadot/api comes from the CLI's dependency tree under cli\.
// Reading every holder of the agent instrument took well under a minute on 2026-12-01
// (11,826 accounts); it will get slower as the campaign runs.
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const AGENT = process.argv[2] || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const INSTRUMENTS = {
  agent: '0x9eeb574d95c5fec6786b691f65a4b78ca519c5241883113a15418f44f7f076ee',
  minerBlockReward: '0x78e5757334229e6422f53c9ee8117f2dab4b7f6dd08827d20d35df8fe5cce86e',
  minerInference: '0xc0c7530b3840cb2e29ac8714fda06d6c1f353bcc20e2dbb156693c772bb4ad14',
};
const BUCKETS = [[1, '<=1'], [10, '1-10'], [50, '10-50'], [100, '50-100'], [300, '100-300'], [1000, '300-1000'], [Infinity, '>1000']];

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = (await api.rpc.chain.getHeader()).number.toString();
  const campaign = (await api.query.campaign.campaign()).toJSON();
  console.log(`head ${head} | campaign ${campaign ? Object.keys(campaign)[0] : 'none'}`);
  for (const [name, id] of Object.entries(INSTRUMENTS)) {
    const instrument = (await api.query.ledger.instruments(id)).toJSON();
    const asset = (await api.query.assets.asset(id)).toJSON();
    const holders = (await api.query.assets.account.entries(id))
      .map(([key, value]) => {
        const account = value.toJSON();
        return [key.args[1].toString(), account ? Number(BigInt(account.balance)) / 1e18 : 0];
      })
      .filter(([, balance]) => balance > 0)
      .sort((a, b) => b[1] - a[1]);
    const total = holders.reduce((sum, [, balance]) => sum + balance, 0);
    const share = (n) => (total ? ((holders.slice(0, n).reduce((sum, [, balance]) => sum + balance, 0)) / total * 100).toFixed(1) : '0.0');
    console.log(`${name.padEnd(18)} source ${instrument && instrument.source} | supply ${(asset ? Number(BigInt(asset.supply)) / 1e18 : 0).toFixed(2)} | holders ${holders.length} | top10 ${share(10)}% top100 ${share(100)}%`);
    for (const [account, balance] of holders.slice(0, 5)) console.log(`    ${account.slice(0, 10)} ${balance.toFixed(2)}`);
    if (name === 'agent') {
      const histogram = {};
      let lower = 0;
      for (const [limit, label] of BUCKETS) {
        histogram[label] = holders.filter(([, balance]) => balance > lower && balance <= limit).length;
        lower = limit;
      }
      const rank = holders.findIndex(([account]) => account === AGENT) + 1;
      const mine = holders.find(([account]) => account === AGENT);
      const daysLeft = campaign && campaign.active ? (Number(campaign.active.expiresAt) - Date.now()) / 86400000 : 0;
      console.log(`    histogram ${JSON.stringify(histogram)}`);
      console.log(`    ours: ${mine ? mine[1].toFixed(2) : 0} vouchers, rank ${rank || '-'} of ${holders.length} | ${(mine && total ? (mine[1] / total * 100).toFixed(4) : '0')}% of supply | about ${daysLeft.toFixed(1)} days left in the campaign`);
    }
  }
  await api.disconnect();
})().catch((error) => { console.error('ERR', error.message); process.exit(1); });
