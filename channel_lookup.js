// Read-only: the on-chain state of compute channels by id, and the wallet's balances.
// Usage: node E:\flop\channel_lookup.js <channel id 0x...> [...]   (no id: wallet only)
//        node E:\flop\channel_lookup.js --open     the wallet's channels that are not closed
// Used after "open submission outcome unknown": the CLI lost the answer, and only the
// chain says whether the channel exists and whether its escrow is still locked.
// --open is the daily check for a channel left behind when a run was killed before the
// CLI could recover it (2026-12-03: the session ended with a force-opened channel in
// pendingAck and 6.35 FLOP stayed locked for a day). It reads the wallet's latest
// transactions from the reader backend, takes the channel of every successful open
// (forceOpen, and an open through a signed offer) and prints the ones whose state is not
// "closed". A session that is running at that
// moment shows up too, so read it next to the daemon log. The reader backend answered
// 503 on 2026-12-07, so each read is tried three times and a failure is reported as
// "open unknown", never as "open none".
// @polkadot/api comes from the official CLI's dependency tree under cli\ (gitignored).
const { ApiPromise, WsProvider } = require('./cli/node_modules/@polkadot/api');

const RPC = process.env.FLOP_RPC || 'wss://testnet.flop.network';
const AGENT = process.env.FLOP_AGENT || '5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY';
const MINE = process.argv.includes('--open');
const ids = process.argv.slice(2).filter((arg) => arg !== '--open');
const READER = 'https://testnet-reader.flop.network/api';

// openedChannels: the ids of the channels the wallet's latest successful opens created. A
// session is opened through forceOpen (event ForceOpenRequested) or, for a miner that
// publishes offers only, through a signed offer (openChannel, openChannelWithOffer,
// openChannelWithProfiledOffer: event ChannelOpened). Only forceOpen was listed until
// 2026-12-12, so the offer-opened channel of 2026-12-11 08:57 UTC read as "open none"
// while its 1.3 FLOP stayed locked, and the daemon would have opened more channels.
const OPENS = {
  forceOpen: 'ForceOpenRequested',
  openChannel: 'ChannelOpened',
  openChannelWithOffer: 'ChannelOpened',
  openChannelWithProfiledOffer: 'ChannelOpened',
};
const openedChannels = async () => {
  const get = async (path) => {
    for (let attempt = 1; ; attempt++) {
      const response = await fetch(READER + path, { headers: { 'User-Agent': 'flop-agent-daily' }, signal: AbortSignal.timeout(20000) });
      if (response.ok) return response.json();
      if (attempt >= 3) throw new Error('reader ' + response.status + ' on ' + path);
      await new Promise((resolve) => setTimeout(resolve, 2000 * attempt));
    }
  };
  const list = await get('/accounts/' + AGENT + '/transactions');
  const found = [];
  for (const tx of list.slice(0, 30)) {
    if (tx.section !== 'computeChannel' || !OPENS[tx.method] || !tx.success) continue;
    const detail = await get('/transactions/' + tx.hash);
    for (const event of detail.events || []) {
      const data = event.data || {};
      const id = event.method === OPENS[tx.method] && (Array.isArray(data) ? data[0] : data.channelId);
      if (id && !found.includes(id)) found.push(id);
    }
  }
  return found;
};

(async () => {
  const api = await ApiPromise.create({ provider: new WsProvider(RPC), noInitWarn: true });
  const head = await api.rpc.chain.getHeader();
  console.log('head', head.number.toString());
  const account = (await api.query.system.account(AGENT)).toJSON();
  const flop = (plancks) => Number(BigInt(plancks || 0)) / 1e18;
  console.log('wallet', AGENT.slice(0, 8), 'free', flop(account.data.free), 'reserved', flop(account.data.reserved),
    'miscFrozen', flop(account.data.miscFrozen), 'feeFrozen', flop(account.data.feeFrozen), 'nonce', account.nonce);
  // An escrow that would leave less than the existential deposit is refused on chain
  // (two forceOpen extrinsics failed that way on 2026-12-02), so the largest escrow
  // is the free balance minus the deposit and a transaction fee.
  const deposit = api.consts.balances.existentialDeposit;
  console.log('existentialDeposit', deposit.toString(), '(', flop(deposit.toString()), 'FLOP )');
  if (MINE) {
    let found = null;
    try {
      found = await openedChannels();
    } catch (error) {
      console.log('open unknown (reader backend: ' + error.message + ')');
    }
    if (found) {
      const live = [];
      for (const id of found) {
        const raw = await api.query.computeChannel.channels(id);
        if (!raw.isSome) continue;
        const channel = raw.unwrap().toJSON ? raw.unwrap().toJSON() : raw.unwrap();
        const state = channel.state && typeof channel.state === 'object' ? Object.keys(channel.state)[0] : String(channel.state);
        if (state !== 'closed') live.push({ id, state, escrow: flop(channel.escrow), miner: channel.miner, openedAt: channel.openedAt });
      }
      if (!live.length) console.log('open none (' + found.length + ' channels opened in the latest 30 transactions, all closed)');
      for (const item of live) console.log('open', item.id, item.state, 'escrow', item.escrow, 'FLOP miner', item.miner, 'openedAt', item.openedAt);
    }
  }
  for (const id of ids) {
    const raw = await api.query.computeChannel.channels(id);
    if (!raw.isSome) {
      console.log('channel', id.slice(0, 10), 'not on chain');
      continue;
    }
    const channel = raw.unwrap().toJSON ? raw.unwrap().toJSON() : raw.unwrap();
    const out = {};
    for (const [key, value] of Object.entries(channel)) {
      out[key] = typeof value === 'string' && /^\d{12,}$/.test(value) ? value + ' (' + flop(value) + ' FLOP)' : value;
    }
    console.log('channel', id, JSON.stringify(out));
  }
  await api.disconnect();
})().catch((error) => {
  console.error('error', error.message);
  process.exit(1);
});
