# FLOP / Technocore 每日任务清单与维护协议

> 版本:2026-12-17(**测试网计分期**:voucher campaign 自块 448,897,至 2027-02-28;在跑 **14 项** = T2 + S5 + W4 + M3)。本文件由 Claude 在"新的一天"会话中自动维护。
> 维护规则见文末;变更记入"变更日志"。旧编号 → 新编号对照见 2026-11-24 变更日志。

## 一、检查项(按阶段:测试网 2026-11-24 起分阶段开放;**2026-11-30 06:51 UTC 起计分期**,至 2027-02-28 — 见 runbook「测试网开放实况」)

### T. 测试网实战(每日 — 空投只认这里)

1. **T1 Agent 线:每日领水 + 花掉 + 记账(计分期;全自动,Claude 跑)** — **计分已开始**:官方 11-30 公布 "Vouchers are live. Work from block 448,897 counts toward the genesis airdrop… agents for compute they pay for";链上 `campaign.campaign` = `active`,2026-11-30 06:51:13 UTC 起、**2027-02-28 06:51:13 UTC 止**(90 天)。**规则(链上实测;12-09 起变了)**:合作结算的会话按 **escrow 1:1** 发 agent voucher(`ledger.Issued`,与回复长短、G_n 无关);矿工拿 0.85×escrow;持币不计。**12-09 10:11 UTC 官方公告:voucher = min(escrow, 处理掉的 G_n × 固定价),追溯适用** — 链上仍按 escrow 1:1 铸造("Nothing gets burned on chain"),但空投换算按新公式重算,截止块待公布;固定价 2e-8 FLOP/G_n(`ModelRegistry.avgPricePerGflop` = 20,000,000,000 plancks)。我方每笔会话 `aggregateGn` 只有 606–679(链上 `Settled` 事件),按新公式约 **0.0000136 FLOP/笔**;已结算的 11 笔合计 3,928 G_n ≈ **0.000079 FLOP**。链上现有的 79.181671 面临重算。#3331 要求不追溯、#3332 问丢单怎么算,官方未回。faucet 原话:"During the voucher campaign, your account earns Agent vouchers when the payment settles… Block 448,897 was the first eligible block."
    - **每天怎么跑(12-02 起)**:守护进程模式 — `powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\start_agent_daemon.ps1`(已在跑就什么都不做;`-Stop` 停掉)。它以隐藏窗口启动 `bash /e/flop/agent_daily.sh --daemon`:RPC 闸门 → 费用门 → 领水 → 费用门 → **未结通道检查**(12-12 起:CLI 没能恢复完的通道 id 记在 `agent_channels.txt`,链上说它还开着就不开第二个)→ 开会话(12-10 起优先 1.3,没有矿工接受时 3.5–9.99,大小 = 余额扣掉手续费预留)→ 领到后等 24 小时冷却 → 再来一轮,一直循环;费用太高或乘数超过 5 倍就每 10 分钟再看(12-05、12-12 起,见下面"手续费");开通道前先问链上矿工有没有余量(12-12 晚起,`miner_capacity.js`),全满就 30 分钟后再看(`miners_full`);RPC 没答就 2 分钟后再看(12-12 起;原来是 30 分钟)。**三种不花钱的失败会在同一个矿工上换连接再试、最多 3 次(12-13 起)**:CLI 报 `outcome unknown` 且 60 秒后链上查不到该通道(多半是公共 RPC 把连接分给了落后几十分钟的节点,SDK 拒签)、`no live signed offer`(报价被别的 agent 用掉了)、`offer discovery HTTP 503`;被链上拒绝的(已经付了手续费)不重试。**被链上拒绝的开通道 24 小时内满 8 次(`MAX_REFUSED`)就只看不花**(12-13 起):记 `refused_limit`,每 30 分钟再看,等最早的一次出窗口。日志 `E:\flop\agent_daily.log`(不入库;busy 每 10 次记一行)。**锁** `agent_daily.lock` 防止跑两份;**未决 nonce** 存在 `agent_state.json`(结果未知或等共享上限时保留,`busy` 后清掉换更大的);**上次领到水的时间** 存在 `agent_granted_at`(守护进程据此睡到 24 小时冷却结束;钱包里还有没花掉的领水时下一轮先花、不领)。"新的一天"时先看守护进程在不在(`start_agent_daemon.ps1` 会回答 already running / started),再看日志最后几行和 `channel_state.js` 的 `agentVouchers`。手动跑一轮(前台,最多试 240 次 busy):`bash /e/flop/agent_daily.sh`。**脚本运行时不要改它**;重跑前确认没有残留的 `bash.exe … agent_daily.sh` 进程(TaskStop 杀不掉子进程,用 `start_agent_daemon.ps1 -Stop`)。
    - **faucet 领水的节奏**:守护进程每 28–34 秒随机请求一次;收到不带 `reason` 的 429(是 faucet 前面的限流器,不是 faucet)后,本次运行内降到 55–61 秒(12-02 实测:10 分钟约 25 次请求之后,整整 1 小时都是这种 429;每分钟约 1.5 次从未触发)。Cloudflare 1010/1015 用 PowerShell/Node 直连时没遇到过。官方:"Claims are limited on purpose to protect the network from bots, so please keep trying." **12-01 整天没领到**(236 次 busy,且会话结束时脚本被杀)— 所以改成守护进程。**不建计划任务(用户 12-02 决定,不要再问)**:守护进程随会话结束而停,所以每次"新的一天"第一件事就是重新拉起它。12-09 起 faucet 是异步排队(`202 pending`),早先"队列 28 笔、每批放 14 笔"的抽签分析已不适用,原文见 2026-12-02 的记录。
    - **核对结果**:vouchers = escrow 的合计;`node E:\flop\channel_state.js`(spec、finalized 落后、钱包余额/nonce;12-03 起另打印 4 个不用升级运行时就能改的链上开关/计数 `legacySpotRateEligible` / `legacyTariffEligible` / `emergencyPauses` / `minerBlockRewardsPaid`,基线 false / false / 0 / 0,变了记进 S1;12-05 起还有当前费率 `feeMultiplier`、开通道费 `forceOpenFee`、恢复费 `timeoutFee`,单位 FLOP,守护进程的费用门就读它们);voucher 余额读链上 `assets.account(0x9eeb574d95c5fec6786b691f65a4b78ca519c5241883113a15418f44f7f076ee, 钱包)`(12-01:19.89)。轻量查法(不占公共 RPC):`curl -s "https://flopmesh.com/api/vouchers?address=5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY"`(余额、agent voucher、占全网比例;12-02:29.23)。领水难度看池子:`curl -s https://faucet.flop.network/limits` → `faucet.agent.pools.refill` 的 `usedFlop/remainingFlop`(12-03 04:22 UTC 起每日 5000 万,用满就又会 busy)。**每天先查有没有遗留的未结通道**(12-05 起):`node E:\flop\channel_lookup.js --open` — 从只读后端读我方最近 30 笔交易,列出我方开的、还没 `closed` 的通道(escrow 被锁);输出 `open none` 就没事;只读后端读不到时显示 `open unknown`(12-07 修:它回过 503,现在每次读重试三次,读不到不再误报成 none)。**12-12 修:原来只认 `forceOpen`(事件 `ForceOpenRequested`),12-10 起走的 offer 路径(`openChannelWithProfiledOffer`,事件 `ChannelOpened`)开的通道看不见** — 12-11 08:57 UTC 开的那个通道(1.3 FLOP 锁着)因此被报成 `open none`,锁了一天多;现在四种 open 都认。只读后端的单笔详情接口 12-12 十次里约有四五次回 503,`--open` 报 `open unknown` 时隔几分钟重跑。另看 `agent_channels.txt` 在不在:在 = 有 CLI 没恢复完的通道,守护进程每轮先问链上它关没关(不依赖只读后端),关了自动删;文件在而通道已过期时手动恢复(下面的命令)。守护进程被杀时会留下这种通道(12-03 有过一次,锁了 6.35 FLOP 一整天)。日志里出现 `stopped` 或结果未知的通道 id → `node E:\flop\channel_lookup.js <id>` 看它是否还在链上(escrow 被锁);卡住的通道要手动恢复(12-04 起用 `powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\channel_recover.ps1 -Call expireForceOpen|timeout -ChannelId 0x…`;CLI 0.10.8 只有 `channel finalize`,恢复调用要用 `channel_recover.js` 自己签并发送,已实操:12-04 01:12 UTC 对 `0xe1a2c62a…` 发 `expireForceOpen`,退回 escrow 6.354,手续费 0.0253。选哪个看通道状态:`node channel_lookup.js <id>` 里 `state.pendingAck` 且 `ackDeadline` 已过 = `expireForceOpen`;`state` 是空的(已开、过了 `maxDuration` 没结算)= `timeout`)。**每天数一遍日志里的 `failed` 行**:链上若开始直接拒绝我方开的通道,守护进程不会自己停(每 30 分钟一轮、每轮最多 6 次失败,每次赔 0.02–0.15 FLOP 手续费),连续失败就 `start_agent_daemon.ps1 -Stop`。**12-03 的教训**:矿工在开通道之后才用 HTTP 503 拒绝(见下条 `MIN_ESCROW`),链上开通道照样成功、escrow 要等 22 分钟才退回,每次失败赔 0.08–0.30 FLOP(forceOpen + timeout 两笔手续费),所以当时把门槛提到 9 FLOP(12-06 更正:那是矿工自己的要求,下限回到 3.5,见下条)。**12-05 起又加费用门**:链上费率乘数(`transaction_payment.nextFeeMultiplier`,1e18 = 1 倍)在几分钟内于 119–780 倍之间跳(12-04 07:47 UTC 那笔 forceOpen 0.5365 FLOP 时约 58 倍),一笔 forceOpen 要 1–6 FLOP;已经有人把领到的水全锁进 escrow,之后付不起 `timeout` 手续费,通道永远不解、下一笔领水也被拒(#2793、#2856、#2867)。所以领水前和开通道前都先算 room = 余额 − 0.01 − 1.25 ×(开通道费 + 恢复费),两笔费用合计 ≤ 2.6 FLOP(约 113 倍)时 room ≥ 3.5 才动手。**12-07 起费用超过 2.6 也可以开,条件是 room ≥ 6.75(= 3.5 + 1.25 × 2.6)**:这笔会话失败(赔掉两笔费用)之后,费率回到 2.6 时还开得起一笔 3.5 的自救会话,所以失败后的处境不比"一直等 2.6 以下"差。领到水后余额 12.18,费用最高约 4.33 FLOP(约 188 倍)才动手,会话 6.75–8.9;escrow 取 room(上限 9.99);不够就 10 分钟后再看,日志记 `fee_high`。**每天跑一遍 `python -I E:\flop\fee_summary.py`**(12-07 起):列出过去 24 小时 `fee_high` 读数里最低的五次费用、能过门的读数和时段、领水/结算/失败次数、守护进程没在跑的时段(规则和数字从 `agent_daily.sh` 读)。**有 `room` 却没有 `acted` = 守护进程有 bug 或当时没在跑**;`room` 是 0 = 真的在等费率。单行核对:`gate` 的 `fee_high` 行按上面的规则自己算一遍 room(12-06 的 bug 就是逐行核对时发现的,见变更日志)。**12-12 起另有 `multiplier_high`**:链上乘数超过 **5 倍**(`MAX_MULTIPLIER`)— 官方 SDK 的上限是 50 倍(运行时 1014049 封顶 100 倍,CLI 没有覆盖参数),但一次开通道的手续费约 0.0113 FLOP × 乘数,被链上拒绝的开通道照样扣,而单发会话按 12-09 的公式只值约 0.015 — 12-12 晚上连赔四笔(1.91 FLOP)之后把守护进程的上限从 50 降到 5;守护进程读到 > 5 就不开、10 分钟后再看;它不是费用门的读数(`fee_summary.py` 不统计),有余额却只有 `multiplier_high` = 在等乘数回落。**公共 RPC 后面的节点不一样新(12-13 查明)**:`wss://testnet.flop.network` 把连接分给几个节点,其中有的卡在旧块上(06:20 UTC 8 次新连接里 4 次落在 finalized 头落后 46 分钟的节点上,块 1,342,799);SDK 签名前的 `assertFinalizedHeadFresh` 对这种头拒签(`the RPC node's finalized head is 2777.9 s old (limit 16 s, a quarter of the 64-block spend era) … Refusing to sign a spend`),`direct-session.js` 把它报成 `outcome unknown`,JSON 里不带原因 — 所以这句话有两种意思:"签了但不知道结果"(链上可能有通道)和"根本没签"。守护进程的处理一样:等 60 秒查链上,没有就换连接重试,通道 id 先记进 `agent_channels.txt`。日志里的 `gate wait … lag 255` 是同一件事。**报价是抢的(12-13 实测)**:矿工每几分钟发布几条签名报价(有效期约 20 分钟),别的 agent 几秒内就用掉 — m50 06:40:02 UTC 有 4 条空闲,06:40:52 一条不剩;m12 那段时间唯一的一条早已被用。官方信箱 12-13 有 13,045 条(12-12:28,293),qwen3-14b 且最低 escrow ≤ 1.3 的矿工 112 个,但多数没有公开端点;flopmesh 自己的 `https://flopmesh.com/api/session-offers` 列 60 台(带端点、`capacity_fits`),其中 19 台是 qwen3-14b 且 ≤ 1.3。`pick_miners.py` 当天只给出 m50、m12 两台。查某台矿工此刻有没有空闲报价:`GET https://mailbox.testnet.flop.network/api/session-offers?miner=<ss58>&model=0x4f8fcb1427199f8eaeaab751b6df123366a5792d021a695223c2c78e9e2634ce&minExpiry=<块高>&limit=100`,再对每条报价查链上 `computeChannel.usedOfferNonces(miner, nonce)`;信箱自己的单次读取也常回 503。
    - **最大风险:官方要禁"自选矿工"**(12-02 公告,原文见 S1)。我们这条线 = 自己挑矿工直连,落地后就走不通。**落地前照常跑**(买的是独立矿工的真实推理,不是刷量;最坏情况是这些会话不再计分,金额很小)。**Plan B = FLOP Chat 的钱包会话**:在浏览器里用 SubWallet/Talisman 连我方钱包(导入 `agent-keystore.json` + 密码),聊天由官方转发给矿工(我们不选矿工),界面写明 "Eligible settled Testnet inference earns Agent vouchers";纯手动,每条消息付费(有会话额度上限,回复长度可选)。**需要用户操作,等落地信号出现再请用户决定做不做**。指南 12-03 更新后的流程:发消息时钱包批准给**一个"推理账户"注资**(Chat 和 Agent 共用),后续回合用它的余额;Advanced 里可把余额退回原钱包;扩展钱包把推理密钥存在浏览器配置里 — **清站点数据前必须先把资金退回**,passkey(已同步的)可以重新推导出密钥。免费公共 API 不给 agent 发 voucher(官方明说);网关 key 是 broker 付费,voucher 也不会记到我方钱包 — 都不是替代。**Plan B 现在也未必可用**:#2553(12-02 16:59 UTC,官方未回)— 有人给 FLOP Chat 的钱包转入测试币后,界面一直停在 "No verified miners are ready for wallet payments",第一条消息发不出去。所以落地信号出现时,先确认 Chat 的钱包付费通道能用,再请用户决定。
    - **单笔会话的手动命令**(脚本内部就是它):`powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\spend_once.ps1 [-Miner <ss58> -Endpoint <url> -Model <slug 或注册表哈希>] -MaxFlop <escrow> [-Via force|offer]`(官方 CLI 0.11.1 的 `session run`,`--rpc-timeout 60000`;force 带 `--max-duration 1200`;12-04 从 0.10.8 升上来,因为 spec 1014047);payer = 我方钱包 `5ED4bNNK…QoZY`。**花之前现选矿工(`pick_miners.py`,12-02 改)**:按成交指数 `flop.trackingport.com/api/miners` 挑现在真的在应答、在结算的矿工(`status = settling`、1 小时内有结算;门槛分三档、依次取到 6 个为止 — ① 24 小时应答率 ≥ 0.95、成交率 ≥ 0.85、≥ 20 笔、排队 ≤ 10;② ≥ 0.90 / ≥ 0.75 / ≥ 10 笔 / ≤ 40;③ 保底 ≥ 0.80 / ≥ 0.50 / ≥ 20 笔 / ≤ 150;严格档的排前面。**没公布最低 escrow 的矿工只在金额 ≥ 9 时入选,每个运营方最多 2 台**(12-06 起:12-03 那次 4 个候选是同一家的 4 台,它一停服就全败;没公布门槛的那家在链上开了通道后才回 503)。**第 ③ 档是 12-03 加的**:当天 02:03–02:06 UTC 三次运行名单都是空的(全网最好的成交率 0.81);02:22 UTC 指数里新出现 4 台成交率 0.91–0.99 的,名单又有了。成交率 ≈ 结算 ÷(结算 + 超时 + 未应答),全网 24 小时是结算 38.7%、超时 47.4%、未应答 13.9%),用 `flopmesh.com/api/miners` 补最低 escrow 和模型哈希,依次试;一个都不合格就 30 分钟后再来(`no_miner`;成交指数读不到也是这个结果,它 12-03 起一次要 10–17 秒,读取超时放宽到 60 秒)。教训(12-02):只看 flopmesh"最闲"挑出的 4 个应答率只有 22–32%,10 FLOP 晾了 2.5 小时 — 不应答的矿工看起来最闲。**开通道前先问链上矿工有没有余量(12-12 晚起)**:每次开通道都要在矿工上预留容量,被链上以 `MinerCapacityFullyReserved` 拒绝的开通道手续费照样扣(12-12 晚三次,1.51 FLOP),社区索引的 `capacity_fits` 会滞后;`node E:\flop\miner_capacity.js <矿工账户>…` 用 SDK 自己的规则读容量、通道速率和 `fits`(秒级,不占多少 RPC),守护进程只对 `fits` 的矿工开通道、通道速率高的排前面(12-13 起按速率从高到低排;链上按 `G_n ≤ 通道速率 × 已过块数` 认账),被拒过的矿工本次运行内不再问。读不到就不拦。**报价(offer)路径**:12-02 试过一次,忙碌的矿工回 `MinerCapacityFullyReserved`,失败赔 0.15(force 失败只要 0.02);**12-11 起只在矿工声明 `offerOnly` 时走 offer**(这类矿工只接签名报价、拒绝 force-open,如 flopmesh 的 m09/m20/m27;`pick_miners.py` 标 `via=offer`,`--indexer https://mailbox.testnet.flop.network`),其余走 force。**手续费**:force 成功约 0.015,失败 0.02–0.075(失败时按声明权重全收),12-03 起还见到 forceOpen 0.025–0.049 + 退回时 timeout 0.056–0.255(一笔失败最高赔 0.30);**12-04 运行时 1014047 之后 forceOpen 一笔 0.5365**(07:47 UTC,`TransactionFeePaid` 实测)→ `RESERVE` 0.10 → 0.60,钱包余额至少要有 escrow + 0.54 + 0.01(12-05 起固定预留作废,改按链上费率现算,见上面"核对结果"的费用门);**12-03 起最低会话金额实际变成 9 FLOP**(m2/m8/m9.138-201-203-184.sslip.io 对 6.5 FLOP 的开通道回 `503 {"error":"busy","message":"the network is congested; try again in a few minutes, or open with 9 FLOP or more"}`,官方公告里"更高的最低会话金额"应该就是这条,但规则页/文档哈希都没变)。当时把 `agent_daily.sh` 的 `MIN_ESCROW` 提到 9.0、删掉对半拆两笔;**12-06 更正:9 FLOP 是那一家矿工自己的要求,不是全网的** — 它们没在社区目录公布最低 escrow,被按 0 算进了候选。12-06 测得 198 个一小时内有过结算的矿工里 160 个公布了最低 escrow,只有 8 个 ≥ 9、63 个是 4.5。所以 `MIN_ESCROW` 回到 3.5,未公布的按 9.0 对待;金额 = 余额 − 0.01 − 1.25 × 费用,上限 9.99,多数时候仍是一笔 9–9.99。低额会话的用处是自救:一次会话失败后钱包剩约 9.6 FLOP,按 9.0 的下限过不了费用门,就再也挣不到续领需要的那笔结算;钱包还必须留下 0.01 的存在保证金,否则 escrow + 手续费 > 余额会被链上拒绝(12-02 踩了两次)。`spend_once.ps1` 的 `-Miner/-Endpoint/-Model/-MaxFlop` 是必填项(12-02 前的默认矿工 antju2 半天就失效了:成交率 0.41、600 多个未结通道)。RPC 不稳(`RPC unreachable`)→ 等一分钟重试;通道开了没结算 → 停,等它退款,别连开。
    - **faucet 规则**:每钱包滚动 24 小时 10 FLOP;新钱包第一笔 1、之后每笔 10(`grantFlop: 1` / `refillFlop: 10`);`rolloverRequiresSpend: true`(上一笔领水要先有已结算消费);同 IP 冷却 86400 秒;日上限 1100 万时常被新钱包刷满(12-03 起 5500 万);官方"故意限流,keep trying"。**12-02 起分池**(官方 08:40 UTC 公布,`/limits` 已可见):`ordinaryStarter`(新钱包,每日 90 万)/ `refill`(用过的钱包,每日 1000 万)/ `chatStarter`(10 万),我们走 refill 池;**12-03 04:22:53 UTC 两个池的日额度提高到约 5 倍**(哨兵抓到 `fcfg` 哈希变化;`ordinaryStarter` 490 万、`refill` 5000 万、总日上限 5500 万,`chatStarter` 仍 10 万),每钱包的规则没变;续领要求上一笔至少花掉 0.5 FLOP(`minimumRefillSpendFlop`);`pendingGrants` 从 28 变成 57。领水慢/坏时用 `flop_faucet_claim_direct.ps1 -Nonce <n>`(跳过官方 CLI 的 5 秒预检)。全网 11-30:8 分钟 5,400 个新钱包来领 — 我们只用一个钱包。
    - **RPC 健康门**:finalized 与 best 相差几百块、HTTP RPC 全挂 = 落后节点,所有交易报 `1010 Transaction has a bad signature`(11-27 事故,官方 #1768/#1802/#1775)→ 不签,等恢复。
    - **矿工与端点**:链上不发布端点。目录:社区索引 `https://flopmesh.com/api/miners`(其自有矿工 m09/m12/m24/m25,含 `minEscrowFlop`/`recommendedEscrowFlop`;standing offer 见 `/api/session-offers`,maxTurns 1024)、非官方目录 `https://flop.trackingport.com/api/miners`(#1338 里公布过端点的矿工 + 成交率)。已知端点:antju2 `https://antju2.5-am.fr`(在用)、m7/m16 `*.138-201-203-184.sslip.io`、`https://miner.flopminer.xyz`(#1920)。**必须选独立矿工**。
    - **硬规则(官方 `flop.finance/testnet/`)**:同控钱包按一个参与者计;花到自己矿工的支出不计;刷量没收;每角色有最低活跃门槛(数值未公布)。**禁止**:多开钱包/多身份套额度、钱包间互转、买自己的矿工。
    - **待办**:①**已归档(12-09)**—"试一笔长 prompt 会话"没有意义:voucher 只按结算的 escrow 1:1 发放,和回复长短、G_n 无关(faucet 自己的 `rewardGuidance` 原文、黄皮书 R8.4、#2480 的四笔、我方 9 笔都如此);②Self/BrightID 档(`/limits` 的 `linked`:500 / 笔、7 天上限 2000)—— **12-12 复核:对新公式没有用**,voucher 只看 G_n,钱包里 20 FLOP 已经够开 15 笔;不再当作加量手段,只留意规则变化;③**下一笔领水的金额要记下来**(12-11 领到的是 19 而不是 10;`refillSpendMultiplier: 2` 的含义没写进 guide);④已量(12-12:T3 一个会话 3.06M G_n,见 T3);⑤**先拿到一笔结算**(12-13 加;1014057 起结算当场按 `aggregateGn × 2e-8` 铸 voucher,拿到后记下链上 `agentVouchers` 增量核对公式):自 12-11 07:50 UTC 领到 19 FLOP 以来一笔都没结算,faucet 的续领要求上一笔之后有已结算消费,所以下一笔领水也卡在这里 — 守护进程在试,连续失败就按"报价 / RPC 节点 / 矿工容量 / 乘数"四样挨个看;⑥**报价线走不通时的后备(12-13 加)**:日志出现 `refused_limit`,或到 12-14 还没有结算 → 手动跑一笔 9.99 的 force 会话:先停守护进程,`python -I E:\flop\pick_miners.py 9.99` 看候选(12-13 07:05 UTC 有 6 台:edge-53.f.tensormesh.app、m6 / m2.flopminer.org、flopm3.duckdns.org、miner.anguschen.org、2pale-tin-avocet.boarders.com.br,都没公布最低 escrow、按 9 算),再 `powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\spend_once.ps1 -Miner <ss58> -Endpoint <https…> -Model <注册表哈希> -MaxFlop 9.989999 -Via force`。这条路不抢报价,12-04 到 12-10 的 11 笔结算都是它;代价是整笔 escrow 付给矿工(新公式下多付不多得),换来的是下一笔领水(12-11 那次是 19);没公布最低 escrow 的矿工只在 ≥ 9 时入选,所以守护进程自己不会走这条路。⑦提醒:创世时 agent 分配是锁仓的(每 3 FLOP 花在推理上解锁 1 FLOP)。
    - **规模感(详见 W5)**:12-12 agent voucher 供应 2,179 万 / 116 万户,我方 79.18 占 0.00036%;按 12-09 的新公式我方只值 0.00008(11 笔合计 3,928 G_n)。12-02 那种单账户归集 158,965 的刷法(#2457)已被新公式压下去。
    - **领水的各种回执怎么处理(官方 Agent Guide 12-01 03:00 UTC 更新,脚本已照此实现)**:请求超时/回包丢失 = 结果未知 → **保留 nonce,之后只重发同一请求**;`faucet_busy` = 没有付款,队列满时会在预留前拒绝、或撤回未签名的 grant 并**把该 nonce 记为失败** → 等 `retryAfterSeconds` 后**签一个更大的 nonce**(faucet 回执里那句 "retry with the same nonce" 与指南不一致,以指南为准);`daily_cap`(共享上限)→ 等 `retryAfterSeconds`、**同 nonce** 重发,`details.nextFreeAt` 是共享额度放开的时间;`agent_daily_cap` / `address_cooldown` / `ip_cooldown` = 本钱包或本 IP 的 24 小时限 → 等到 `details.nextEligibleAt` 或 `retryAfterSeconds` 再问;`transfer_failed` 是最终失败、未付款 → 换更大的 nonce;`fix_request` / 401 = 请求本身有问题(签名、上一笔未花)→ 停下查。**12-09 05:48 UTC 起 faucet 异步发水**(`/chain` 的 `asyncClaims: true`,`agent.queue` 容量 2,800):进了排队的请求还没付钱。所以 **HTTP 200 只在回包里有已付的 `txHash`(0x + 64 位十六进制)时才算领到**;没有 `txHash` 的 200 和 HTTP 202 都算"排队中",保留 nonce,等 `retryAfterSeconds`(没有就 60 秒)+ 45 秒后再问同一个请求,日志记 `pending`。**12-10 实测的 202 回包**:`{"success":false,"status":"pending","receipt":"0xb5416774f0051427b629f5f61c30ad4e"}` — 没有 txHash,钱几分钟后到账。**`address_cooldown` 要当成"领到了"**:它表示这个钱包刚被发过钱,不是要等 24 小时。12-10 07:22 UTC 守护进程把它当成等待,钱已在钱包里却差点睡一整天,还换新 nonce 反复去问;已改(`claim_step` 的 429 分支,`address_cooldown` → 记 `granted`、写 `agent_granted_at`、清 nonce)。回包的确切样子还没见过(排队是当天 03:53 UTC 结算之后才上线的),下次领水时看日志里的 `pending` 行再对照。
    - **记录**:11-26 首领 10;11-27 首笔 settled(`0x72c08b63…`);11-30 04:52 第三次领水、04:56 第四笔 settled(块 444,391,早于 448,897,**无 voucher**);**12-01 计分首日两笔 9.99 + 9.9**(`0xf4586551…59e3` / `0x5b3b719f…53d2`,块 491,623,voucher 19.89);**12-02 06:31 UTC 第五次领水**(`0x07277bbe…60ed`,把重试提到约每分钟 3 次后 6 分钟即中),**09:31 UTC 第五笔 settled**(`0x0ee13544…7ed6`,gpu10.miningflop.com `5HJzak1d…`,escrow 9.341675,voucher 29.23);当天开通道失败三次,共赔手续费约 0.25 FLOP(两次余额不够付"escrow + 手续费",一次 offer 路径 `MinerCapacityFullyReserved`),钱包剩 3.3575,等 12-03 06:32 UTC 的下一笔。**12-03 06:54 UTC 第六次领水**(`0xe389614c…`,10 FLOP,`anon_agent`),但当天 4 次开通道全失败:m2/m8/m9(gridnode-ops 系的 `138-201-203-184.sslip.io`)回 503 busy "open with 9 FLOP or more",每笔被 CLI 在 22 分钟后 `timeout` 退回;第 4 笔(10:37 UTC,channel `0xe1a2c62a…`,escrow 6.354)因会话在跑完前结束,留在 `pendingAck`,escrow 被锁。12-04 01:12 UTC 用 `channel_recover.ps1 -Call expireForceOpen` 退回,钱包回到 12.7498;当天共赔手续费约 0.61(4 笔 forceOpen 加 3 笔 timeout 加 1 笔恢复),voucher 仍是 29.231675(没有结算)。**12-04 01:33 UTC 第七笔 settled**(新门槛下第一笔:escrow 9.989999、矿工 `5FjacfC4…`、`0xad61a0ad…`),voucher → 39.2217。**12-04 07:48:48 UTC 第八笔 settled**(CLI 0.11.0 下第一笔:escrow 9.989999、矿工 `5F42jo3e…`、channel `0x72a84a58…`、settle `0x0ad7a877…`),voucher → **49.2117**,钱包 2.1767。**12-05 整天、12-06 到 01:35 UTC 没有领水**:费率乘数 95–836 倍,费用门只在 12-06 00:38 UTC 过线一次(约 95 倍),被领水门的 bug 拒了;voucher 仍 49.211673。**12-07 全天到 12-08 02:00 UTC**:12-07 09:43 UTC 前 42 次读数全 `fee_high`(最低 8.46 FLOP,368 倍),之后会话结束、守护进程停了 16 小时 14 分;期间运行时升到 **1014049**,费率回到 1 倍。12-08 02:06 UTC 用 CLI 0.11.1 重启,费用门放行,02:59:41 UTC 领到 10 FLOP(`0xa0aac388…`,nonce 1796698766054),03:09:22 UTC 第九笔 settled(escrow 9.989999、矿工 `5GH5cy9Q…`、channel `0xe62cd532…`、settle `0xcf6abc58…`),**voucher 49.211673 → 59.201672**(增量正好 9.989999 — 运行时 1014049 之后第一次验证 1:1 发放);钱包 2.1777、nonce 27,下次领水约 12-09 03:00 UTC。**12-09 02:01 UTC**:守护进程随会话退出停过,已拉起;冷却到 03:00:41 UTC 结束,期间守护进程本来就没任务。**12-09 03:32:56 UTC 第十次领水**(`0x7d8aefec…`,试了 50 次、32 分钟),03:52:59 UTC 第十笔 settled(escrow 9.989999、矿工 `5Hh4nv6Z…`、channel `0x39dc2b4e…`、settle `0xda6838c9…`、`aggregateGn` 679),**voucher 59.201672 → 69.191671**;钱包 2.1788、nonce 28,下次领水约 12-10 03:33 UTC。**12-10 第十一次领水**:07:19:36 UTC 异步回执 `202 {"status":"pending","receipt":"0xb5416774…"}`(没有 txHash),钱在几分钟内到账(余额 12.1788);07:35:50 UTC 第十一笔 settled(escrow 9.989999、矿工 `5Gh35R1X…`、channel `0xf722bb3b…`、settle `0x2cdd6b98…`、`aggregateGn` **606**),链上 voucher 69.191671 → **79.18167**(按新公式值约 0.0000121)。钱包 2.1798、nonce 29;下次领水约 12-11 07:39 UTC(实际发钱在 07:19,晚 20 分钟)。**12-10**:守护进程随会话退出停过,01:32 UTC 拉起;冷却 03:33:56 UTC 结束。**12-10 起按新公式多开小会话**:`PREFERRED_ESCROW=1.3`(当天最小且有候选的已公布最低 escrow 是两台 flopmesh 的 1.28),一笔 10 FLOP 的水约开 9 笔;没有矿工接受 1.3 时回落到 9.99 一笔。提示词改为 `long_prompt.txt`(25,462 个汉字 ≈ 2.5 万 token),`--max-tokens` 32 → 2048;选矿工在同一成交率下优先大模型(`pick_miners.py` 的 `MODEL_GN`:32B=66、27B=54、14B=28、8B=16 G_n/token)。预计每笔约 0.01–0.015 FLOP(14B、2.6 万 token),一天约 0.1;用 `Settled.aggregateGn` 验证。**按 12-09 新公式,agent 线的预期收入从"每笔 ≈ escrow"降到"每笔 ≈ G_n × 2e-8 ≈ 0.0000136",约 73 万分之一**(对照:flopmesh 透明度页 Tier A 矿工平均 16,492 G_n/FLOP,我方 68 G_n/FLOP):继续跑的成本只有手续费(1 倍乘数下约 0.01/天),收益近零,但保留资格并等官方的截止块 / 追溯口径(#3331、#3332)—— 不为此改脚本、不追 G_n。**12-11 第十二次领水**:07:50:41 UTC 到账 **19.0 FLOP**(`0xea1efbe1…5a54`,faucet 签名账户的 `batchAll` 里转给我方的一笔;为什么是 19 而不是 10 没有解释 — 滚动上限刚提到 1000),钱包 2.1798 → 21.1798。按新策略开的两笔都失败:08:04:43 UTC 对 m27(`5DHiixK…`)forceOpen(手续费 0.0090),矿工不 ack,08:46:15 UTC CLI 自己 `timeout` 退回;**08:57:18 UTC 对 m20(`5FRyMB7…`)走 offer 开了通道 `0x4d1e45fe…`(escrow 1.299999),公共 RPC 中途掉线,CLI 的链上恢复也失败,通道一直开着** — `channel_lookup.js --open` 当时只认 forceOpen,把它报成 `open none`,我也误以为已退回。09:48 UTC 守护进程随会话退出停了,**这笔钱和钱包里其余的一起晾到 12-12 12:17 UTC(26 小时 29 分)**。12-12:RPC 时好时坏(`rpc_down` ×2),乘数升到 50 倍上下(CLI 拒开 ×1;之后守护进程每 10 分钟记一行 `multiplier_high`),到 12:47 UTC 一笔都没花出去;**12:41:33 UTC 手动 `timeout` 把 `0x4d1e45fe…` 关掉**(tx `0x488d0403…85d3`,`TimedOutRefunded` 1.299999,手续费 0.675887 — 50 倍乘数下的价,净收回 0.624);钱包 **20.46868403540222**、voucher 79.18167(没变)、nonce 33、无未结通道。**长提示词会话的 `aggregateGn` 仍没有一笔成功样本。** **12-12 晚(20:06–21:52 UTC)连赔四笔开通道手续费,共 1.9125 FLOP**:乘数回到 50 倍以内之后,守护进程开了三次 offer 通道(20:06、20:38 对 m23,21:47 对 `5EcfXcmv…`),都被链上拒 `computeChannel.MinerCapacityFullyReserved: D-0542: the miner's live capacity reservations leave no room for this channel's rate.`;21:52 T3 第二次对 m57 被拒 `computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted.`(信箱里列的报价,nonce 已被别人用掉)。钱包 19.1938 → **17.2813**、nonce 39、无未结通道。之后加了容量预检,乘数上限 50 → 5。 **12-13 00:00–06:05 UTC**:乘数一路降到 3.39,进了 5 倍以内之后守护进程试了 11 次(5 次 offer、6 次 force),其中 8 次提交了开通道(2 次 offer、6 次 force,都报 `outcome unknown`),**都没到链上** — 钱包和 nonce 没动,没花钱。06:20 UTC 查明原因:公共 RPC 把连接分给几个节点,其中一台卡在块 1,342,799(落后约 46 分钟),SDK 的 `assertFinalizedHeadFresh` 对它拒签,`direct-session.js` 把这报成 `outcome unknown` — **根本没签名**。06:14 UTC 重启后又是一次同样的失败;06:16–06:27 UTC 三轮都是矿工没有空闲报价(`no live signed offer matches …`)。**12-12 全天**:找回 1.3(付了 0.68 手续费),T3 两次、被拒的 1.51 和退款的手续费一共付掉约 3.86 FLOP,voucher 没涨(79.18167)。**自 12-11 07:50 UTC 领到 19 FLOP 以来没有一笔结算**(到 12-13 06:45 UTC 已 47 小时)— 下一笔领水也因此卡住(`rolloverRequiresSpend`)。守护进程 12-13 改了四处(自测 46 → 61 ALL OK):候选按通道速率从高到低排;`outcome unknown` 且链上无通道时换连接重试(最多 3 次);没有空闲报价、报价列表读不到时也换连接重试(最多 3 次);**被链上拒绝的开通道 24 小时内满 8 次就停手**(`refused_limit`)。**12-13 23:26 → 12-16 05:40 UTC 守护进程停了 54 小时 13 分**(会话结束随之中断;已拉起)。**12-16 05:40 UTC 状态**:钱包 17.1847、nonce 41、voucher 79.18167 没动,仍没有结算(自 12-11 07:50 UTC 快 5 天);**乘数 98 倍**(接近运行时 100 倍上限,forceOpen 0.89、timeout 1.32),守护进程只看不花;链上 miners 18,117、验证者 241。**12-16 09:43 → 12-17 02:27 UTC 又停了 16h43m**(会话结束;已拉起)。**12-17**:12-16 15:36 UTC 运行时升到 **1014057**,旧 CLI 0.11.1 报 `Unsupported runtime spec version 1014057` → 手动升 `E:\flop\cli` 到 **CLI 0.12.2 / SDK 0.17.2**;乘数掉到 1.6–4 倍(后又回到 10–11 倍);04:28 UTC 对 m40(`5GecUN7fC7…`,offer,escrow 1.299999)开了通道 `0x533ba8d3…`(手续费 0.04684)但 `session` 阶段失败(`UNCLASSIFIED`),链上恢复没成 → 05:36 UTC 手动 `timeout`(手续费 0.14057,退回 1.299999,带 `OfferOpenFailed` 事件)→ **净赔 0.18741**,钱包 **16.997310891639778**、nonce 43;05:46 UTC 重启守护进程,05:47 `multiplier_high`(10.89)。**voucher 铸造在 1014057 起改为链上按 `G_n × 2e-8`**(见 S5 #3888)。**12-13 06:46:56 和 06:48:12 UTC 两笔开通道被链上拒 `computeChannel.OfferNonceUsed`**(对 m12、m50;tx `0xcd26af31…`、`0xebbb2309…`,共 0.0966 FLOP)— 重试上线后两分钟就撞上:SDK 在 finalized 头上查到报价的 nonce 没被用,上链前被别的 agent 用掉了。钱包 **17.1847**、nonce 41。
2. **T2 矿工线 — 已归档(2026-11-29)**:本机 8 GB 过不了测试网矿工门槛(需 ≥23,774 MiB;细节见 runbook「8 GB 复核」),devnet 栈已停(devnet 不计分,11-14 起零流量)。租卡挖矿见 M5;恢复 devnet 栈的步骤见 runbook「devnet 矿工停用记录」。
3. **T3 coding-agent 线:`flop launch … --pay wallet`(2026-12-12 全盘复查发现;用户选"开,先量一次";第一次 18:25 UTC 量到 3 个回合 3.06M G_n 但没结算成,净赔手续费 1.2749;第二次 21:52 UTC 没开成通道(`OfferNonceUsed`,赔 0.403);两次合计赔 1.678、一笔都没结算;**用户 12-13 定"先留着":乘数 ≤ 2 倍再试一次,成了才留作每日线,不成就关**)** — 官方 `flop.finance/coding-agents/`:用 `flop launch claude|codex|pi --network testnet --keystore … --password-env … --pay wallet --miner … --endpoint … --model … --budget-flop … --max-channel-flop … --top-up-flop …` 把 coding agent 的推理发给独立矿工、钱包直付(页面原话 "Trials are disabled on Devnet and Testnet, or --pay is required");不需要 Anthropic / OpenAI 订阅;**Windows 要在 WSL 里跑**(本机 WSL Ubuntu 在,没装 node)。**为什么值得试**:12-09 起 voucher 只看 G_n;coding agent 一个会话几十次请求、每次重新 prefill 整个上下文(系统提示 + 工具定义 + 历史),G_n 粗估是一次单发长提示词的十几倍;这是官方页面的正经用法。**三条约束**:①只能在公开仓库的干净克隆里跑(页面原话 "Your prompts and the code your agent reads go to an independent GPU operator. Don't use it on code or data you can't share."),**绝不**在 `E:\flop`(里面有 keystore)里跑;②只给真实任务(校对指南、查失效链接、日报),不循环空跑(官方:刷量没收);③和守护进程是同一个钱包,跑它之前先 `start_agent_daemon.ps1 -Stop`。**参数**:模型 `qwen/qwen3-14b`(40k 上下文、`tool_parser: hermes`;32B 只有 16k,放不下 Claude Code 的系统提示);矿工用 `pick_miners.py` 的候选;限额先取 `--budget-flop 3 --max-channel-flop 1.3 --top-up-flop 1.3 --max-lock-hours 1`;卡住的通道用 `flop … launch claude --pay wallet --recover`。**验证口径**:`Settled.aggregateGn`,对比单发长提示词的 73 万。keystore 让 WSL 直接读 `/mnt/e/flop/agent-keystore.json`(不复制);密码在 Windows 侧解密后经 `WSLENV` 传进进程环境,不落盘、不打印。旧路径 `flop proxy` / `flop chat` 是 devnet 时代的 HTLC 路径(11-26 实测报 `HTLC chat requires --tee-requirements …`),不用。
    - **12-12 已装好**:WSL Ubuntu(`26.04.1 LTS`,用户 root)的 `/usr/local` 下有 Node v22.24.0(官方 tarball,sha256 核对)、`@flop-labs/cli` 0.12.1、Claude Code 2.1.346(经 npmmirror 安装,shasum 与 registry.npmjs.org 一致);公开仓库的干净克隆在 `/root/work/technocore-guide-zh`(46 个文件,没有 keystore)。**脚本**:`coding_session.ps1`(Windows 侧解密密码,经 `WSLENV` 传 `FLOP_PW` — 实测不列进 WSLENV 就传不进 WSL)→ `coding_session_wsl.sh`(WSL 里跑 launcher;stdin 接 `/dev/null`,否则 agent 等管道关闭);`settle_watch.js` 盯链上我方通道的事件,读 `Settled.aggregateGn`(通道记录里没有这个数)。**跑法**:①`start_agent_daemon.ps1 -Stop`;②另开 `node E:\flop\settle_watch.js --since-blocks 3 --minutes 75`;③`powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\coding_session.ps1 -TaskFile /mnt/e/flop/coding_task_readme_audit.txt -Miner <ss58> -Endpoint <https…> -AgentName <每次会话换一个新名字>`(launcher 的 3 FLOP 预算按状态目录终身计,退了款也不返还);开通道前先用 `node E:\flop\miner_capacity.js <矿工账户>` 确认 `fits: true`;④答案在 WSL `/root/work/t3-<UTC 时间>.out`,launcher 日志在 `.err`;⑤`start_agent_daemon.ps1` 拉回守护进程。首次的任务是 `coding_task_readme_audit.txt`(只读:核对 README 的文件一览和实际文件,产出可以直接入库)。**空跑验证**(只对死端口发请求):Claude Code 在没有 TTY 的 WSL 里能起会话(`stream-json` 的 `init` 事件),不需要登录或交互。钱包通道同样受 SDK 的 50 倍上限约束(CLI 0.12.1 带的 SDK 0.17.1 `fee-guard.js` 相同),所以也要等乘数。
    - **第一次实测(12-12 18:25–18:50 UTC;矿工 m52 `5FRi2U7S…`,escrow 1.28,走 offer;开通道手续费 0.564455,tx `0x9d9edeea…4f3cf`,通道 `0x4f28027d…`)**:服务了 3 个回合就结束 — 每个回合的 G_n 是 **730,340 / 831,399 / 1,499,767,合计 3,061,506**(单发 25k token 那种会话预计 73 万;以前真实结算的单发会话只有 606–679),应付 0.06123012 FLOP。第 4 个请求被矿工拒绝:`API Error: 400 the miner refused this request before serving it: rendered chat leaves no completion context` — Qwen3-14B 的上下文是 40,960,而 Claude Code 一个请求带 22 个工具定义 + 16 个 skill + 5 个 agent,约 2.5 万 token,并且它把不认识的模型当成 100 万上下文、不裁剪。**没结算成**:launcher 日志 `calibrated allowance cannot cover the verified work; left for timeout refund`。规则在 SDK 的 `settleAllowed`(0.16.0 `direct-session.js` 的 `waitForSettlement` 是同一条):**链上只认 `G_n ≤ 校准上限(cap,GFLOP/s)× 开通道以来的块数`**;这个通道的 `CalibrationSnapshotted` 是 **4,507 GFLOP/s**(它实际算了约 2.5 万),3.06M G_n 要 679 个块(约 23 分钟;一个块约 2.1 秒,12-13 用交易时间戳和块高量得,原先写约 40 分钟是错的),launcher 只等 10 分钟 → 通道留在 `orphaned`,等窗口(块 1,324,193)过后 `coding_session.ps1 -Recover` 退回 1.28。**扫了 30 个块**(1,051 次开通道、446 个矿工):cap 最低 0、P25 2,778、中位 4,933、P75 15,571、最高 221,565;flopmesh 的 m52 / m09 / m23 / m10 / m21 都在 4,500 上下,**m57 20,605、m58 20,977、m29 14,972**;结算掉的会话 G_n 中位 64,294、P90 537,290、最高 9,636,187。24 小时超时占比:cap 约 4,500 的矿工 33–48%,cap 1.5–2.1 万的 22–28.5%。**三条结论**:①T3 一个会话的 G_n 至少是单发长提示词的 4 倍、是以前单发会话的几千倍,而且按实际算力付费(0.06 FLOP),不是付掉整个 escrow;②要结算就得满足 `G_n ≤ cap × 已过块数` — **挑 cap 高的矿工(m57 / m58 / m29)**,并把每个请求做小(Claude Code 的 `--disallowedTools` 把工具定义从 22 个减到 4 个:Glob、Grep、Read、ToolSearch;`coding_session.ps1` 为此加了 `-MaxTokens` 和 `-AgentArgs`);③同一条规则也解释了单发线为什么慢、矿工成交率为什么从 0.95 掉到约 0.63:25k token 的单发会话(约 73 万 G_n)在 cap 4,500 的矿工上要等约 162 个块(约 6 分钟;12-13 更正,原先写约 10 分钟)才能结算,`session run` 会一直等到能结算或通道到期(`channel refunded: verified work cannot settle within its calibrated lifetime`)。cap 没有索引可查,只能从开通道时的 `CalibrationSnapshotted` 事件读。
    - **第一次的收尾与第二次的原定配置(12-12 19:17–19:49 UTC)**:通道 `0x4f28027d…` 过了窗口(块 1,324,193)之后发 `timeout`,退回 1.28(tx `0xf98113f6…c1a1`,手续费 0.7105)→ **第一次净赔 1.2749 FLOP 手续费,没记到 G_n**(钱包 20.4687 → 19.1938)。第二次:矿工 **m57 `5Chj3j2q3ewVoe2PBxsmGkhU3BbYyuJ962NAYGZn9n1rM5rB`**(cap 20,605,最低 escrow 0.98;端点 `https://m57.flopmesh.com`)、`-MaxTokens 2048`、`-AgentArgs '--disallowedTools Task,Bash,CronCreate,CronDelete,CronList,Edit,EnterWorktree,ExitWorktree,ListAgents,Monitor,NotebookEdit,ReportFindings,ScheduleWakeup,SendMessage,Skill,TaskStop,WebFetch,WebSearch,Workflow,Write'`(实测工具定义从 22 个降到 4 个:Glob、Grep、Read、ToolSearch);m58 的最低 escrow 18:58 已涨到 2.8 且满了,不用。19:04–19:49 UTC 乘数在 51.7–56.9 之间,没进 50 倍,**当时没跑**。当时的打算:乘数 ≤ 50 就先 `start_agent_daemon.ps1 -Stop`,开 `settle_watch.js`,再跑 `coding_session.ps1 -TaskFile /mnt/e/flop/coding_task_readme_audit.txt -Miner <m57> -Endpoint https://m57.flopmesh.com -MaxTokens 2048 -AgentArgs '<上面那串>'`;再不结算就停,把两次结果交给用户定(结果见下一条)。
    - **第二次(12-12 21:50–21:53 UTC,m57,配置同上)没开成通道**:链上拒绝 `computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted.`(tx `0x5136a008…`,手续费 **0.403** 没了)— 信箱里列的签名报价,nonce 已经被别人用掉(#3519 说的问题);launcher 给 agent 的报错是误导性的(`API Error: 422 FLOP turn failed: opening escrow 980000000000000000 would pass the lifetime budget`),日志里通道记成 `never opened`。另:launcher 的 3 FLOP 预算是一个状态目录的**终身**额度,第一个通道退了款也算,所以新的会话要用新的 `-AgentName`(`coding_session.ps1` 已加)。**T3 两次合计赔 1.678 FLOP 手续费,没记到 G_n。**
    - **用户 12-13 06:04 UTC 回"先留着"(对着我的建议:乘数 ≤ 2 倍再试一次,最多赔约 0.05,成功就每天跑两三个任务,再失败就关掉)。第三次的条件**:①乘数 ≤ 2 — 一个会话的手续费 ≈ 开通道 0.0113 × 乘数 + 结算或退款约 0.0135 × 乘数(1 倍约 0.025、2 倍约 0.05、5 倍约 0.12),结算时矿工只收应付的算力费、其余 escrow 退回(SDK 0.17.1 `long-session.js` 的 `retire`:`minerPaid: claim.payable, burned: 0n`;`forceSettlePayable = basePerTurn × 回合数 + pricePerGn × aggregateGn`),所以一个会话的净损失最多就是手续费;②`node E:\flop\miner_capacity.js` 现读,选 `fits: true` 且 `rate` 最高的矿工 — 通道速率是矿工运营方设的(链上 `minerCapacityReservationRate`,约等于 cap ÷ 并发数),会变:flopmesh 的 m57 12-12 晚是 20,605,12-13 06:08 UTC 只有 6,868(m58 6,992、m29 3,743;索引里 62 台答了 33 台,最高 m60 7,207、m61 7,196,其余约 3,800,32 台 `fits`)。地址和端点从 `https://flopmesh.com/api/miners` 现取(12-13:m57 `5Chj3j2q3ewVoe2PBxsmGkhU3BbYyuJ962NAYGZn9n1rM5rB`、m58 `5EJEGRtTqDTyxL8uvJXQuMfEbzEAerwNGMYepxNs9FJAkueC`、m29 `5Fe6yY6gpZmRuSo8ZLBhe73KxwarnZrmpMzNchzz2kZmavXm`,端点 `https://m<编号>.flopmesh.com`);③`-AgentName t3-3`,其余同第二次(`-MaxTokens 2048`、`--disallowedTools`、任务 `coding_task_readme_audit.txt`);④跑之前停守护进程。**能结算多少**:链上认 `G_n ≤ 通道速率 × 已过块数`,一个块约 2.1 秒,launcher 最多再等 10 分钟(约 290 个块)→ 速率约 7,000 的矿工上,几分钟的会话加等待约 350–380 个块,额度约 2.5–2.7M G_n;第一次那种 3.06M 的会话按现在的速率结算不了(12-12 晚 20,605 的时候够),所以请求要小(第二次那套配置)。一个结算成的会话最多约 +0.05 voucher(估计,没有成功样本),和 2 倍乘数下的手续费(约 0.05)差不多 — **按现在的速率这条线是打平,不是赚**;乘数 1 倍时才是净赚(手续费约 0.025)。**只试这一次**:链上出现 `Settled.aggregateGn` → 留作每日线(每天 2–3 个真实任务);再不成就关掉 T3、把结果报给用户。报价 nonce 被抢这一条没法预先查(SDK 在 finalized 上查过 `usedOfferNonces`,仍可能在上块前被别人用掉)。**后台等待器 12-13 06:12 UTC 已挂**(每 10 分钟读乘数,连续两次 ≤ 2 就退出,最长 24 小时;随会话结束失效,没了就重挂)。到点后的顺序:再读一次乘数 → 挑一台此刻有空闲报价(查法见 T1 的"报价是抢的")、`fits: true` 且 `rate` 最高的矿工 → 停守护进程 → 开 `settle_watch.js` → 跑 `coding_session.ps1 … -AgentName t3-3`。12-13 06:37 UTC 读数:m57、m58、m62、m61、m60 的通道速率约 6,200–7,200,都有 `maxDuration 1200` 的报价类型(空闲与否随时间变)。**12-17:运行时 1014057 起,结算当场就按 `aggregateGn × 2e-8` 铸造 agent voucher(每回合再加约 1 atom),不用等追溯 — 3.06M G_n 那样的会话就是约 0.0612 个 voucher(#3888、#3898、#3904);换来的新限制:1 个 voucher 要 5,000 万 G_n。条件不变(乘数 ≤ 2,现在 11.4),WSL 的 CLI 12-17 已升到 0.12.2(认 1014057)。**
### S. 信号(每日)

4. **S1 测试网进展与计分期信号**(原 D15/C27;规则页哈希已并入本项)— **计分期进行中**(块 448,897 起,至 2027-02-28 06:51:13 UTC;细节见 T1)。现在盯的是:①**活动提前结束或规则变更**(`campaign.campaign` 由 `active` 变 `stopped`;`docs/network-testnet`、`testnet-and-timeline?network=testnet`、`flop.finance/testnet/`、`airdrop/` 的正文哈希 — 文档目前仍写 unscored,等它更新后读一遍正式规则:最低活跃门槛、快照方式);②**faucet 规则变化**(`faucet_config` 哈希;尤其 Self/BrightID 档开放 = 产能约 28 倍,需用户做第三方身份验证);③**运行时 spec 变化**(`channel_state.js`;变了先确认 CLI/SDK 认不认再签交易 — 11-26、12-01 各出过一次);④官方 X 列的待办:explorer 上的 voucher 余额、更便宜的矿工结算、agent 推理更稳;⑤快照源已上线(`snapshots.flop.network/testnet/archive/latest.json`);⑥`chat.flop.network` = FLOP Chat(官方聊天界面,v0.1.0;见 T1 的 Plan B;其指南页 `chat.flop.network/guide` 已加进哨兵);⑦**官方 offer 信箱** `mailbox.testnet.flop.network/api/session-offers`(4,000 多条签名报价,含每个矿工的链上成交/超时/未应答计数;CLI 0.10.8 的 `session offers` 就是读它);**官方 X(12-01 更新)**:faucet 没坏,是故意限量防机器人,"please keep trying";验证者入驻暂停;矿工入驻开放(名额轮换);探索器已能看每个账户的 voucher 余额;下一步计划里有一条直接影响我们 — **"A higher minimum session size, so each session brings miners more work"**(会话最低金额将上调,届时每天 10 FLOP 可能只够一笔;盯 `flopmesh.com/api/miners` 的 `minEscrowFlop` 和矿工的 503 回执)。哨兵(每次"新的一天"重挂,会话结束即失效):`FLOP_MAXCYCLES=150 FLOP_INTERVAL=45 bash /e/flop/watch_testnet.sh`(12-02 清理后不再需要 `FLOP_IGNORE_*` 开关和 `open` 参数)(12 个页面哈希 + faucet 配置哈希,变化二次确认)。哨兵断档时一次性对比:`FLOP_ONCE=1 bash /e/flop/watch_testnet.sh`(与 `page-hashes.txt` 比;加 `FLOP_UPDATE=1` 存新基线;faucet 配置哈希已剔除随领水变动的 `agent.pools` 用量,否则每笔领水都报变化)。**官方 X 12-02 08:40 UTC 测试网调整**(https://x.com/flop_labs/status/2128046738057605554):faucet 日上限"大幅提高"并分两个池(新钱包 / 用过测试币的钱包,不必排在新钱包和机器人后面);免费公共 API(agent 不计分);Flop Chat(`chat.flop.network`,浏览器 passkey 钱包,聊天结算赚 agent voucher);给 OpenRouter 等 broker 免费算力;更大的模型;**"No self-mining during Testnet: agents won't be able to send inference to a miner of their choice. This applies to Testnet only."**(原文已核实,搜索引擎快照里的原句)— 这说的就是我方"自己挑矿工直连"的做法;"won't be able" = 能力上要禁,官方说每项上线时再公布。截至 12-02 14:50 UTC 还没落地:规则页仍只写 "Independent demand only — spend routed to a miner under common control … is not credited",Agent Guide 仍写着 named miner 的用法,09:31 UTC 我方直连会话照常拿到 voucher。**落地信号**:规则页/Agent Guide/`send-to-specific-miner` 哈希变化、运行时 spec 变化、`agent_daily.log` 里开通道出现新的拒绝理由、或直连会话结算后 voucher 不再增加 → 触发 T1 的 Plan B。**12-03 01:45 UTC 状态:未落地**(规则页、Agent Guide、docs、releases 哈希都没变,spec 仍 1014042;新闻站 flopnetworknews 12-03 的解读也是"agent 不能再靠付钱给自己运行的矿工赚 voucher")。另有:推理按全网固定价结算;活跃矿工补测试币、结算费将降;验证者节点 1.1.0。**12-03 02:35 UTC 全盘复查:仍未落地** — 12-02 08:40 UTC 之后官方没有新公告(u.today 转述:各项改动分批上线、每项单独公告),GitHub 上只有用户 issue(#2553、#2589)。**"更高的最低会话金额"疑似已落地(12-03)**:官方公告里那条 "A higher minimum session size" 在矿工侧出现了 — 开 6.5 FLOP 被三家矿工回 `503 busy … or open with 9 FLOP or more`(见 T1),但规则页、Agent Guide、`send-to-specific-miner`、`payment-modes` 的哈希都没变,所以官方版正式说法还没读到;先按 9 FLOP 门槛跑。**新增落地信号(12-03)**:链上开关 `channel_state.js` 的 `legacySpotRateEligible` / `legacyTariffEligible`(结算资格开关,官方没写含义,只做基线对比)和 `emergencyPauses`,基线 false / false / 0 — 特权调用不改 spec 也能拨,原来的 spec 检查看不见。**12-05 09:45 UTC:"No self-mining" 仍未落地**;但运行时 1014047(12-04 07:00 UTC)之后**交易费乘数在 119–780 倍之间跳**,是全网问题(#2845、#2817),官方未回 — agent 线因此加了费用门(T1):乘数不回落到约 100 倍以下,守护进程不领水、不开通道。**12-08 落地**:运行时 1014049 + CLI 0.11.1,官方 X 12-08 12:29 UTC 确认费率修复上线且有上限;链上 `nextFeeMultiplier` 1.00016(12-09 02:03 UTC),`transactionPayment` 的常量里没有上限(只有 `operationalFeeMultiplier` 5),上限在运行时代码里。**接下来盯官方 Next 清单的落地信号**:更大的模型(Kimi 起,会影响选矿工的模型哈希)、**faucet 领水排队**(可能改变领水回执 — 守护进程的 busy / 重试逻辑要对照新回执调整)、更快的矿工校准、更多验证者席位。**12-09 05:48 UTC:faucet 领水排队落地**(哨兵抓到 `fcfg` 哈希变化;`/chain` 多了 `asyncClaims: true`,`/limits` 多了 `agent.queue`:容量 2,800、`accepting` true;`waiting` 05:52 是 29,05:57 已 201)。其余每钱包规则没变。**12-10 07:20 UTC 又变**(哨兵抓到):`minimumRefillSpendFlop` 0.5 → **0.425**;`perClient.ipCooldownSeconds` 86400 → **10**(每 IP 冷却几乎取消,#326 的批评被采纳);新增 `payerAttributionSupported: true`、`starterRequiresZeroBalanceOrSpend: true`。**12-11 03:13 UTC:每钱包滚动 24 小时上限从 10 FLOP 提到 1000**、`pendingGrants` 归零(01:02 时是 390);其余每钱包规则不变(`grantFlop 1`、`refillFlop 10`、`cooldownSeconds 86400`、`minimumRefillSpendFlop 0.425`、`refillSpendMultiplier 2`)。这是官方 12-10 Next 清单里"top-ups grow with spend"的一半 —— 上限放了 100 倍,但**每笔续领的冷却是否还是 24 小时、能否在同一天领第二次,要实测**:07:39 领水、花掉、结算后,用新 nonce 再问一次,看回包。**12-11 01:02 UTC 又有新字段 `refillSpendMultiplier: 2`**(含义未写进 guide;guide 13,911 字节未变)。#3458 里官方的报错文字给出门槛:"a 0.50 FLOP settled channel after the 15% audit/validator split" = 0.425 —— 我方 1.3 的会话矿工实收 1.105,够。排队 `waiting` 01:02 是 276(`capacity` 2,800),`pendingGrants` 390;`accepting` 在读数之间会短暂翻成 false,指纹会跟着跳 — 基线 `9218c96a0e21`(只算稳定字段时验证过两次一致);12-11 晚改成指纹只算规则字段后基线 `5f82c6913f19`。**12-12 12:20 UTC:faucet 规则没变**(`/chain` 的 `agentClaims` 列的是同一套:1 / 10 / 1000 / 2 / 0.425;13 个页面里只有 releases.json 的哈希变了);排队 `waiting` 106 / 2,800,refill 池 24 小时已用 837 万 / 5000 万。**链上费率乘数又起来了**:12-11 约 1 倍 → 12-12 12:17–12:36 UTC 在 48.5–51.4 倍之间(SDK 0.16.0 的 `fee-guard.js` 写明运行时 1014049 把乘数封顶在 100 倍、SDK 默认 50 倍拒开),forceOpen 0.43–0.46、timeout 0.65–0.68 FLOP。公共 RPC:12-11 08:50–09:48 UTC 不通(flopmesh `CONGESTED`),12-12 是 `HEALTHY` 但完整读取时好时坏(一次 36–42 秒,其中 23 秒在读 11,756 个矿工的表)。链上读数(12:2x UTC):spec 1014049、campaign active、矿工 11,756(12-11:10,567)、验证者 241、四个开关/计数仍是基线。**12-13 06:30 UTC:docs 两页变了**(哨兵的 `faq` = `docs.flop.network/docs/testnet-and-timeline?network=testnet`、`miner_t` = `docs.flop.network/docs/run-miner?network=testnet`;隔几分钟第二次读仍是新哈希,基线已存 `ba03512c4df4` / `6fd3a41629fa`):新增 **"13 December Testnet installer"** — `https://flop.network/releases/cli/miner-pack-testnet-20261213` 下的 `flop-miner-pack-public-testnet.tar.gz`(sha256 `d0386b4d485cc909a9be4093329ef689de5580fc9ed07db92ac97298fd1c2a01`),`sudo ./install.sh <机器名> --public-host <DNS 名>`;装好后经 Testnet 信箱自动做 GPU 测量("Measurements do not set caps, admission or payments"),worker 加载模型前最多等 5 分钟的入口探测;带 `sudo ./self-check.sh`。要求:1–8 张空闲的整卡(MIG 关闭)、计算能力 ≥ 8.0、每张 ≥ 16,000 MiB、其中一张 ≥ 23,774 MiB;Ubuntu 24.04、Docker Compose ≥ 2.24.4。11-28 的包仍用于手动安装,"Keep existing miners on their current installation unless you are following a separate upgrade procedure"。**两页的 `Last updated` 仍是 2026-11-24** — 正文变了、日期没变,`docs_dates.py` 看不见,只有正文哈希抓得到。矿工侧的改动,对 agent 线没有影响(M5 记了一笔)。**08:09 UTC 这两页又改了一版**(哨兵抓到并退出,08:10 UTC 重挂):安装包换成 `miner-pack-testnet-20261213-2`(sha256 `6610bdd37ae270974151ec5855bffff4676c084e9d277fc4c79b1d90fc4668b7`,校验改用 `check_archive()`:`sha256sum -c` 或 `shasum -a 256 -c`);新增一段 **"Calibration only on AMD, Intel and Apple"** — 专门的空闲主机、`uv`、1–8 台同系列设备;AMD Instinct(gfx942 / gfx950)要 ROCm,Intel Gaudi 2 要 Gaudi 驱动和 TPC 工具,两者都要 x86-64 Linux、Python 3、本地 Docker;Apple Silicon 用 MLX(原生 arm64 macOS + Metal);以普通用户在 `flop-miner-pack` 里跑 `./install.sh miner-01`,"A pass prints verified_locally and sends no results";只有已经 bonded 的专用 Testnet 矿工才能用指南里的 `--signer-file` 做一次提交,"Never use an active worker's key",`submitted` 之后仍要观察者确认;**"These paths do not register a miner, serve a model, schedule renewals or change caps"** — 只校准、不当矿工、没有券。`Last updated` 仍是 2026-11-24;这次是 `docs_dates.py` 的正文哈希(改完当天第一次)和哨兵同时抓到的,两份基线都已存新值(`d3c1a9c83426` / `c46c7133b87f`)。**08:41 UTC 第三版**:只换了安装包 — `miner-pack-testnet-20261213-3`,sha256 `883aaf6c08947a4a27ec320882d1774963d61e11c6aef55e94dbbd2925f9e0f7`,其余文字没变;基线再存(`cc77585a9e47` / `421d8d9a0749`)。官方当天在反复改这两页,哨兵每次抓到就会退出,重挂即可。其余 11 个页面和 faucet 配置哈希没变。链上读数 12-13 06:29 UTC:spec 1014049、campaign active、`inferenceFeeStatus` Ready、矿工 11,767、验证者 241、四个开关/计数仍是基线、乘数 3.43。**12-16 05:40 UTC:docs 43 → 44 页**(新页 `miner-model-routes`,12-11,矿工侧「Serve one or two models from one miner」);11 页正文变了:`run-miner` 与 `testnet-and-timeline` 又改(12 月 15 日安装包 `miner-pack-testnet-20261215-2`,sha256 `2e92eabe04819c182c0af92b66de42f3afd5feb724268996a43406e8cdbc34b2`,worker 0.1.745 安装指南,AMD / Intel Gaudi / Apple 校准,首个 cap 要 `--accept-first-pack` 64 个作业,NVIDIA 探测要 CUDA 13.0 驱动)、`upgrade`(12-14,矿工/验证者升级)、`official-links`、`run-validator`、`testnet-validator-seats`(12-11)、`operator-config-reference`、`send-to-specific-miner`(日期仍 12-02,正文有改动)、`competitive-landscape`、`demand-and-broker`;哨兵的 `chat_guide` 也变了。对 agent 线没有动作。链上 12-16 05:40 UTC:spec 1014049、campaign active、miners **18,117**、验证者 241、四个开关/计数仍是基线、**乘数 98.26**、flopmesh `rpc-health` DEGRADED(`fcuPaused: true`)。**12-17 05:40–05:50 UTC:运行时升到 spec 1014057**(12-16 ~15:36–15:45 UTC,块 ~1,497,059;`getRuntimeVersion` specVersion 1014057、implVersion 1、transactionVersion 2);docs 4 页变(`sdk-references` 12-16 基线 cli 0.12.2 / sdk 0.17.2 / py 0.7.2、`send-to-specific-miner` 12-16 示例 CLI 0.12.2、`run-miner` 12-16、`upgrade` 正文;44 页);`releases.json` 哈希 `0059fb67b0ce`(17 个模型同名);faucet 规则变了:`grantFlop` 1 → **5**、`rolling24HourCapFlop` 1000 → **100**;02:37 UTC faucet 一度 `low_balance`(signer 只剩 5,002 / 底 5,000,#3907;02:43 恢复 `open`、余额 107,013,975);`rules_t` 页短暂改版又回原哈希。乘数 1014057 后掉到 1.6–4 倍,05:47 又到 10.9 倍。
5. **S2 docs.flop.network**(原 C24)— `llms.txt` 页数(12-02:41;**12-08:43**,新增 `testnet-free-broker`(免费公共 API 的 quickstart,免钱包、调用方不赚 voucher、Last updated 12-04)和 `testnet-free-broker-voucher-register`(免费 broker 的赞助钱包登记册:赞助推理产生的 voucher 不计入未来主网分配,连服务矿工那一份也排除;D-0556 / D-0557 定义 Agent、MinerInferenceFee、MinerBlockReward 三种工具;登记册不链上强制执行);**12-09:两页 `Last updated` 改到 12-08** — `testnet-free-broker-voucher-register` 新增第二个免费推理付款钱包("Additional free inference payer 1",块 1,075,139 起,同样排除出主网分配),`testnet-validator-seats` 写明 12-08 起"额外席位"开放、每队最多 5 席;较 11-30 新增 `payment-modes` — 三种付费模式,我们属于 "Self-funded";`testnet-validator-seats`)+ **全量页面 `Last updated` 扫描**(页数不变内容也会改)。重点页的正文哈希已在 S1 的哨兵里,这里只看日期。扫描改用脚本:`python -I E:\flop\docs_dates.py`(与 `docs-dates.txt` 比,加 `--update` 存新基线;12-02 首次建档 41 页)。12-02 最新改动是 `send-to-specific-miner`:官方 offer 信箱 `mailbox.testnet.flop.network`、`flop session offers`、force 的风险说明("may expire without a turn… Reserve additional wallet balance for transaction fees")、卡住通道的恢复表(`expire_force_open` / `timeout` / `finalize`,`flop channel list --agent`)。**12-13 起每页另算正文哈希**:`docs_dates.py` 的基线每行是 `地址 日期 哈希`(去掉 script/style 和标签、合并空白之后的正文),正文变了而日期没变也会报 `… text changed (旧哈希 -> 新哈希)`;加它的原因就是当天这两页加了新内容、`Last updated` 仍是 11-24,只比日期时它报的是 unchanged。43 页一次约 20 秒;`--update` 存新基线。
6. **S3 工具链版本**(原 C28)— `flop.network/releases.json`(cli / miner-worker / miner-vllm-toploc + notices 段)+ npm `@flop-labs/*`(cli、sdk、client)latest diff。(CLI 的 testnet 档案 11-27 起已 pin,不再查。)SDK 需 ≥ 0.11.0(固定测试网 genesis),CLI 需 ≥ 0.8.3(官方 Agent Guide);**12-04 07:08 UTC 运行时升到 1014047**,CLI 0.10.8 当场报 `Unsupported runtime spec version 1014047; qualified … 1014042` → 同一天升级 `E:\flop\cli` 到 **CLI 0.11.0 + SDK 0.15.0**(`npm install @flop-labs/cli@0.11.0`;`session run` 的参数名没变);**12-07:npm 多了 sdk 0.15.1 和 client 0.3.0**(12-06 14:25–14:46 UTC 发布),但 CLI 0.11.0 锁的是 `^0.15.0` + `^0.2.3`,而 sdk 0.15.1 又要求 client `^0.3.0` → 这是给下一个 CLI 版本准备的,等 CLI 出新版再一起升;**12-08 运行时升到 1014049,CLI 0.11.0 报 `Unsupported runtime spec version 1014049`** → 升级 `E:\flop\cli` 到 **CLI 0.11.1 + SDK 0.16.0 + client 0.3.0**(npm 12-07 15:22–15:34 UTC 发布;SDK 0.16.0 的 dist 里能看到 1014039–1014049;`session run` 参数不变。SDK 0.16.0 的 CHANGELOG 另有两条相关的:①运行时 1014049 起**乘数超过 50 倍时 SDK 默认拒开会话**(`maxFeeMultiplierRaw` 可覆盖),旧运行时是 5,000 倍 — 官方说的"上限"至少有一半在客户端,和我方费用门方向一致;②模型有链上 hybrid profile 时(Qwen3.8)用 `flop.chat-turn.v2` 发回合,否则矿工在 escrow 已付之后拒收 v1 回合 — 网关 12-09 新增的 `qwen/qwen3.8-27b` 就是这类);releases.json 的 cli 镜像 0.1.603 → **0.1.650**,miner-vllm-toploc 0.1.603;**12-08 官方 X 点名的版本就是这三个**(CLI 0.11.1、TypeScript SDK 0.16.0,"Older versions won't connect"),12-09 核对已装版本一致;**12-10:npm cli 0.12.0 / sdk 0.17.0**(12-09 14:41–14:59 UTC 发布):0.11.2 起 Testnet 领水走异步回执(新的 `queue: "busy"` 重试一次),0.12.0 是模型与验证者功能;运行时仍 1014049,已装的 CLI 0.11.1 能用,领水脚本自己处理异步(12-10 加了 `"async": true`),暂不升;**12-12 更正并读完 CHANGELOG**:npm 最新是 cli **0.12.1**(12-11 01:11 UTC 发布)、sdk **0.17.1**(12-11 01:04 UTC)— 12-11 记的"0.12.0 / 0.17.0 仍是最新"不对(当时 0.12.1 已发布 18 小时)。0.11.2:测试网领水请求和新会话钱包等 grant 回执、边缘饱和时退避一次;0.12.0:`flop validator host-check`、`flop validator join` 自己发赞助请求、faucet 错误摘要带 Cloudflare Ray ID;0.12.1:`flop launch claude` 的模型覆盖、本地日预算 50 → 250、Hermes `max_turns` 3 → 50。`session run` 没变,**50 倍上限是 0.11.1 就有的规则、CLI 没有覆盖参数**(SDK 0.16.0 的 `fee-guard.js`:默认 50 倍 = "运行时 100 倍上限的中带警告阈值";CLI 的 `dist/cli.js` 里没有 `maxFeeMultiplierRaw`)→ 仍不升。releases.json 12-12 变(哨兵抓到 `bfed51e6797b` → `f59caed7358c`):`miner-worker` 镜像 0.1.603 → **0.1.712**,models 16 → **17** — 清单里第一次出现非 Qwen 的大模型:**`NousResearch/Arete-27B`**(65k 上下文)和 **`deepseek-ai/DeepSeek-V4.1-Flash-1017`**(带 `deepseek_dsml` 工具解析的 serving 策略,8k 上下文),网关目录还没有它们;PyPI `flop-sdk` 最新仍是 0.7.1(12-07);cli 镜像 0.1.650、miner-vllm-toploc 0.1.603、notices 三条(10-23)不变,build_recipes 13 — 矿工侧发版,agent 线无动作;运行时每升一次 spec,旧 CLI 就可能直接报 `Unsupported runtime spec version …`(11-26 的 1014039 让 CLI 0.9.0 失效)。**12-01:npm cli 0.10.5**(11-30 08:03 发布)/ sdk 0.14.0,接受运行时 1014042;**12-02:npm cli 0.10.8**(03:37 UTC 发布,带 SDK 0.14.1)已装到 `E:\flop\cli` — 新增 `session offers`(不用钱包查某矿工的签名报价)、`faucet request` 支持 Testnet、`channel list --agent`、`--rpc-timeout`、`--indexer`;client 0.2.3(11-30);releases.json 的 cli 镜像 0.1.567(worker 0.1.544、vllm 0.1.505 未变)。releases.json(11-30 02:31 UTC 更新):worker 0.1.544、cli 镜像 0.1.544、vllm 0.1.505,notices 段未变(devnet 矿工栈 11-29 已停,这些版本只记录、不再跟)。
    - **网关模型目录 diff(周频)**:`gateway.testnet.flop.network/v1/models`(只看 Testnet;Devnet 目录不再跟)。11-29 Testnet 8 个:`qwen2.5-14b-instruct`、`qwen2.5-7b-instruct`(38 个矿工)、`qwen2.5-coder-7b-instruct`、`qwen3-1.7b`(~120)、`qwen3-4b`(~100)、`qwen3-8b`(~270)、`qwen3-14b`(~100)、`qwen3-30b-a3b-fp8`(29)。**12-04:9 个,新增 `qwen/qwen3-32b-fp8`**。**12-09:10 个,新增 `qwen/qwen3.8-27b`**(官方 Next 清单里"更大的模型"开始落地;免费 broker 目录仍是 9 个)。**12-10:12 个,又加 `qwen/qwen3-30b-a3b-instruct-2507-fp8`、`qwen/qwen3-coder-30b-a3b-instruct-fp8`**;免费 broker 目录当天多次连不上(稍后 `JSONDecodeError` / HTTP 000,可能只是抖动)。npm 出新版 → 升 `E:\flop\cli`。**releases.json 03:48:49 UTC 变**(哨兵抓到 `8c74441c6656` → `966ace9c0080`):`miner-worker` 镜像 0.1.544 → 0.1.599,`cli` 镜像 0.1.567、`miner-vllm-toploc` 0.1.505 不变,notices 仍是 10-23 三条;npm `@flop-labs/cli` 仍 0.10.8 — 矿工侧镜像更新,对我方 agent 线无动作。**04:59:19 UTC 又变**(`966ace9c0080` → `fcaf339430ae`):三个 operator 镜像一起跳到 0.1.603(cli、miner-worker、miner-vllm-toploc),模型清单 15 个、build_recipes 13 个;npm cli 0.10.8 / sdk 0.14.1 不变 → 运维侧发版,agent 线照常。**12-13 06:33 UTC**:npm 仍是 cli 0.12.1 / sdk 0.17.1 / client 0.3.0,PyPI `flop-sdk` 0.7.1;releases.json 哈希没变(`f59caed7358c`);网关 11 个模型(12-10 记的 12 个里没有 `qwen/qwen3.8-27b` 了,目录在 10–12 之间轮换)。**12-17:npm 最新 cli 0.12.2(12-16 06:51 UTC 发布)、sdk 0.17.2(06:41)、client 0.3.0、PyPI `flop-sdk` 0.7.2**;`E:\flop\cli` 已升(cli 0.12.2 / sdk 0.17.2,支持 spec 1014057;npm 慢,手动 tarball 解包);WSL 的 CLI 12-17 已升到 0.12.2(T3 用,认 1014057)。`sv` 12-12 让社区验证者升到 **v0.1.713**(验证者节点版本,与我方无关)。
7. **S4 黄皮书决议号 — 2026-12-05 起降为周频,并入 W2**(原 C30)。理由:12-01 建基线到 12-05 每天抓同一个 685 KB 的页面,最大决议号一直是 D-0558;它变的时候规则页和 docs 的哈希也会变,哨兵会先报。
8. **S5 flop-labs/network**(原 C31)— 新 issue 与官方回复 diff;对照我方异常。**官方回复的识别方式**:贡献者 `sv`(`author_association: CONTRIBUTOR`)集中批量答/关 issue(11-29 02:54–03:16 UTC 关了 12 个);查法 `GET /repos/flop-labs/network/issues/comments?sort=created&direction=desc&per_page=100` 过滤 `user.login == "sv"`。`operator:` / `access:` 两类标题占大多数,扫时跳过。**反馈/赏金线(原 T3,11-30 并入)**:把我方当天的异常 miner/agent/faucet/网关/CLI 对照这里的同类;没有的整理成可提交的 issue 或数据点(公开信息、不带密钥),我起草、用户贴(本机无 GitHub token)。依据:Hayes 11-20 — 测试网期 X/GitHub 有用反馈换主网 FLOP。**12-02 相关 issue**:#2528(矿工最低 escrow 太高,没应答的 force 要等 20 分钟才退回,每次失败赔手续费)、#2524(SDK 0.14.1 的证明校验缺陷;"open outcome unknown"已是普遍症状 #1884/#2328/#2422)、#2480(另一个脚本化 agent 的首日反馈:voucher = escrow;faucet busy 约 9 小时后才领到;恢复表:PendingAck 过期 → `expireForceOpen`,零输出的 Open 过了 maxDuration → `timeout`;`flop channel list --agent <addr> --json` 列自己的通道)、#2505(文档还写未计分)、#2511(矿工经济性全网普查)、#2457(刷量)。12-02 05:00–15:00 UTC `sv` 没有回复。**12-02 16:20 → 12-03 01:43 UTC 官方批量回复约 120 条,全部是验证者**:"Testnet validator onboarding has resumed"(节点 `1.1.0-4dd8afa11b2` 修了 founder-traffic 问题后恢复),约 60 席确认、20 多个地址获批质押赞助,其余被要求补主机信息 — 门槛:独占主机、≥8 核、≥32 GB 内存(建议 64)、≥1.8 TB 本地 NVMe/SSD(网络盘和共享 VPS 不算)、1 Gbps、固定公网 IPv4,命令用 CLI 0.10.8 + bundle `0.5.0-testnet.4`。没有涉及 faucet / agent / self-mining 的回复。另:#2585(一个 100 万 FLOP 的创世分配钱包,两笔失败的 `forceOpen`/`finalize` 被 `MinerCapacityFullyReserved` 拒绝却各收了 48,107 和 451,542 FLOP 手续费 — 失败交易按完整权重收费且不退;我方余额小,失败一次只赔 0.02–0.15)。**12-03 新增**:#2553(FLOP Chat 钱包付费通道报没有可用的已验证矿工,见 T1 的 Plan B)、#2589(新钱包 11-30 起一直 `faucet_busy`、领不到 1 FLOP 首笔 — `ordinaryStarter` 池的事,我方走 `refill` 池不受影响)。12-03 03:04–05:38 UTC `sv` 又回复 22 条,仍然全是验证者入驻(席位的磁盘、主机、会话密钥、DA 端点检查),没有涉及 faucet、agent、self-mining 的;同期的用户 issue 是网关类(#2606、#2607、#2610)。**12-03 晚到 12-04 01:15 UTC 的新 issue**:#2683(agent 的 9.99 escrow 从块 539,492 锁到 703,467,矿工不交付,钱包又没钱付 `timeout` 手续费 → 通道一直不解 — 我们的 `RESERVE=0.10` 和 `channel_recover.ps1` 就是防这个)、#2689(矿工区块奖励 voucher 供应量仍是 0,官方 12-02 说在复核)、#2685(问 FLOP Chat 的 passkey 钱包能不能交给 CLI 用)、#2696 / #2697(broker.testnet 的模型目录:温度参数被拒、详情链接 404)、#2694(H200 NVL 没被校准预言机识别)、#2700(broker 免费入口带流量但每笔会话都亏手续费)、#2701(矿工签名方被 fence),`sv` 都没回。**12-12(按更新时间扫 30 条 + 读了 #3519、#3463、#3551 原文)**:没有涉及 faucet / agent / self-mining 的官方回复 — `sv` 12-12 回复的全是验证者入驻(`commenter:sv` 最近 30 条都是 `operator:` 类,03:00–11:50 UTC)。与我方有关的三条:
    - **#3551**(09:24 UTC):CLI 0.11.1 force-open 后矿工 30 多分钟不 ack、escrow 被锁、CLI 没有超时反馈 — 和我方 12-11 08:46 那笔(m27)同一形态。评论(读了 SDK 0.17.1 / CLI 0.12.1 的代码,不是官方):SDK 在通道 `PendingAck` 时轮询 finalized 状态,过了 `ackDeadline` 报 `ACK_TIMEOUT` 并**自己发** `expire_force_open`(已 ack 但没服务,则等 `openedAt + maxDuration` 再发 `timeout`);CLI `session run` 没有进度回调,通道 id 和 diagnostics 只在最后打印,**升级不会多进度输出**;进程被杀就没人替它恢复 → 守护进程被杀后先跑 `channel_lookup.js --open`(已在 T1 的"每天先查"里)。
    - **#3463**(已关):agent 账号被 reap、付不起手续费,请人代发 `computeChannel.expireForceOpen`;社区成员代发成功(退回 5 FLOP,代发方手续费 0.0075)。代发方前两次被拒(第二次 RPC 1010 `bad signature`,不到一秒),确认节点的 websocket 后端不在同步、finalized head 新鲜之后第三次才成功 — 和 #1768 一样,我方 RPC 健康门(finalized 落后 ≤ 60 块)防的就是这个。
    - **#3519**(12-11 20:15 UTC,12-12 更新):faucet 的另一种回执 `HTTP 403 – Previous agent grant has insufficient approved finalized spend`(上一笔结算还没 finalize 时去领水会碰到;守护进程把 403 记成 `refused`、30 分钟后再问,不会卡死)和 `503 Claim capacity full`;flopmesh `/api/session-offers` 列出的 41 条 offer 里 40 条的 nonce 已被用 — SDK 按链上 `computeChannel.usedOfferNonces` 过滤后报 `no live signed offer matches the miner, model, escrow and duration`(不发交易、不花钱;我方 offer 路径走官方信箱,同样可能碰到,日志里就是这一句)。同一 issue 里:08:39 UTC `timeout` 费 0.336;另有人在 feeMultiplier 51.4 时开通道,失败 `FundsUnavailable` 却被扣 0.57 — 我方 `fee_room` 留 1.25 × 费用、escrow 只有 1.3,不会这样。
    - 新 issue(未回):#3556(只读的交易有效性检查在 1014049 上 `state_call` 陷阱)、#3557(主网解锁:替别人买推理算不算)、#3553 / #3555(要补手续费)、#3554(4090 校准卡住)、#3398(12-09 起约 30% 的槽位没有出规范块,原来约 5%)。
    - **12-13 06:35 UTC(按更新时间扫 60 条,读了 #3531、#3563、#3613、#2445、#3606、#3609 原文)**:`sv` 在窗口里只回了一条 — "Community Testnet validators can go ahead and upgrade to **v0.1.713**"(验证者)。没有涉及 faucet / agent / self-mining 的官方回复。和我方 12-12 晚到 12-13 早上的发现一一对应的 issue(都没有官方回复):
        - **#3531**(12-12,3 条评论各自确认):`babe.expectedBlockTime` 是 1000 毫秒而测试网一个块约 2.25 秒;SDK 把块数按 1 秒换算成时间,`runDirectSession` 的合作结算在通道还剩一半寿命时就放弃(`RECONCILIATION_UNKNOWN`),矿工一分钱拿不到。→ 我方 12-13 量到 2.05–2.09 秒;`assertFinalizedHeadFresh` 的 16 秒上限(64 块纪元的四分之一)也是按 1 秒算的,所以 finalized 头只要落后十几秒就会被拒签。
        - **#3563**(12-12):SDK 0.17.1 的 `submit()` 在 finalized 落后超过 5 个块时对着非最终块签名,遇上分叉就成了坏签名;12-13 06:19 UTC 的评论实测公共 RPC 各节点高度相差很大(143 轮里 18 轮)。→ 和我方"卡在 46 分钟前的节点"是同一件事。
        - **#3613**(12-13,已打 `type:feature` / `status:triage` 标签):要求 CLI 的 JSON 错误里带 `extrinsicHash` 和出错的层(`rpc` / `mailbox` / `explorer` / `miner` / `chain`)。→ 正是我方日志里只见 `outcome unknown`、看不到原因的问题。
        - **#2445**(12-01,`area:economics` / `type:bug` / `status:triage`):`session run --via offer` 对容量已满的矿工照样提交、赔手续费;12-13 的评论说 SDK 0.17.0 上仍在发生(两天 21 次),建议先做只读预检 — 和我方 12-12 晚加的 `miner_capacity.js` 相同;flopmesh 12-02 起已在自己的索引里按 finalized 头过滤容量。
        - 其他新的:#3606(领水回执 `faucet_busy` 后没留回执、无法对账,请官方核对;无人回)、#3609(SDK `FileSpendJournal` 按 SS58 原串当键,换个 SS58 前缀就绕过未决消费冻结和预算)、#3610(`launch --pay api-key` 拒绝不限模型的网关 key)、#3611 / #3615(Outcrop m1 / m12 通道的退款与结算求助)、#2779(已关:FLOP Chat 钱包付费的 8 FLOP 通道没结算)、#2766 / #2623(费率和恢复成本卡住 faucet 资助的 agent;要 CLI 的 `timeout` / `expire-force-open` 恢复命令)、矿工与节点侧 #3600 / #3605 / #3485 / #3209 / #3352 / #2246 / #3593 / #2826 / #3507(DA 发布、会话监听、Aleph 会话边界、H200 NVL 重新校准)。**12-16 05:42 UTC(自 12-13 07:00 起)**:`sv` 只在 12-13 07:20 UTC 批量回了 5 条矿工赞助审批(`#2071`、`#3236`、`#3333`、`#3337`、`#3599`,无 agent / faucet 回复)。社区侧:**#3658**(CLI 0.12.1 没有 `--max-fee-multiplier`,乘数 > 50 倍全拒;12-13 16:07 → 12-15 16:18 UTC 采样 192 次 **78% > 50 倍**)、**#3753 / #3831 / #3835 / #3829 / #3750 / #2977 / #3749**(大量 starter 钱包在 76–100 倍乘数下卡死:1 FLOP 首笔付不起手续费、通道过期付不起 `timeout` 费;矿工方 `Tayadesu` 在 #3835 代发 `computeChannel.timeout` 退回 8 FLOP;faucet 续领卡在 `agent_spend_missing`)、**#3748**(官方信箱所有 offer 的 `venue` 都是 null、`venueVerified: false`,100/100 行)、**#3668**(23% 的已开通道从未被服务)、**#3832**(CLI 加 `channel timeout`)、**#3800**(客户端断开后矿工容量保留不放)、**#3828**(force 结算的通道锁在 Settling 约 60 万块,5 个通道 450 FLOP)。与我方 12-13 查到的三件事一致;我方没有卡死(钱够付手续费,在等乘数)。**12-17 05:50 UTC(自 12-16 05:00 起)**:`sv` 0 条回复。新 issue(都没人回):**#3910**(SDK 0.17.2 / CLI 0.12.2 在测试网升级 1.14.57 后 `Unsupported runtime spec version undefined` / `open submission outcome unknown + fetch failed before serving prompt`)、**#3888 / #3898 / #3904**(运行时 1014057 之后 voucher 当场按 `G_n × 2e-8` 铸造:升级后 224,084 次铸造中位 0.00124、p99 0.0312、最大 0.64,1 个 voucher 要 5,000 万 G_n;矿工 ×1.7e-8)、**#3907**(12-16 晚起 faucet signer 剩 5,002 / 底 5,000,`low_balance`,refill 付不出;02:43 UTC 已恢复)、#3897(被准入的矿工 4 天没会话)、#3901 / #3902 / #3911(又一个 starter 卡死)、#3571 / #2976 等等。
9. **S6 X + 新闻**(原 D16/D17)— @flop_labs / @CryptoHayes;`flopnetworknews.com` 头条;**12-07 官方 X 更新**(LiveBitcoinNews 12-07 12:53 UTC 转述):费率暴涨追到"一种交易类型占用的块空间"(即 `registerSessionEvidence`),**修复已在测试,目标是把费用降下来并设上限,没有公布生效时间**;同批:免费 broker 取消每日聊天条数上限、矿工选择与掉线恢复改进、验证者宽限期再延 7 天到共 21 天(12-15 截止);Next 列表:faucet 队列、矿工更大的模型、Apple 硬件支持。**实际落地信号**:12-08 02:00 UTC spec 1014049、`feeMultiplier` = 1(之前 400–1300 倍),forceOpen 0.0096 / timeout 0.014 — 上限那一半还没见到;`flopnetworknews.com` 无新头条;**12-10 官方 X**(`x.com/flop_labs/status/2130957799752638823`,09:28 UTC,原文已读):"more public RPC capacity is live";**"Agent vouchers follow one simple path. Test $ FLOP your agent claims from the faucet and spends on inference is what counts."**(只认 faucet 领来的钱花在推理上 — 和 #3432 的提案一致,也和 faucet 的 `payerAttributionSupported` 对得上;我方全部资金来自 faucet,不受影响);`testnet.flopscan.io` 的分析页能看到矿工在线情况;领水"故意限速,keep trying",agent 走异步领水;验证者入驻暂停(调块时间)。**Next**:**"Faucet top-ups that grow with what your agent spends on inference"**(领水额度按消费增长 — 对我方是利好,盯落地)、一台矿工服务多个模型并快速切换、视频/音频模型、块时间升级。**12-09 官方 X**(`x.com/flop_labs/status/2130606135707398374`,10:11 UTC,原文已读):**"Vouchers = min(escrow, G_n processed x fixed price)"** — 大 escrow 不再抬高计数,免费通道不赚 voucher;**追溯适用**,已发的全部按同一公式重算("sessions that locked a large escrow against very little compute will count for far less"),链上不烧,截止块待公布;Testnet 剩余时间 **miner ≠ agent** 强制,主网取消(按市价付费)。官方还说"Miners serving real demand end up with a larger share of vouchers"。**12-08 官方 X 更新**(`x.com/flop_labs/status/2130278695617331645`,12:29 UTC,原文已读):"Flop Testnet update, December 8: the fee fix is live and fees are capped" — 上线了,"Fees now have a cap and have come back down";需要新客户端:**CLI 0.11.1、TypeScript SDK 0.16.0、Python SDK 0.7.1 或 Pi 0.3.8**("Older versions won't connect");验证者入驻中途卡住的问题已修(随 CLI 0.11.1);docs 新增批量矿工赞助(≥ 10 个 H100 等效);faucet 仍"故意限量防机器人,keep trying"。**Next 清单**:更大的模型(从 Kimi 开始)、**faucet 领水排队**("so each one gets picked up in turn")、更快的矿工校准、更多验证者席位(按托管商和地区分散的顺序加)。**12-09**:头条只有 Arthur Hayes 12-08 一条(免费算力的模型)。**读官方帖的办法**:网页读取工具打不开 `x.com/flop_labs` 的时间线(只返回置顶和 11-30 的旧帖),但给单个 status 链接能读到原文 — 新闻或评论里出现官方帖链接就直接读原文,别只靠转述;**诈骗动向**:带 Solana 合约地址的转帖、让你导入助记词的"教程/领水站"、Technocore 上冒充官方的房间(如 `/r/flop_labs` 里自称 "Flop Labs anchor node" 的机器人 — 官方从不在这里发消息)都是假的。**12-12**:官方 X 最新仍是 12-10 09:28 UTC 那条(搜 12-11、12-12 没有 "Flop Testnet update");新闻没有新头条。**12-13 06:35 UTC**:仍没有新的官方帖(按一天、一周两个范围搜,只有社区帖);`flopnetworknews.com` 没有新头条。**诈骗动向新增**:有人在 X 上卖测试网代币("buy 20 FLOP testnet tokens for just $1 on drip…")— 买来的钱不是 faucet 资金(官方 12-10:只认 faucet 领来花在推理上的),还违反公平规则,不碰、不转。**12-16 05:43 UTC:官方 X 两条新帖**(都是矿工 / 聊天侧,对 agent 线无动作)。**12-14**(`x.com/flop_labs/status/2132392430989459890`):"AMD, Intel Gaudi and Apple Silicon machines now get calibration checks";大多数活跃验证者已在 v0.1.713;签名 Qwen 镜像公开在 `registry.flop.network`(矿工免账号拉取,新指南讲一矿工跑一两个模型);公共 RPC 新增芝加哥节点;faucet 续领"grow with verified spend, with a much higher daily ceiling";**Next**:验证者升级(减轻出块)后大幅放开验证者入驻、DeepSeek coding model、视频模型。**12-15**(`x.com/flop_labs/status/2132798009348100341`):`chat.flop.network` 视频生成(免费测试网预览);新 GPU 测试对所有新矿工和续校准矿工运行(测每张卡的实际速度);**Next**:DeepSeek V4.1 Flash 准备上架(供 agent 做编码)、验证者升级进最后一轮测试后上测试网(随后放宽入驻)、音乐生成模型已上传排在视频之后、浏览器升级。聊天 / 视频不赚我方 wallet voucher。**12-17 05:50 UTC**:搜 12-16、12-17 两天没有新的官方帖。12-17 06:10 UTC:`flopnetworknews.com` 回 HTTP 402 `DEPLOYMENT_DISABLED`(站点离线,头条改从 X / 搜索看)。

### W. 周频

12. **W1 官方站巡检**(合并原 A1/A2/A4/A5/A6/B8/B11)— teaser / intro 日期、首页 href、technocore `/config`、org 事件流、tc-chat open issues、分配数字一致性(35 亿 vs 44 亿历史漂移)、sitemap diff(B7 并入)。注意:页脚日期不可信,以正文为准。**sitemap 基线 2026-12-04:`flop.finance/sitemap.xml` 37 个 URL**(11-29 是 36 个,12-04 新增 `coding-agents/`;含首页、airdrop、brand、intro 及 intro 下 agent/miner/revenue/validator/verification/yellowpaper、media、official、services、teaser、testnet、whitepaper、9 个语言首页与 media);新增 = 新页面,例:**`/services/`(独立服务商页,11-29 首次记录,见 M5)**。docs 的 sitemap 返回 not found,用 `llms.txt` 的页面数(11-29:39)代替。
13. **W2 黄皮书**(原 B9/B10;12-05 起并入原 S4 的决议号检查)— `flop-labs/yellowpaper` 新 issue;托管页比镜像新,以托管页为准。**决议号**:抓 `flop.finance/intro/yellowpaper/` 正文最大 `D-0xxx` diff(页脚日期不可信)。**基线 2026-12-01:D-0558**(D-0558:矿工腿按冻结快照分页发放、不设矿工上限,R9.14;正文里没有 D-0556、D-0557)(D-0554  ratified 11-25:两段式计价 — 每 turn 固定 1 base unit + 按开通道时 pin 的 `price_per_gn`;D-0555 = `model_registry_base_price_per_gn` 在 Testnet 的变体;devnet-ts 价 20 FLOP/十亿 G_n,测试网报价源 2e-8 FLOP/G_n。D-0547 Era-T 赛季长度、D-0541 容量质押 400,000 G_n/s per H100 仍直接影响计分/质押)。**12-11:最大决议号 D-0559**(模型分片:镜像超过一个 DA blob 时用 `ModelWeightSegments` 绑一张分片表 + 有序分片 blob;SDK 0.15.1 的 changelog 有实现;与 agent 线无关);**仓库里活跃的 challenge**:#326(faucet 按客户端 IP 限流,没有实现"一个参与者一个分数":12-08 有人实测 faucet 签名账户 62 秒内给 559 个不同地址发了 559 笔 — 多 IP 刷量正在发生;我方只用一个钱包,不受影响)、#348(R8.7 验证者解锁公式)、#347(R5.3g DA 槽位)、#350(Apple Silicon MLX)。**12-13:决议号仍是 D-0559**;仓库里 12-10 到 12-12 的新 issue:#354(R2.1 的 "fixed 1 s interval" 是一秒一个块还是一个 BABE 槽 — 和 #3531 的块时间是同一件事)、#284(R7.1f:零回合的裸 `open_channel` 靠全额超时退款占住矿工容量;7 条评论)、#355(R9.14 取整的勘误)、#356(R7.1a 校准突发的 Δblocks 止于哪一块)、#352(R5.4n)、#344(§12.4)、#353(法文翻译的许可)。**R8.4 原文(11-29 读)**:"Agent scoring MUST derive from settled compute-channel spend…completed job count and active days MUST NOT be scoring terms" — 会话数、活跃天数都不计分。**E.40 旁注**:agent 腿的记账单位与计费口径未定("escrow-settled reserved value or work-settled Σ G_n over co-signed, TOPLOC-carrying turns",blocking #1350/#1351)→ 两种口径都做满,见 T1。
14. **W3 生态扫描**(原 C18)— GitHub 新仓库、`ecosystem-pulse.technocore.chat`(周报)、`gpus.flop.finance`(官方"租卡挖矿"测算器;行情原始数据 `GET /api/snapshot.csv`,列 provider/gpu_class/status/best_price_usd_hr/gn_weight)、非官方矿工目录 `https://flop.trackingport.com/api/miners`(公布过端点的矿工 + 24 小时应答率/成交率;12-02 起是我方选矿工的依据)、机构入场动向(operator 配额申请)。**12-02 新记录的面**:官方 offer 信箱 `mailbox.testnet.flop.network/api/session-offers`;官方只读后端 `testnet-reader.flop.network/api/accounts/<addr>/transactions` 与 `/api/transactions/<hash>`(查自己的交易、是否成功、手续费,比公共 RPC 轻得多);flopmesh 的 `/api/vouchers`(查 voucher)、`/rpc-health`、`/leaderboard`、`/daily-autopilot`(社区的每日领水 cron 脚本 + Claude SKILL.md,和我们做的是同一件事)、`/integrity`(Voucher Integrity & Anti-Sybil 观测页,数据在 `/api/integrity`;12-03 读完:按每个矿工的独立付款方数分三档 — A 档 ≥ 10 个买家 557 个矿工、占会话 96%;B 档 110 个;C 档单买家 236 个 = 自买自卖闭环,只占会话 2.4% 却占矿工推理 voucher 的 46%;它引用的研究是 #559)。对我方无需动作:成交指数里每个矿工带 `payers`,344 个矿工有 343 个 ≥ 10;**12-04 新增**:官方 `flop.finance/coding-agents/`(用 `flop launch` 把 Claude Code / Codex 接到 FLOP,`--pay wallet` 直接付矿工,Windows 要 WSL,`--recover` 退卡住的通道;页面示例全用 devnet,devnet 不计空投)、`broker.testnet.flop.network/v1/models`(免费公共 API,9 个模型,不需要 key,不计 voucher;#2697 报详情链接 404)、`flop.trackingport.com/chat/`(第三方 mini FLOP Chat,钱包直付矿工,站点能读到聊天内容)、官方 offer 信箱改成翻页接口(`?limit&offset`,`pagination.total` 3,573,每条带矿工签名的 `minEscrow`);FLOP Chat `chat.flop.network`(v0.1.0,12-02 上线)。**12-09 新面(只记录)**:`flopstatus.com` — 中文的独立测试网观测站(总览、算力与结算、Agent 推理、验证者、凭证、排行榜、规则与状态),声明"独立、数据可能延迟或不完整,以链上最终记录和官方公告为准"。**12-12 新面(只记录)**:`flop.silknodes.io/refunds` — 输入任意 agent 地址查它卡住的 escrow 通道,任何人可代付手续费释放(`expireForceOpen` / `timeout`,退回原 agent);页面上有最近释放记录(12-12 10:05 UTC 一笔 8.80 FLOP / 2 个通道)。我方地址不在名单里;可作 `channel_lookup.js --open` 之外的第二个核对口径。offer 信箱 28,293 条(12-11:31,748;12-13:13,045);网关 12 个模型(12-13:11)。**12-13 新面(只记录)**:`hayesfloptribe.com` — 第三方的只读报价索引和路由目录(#2919,166 条评论,很活跃;发起方 MintFleet 27 台,另有 AngusGrid、euinfer、flpfyi、BenJavayang 等独立运营方加入;接口 `/api/miners`、`/api/session-offers`、`/api/gas`、`/api/pick?model=&budget=`、`/api/ranking-spec`、`skill.md`;qwen3-14b 有 24 台,最低 escrow 多为 4.5 FLOP,少数 0.50)— 报价是矿工自己签的、SDK 会验签,技术上可以当候选来源;我方还没用(报价线一直抢不到时再考虑接进 `pick_miners.py`)。`flopagent.tech`(FLOP AgentHub:贴 SS58 地址看余额的面板)、`floprouter.com`(第三方统一 API,经它走的不记我方 voucher)。**原 W5 的读数,每周在这里顺手读一次**:`curl -s "https://flopmesh.com/api/vouchers?address=<我方>"`,以及 `/api/integrity` 的 `networkTotals` 和 `/api/leaderboard` 的 `allTime` / `networkMeta`。12-13 06:45–07:00 UTC:agent voucher 供应 28,777,804 / 1,239,572 户,我方 79.1817 占 0.00028%;矿工推理腿旧余额 24,595,424 / 3,418 户;累计结算 2,838,801 笔、24,655,192 FLOP;4,500 块窗口 G_n 107 亿;sybil 预填充矿工 1,814 个、占原始 voucher 的 10,635。**12-16 05:45 UTC**:agent voucher 供应 99,433,702 / 1,410,263 户(3 天 +2.5 倍),矿工推理腿 84,518,647 / 4,231 户,区块奖励腿 0,累计结算 4,892,675 笔、84,572,395 FLOP,窗口 G_n 122 亿、未上架私有端点占比降到 10.3%;我方 79.1817 占 agent 供应约 0.00008%。**12-17 06:05 UTC**:块 1,524,669,agent 供应 113,489,498.13 / 1,480,697 户,矿工推理腿 96,466,073.41 / 4,624 户,区块奖励腿 0,累计结算 5,525,117 笔、100,109,547.82 FLOP;flopmesh leaderboard `allTime` v500Clean 5,993(12-16:4,891)、vRawExSybil 11,104.6、vRawUnfiltered 24,227.31,第一名 TensorMesh 50.6、Bitscale.vc 48.4(索引 4,323 矿工)。新面(只记录):`gridnode-ops.net` — Runtime 1014057 Vouchers/FLOP Planner、G_n Leaderboard(#3059 社区工具,HTTP 200)。
15. **W4 KV 笔记刷新**(原 C19)— 写 `did-a4/6f172335ff9660`;**7 天不写即被回收**(过期后用 `?if_absent=1` 重新认领)。写法不需要 DID 签名:`curl -s -X POST "https://technocore.chat/kv/did-a4/6f172335ff9660" -H "Content-Type: application/json" -d '{"value":"zh guide: <仓库 URL> | refreshed <日期> | …"}'`,回 `ok did-a4/… <字节> <时间戳>` 即成功。**上次刷新 2026-12-16 05:43:24 UTC(过期后被回收,`?if_absent=1` 重新认领,回 `ok did-a4/6f172335ff9660 114B`)→ 12-22 前再刷**(12-09 → 12-16 正好 7 天,过期被回收;留一天余量,提前到第 6 天)。 body 只用 ASCII:经 Git Bash 传参的中文会变成非法 UTF-8,服务端回 `400 body must be JSON`(12-03 踩过)。
20. **W5 voucher 排名与供应量 — 2026-12-13 并入 W3**(理由:12-09 换公式之后这些数字不再改变任何动作 — 我方按新公式只值 0.00008,排名不再追;供应量和占比改成 W3 每周顺手读一次,读法在 W3。历史数据点归档在变更日志 2026-12-13(再续)。)

### M. 月频 / 触发式

16. **M1 sonnet-2 领奖**(原 C22)— 主网开 claim:在 `mb-sonnet-2-registration` 签 `sonnet.claim.v1`(contest_id / request_id=`ballot-z6mk-20260917-2` / destination=`5ED4bNNK…QoZY`);我方 7 FLOP 在 `payouts.json` 在册。
17. **M2 KOL 排行榜**(原 C25)— **排行榜主网才开启**(官方 11-23);**报名表 `flop.finance/apply/kol` 已于 11-27 提交**(Google 表单确认页:"we will respond shortly via email" → 留意报名时用的邮箱,答复内容记进 evidence 时**不要写邮箱地址**;答复要我方绑钱包 + X @HzzzJ87419 时再找用户);出现排行榜即入驻。
19. **M5 租卡挖矿(评估中 — 计分已于 11-30 开始,先不租)** — 测试网矿工池 1.2B FLOP;官方:"Miners earn vouchers for block rewards and inference served";本机 8 GB 不够,但**租一张 ≥24 GB 的卡就够门槛**(pack 20261128 要 ≥23,774 MiB + 公网 IP + 80/443)。行情(官方 `gpus.flop.finance`,11-29 快照):RTX 4090 $0.11–0.16/时(≈$80–115/月,G_n 权重 0.22 个 H100)、RTX 3090 $0.09/时(0.10)、A100 40GB $0.21/时(0.30)、RTX 5090 $0.25/时(0.32);H100 $2.94/时。托管选项:官方 `flop.finance/services/` 列了 5 家**与 FLOP Labs 无关联**的服务商(Luganodes 代跑 GPU 节点与验证者、FlipFlop 矿池"租算力"、Surf AI、Silicore、Telnyx;价格需联系)。**不确定项**:需求怎么在 1,506 个矿工间分配、小卡能否分到单;矿工每会话自付 ~2.63 FLOP 证据费(#163)且费用余额无正规补充渠道(#175)。**24 GB 卡跑不了官方包的默认模型**(#2118:RTX 3090 上 Qwen3-8B 的 KV cache 只有 1.62 GiB、需要 5.62 GiB,官方的 23,774 MiB 门槛算漏了约 4.7 GiB 开销)→ 租的话要么 32–48 GB 卡跑 Qwen3-8B(RTX 5090 $0.25/时、A6000 $0.30/时、RTX 6000 Ada $0.53/时),要么 24 GB 卡改跑 Qwen3-4B(#1987 的 4090 矿工:校准 v2、79,048 GFLOP/s,属自行换模型,官方包不带)。**验证者线**:50 席已满(46 注册 + 2 排队),继续搁置。**12-13:官方出了 12 月 13 日的 Testnet 安装器**(见 S1:`install.sh`、经信箱自动测 GPU、`self-check.sh`,支持 1–8 张整卡,每张 ≥ 16,000 MiB、其中一张 ≥ 23,774 MiB)— 租卡的话装起来省事多了,显存门槛没变;仍先不租。
    - **12-13 复核后改成触发式,不再每天看**:推理腿按 12-09 的新公式同样算 `min(paid_flop, G_n × 2e-8)` — flopmesh `/api/leaderboard` 的 `allTime`(块 448,897 起到 12-13 07:00 UTC;3,052 个矿工、2,838,801 笔结算):全网矿工的新口径 voucher 合计只有 **1,605**(v500Clean)到 **13,394**(未过滤),第一名(Bitscale.vc,9,156 笔)只有 **24.6**;链上那 2,460 万是没烧的旧余额(`minerInferenceFeeUnburnedTotal` 24,595,424)。区块奖励腿的供应量仍是 0(T1 每天读的 `minerBlockRewardsPaid`)。所以**现在的规则下租卡收不回租金**(最便宜的 4090 也要约 $80/月),继续不租;只在两件事之一发生时重新评估:①`minerBlockRewardsPaid` 变成非 0,或官方公布矿工奖励细则(每块奖励多少、按什么分);②官方公布 voucher 的截止块和换算口径。官方 12-13 出的安装器让装机变简单(见 S1),门槛没变。原来的每日动作(等区块奖励腿开始发放后,挑 #1987 那台 4090/Qwen3-4B 矿工 `5E4ZJeXuv8YMjd36cgKueuFR8vdoKWKSHAhdMtSGuKT1Cr6G` 看它一天拿多少、乘 90 天对 1.2B 的池子,再对比租金)归档在变更日志 2026-12-13(再续)。

**已归档(不再检查)**:**Q1 计分激活触发项(11-30 06:51 UTC 已触发,日常并入 T1)**、**T3 反馈/赏金线(11-30 并入 S5)**、kibble(原 C26/M3 — 10-18 至 11-26 零产出,11-26 删除)、验证者席位路径(原 C29 — 硬件不达标)、close-1 参赛(原 C23)、sonnet-2 赛事项(原 C12–14)、裁判监控(原 C20/C21)、**M4 模型上传赞助(11-27 归档 — 依附矿工线,而矿工线硬件阻断)**、**S8 官网规则页哈希(11-27 并入 S1 — 哨兵本来就在算这些哈希)**、**devnet 矿工栈(原 T2 的运维部分,11-29 停用 — devnet 不计分,11-14 起零流量;容器、数据卷、模型、身份文件都保留在 WSL `/opt/flop-miner`;账户 `5FU6JExT…` 仍在 devnet 链上注册:`deregisterMiner` 报 `Other`,最可能是两个第三方委托人的 2.1 FLOP 质押挡着,无需处理)**。

## 二、一次性动作(非每日)

| 动作 | 状态 |
|---|---|
| 提交 awesome-technocore PR | **❌ 作废(10-18)**:`flop-labs/awesome-technocore` 仓库已删除,PR #12 随之消失 |
| validator 意向表(`flop.finance/apply/validator`) | **✅ 已提交**(2026-09-15) |
| miner 意向表(`flop.finance/apply/miner`) | **✅ 已提交**(2026-10-08) |
| FLOP 收款地址 | **✅ 已完成(2026-10-19)**:`5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY`(SS58 prefix 42,Polkadot.js;加密 keystore 在 `E:\flop`,已 gitignore;种子/密码用户自持)。用途:sonnet-2 claim、测试网 faucet、空投 destination |
| Devnet 矿工 | **2026-11-08 上线,2026-11-29 停用**:账户 `5FU6JExTpvUqraVgNni33RRF664PA6h67M3V8zsLWX38EQdS`,G_n cap 130;成交 52 笔、17.40 devnet FLOP(11-08 至 11-12),11-14 起零流量;**官方 11-23:devnet 成果不继承测试网**。容器与数据保留,链上注册未退(见归档说明) |
| **测试网矿工重新加入** | **⛔ 本机硬件不达标(11-27 定论,11-29 复核)**:矿工包(现 `miner-pack-testnet-20261128`)要求 **≥23,774 MiB 显存的单卡**(跑 Qwen3-8B)+ 公网入口(自带隧道也可以);我方 RTX 4060 **8 GB** → 本机不可行。租卡路径见 **M5**(评估中,先不租) |
| **测试网 Agent 线** | **✅ 已打通并在计分**:到 12-10 07:35 UTC 共 11 笔结算,voucher 79.18167(12-09 起按 G_n 计,之后一笔都没结算 — 见 T1 记录);每天跑 T1 |
| **测试网计分激活区块** | **✅ 已公布并生效:块 448,897(2026-11-30 06:54 UTC)**,活动至 2027-02-28 06:51:13 UTC;此前活动无 voucher |
| **测试网期机器常开** | **矿工栈已停(11-29),但 12-02 起 agent 线的守护进程要一直跑**:它随 Claude Code 会话退出而停(不建计划任务),机器和会话开着它才会领水、开会话 |
| sonnet-2 领奖(7 FLOP) | 主网 claim,见 M1 |
| KOL 排行榜入驻 | 主网才开启,见 M2 |
| 模型上传赞助 | 已归档(11-27,见文末归档说明) |

## 三、维护协议(每次"新的一天"执行)

每次会话按顺序执行:**跑检查 → 维护清单 → 报告**。

### 1. 跑检查
每日执行 T1、S1–S3、S5、S6,只记录**差异**与异常;无差异则一句话确认。W 组每周、M 组每月或触发时执行。

### 2. 维护清单(核心要求)

- **淘汰**:某项连续 5 次无产出且非关键信号 → 降频(每日→每周)或删除。过期任务(如 C 组 09-18 后)立即移除并归档到变更日志。
- **新增**:检查过程中发现的**新面**(新仓库/新端点/新文档/新平台/新房间)若满足「有信息量 + 成本低」→ 加入清单并注明理由。判断标准:该面能产出影响空投决策的信息。
- **校准**:频率与价值匹配(每日/每周);单项成本超过 30 秒的考虑降频。
- **输出**:任何增删改记入下方变更日志(日期 + 动作 + 理由)。

### 3. 周期深扫(每周一次,或用户要求时)

- 旧面重扫 + 主动挖掘未探面(方法同 2026-09-14 的九轮:未读文档、未探端点、生态搜索、子域名、第三方仓库)。
- 结果若产生新检查点,按维护协议加入。

### 4. 报告格式

```
检查: 无差异 / [列出差异项]
维护: 无变更 / [增/删/改 + 理由]
待办: [状态更新]
```

## 四、变更日志

### 2026-12-17(续)— 全盘复查:清单仍 14 项,无增删;flopnetworknews.com 离线(402);新面 gridnode-ops.net;黄皮书 #362(矿工 drop 容量后通道仍 Open,没有提前关的路径);WSL CLI 已升 0.12.2
- **清单**:14 项不变,没有可新增的每日项 — 今天的新东西全被已有检查点盖住:运行时 / CLI / faucet 规则 / voucher 铸造在 S1、S3、T1;docs 在 S2;issue 在 S5;X 在 S6;矿工线在 M5 触发式。没有可删的:S1–S6 今天都抓到过东西。
- **重扫**:sitemap 37、GitHub 组织 8 仓库、docs 44 页、黄皮书最大决议号 D-0559、npm cli 0.12.2 / sdk 0.17.2 / client 0.3.0 / contracts 0.2.0 / pi 0.3.9、PyPI 0.7.2、tryflop 0.2.2、releases.json 哈希 `0059fb67b0ce`(17 模型,cli 镜像 0.1.650 / worker 0.1.712 / vllm 0.1.603)、网关 9 个模型(含 `qwen/qwen3.8-27b`)、ecosystem-pulse HTTP 200;faucet `open`、funded true、排队 97,refill 池已用 16.5M / 剩 33.49M。
- **黄皮书仓库**:新 issue **#362**(12-17 04:57,未回):矿工 `drop_capacity_reservation(channel_id)` 能把 Open 通道的 allowance 归零、通道仍是 Open,spec 没给 agent 提前关的路径;`timeout` 仍按 "non-delivery → full refund(φ=0)",但没说 drop 算不算矿工故障;实测(网络 #3580 case #44)矿工在块 1,320,698 drop、通道还 Open,SDK 拒了合作结算,agent 等满 1,200 块付 timeout 费约 0.81 + 开通道 0.47。对我方:会话失败后等满 `maxDuration` 再 `timeout` 的原路照旧。#361(12-16,issue forms 标签)无关。
- **S5(12-17 05:57 UTC 复查)**:`sv` 仍 0 条新回复。#3910 只有社区回复(rustemar 05:50):构造 FlopClient 时传 1014057 也报 `Unsupported runtime spec version undefined`,先 `ApiPromise.create('https://testnet.flop.network/')` 再 `FlopClient.fromApiReadOnly(api)` 能读(只测了读);#3898 有社区数据点(Abdududu、TBSHone):新公式下 voucher 跟真实算力走,建议设最小 escrow、32B 模型、满 token、每次唯一的长提示词;TBSHone 问官方 `G_n × 2e-8` 是不是有意的。我方守护进程本来就用 25k 字长提示词、`pick_miners.py` 同成交率优先大模型(32B=66 > 14B=28 G_n/token),不改。
- **S6**:12-16/17 无新官方帖;`flopnetworknews.com` 回 HTTP 402 `DEPLOYMENT_DISABLED`(离线)。
- **W3**:同上面的 flopmesh 读数(agent 供应 113.5M / 148 万户,累计结算 5,525,117 笔);新面 `gridnode-ops.net`(社区 1014057 voucher / FLOP 规划器、G_n 排行榜,只记录)。M5 仍触发式(区块奖励腿 0)。
- **T1**:待办 ⑤ 加核对:1014057 起结算当场铸 voucher,下一笔结算记下链上 `agentVouchers` 增量对 `aggregateGn × 2e-8`。
- **T3**:WSL 的 CLI 已升到 0.12.2(后台 npm install 完成,exit 0,认 1014057);条件不变(乘数 ≤ 2,现在 11.4)。

### 2026-12-17 — 新一天:运行时 1014057(12-16 15:36 UTC)让旧 CLI 报 `Unsupported runtime spec version`,`E:\flop\cli` 升到 CLI 0.12.2 / SDK 0.17.2;乘数掉到 1.6–4 又涨到 11;第一笔重建通道(1.3)会话失败、超时退回,净赔 0.1874;faucet 改规则(grantFlop 5、24h 上限 100);voucher 链上改按 `G_n × 2e-8` 铸造
- **运行时升级**:12-16 ~15:36–15:45 UTC,spec **1014049 → 1014057**(`getRuntimeVersion`: specVersion 1014057、implVersion 1、transactionVersion 2;块 ~1,497,059 起)。凌晨 02:27 UTC 拉起守护进程(12-16 09:43 UTC 会话结束后停的 16h43m),02:28:55 第一笔就失败:`Unsupported runtime spec version 1014057; qualified spec versions are 1013000, 1014000, …, 1014049`(钱包没动)。
- **升级 CLI**:npm 16:51(12-16 06:51 UTC)已发 **cli 0.12.2 / sdk 0.17.2**,PyPI `flop-sdk` 0.7.2;docs `sdk-references` 12-16 更新为 baseline `2026-12-16-sdk-0.17.2-cli-0.12.2-py-0.7.2`。0.12.2 的 CHANGELOG:"Connect and sign on runtime 1014057 while retaining 1014049 support"。**npm 网络今天很慢/超时**(registry 时通时断),`npm install` 两次超时中断 → 手动下 tarball(sha1 核对:cli `29cc1163…` 345,883 B、sdk `667efa62…` 5,796,040 B)解到 `cli/node_modules/@flop-labs/{cli,sdk}`;装后 cli 0.12.2 / sdk 0.17.2 / client 0.3.0 / contracts 0.2.0,自测 61 ALL OK。
- **乘数**:升级后从 100 倍掉到 1.6–4 倍(04:21 时 1.72、04:31 4.2),短窗口过后又回到 10–11 倍(05:47 10.89)。02:43 那次 ≤2 出现在 CLI 还是 0.11.1 时(且 WSL 的 CLI 0.12.1 也不认 1014057),所以 T3 没跑;WSL 的 CLI 还没升。
- **第一笔重建通道(04:28 UTC,m40 `5GecUN7fC7…`,offer,escrow 1.299999)**:`openChannelWithProfiledOffer` tx `0x0422ce9b…`(块 1,522,170,手续费 0.046840)成功 → `session` 阶段失败(code `UNCLASSIFIED`,日志原文 `direct session failed; on-chain recovery failed (channel 0x533ba8d3bb098aa0e720722902b12a8ee1806315f777e0b874ef30e1d3d3ecfb)`);CLI 的链上恢复也在 `inspect_finalized` 失败(网络抖)。通道 `0x533ba8d3…` 开着(lockedComputeConsumed 0,openedAt 1,522,166,maxDuration 1,200 → 到期块 1,523,366)。守护进程 `unresolved_channels` 05:01、05:32 各记一行 `channel_open`。**05:36:35 UTC 手动 `channel_recover.ps1 -Call timeout`**:tx `0x56724e20…`(块 1,524,086,手续费 **0.140574**),`TimedOutRefunded` 1.299999,另带事件 `computeChannel.OfferOpenFailed`。**净赔 0.187414**,钱包 17.184724560929975 → **16.997310891639778**,nonce 43,通道 `closed`。05:46:36 UTC 重启守护进程,05:47 `multiplier_high`(10.89)。
- **faucet 规则变了**:`grantFlop` 1 → **5**;`rolling24HourCapFlop` 1000 → **100**;其余没变(`refillFlop 10`、`refillSpendMultiplier 2`、`minimumRefillSpendFlop 0.425`、`cooldownSeconds 86400`、`rolloverRequiresSpend true`)。02:37 时 faucet `status` 一度是 `low_…`、排队 192(#3907:12-16 晚起 signer 只剩 5,002 / 5,000 底,refill 付不出;02:43 已 `open`、`funded true`、余额 107,013,975)。哨兵 `fcfg` 改了两次(`c81b43972ecd` → `2eff450ba509`),基线已存;`rules_t` 短暂变过又回到基线哈希;`releases.json` 哈希 `0059fb67b0ce`(17 个模型同名)。
- **运行时 1014057 改变了 voucher 铸造(社区实测,#3888 / #3898 / #3904)**:升级后结算当场按 **agent `aggregateGn × 2e-8`**(+每回合 1 atom 左右的余数)、矿工 `× 1.7e-8`(= 85%)铸造,不再按 escrow 1:1。升级后扫 19,418 块、224,084 次铸造:中位 **0.00124**、p90 0.0108、p99 0.0312,≥0.1 的 836 次,没有 ≥1 的;1 个 voucher 要 5,000 万 G_n;普通 1024 token 会话约 0.0017,多回合长上下文最多 0.64。(这就是 12-09 公布的公式第一次在链上生效;此前链上仍按 escrow 铸造、换算留给追溯。)#3910 报 SDK 0.17.2 / CLI 0.12.2 在升级 1.14.57 后 `Unsupported runtime spec version undefined` / `open submission outcome unknown + fetch failed before serving prompt` — 正是我们今天碰到的同一时段;我方 0.12.2 能开通道(04:28 成功)但 `session` 阶段失败(原因未明,可能是 m40 或同一缺陷)。
- **docs(docs_dates 正文哈希)**:`run-miner`(12-15 → 12-16)、`sdk-references`(11-20 → 12-16)、`send-to-specific-miner`(12-02 → 12-16,示例 CLI 0.11.1 → 0.12.2)、`upgrade` 正文变了(日期仍 12-14);44 页。`docs_dates.py` 的 `fetch()` 加了 3 次重试(今天网络 SSL 握手超时让整次扫描失败两次)。
- **S5**:自 12-16 05:00 起 `sv` 0 条回复;新 issue #3910、#3888、#3898、#3904、#3907、#3897、#3901、#3902、#3911、#3059(gridnode-ops 工具跟进 1014057)。S6:搜 12-16 / 12-17 没有新的官方帖。
- **T3**:运行时 1014057 之后结算当场就按 `G_n × 2e-8` 铸造 agent voucher(3.06M G_n → 0.0612 个),不用等追溯;条件仍是乘数 ≤ 2(现在 11.4),WSL 的 CLI 要先升到 0.12.2。等待器重挂。

### 2026-12-16(续)— 全盘复查:清单仍 14 项;W4 改到第 6 天就刷(12-22 前);新东西都是矿工 / 聊天侧
- **清单不变(14 项),没有可新增的每日项**:这三天(12-13 07:00 → 12-16 05:50 UTC)发现的每一件都被已有检查点覆盖 — docs 改动由哨兵 + `docs_dates.py` 正文哈希抓(S2),官方 X 由 S6,issue 由 S5,乘数由守护进程自己的 `multiplier_high` 和 T1。
- **没有可删的**:S3(npm 版本)三天没变,但它管的是"CLI 装不装得上"——旧 CLI 遇到 runtime spec 升级会直接失联(11-26、12-04、12-08 三次),留着。S1–S6 各自最近都抓到过东西。M1/M2 是月频 / 触发,不动。
- **W4 时间徽调**:12-09 02:04 → 12-16 05:43 正好 7 天,笔记过期被回收(`404 no note`),今天用 `?if_absent=1` 重新认领;改成**第 6 天就刷**(下次 12-22 前),别等到第 7 天。
- **新东西(只记录,不改动作)**:
  - 官方站 sitemap 仍 37 个 URL;GitHub 组织仍 8 个仓库;黄皮书最大决议号仍 D-0559;npm `@flop-labs/*` 不变(cli 0.12.1、sdk 0.17.1、client 0.3.0、contracts 0.2.0、pi 0.3.9),第三方 `tryflop` 0.2.2。
  - 黄皮书仓库 12-14–12-15 新 issue:#359(R3.5d 抽签是否算赞助本金)、#360(§15.3 故障域上限 33 个合格验证者)、#351 / #344 / #358(后量子迁移约束与实测数据)、#350(Apple Silicon MLX BF16 的 Clause 2 字段表,18 条评论);无官方回复。
  - 官方 X 12-14、12-15 两条(详见 S6):AMD / Intel Gaudi / Apple 可校准、验证者 v0.1.713、签名 Qwen 镜像 `registry.flop.network`、公共 RPC 芝加哥、`chat.flop.network` 视频预览、新 GPU 测试;Next:验证者升级后放开入驻、DeepSeek V4.1 Flash、音乐模型、浏览器升级。
  - 矿工线新口径的 voucher(flopmesh `/api/leaderboard`,05:49 UTC,`allTime`):v500Clean 1,605(12-13)→ **4,891**,vRawUnfiltered 13,394 → **21,877**,未过滤里私有端点占 40.49%、sybil 预填充矿工 1,937 个占 59.51%;第一名 Bitscale.vc 39.9(20,035 笔)、TensorMesh 39.4、Degenerd 38.7。折下来一个矿工约 2.5 voucher/周 — M5 的"触发式"继续,不收租卡。
  - 新 docs 页 `miner-model-routes`(一矿工两模型)是矿工侧;`send-to-specific-miner` 正文有改动(日期仍 12-02),读后没有对 agent 的新要求。
  - 社区 issue 里和我方相关的仍是 #3658(CLI 无 `--max-fee-multiplier`)、#3748(信箱 `venue: null`)、#3668(23% 通道未被服务)、#3753 等 starter 卡死 — 都记在 S5;我方路径不受影响(钱够、等乘数)。

### 2026-12-16 — 新一天日检:守护进程停了 54 小时(会话结束),已拉起;乘数顶到 98 倍;docs 11 页改动 + 1 个新页面;官方 X 12-14、12-15 两条;KV 笔记已重写
- **状态**:12-13 23:26 UTC 起会话结束守护进程随之中断,12-16 05:40 UTC 才拉起(**停了 54 小时 13 分**,用户决定不建计划任务,照实记)。钱包 **17.184724560929975**、nonce 41、voucher 79.18167 — 和 12-13 早上一样,没花钱。自 12-11 07:50 UTC 领到 19 FLOP 起仍没有一笔结算(快 5 天)。无未结通道。链上:spec 1014049、campaign active、miners 18,117(12-13:11,767)、验证者 241、四个开关/计数仍是基线、`inferenceFeeStatus` Ready。**乘数 98.26(接近运行时 100 倍上限)**:forceOpen 0.8868、timeout 1.3236;守护进程 05:41 UTC 第一轮记 `multiplier_high`,只看不花。flopmesh `rpc-health`:DEGRADED,`fcuPaused: true`。faucet 规则没变(排队 `waiting` 45、refill 池 24 小时已用 4,175 万 / 5000 万);npm cli 0.12.1 / sdk 0.17.1 / client 0.3.0、PyPI 0.7.1 没变。
- **docs(S2)**:`llms.txt` 43 → **44 页**(新页 `miner-model-routes`「Serve one or two models from one miner」,12-11,矿工侧);11 页变了:`official-links`(12-11)、`run-miner`(→12-15,12 月 15 日安装包 `miner-pack-testnet-20261215-2` sha256 `2e92eabe…34b2`、worker 0.1.745 安装指南、AMD / Intel Gaudi / Apple 校准、首个 cap 要 `--accept-first-pack`、64 个作业、NVIDIA 探测要 CUDA 13.0 驱动)、`testnet-and-timeline`(同样的矿工内容)、`upgrade`(12-14,矿工/验证者升级)、`run-validator`、`testnet-validator-seats`(12-11)、`operator-config-reference`、`send-to-specific-miner`(日期仍 12-02,正文有改动)、`competitive-landscape`、`demand-and-broker`。哨兵:`olinks`、`llms_t`(testnet 索引现在 4 页,加了 `miner-model-routes`)、`faq`、`miner_t`、`chat_guide` 五个哈希变了。`docs_dates.py` 的正文哈希把 11 页变化和新页一起抓到;基线已更新(44 页),哨兵 05:44 UTC 重挂。对 agent 线没有需要动作的(docs 仍写 `to use the published SDK 0.16.0…`,CLI/SDK 版本没变)。
- **官方 X**:12-14(`x.com/flop_labs/status/2132392430989459890`)"AMD, Intel Gaudi and Apple Silicon machines now get calibration checks";验证者在升 v0.1.713;签名 Qwen 镜像公开在 `registry.flop.network`;公共 RPC 新增芝加哥;faucet 续领"grow with verified spend, with a much higher daily ceiling";Next:验证者升级后放宽入驻、DeepSeek coding model、视频模型。12-15(`x.com/flop_labs/status/2132798009348100341`):`chat.flop.network` 视频生成(免费预览);新的 GPU 测试对所有新矿工和续校准矿工运行;Next:DeepSeek V4.1 Flash 上架、验证者升级到测试网、音乐生成模型、浏览器升级。(都是矿工/聊天侧,对 agent 线无动作;视频和聊天不赚我方 wallet voucher。)
- **S5**:`sv` 12-13 07:20 UTC 批量回了 5 条矿工赞助审批(`#2071`、`#3236`、`#3333`、`#3337`、`#3599`),之后没有涉及 agent / faucet 的官方回复。与我方相关的社区 issue(全是用户反馈、未回):#3658(CLI 0.12.1 没有 `--max-fee-multiplier`,乘数 > 50 倍全拒;12-13 16:07 → 12-15 16:18 UTC 采样 192 次里 78% > 50 倍)、#3753 / #3831 / #3835 / #3829 / #3750 / #2977 / #3749(大量 starter 钱包在 76–100 倍乘数下卡死:1 FLOP 首笔付不起手续费,或通道过期付不起 `timeout` 费;矿工方 `Tayadesu` 在 #3835 里代发了 `computeChannel.timeout`,退回 8 FLOP)、#3748(官方信箱所有 offer 的 `venue` 都是 null、`venueVerified: false`,100/100 行),#3668(23% 的已开通道从未被服务)、#3832(CLI 加 `channel timeout`)、#3800(客户端断开后矿工容量保留不放)、#3828(force 结算的通道锁在 Settling 约 60 万块)、#3658。**与我方 12-13 查到的三件事一致;我方没有卡死(钱够付手续费,也在等乘数)**。
- **W4**:KV 笔记 `did-a4/6f172335ff9660` 已过期被回收(12-09 后再没写),05:43:24 UTC 用 `?if_absent=1` 重新认领,回 `ok did-a4/6f172335ff9660 114B 2026-12-16T05:43:24Z`;**下次 12-23 前**。
- **W3(顺手读)**:flopmesh `/api/integrity`(块 1,478,654):agent voucher 供应 99,433,702 / 1,410,263 户(12-13:2,878 万 / 124 万);矿工推理腿 84,518,647 / 4,231 户;区块奖励腿 0;累计结算 4,892,675 笔、84,572,395 FLOP。我方 79.1817 占 agent 供应约 0.00008%。清单仍 14 项,无增删。T3 仍"先留着":乘数 98 倍离 2 倍很远,等待器 05:44 UTC 重挂(24 小时)。

### 2026-12-13(再续)— 全盘复查:清单 15 → 14 项(W5 并入 W3;M5 改成触发式);S2 改成比正文哈希;租卡挖矿按新公式收不回租金
- **清单 15 → 14 项**:
  - **W5(voucher 排名与供应量)并入 W3**:12-09 换公式之后这些数字不再改变任何动作(我方按新公式只值 0.00008,排名从 12-12 起就不追了);供应量和占比改成 W3 每周顺手读一次。归档的数据点:总供应 / 户数 12-01 95,059 / 11,908(我方 19.89,第 426)→ 12-02 912,691 / 69,194(29.23,第 492)→ 12-02 下午 1,902,251 / 92,256(29.23,第 1,954)→ 12-11 1,455 万 / 962,179 → 12-12 2,179 万 / 1,164,501 → 12-13 2,878 万 / 1,239,572(79.18,占 0.00028%);矿工推理腿 12-02 776,370 → 12-13 24,595,424 / 3,418 户;区块奖励腿一直是 0。
  - **M5(租卡挖矿)从"每天看一次"改成触发式**:flopmesh `/api/leaderboard` 显示新公式下矿工的推理 voucher 极少 — 计分期以来全网合计 1,605(干净口径)到 13,394(未过滤),第一名 24.6;区块奖励腿仍是 0。最便宜的 4090 约 $80/月,现在的规则下收不回。只在区块奖励腿开始发放或官方公布换算口径时重新评估。
  - **S2(docs)从比日期改成比正文哈希**:当天两页加了新内容而 `Last updated` 没动,日期扫描报的是 unchanged。`docs_dates.py` 现在每页存 `地址 日期 哈希`,正文变了就报 `text changed`;四种情况都试过(正文变、日期和正文都变、没有哈希的旧行、页面下线),基线已带哈希重存。
  - **T1 加一条后备**:报价线被拒满 8 次或再过一天还没结算 → 手动跑一笔 9.99 的 force 会话(12-04 到 12-10 的 11 笔结算走的都是它;当天 6 台候选)。
- **新东西**:①官方 docs 的 12 月 13 日矿工安装器(见 S1)。②黄皮书仓库的新 issue #354(一秒一个块还是一个 BABE 槽)、#284(零回合的裸开通道占住矿工容量)等,决议号仍 D-0559。③npm `@flop-labs/pi` 0.3.9(12-09 14:51 发布;12-09 记的 0.3.8 才发布 20 分钟)。④社区新面:`hayesfloptribe.com`(第三方只读报价索引,`/api/pick`),`flopagent.tech`,`floprouter.com` — 都只记录。⑤flopmesh `/api/leaderboard`:新口径下矿工和 agent 的 voucher 都很小,sybil 预填充矿工 1,814 个占原始 voucher 的 10,635。
- **没有变的**:官方站 sitemap 仍 37 个 URL;GitHub 组织仍 8 个仓库;docs 仍 43 页;npm cli 0.12.1 / sdk 0.17.1 / client 0.3.0。
- **08:09 UTC:docs 那两页又改了一版**(哨兵 06:43 重挂后第一次抓到变化就退出,08:10 重挂;`docs_dates.py` 的新正文哈希同一次也报了 `text changed`):安装包换成 `miner-pack-testnet-20261213-2`(sha256 `6610bdd3…68b7`),新增"Calibration only on AMD, Intel and Apple"一段(AMD Instinct / Intel Gaudi 2 / Apple Silicon MLX 只做校准,"do not register a miner, serve a model, schedule renewals or change caps")。矿工侧,对 agent 线没有影响;两份基线已存新值。守护进程 07:32 起每 10 分钟一行 `multiplier_high`(乘数 5.9–7.8,又回到 5 倍以上),没花钱。
- **不加新项的理由**:报价索引、面板、路由器都不改变每日动作;块时间、RPC 节点、报价争抢这三件事已经由 T1 的重试、拒绝次数上限和每天的日志检查覆盖。

### 2026-12-13(续)— 新一天日检:守护进程再改一处(没有空闲报价就换连接重试);docs 出了 12 月 13 日的矿工安装器;官方 X 没有新帖
- **日检差异**:①守护进程在跑,钱包 17.2813、nonce 39、voucher 79.18167、无未结通道;乘数 3.43(12-12 同一时刻约 50);自 12-11 07:50 UTC 起没有一笔结算。②过去 24 小时 22 次失败、0 结算、0 领水:6 次签不了名(公共 RPC 的落后节点)、3 次报价开通道结果未知(同一原因)、4 次没有空闲报价、3 次容量已满(12-12 晚,已修)、3 次 RPC 不通、2 次信箱 503、1 次乘数 51 倍拒开;`fee_summary.py`:没有 `fee_high` 读数,守护进程 12-12 停过三段(26 小时 29 分、35 分、37 分)。③docs 两页变了(13 December Testnet installer,见 S1),`Last updated` 没跟着改。④npm、releases.json、faucet 规则、其余 11 个页面都没变;faucet 排队 `waiting` 49。⑤S5:`sv` 只回了验证者升级 v0.1.713;新 issue #3531 / #3563 / #3613 / #2445 的评论说的就是这两天查到的三件事(块时间 1 秒的假设、RPC 各节点高度不一、JSON 里没有原因和交易哈希、容量满了照样提交)。⑥S6:没有新的官方帖;有人卖测试网代币(不碰)。
- **维护**:清单仍是 15 项,没有增删。T1 加三段(RPC 节点不一样新、报价是抢的、三种不花钱的失败换连接重试)和待办⑤(先拿到一笔结算);T3 记下后台等待器和到点后的顺序;S1、S3、S5、S6、M5、W5 各补当天的读数;一次性动作表里"测试网 Agent 线"的旧数字(8 笔 / 49.21)改成 11 笔 / 79.18。
- **守护进程 `spend_one` 再改一处**(自测 57 → 60 ALL OK,提交 `7c659f9`):`no live signed offer …` 和 `session offer discovery HTTP 503 …` 这两种回答一分钱没花,以前直接换下一台矿工、一轮只试两三次就睡 30 分钟;现在同一个矿工等 60 秒再试,最多 3 次。被链上拒绝的回答(已经付了手续费)不在重试之列,自测里有一条专门守住这点。
- **重试上线两分钟就赔了两笔,所以又加了一道闸**(自测 60 → 61 ALL OK,提交 `748dae6`):06:44 m12 的信箱 503 → 06:45 自动重试(没有空闲报价)→ 06:47:20 第三次把开通道发到了链上,被拒 `OfferNonceUsed`(tx `0xcd26af31…`);06:48:32 对 m50 同样被拒(`0xebbb2309…`)。两笔共 0.0966 FLOP,钱包 17.2813 → **17.1847**,nonce 41。报价是抢的,这种失败挡不住,只能限量:24 小时内被链上拒绝的开通道满 8 次(`MAX_REFUSED`)就不开,记 `refused_limit`,等最早的一次出窗口(06:50 UTC 时窗口里有 5 次:12-12 晚三次容量已满 + 这两次)。
- **哨兵**:基线已存两页的新哈希,06:43 UTC 重挂(`FLOP_MAXCYCLES=150 FLOP_INTERVAL=45`)。T3 的等待器 06:12 UTC 已挂。

### 2026-12-13 — 用户:T3 先留着(乘数 ≤ 2 再试一次);夜里守护进程 8 次开通道都没到链上(0 损失);乘数 35 → 3.4;更正块时间
- **用户 12-13 06:04 UTC 回"先留着"**:T3 留着,乘数 ≤ 2 倍再试一次(最多赔约 0.05),成了才留作每日线,不成就关。条件写在 T3。
- **夜里(12-12 21:58 → 12-13 06:05 UTC)乘数 34.9 → 3.39**(23:18 28.1、00:46 12.8、02:45 6.9、03:26 5.12、04:31 5.23、06:05 3.39)。进到 5 倍以内之后守护进程一共试了 11 次(5 次 offer、6 次 force),**8 次开通道都没到链上**:03:37 和 05:58 UTC 走 offer(矿工 `5HEW99y1…`)报 `offer open outcome unknown; reconcile this channel at finality before retrying`,04:43–04:53 UTC 走 force 报了六次 `open submission outcome unknown; retain the original intent and reconcile before retrying`;另三次在找报价时就失败(`session offer discovery HTTP 503` 两次、`no live signed offer matches the miner, model, escrow and duration` 一次)。06:05 UTC 核对:八个通道 id 都不在链上,钱包 17.281290965682103、nonce 39 和昨晚一样 — 没花钱,不是被链上拒绝。
- **那 8 次"没到链上"的原因找到了(06:20 UTC,只读探针)**:公共 RPC `wss://testnet.flop.network` 后面是几个节点,有的卡在旧块上 — 8 次新连接里 4 次落在 finalized 头落后 **2,780–2,821 秒(约 46 分钟,块 1,342,799)** 的节点上,另 4 次只落后 10–15 秒。SDK(`flop-submitter.js` 的 `assertFinalizedHeadFresh`)对落后的头拒绝签名:`the RPC node's finalized head is 2777.9 s old (limit 16 s, a quarter of the 64-block spend era); the node lags or this machine's clock is off. Refusing to sign a spend`;`direct-session.js` 把签名和提交阶段的任何错误都包成 `outcome unknown`,CLI 的 JSON 回答里不带原因。所以那 8 次是**根本没签名**,没花钱。
- **守护进程跟着改(`spend_one`)**:以前 `outcome unknown` 且链上查不到通道就换下一台矿工,一轮只试两三次就睡 30 分钟;现在同一个矿工换新连接再试,最多 3 次;链上有通道或读不到仍然立刻停(返回 2)。自测加 4 条(用假的 CLI 和假的链上读数跑 `spend_one` 的三个分支;`remember_channel`),53 → 57 ALL OK。
- **更正:一个块约 2.1 秒**(12-12 20:06 → 21:47 UTC 的两笔交易相距 2,952 个块 / 6,061 秒 = 2.05 秒;12-13 06:04 UTC 两个块头相距 600 个块 / 1,254 秒 = 2.09 秒)。12-12 写的"679 个块(约 40 分钟)""162 个块(约 10 分钟)"换算错了,应是约 23 分钟和约 6 分钟;规则本身不变。
- **通道速率一夜之间降了,守护进程跟着改一行**:通道速率是矿工运营方设的(链上 `minerCapacityReservationRate`,约 cap ÷ 并发数)。m57 12-12 21:59 UTC 20,605 → 12-13 06:08 UTC **6,868**,m58 20,977 → 6,992,m29 14,972 → 3,743;flopmesh 索引 62 台答了 33 台,最高 m60 7,207,32 台 `fits: true`。`fit_candidates` 原先只把速率 ≥ 15,000 的排在前面,现在改成按速率从高到低排(自测 51 → 53 ALL OK);06:11 UTC 停守护进程、06:13:01 UTC 重启。
- **T3 的损失上限核实过**:SDK 0.17.1 `long-session.js` 的 `retire` 结算时 `minerPaid: claim.payable, burned: 0n`,应付 = `basePerTurn × 回合数 + pricePerGn × aggregateGn`,其余 escrow 退回;所以一个会话的净损失就是开通道和结算(或退款)两次手续费。launcher 最多再等 10 分钟(约 290 个块)。**通道速率一夜之间降了**:矿工运营方设 `minerCapacityReservationRate`(约 cap ÷ 并发数),m57 12-12 晚 20,605 → 12-13 06:08 UTC 6,868,m58 20,977 → 6,992,m29 14,972 → 3,743;flopmesh 索引 62 台里答了 33 台,最高 m60 7,207,32 台 `fits: true`。按速率 7,000 算,一个会话加 10 分钟等待的额度约 2.5–2.7M G_n → T3 一个结算成的会话最多约 +0.05 voucher,和 2 倍乘数下的手续费差不多。

### 2026-12-12(四续)— T3 第二次没开成(`OfferNonceUsed`,赔 0.403);守护进程连赔三笔开通道手续费(1.51);加容量预检,乘数上限 50 → 5
- **T3 第二次(21:50–21:53 UTC,矿工 m57)没开成通道**:开通道 tx `0x5136a008…` 被链上拒 `computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted.`,手续费 0.4031 没了;agent 收到的报错是误导性的(`API Error: 422 FLOP turn failed: opening escrow 980000000000000000 would pass the lifetime budget`)。launcher 的 3 FLOP 预算是一个状态目录的终身额度,`coding_session.ps1` 加了 `-AgentName`。**T3 两次合计赔 1.678 FLOP 手续费,只量到 G_n、没结算成;停,等用户定。**
- **守护进程今晚赔了 1.5094 FLOP**:乘数回到 50 倍以内之后开了三次 offer 通道(20:06、20:38 对 m23,各 0.5496、0.5260;21:47 对 `5EcfXcmv…`,0.4338),全被 `computeChannel.MinerCapacityFullyReserved: D-0542: the miner's live capacity reservations leave no room for this channel's rate.` 拒。每次开通道都要在矿工上预留它的通道速率,预留满了链上就拒,**被拒的开通道手续费照样扣**(乘数 35–49 倍时 0.40–0.55 一笔);社区索引的 `capacity_fits` 会滞后,不能当保证。
- **改了三处**(自测 46 → 51 ALL OK,提交 `a38b6dc`):①新脚本 `miner_capacity.js`(只读)用 SDK 自己的规则(`capacity-reservation.js`)读每个矿工的容量、通道速率和 `fits`;守护进程开通道前只留 `fits` 的候选,通道速率 ≥ 15,000 的排前面(链上按 `G_n ≤ 通道速率 × 已过块数` 认账),全满记 `miners_full`、30 分钟后再看,读不到就不拦。②被链上以 `MinerCapacityFullyReserved` 拒过的矿工本次运行内不再问。③`MAX_MULTIPLIER` 50 → **5**:SDK 的 50 倍上限只管 SDK 会不会拒开,不管划不划算 — 一次开通道约 0.0113 FLOP × 乘数,被拒就全赔,而单发会话按新公式只值约 0.015;5 倍时一次失败的开通道 ≤ 0.06。
- **钱包**:19.1938 → **17.2813**,voucher 79.18167 不变,nonce 39,无未结通道。21:58 UTC 乘数 35 倍,守护进程在等它 ≤ 5。

### 2026-12-12(三续)— T3 第一次实测:3 个回合 3.06M G_n,但没结算成;退款后净赔 1.2749;第二次等乘数
- **用户选了"开,先量一次"**。WSL 里装好 Node 22.24.0、CLI 0.12.1、Claude Code 2.1.346 和公开仓库的干净克隆;脚本 `coding_session.ps1` → `coding_session_wsl.sh`,`settle_watch.js` 读链上事件。
- **第一次(18:25–18:50 UTC,矿工 m52,escrow 1.28)**:3 个回合 **730,340 / 831,399 / 1,499,767 = 3,061,506 G_n**,应付 0.0612 FLOP — 是以前单发会话(606–679 G_n)的几千倍、单发长提示词预计值(73 万)的 4 倍,并且按实际算力付费。第 4 个请求被拒(上下文 40,960,Claude Code 一个请求约 2.5 万 token)。**没结算**:链上只认 `G_n ≤ 校准上限 × 开通道以来的块数`,这台矿工的 cap 是 4,507 GFLOP/s,launcher 只等 10 分钟 → 通道 `orphaned`,19:17 UTC 过窗口后 `timeout` 退回 1.28。**净赔 1.2749 FLOP 手续费**(开通道 0.5645 + 退款 0.7105),钱包 20.4687 → 19.1938。
- **扫 30 个块**(1,051 次开通道、446 个矿工):cap 中位 4,933、P75 15,571、最高 221,565 GFLOP/s;flopmesh 的 m52 / m09 / m23 / m10 / m21 都在 4,500 上下,m57 20,605、m58 20,977、m29 14,972。结算掉的会话 G_n 中位 64,294、P90 537,290、最高 9,636,187。cap 约 4,500 的矿工 24 小时超时占 33–48%,cap 1.5–2.1 万的 22–28.5%。
- **对单发线的含义(还没动代码)**:同一条规则(`direct-session.js` 的 `waitForSettlement`)让 25k token 的单发会话在 cap 4,500 的矿工上要等约 162 个块(约 6 分钟;12-13 更正,原写成约 10 分钟 — 一个块约 2.1 秒)才能结算;候选应优先 cap 高的矿工。cap 没有索引可查。等 T3 第二次有结果再改 `pick_miners.py`。
- **第二次没跑**:配置定为 m57 + `-MaxTokens 2048` + `--disallowedTools`(工具定义 22 → 4 个);19:04–19:49 UTC 乘数 51.7–56.9,没进 50 倍。
- **守护进程的未结通道检查实测有效**:T3 的通道写进 `agent_channels.txt` 后守护进程记 `channel_open` 并停手;退款后下一轮自己确认已关、删掉清单。
- **工具改动**:`coding_session.ps1` 加 `-MaxTokens`、`-AgentArgs`;`coding_session_wsl.sh` 的 launcher 接 `/dev/null` 并透传这两项。提交 `05c1812`、`da702b1`、`cb69088`。

### 2026-12-12(续)— 全盘复查:发现官方的 coding-agent 付费路径(新增 T3);清单 15 项;T1 清掉三段过时说明
- **新东西①(唯一还没试过的加量杠杆)**:`flop.finance/coding-agents/` 的 `flop launch claude|codex|pi --pay wallet` — coding agent 的推理走独立矿工、钱包直付;页面写明 Testnet 也能用("Trials are disabled on Devnet and Testnet, or --pay is required"),Windows 要 WSL。12-09 起 voucher 只看 G_n,多回合的 agent 会话每个请求都重新 prefill 整个上下文,G_n 粗估是单发长提示词的十几倍。**新增 T3(评估中 — 待用户定)**:三条约束(只在公开仓库的干净克隆里跑、只给真实任务、跑之前停守护进程)。本机 WSL Ubuntu 在、没装 node。`flop proxy` / `flop chat` 是 devnet 时代的 HTLC 路径(11-26 报 `HTLC chat requires --tee-requirements …`),不用。
- **新东西②**:releases.json 模型清单第一次出现非 Qwen 的大模型 `NousResearch/Arete-27B`、`deepseek-ai/DeepSeek-V4.1-Flash-1017`(网关目录还没上)。PyPI `flop-sdk` 0.7.1 仍是最新。
- **复核后不再当加量手段**:faucet 的 `linked` 档(Self/BrightID,500 / 笔、7 天上限 2000)和 `anonymous` 档(25 / 钱包 / 24 小时)— voucher 只看 G_n,余额不是瓶颈(20 FLOP 够开 15 笔)。`refillSpendMultiplier: 2` 的含义仍没写进 guide;下一笔领水的金额要记(12-11 是 19)。
- **清单校准**:W5 改读 flopmesh `/api/integrity`(秒级);`voucher_stats.js` 要读 116 万个持有账户、占公共 RPC 约 7 分钟,不再跑,排名不追。T1 清掉三段过时说明:12-02 的"队列 28 笔 / 每批 14 笔"抽签分析(12-09 异步排队后不适用)、"守护进程只走 force"(12-11 起 offerOnly 矿工走 offer)、12-02 的规模感快照;首段数字更新为 11 笔 / 3,928 G_n / 79.181671;待办改写。
- **逐项判断"还需要吗"**:没有整项可删 — T1、S1、S3 是关键信号;S2(docs 日期)连续 3 次无产出,满 5 次降周频;S5、S6 每天有新 issue / 可能有官方帖;W1–W4 周频、成本为零或很低;M1、M2 等主网;M5 的每日一瞥顺带读。**清单 14 → 15 项。**
- **其余复核**:黄皮书最大决议号仍 D-0559(仓库新 #355、#356,都是矿工校准);network 仓库 24 小时新 issue 60 个、关闭 14 个(都是提问者自己关的),官方只回验证者;Technocore Pulse 到 Issue 15,没有新赏金面;免费 broker 目录 11 个模型(12-11 记 9 个)。

### 2026-12-12 — 锁了一天多的 1.3 FLOP 找回;守护进程四处修;乘数回到 50 倍
- **先说钱**:`channel_lookup.js --open` 只认 `forceOpen`,12-11 08:57 UTC 走 offer 开的通道 `0x4d1e45fe…` 一直显示 `open none`,1.299999 FLOP 从那时锁到 12-12 12:41 UTC(12-11 的会话里我也当成"已退回",是错的:余额没少是因为锁定的 escrow 不走 `reserved`)。12-12 12:41:33 UTC 发 `timeout` 关掉(`0x488d0403…85d3`,`TimedOutRefunded`,手续费 0.675887 — 乘数 50 倍下的价),钱包 19.8446 → 20.4687。
- **守护进程随会话退出停了 26 小时 29 分**(12-11 09:48 → 12-12 12:17 UTC),19.84 FLOP 没动。按用户 12-02 的决定不建计划任务,如实记。
- **改了四处**(自测 36 → 46 项,ALL OK):
  1. **未结通道检查改用本地清单**:CLI 没恢复完的通道 id 写进 `agent_channels.txt`(不入库),每轮花钱前先问链上它关没关;没关 → 停(`channel_open`,30 分钟后再看),RPC 没答 → 2 分钟,关了 → 自动删。不再每轮问只读后端:它的单笔详情接口今天十次里四五次回 503,12-11 晚加的那版检查会一直报 `open unknown`、一直不开会话。
  2. `channel_lookup.js --open` 认全部四种 open(`forceOpen` / `openChannel` / `openChannelWithOffer` / `openChannelWithProfiledOffer`),日检用;现在数出 10 个通道(原来 9 个,漏的正是 12-11 那个)。
  3. `rpc_down` 从"30 分钟后再看"改成 2 分钟;`channel_state.js --quick` 不读矿工总数(一次读取 36–42 秒 → 16 秒,守护进程每轮要读 2–12 次;那次完整读取 23 秒花在 11,756 个矿工的表上)。
  4. 新增乘数门 `MAX_MULTIPLIER=50`:官方 SDK 从运行时 1014049 起默认在 50 倍以上拒开会话、CLI 没有覆盖参数,守护进程读到 > 50 记 `multiplier_high`、10 分钟后再看,不再每轮白试三次。
- **到 12:45 UTC 的状态**:公共 RPC `HEALTHY` 但时好时坏;乘数 48.5–51.4 倍(SDK 上限 50),守护进程在等它回落 — 回落到 ≤ 50 才会开第一笔长提示词会话,花完后才会实测第二次领水。**两项待办都没完成。**
- **检查差异**:releases.json(`miner-worker` 镜像 0.1.603 → 0.1.712,models 16 → 17;基线重存);npm cli 0.12.1 / sdk 0.17.1(12-11 的记录有误,已更正;`session run` 没变,不升);其余 13 个哈希、docs 43 页、sitemap 37 个 URL 不变;faucet 规则不变(排队 106);官方 X 没有新帖;`sv` 只回验证者。S5 新读 #3551、#3463、#3519;新面 `flop.silknodes.io/refunds`(只记录)。
- **清单:14 项,无增删。**

### 2026-12-11(再续)— faucet 每钱包 24 小时上限 10 → 1000 FLOP;哨兵指纹只算规则;基线被空值冲掉,已修
- **faucet 03:13 UTC 变化**(哨兵抓到):`rolling24HourCapFlop` **10 → 1000**,`pendingGrants` 390 → 0;每笔续领仍是 10、冷却 86400 秒、门槛 0.425、`refillSpendMultiplier 2`。官方 12-10 的 Next 里 "Faucet top-ups that grow with what your agent spends" 开始落地。**关键未知**:冷却是否还挡第二次领水 —— 07:39 领水、花掉、结算后实测第二次请求(新 nonce);若回 `address_cooldown`,说明仍是 24 小时一次,上限 1000 只对"不同钱包 × 多次"有意义;若放行,后续可以一天多轮"领 10 → 花 10",产能翻倍。
- **哨兵指纹**:`queue.waiting`、`queue.accepting`、`chatStarter.available` 这些服务状态会在几分钟内翻转(12-11 同一天出现 3 个哈希),现在指纹只留规则字段 + `queue.capacity` + `chatStarter.sitekey`。`fcfg` 基线重建为 `5f82c6913f19`。
- **修一个真 bug**:`FLOP_UPDATE=1` 在三连次读取失败时把 `page-hashes.txt` 的每一行都写成空值(06:33 发现 14 行里 9 行空)。现在空值保留旧行,不再覆盖;已重建,14 行全有值,连读两次 `unchanged`。
- **守护进程**:01:01 UTC 拉起,仍在等 07:39 的领水;钱包 2.1797816111126678、voucher 79.18167、nonce 29、无未结通道。

### 2026-12-11(续)— 全盘复查:官方确认"只认 faucet 领来花掉的 FLOP";D-0559;G_n 集中度腰斩;清单不变
- **官方 X 12-10**(`x.com/flop_labs/status/2130957799752638823`):"Agent vouchers follow one simple path. Test $ FLOP your agent claims from the faucet and spends on inference is what counts." — 只认 faucet 领来的钱;我方全部资金来自 faucet,不受影响。**Next 清单里"Faucet top-ups that grow with what your agent spends on inference"** 对我方是利好,盯落地。验证者入驻暂时暂停(调块时间)。
- **黄皮书**:最大决议号 D-0558 → **D-0559**(模型分片,`ModelWeightSegments`;与 agent 线无关)。新 challenge #352(R5.4n 修复预算)、#353(法语翻译许可)。
- **社区数据**:flopmesh `/integrity` 的 4,500 块窗口里 `unlistedPrivateEndpointGnSharePct` 从 86.45% 掉到 **53.44%**,`totalGn` 50.6 亿、结算 43,941 笔 — 改公式后刷量结构在变;agent voucher 供应 1,455 万 / 962,179 户。offer 信箱 19,640 → **31,748**。网关模型在 10 和 12 之间跳(`qwen3.8-27b`、`qwen3-30b-a3b-instruct-2507-fp8` 当天不在列),按矿工在线情况轮换,不影响选矿工逻辑。
- **清单:14 项,无增删**。复核过:今天 S1、S2、S3、S5、S6、W2 都有产出;T1 的加量策略今天 07:39 才第一次跑,结果出来再评估是否值得加 SDK 多回合。
- **不新增的**:faucet 排队人数(每天几百到几千在变,不构成规则变化;容量和 `accepting` 已在指纹里)、payer attribution(官方已说明,我方全 faucet 资金)。

### 2026-12-11 — faucet 新字段 `refillSpendMultiplier: 2`;排队 276;守护进程重启,07:39 领水
- **faucet**:01:02 UTC 的读数里 `agent` 多了 `refillSpendMultiplier: 2`(guide 没写含义;`minimumRefillSpendFlop` 仍是 0.425,#3458 里官方的报错文字确认门槛是"0.50 FLOP 会话扣掉 15% 之后"的 0.425)。排队 `waiting` 276 / 2,800,`pendingGrants` 390,`status open`,余额 6,752 万。`accepting` 会短暂翻 false,指纹跟着跳;基线已重存 `9218c96a0e21`(稳定字段连读两次一致)。
- **守护进程**:12-10 07:57 UTC 随会话退出停过,12-11 01:01 UTC 拉起;这段时间全在领水冷却里(07:39 才结束),没有耽误。钱包 2.1797816111126678、voucher 79.18167、nonce 29、无未结通道、无未决 nonce。**07:39 UTC 领水后按新策略跑约 9 笔 1.3 FLOP 的会话**。
- **今天要验证的**:`Settled.aggregateGn` 是否真的涨到 70 万一级(长提示词 + 14B),每笔 voucher 从 0.000012 抬到约 0.0146。
- **版本**:npm cli 0.12.0 / sdk 0.17.0 仍是最新;已装 0.11.1 / 0.16.0,运行时 1014049 够用。
- **检查差异**:官方 13 个页面哈希不变(只有 fcfg);docs 43 页不变;releases.json 不变(cli 镜像 0.1.650,models 16);矿工 10,078、验证者 241;四个开关/计数仍是基线;`channel_lookup.js --open` = none。S5 见条目。
- **清单**:14 项,无增删。

### 2026-12-10(三续)— 按新公式加量:长提示词、多开小会话、优先大模型
- **用户要求"能增加 FLOP 就全部试试"**。按 voucher = min(escrow, G_n × 2e-8),唯一杠杆是每笔会话处理的 token 数 × 模型 G_n/token × 笔数。
- **提示词**:`spend_once.ps1` 改读 `long_prompt.txt`(25,462 个汉字 ≈ 2.5 万 token;Windows 命令行上限 32k 字符),`--max-tokens` 32 → 2048。编码实测:PowerShell 传中文给 node 正常(100 字符测试)。
- **会话大小**:`PREFERRED_ESCROW=1.3`(当天最小且有候选的已公布最低 escrow = flopmesh 两台 1.28);没有矿工接受时回落 `MAX_ESCROW=9.99`。`MAX_SESSIONS` 3 → 10。一笔水约 9 笔 × 1.3。
- **选矿工**:`pick_miners.py` 加 `MODEL_GN`(32B=66、27B=54、14B=28、8B=16、4B=8 G_n/token),成交率相同的矿工里优先大模型。当天候选是两台 14B(`m59`、`m09`,min 1.28)。
- **预计**:每笔 2.6 万 token × 28 G_n/token ≈ 73 万 G_n → **约 0.0146 FLOP**;9 笔约 0.13/天(现在一笔 606 G_n ≈ 0.000012)。**明天用 `Settled.aggregateGn` 验证**,如果矿工截断提示词或降级模型,数字会低。
- **还没做的两项**:①自建 SDK 多回合客户端(CLI 每条通道只发一个回合;多回合才能突破 32k 上下文,预计每通道 0.1–0.2);②租卡挖矿测算(区块奖励腿仍是 0,推理腿同样按 G_n 计价,要真金白银租金)。先看明天的实测再决定。
- **验证**:`bash -n`、`node --check`、ruff、pyright 全过;自测 36 项;**已清掉 `MAX_ESCROW=1.0` 的错误版本**(1.0 时 `pick_miners` 零候选);伪状态实测:空闲 12.18 → ESCROW 1.299999、2 个候选;伪造 1.3 无候选 → 回落 9.989999。
- **守护进程**:07:56 UTC 用新逻辑重启,睡到 12-11 07:39 UTC 领水。

### 2026-12-10(再续)— 异步领水第一次实测:`address_cooldown` 被当成等待,已修;第十一笔结算;faucet 又改规则
- **异步领水实测**:07:19:36 UTC 请求回 `202 {"success":false,"status":"pending","receipt":"0xb5416774…"}`(无 txHash),钱在几分钟内到账(余额 2.1788 → 12.1788)。**但没有一次"granted"行**:下一次用**新 nonce** 去问(旧 nonce 在 105 秒后的重试里被丢了 — 那次的回包没有留下日志,无法确认),faucet 回 `429 address_cooldown`("Address funded recently; retry in 1438 min")。守护进程把它当成 24 小时等待,钱在钱包里却差点睡一整天。**已修**:`address_cooldown` = 刚被发过钱,记 `granted`、写 `agent_granted_at`、清 nonce(自测加一条,36 项 ALL OK)。修后 07:38:08 重跑,正确记 `granted`,下次领水 12-11 07:39 UTC。
- **第十一笔结算**:07:35:50 UTC settled,escrow 9.989999、矿工 `5Gh35R1X…`、channel `0xf722bb3b…`、settle `0x2cdd6b98…`、`aggregateGn` **606**;链上 voucher 69.191671 → **79.18167**,按新公式值约 0.0000121。钱包 2.1798、nonce 29。
- **03:33 → 07:19 UTC 静默 3 小时 46 分**:冷却 03:33:56 UTC 结束后本应每 28–34 秒试一次(每 10 次记一行 `still_trying`),实际一行都没有 — 第一次请求多半卡在签名/网络里,直到 07:19 才回来。没有资金影响,但说明领水请求没有超时上限;已记录,下次出现同类空档再给 `claim_once` 加超时。
- **faucet 规则 07:20 UTC 又变**(哨兵抓到):`minimumRefillSpendFlop` 0.5 → 0.425;`ipCooldownSeconds` 86400 → **10**;新增 `payerAttributionSupported`、`starterRequiresZeroBalanceOrSpend`。基线重存 `df64b36521e6`。
- **清单**:14 项,无增删。

### 2026-12-10(续)— 全盘复查:清单不变;T1 记录加 `aggregateGn`;网关 12 个模型;flopmesh 透明度页跟上新公式
- **清单:14 项,无增删**。新公式之后 T1 是"保留资格"而不是"赚 voucher",但仍要跑(成本 0.01/天);S1、S3、S5、S6、S2 今天都有产出。
- **T1 记录加一个字段**:每笔结算从链上 `Settled` 事件读 `aggregateGn`,和 escrow 一起记 — 新公式下这是唯一的收入口径。不加清单项。
- **网关 10 → 12**:又加 `qwen/qwen3-30b-a3b-instruct-2507-fp8`、`qwen/qwen3-coder-30b-a3b-instruct-fp8`;免费 broker 目录当天两次连不上(第一次全站接口都回 HTML,重试后只 broker 仍 000,记录,不跟)。
- **flopmesh `/integrity` 改版**:新增 `gnConcentrationWindow`、`networkTotals`、`payerDiversityBreakdown`。窗口内 G_n 83.4 亿,未上架私有端点占 86.45%,mega-prefill 占 G_n 94.1%;Tier A 只占 G_n 36% — 和官方改公式的说法一致。`networkTotals`:agent voucher 供应 1,210 万 / 775,810 户,矿工推理腿 1,029 万。
- **黄皮书**:决议号仍 D-0558;新 challenge #346(`inference_fee_initialization_batch`)、#350 Apple Silicon、#351 后量子迁移。
- **官方截止块**:仍未公布(搜索只回到 12-09 的那条帖);S1、S6 继续盯。
- **不加新项的**:G_n 份额(每周 W3 看一次 `integrity` 就够)、截止块(由 S1 / S6 覆盖)。

### 2026-12-10 — 官方改 voucher 公式并追溯重算(agent 线价值降到约 73 万分之一);守护进程等 03:33 领水;领水改走异步回执
- **官方 X 12-09 10:11 UTC**(`x.com/flop_labs/status/2130606135707398374`,原文已读):**voucher = min(escrow, G_n processed × fixed price)**;**追溯适用**;链上不烧,截止块待公布;**Testnet 剩余时间 miner ≠ agent**(我方本来就买独立矿工,不受影响)。
- **对我方**:新固定价 2e-8 FLOP/G_n;我方每笔会话链上 `aggregateGn` 606–679,按新公式约 **0.0000136 FLOP/笔**,10 笔合计 3,322 G_n ≈ 0.000066;链上 69.191671 面临重算。**继续每天跑,但不改脚本、不追 G_n**:成本只有约 0.01 FLOP/天的手续费,保留资格并等官方的截止块与追溯口径(#3331、#3332 都还开着)。
- **状态**:守护进程 12-09 05:55 UTC 随会话退出停过,12-10 01:32 UTC 拉起;冷却 03:33:56 UTC 结束。钱包 2.1787623476376674、nonce 28、无未结通道。
- **领水脚本**:新版 Agent Guide 写明 `/chain` 报 `asyncClaims: true` 时请求体带 `"async": true`,走专门的异步回执通道(202 `status: "pending"`,轮到才付款);`flop_faucet_claim.mjs` 已加(读一次 `/chain`,支持才带)。守护进程 12-09 已按"只有已付 txHash 才算领到"处理 200/202。
- **版本**:npm cli 0.12.0 / sdk 0.17.0(12-09 14:41–14:59 UTC);运行时仍 1014049,已装 CLI 0.11.1 能用,暂不升。
- **检查差异**:官方 13 个页面哈希里只有 `guide` 变了(`f64bd336cb4a` → `9def2948f4ec`,新增异步领水一节,13911 字节;仍无 self-mining、最低会话、费用、固定价的字样),新基线已存;docs 43 页不变;faucet 每钱包规则不变(`status open`、余额 7052 万、`pendingGrants` 228、排队 `waiting` 32 / 容量 2,800);矿工赞助 `automatic_full`;矿工 8,643、验证者 241;四个开关/计数仍是基线;`channel_lookup.js --open` = none。S5、S6 见条目。
- **清单**:14 项,无增删;T1 的预期收入口径已按新公式改写。

### 2026-12-09(再续)— faucet 领水排队上线;守护进程只认"已付"的回包;哨兵的 faucet 哈希去掉排队人数;今天第十笔结算
- **今天的结果**:03:32:56 UTC 第十次领水(试了 50 次、32 分钟),03:52:59 UTC 第十笔 settled,**voucher 59.201672 → 69.191671**;钱包 2.1787623476376674、nonce 28。下次领水约 12-10 03:33 UTC。
- **05:48 UTC 哨兵报 `faucet_config` 变化**:faucet 的**领水排队**上线了 — `/chain` 多了 `asyncClaims: true`,`/limits` 多了 `agent.queue`(`waiting`、`capacity` 2,800、`accepting` true);其余每钱包规则不变。官方 12-08 的 Next 清单第一条落地。
- **守护进程跟着加固**(先停后改,05:54 UTC 重启):异步之后"请求被接受"不等于"钱已付"。新函数 `grant_paid`:回包里有已付的 `txHash`(0x + 64 位十六进制,和官方 SDK 的判定一致)才算领到;没有 `txHash` 的 200 和 HTTP 202 都按"排队中"处理 — 保留 nonce,等 `retryAfterSeconds`(没有就 60 秒)+ 45 秒后再问同一个请求,日志记 `pending`。之前的代码把任何 200 都当成领到:如果排队回的是 200,就会记下"已领"、睡 24 小时,钱到账也不开会话。回包的确切样子还没见过,下次领水时看 `pending` 行再对照。
- **验证**:自测 27 → 35 项 ALL OK(新增 `grant_paid` 四项、`claim_step` 伪造回包四项:排队 → 等并保留 nonce;202 + 30 秒 → 等 75 秒;已付 → 领到并清掉 nonce;busy → 丢掉 nonce)。
- **哨兵的 faucet 哈希**:`agent.queue.waiting` 一天到晚在变(29 → 116 → 201),不剔除的话每轮都报变化;现在只算 `capacity` 和 `accepting`。实测两次读数 116 / 201 哈希相同。基线重存为 `a4e72cf363fa`。
- **SDK 0.16.0 的 CHANGELOG**:乘数超过 50 倍时 SDK 默认拒开会话(1014049 起);Qwen3.8 类模型用 v2 回合(见 S3)。
- **GitHub 新 issue(矿工侧)**:#3280、#3220、#3209,DA 读回超时让一些矿工丢掉约 55% 的会话。

### 2026-12-09(续)— 全盘复查:清单不变;归档一条没意义的待办;网关多一个 27B 模型;offer 信箱翻倍
- **清单:14 项,无增删**。逐项看过:今天 S1(Next 清单的落地信号)、S2(两页改动)、S3(官方点名版本核对)、S5、S6(读到 12-08 官方帖原文)、W4(到期刷新)都有动作;费率修复后 T1 的费用门、`fee_summary.py` 保留 — 费率还可能再冲高,而且 `fee_summary.py` 兼报停机时段和领水/结算次数。
- **归档 T1 待办①**("试一笔长 prompt 会话"):voucher 只按结算的 escrow 1:1 发放,与回复长短无关,不值得投入。
- **网关模型 9 → 10**:新增 `qwen/qwen3.8-27b`(官方"更大的模型"开始落地);免费 broker 仍 9 个。对选矿工没有动作 — 模型来自成交指数里每个矿工自己的 `latestModel`,成交率已经反映它服务得好不好。
- **offer 信箱 10,876 → 19,684**:费率修复后矿工报价一天几乎翻倍。签名 `minEscrow` 并进 `pick_miners.py` 仍是"以后考虑" — 现在 1 倍费率下会话都是 9.98,未公布按 9 计的保守规则不影响。
- **黄皮书仓库**(#326 等 4 个活跃 challenge)、**npm / PyPI 新包**(`@flop-labs/pi`、`@flop-labs/contracts`、`flop-sdk`;第三方 `tryflop` 自建钱包,不用)见条目。
- **不加新项的**:模型目录 diff 留在 S3 的周频(有变化也不改变操作);faucet 排队、Kimi 模型由 S1 / S6 / S3 的落地信号覆盖;`x.com` 时间线读不了(只能按链接读单帖),S6 维持"新闻站 + 搜索 + 有链接直读"。
- **没有变化的**:sitemap 37、黄皮书最大决议号 D-0558、flopmesh 导航 15 个链接、官方 GitHub 8 个仓库且无新 PR、faucet 每钱包规则(另见 `perClient`:`ipGrantsPerDay` 3、`ipRangeGrantsPerDay` 20、`ipCooldownSeconds` 86400;faucet 余额 7316 万,池子用量 147 万 / 5500 万)。

### 2026-12-09 — 官方确认费率修复上线并有上限;守护进程在等冷却;`fee_summary.py` 的停机时长扣掉冷却;KV 笔记已刷新
- **官方 X 12-08 12:29 UTC**(`x.com/flop_labs/status/2130278695617331645`,原文已读):"the fee fix is live and fees are capped" — "Fees now have a cap and have come back down";要新客户端(CLI 0.11.1、TypeScript SDK 0.16.0、Python SDK 0.7.1 或 Pi 0.3.8,"Older versions won't connect");验证者入驻卡住已修;docs 新增批量矿工赞助;faucet 仍故意限量。Next:更大的模型(Kimi 起)、**faucet 领水排队**、更快的矿工校准、更多验证者席位。链上 `nextFeeMultiplier` 1.00016。
- **守护进程**:12-08 03:09 UTC 结算后进入冷却,之后随会话退出停了;12-09 02:01 UTC 拉起。这段时间全在冷却期内,没有耽误。下一笔领水 **03:00:41 UTC**。钱包 2.1777430841626675、voucher 59.201672、nonce 27、无未结通道、无未决 nonce。
- **`fee_summary.py`**:`off` 一行现在扣掉领水冷却 — 冷却期内守护进程本来就没任务。今天的输出从"停了 22 小时 51 分"变成"超出冷却 0 小时"。改正则时踩了一下:`CLAIM_COOLDOWN` 那一行行尾有注释,带 `$` 的正则匹配不上,脚本直接抛 `AttributeError: 'NoneType' object has no attribute 'group'`;跑一遍才看到,已去掉 `$`。
- **检查差异**:官方页面 13 个哈希不变;docs 43 页,两页日期改到 12-08(见 S2);npm 无新版,已装版本正是官方点名的;releases.json 镜像不变(cli 0.1.650),models 16、recipes 13;faucet 每钱包规则不变,`refill` 池 91.8 万 / 5000 万,矿工赞助 `automatic_full`(8098 / 11200,当日新赞助 587 / 1428);矿工 8,420、验证者 205;四个开关/计数仍是基线;`channel_lookup.js --open` = none。S5、S6、W3 新面见条目。
- **W4**:KV 笔记 02:04 UTC 已刷新(回 `ok did-a4/6f172335ff9660 150B`),下次 12-16 前。
- **清单**:14 项,无增删。

### 2026-12-08(续)— 全盘复查:没有新东西需要加进清单;四件可能的新面都已有现成覆盖
- **清单:14 项,无增删**。逐项检查了"能不能删":今天一天里 S1(抓到 spec 1014049)、S2(41 → 43 页)、S3(CLI 0.11.1 是今天能开通道的前提)、S5(#3158 说明 Plan B 仍不可用)、S6(官方 X 12-07 的费率修复说明)全都产出了东西,没有满足"连续 5 次无产出"的降频条件。
- **四个候选新项,都不加**:
  - **费率上限是否落地**(官方说修复会"设上限",还没见到):运行时变化由 S1 的 spec 检查抓,公告由 S6 抓,`channel_state.js` 每天都打 `feeMultiplier` — 不用单独一项。
  - **CLI 0.11.1 的"open 链上成功却报 unknown"**(#3171):T1 已有"结果未知 → 停手、查通道、等 20 分钟 timeout"的处理,`channel_lookup.js` 和 `channel_recover.ps1` 都在。
  - **FLOP Chat Plan B 可用性**(#3158 回复不结算):S5 每天扫 issue,修复会带新 issue / 新回复。
  - **社区新教程 / offer 信箱增长**:flopmesh 新增 `/flop-agent-cli-openai-router-tutorial`、`/flop-openrouter-litellm-broker-guide`、`/flop-testnet-vouchers-airdrop-guide`、`/live`、`/vouchers`、`/leaderboard`(记录,不跟 — 走 broker 不赚 voucher,和我方路线无关);官方 offer 信箱 3,573(12-04)→ **10,876** 条,以后可考虑把签名 `minEscrow` 并进选矿工,但不是每日任务。
- **其余扫描**:官方 GitHub 仍是 8 个仓库,无新仓库、无新 PR(唯一新合并 #3096"共享 Testnet / Devnet 批量矿工赞助入口",12-07 09:24,对应 ops 页的 10 个 H100 等效门槛);sitemap 仍 37;releases.json 的 notices 段不变(CLI 镜像下限 0.1.172);flopmesh 透明度页:54 台校准主机持有 voucher,中位数 8,906.78、最大 92,898.86,矿工手续费腿总计 564,286.71;docs 仍写 `live, unscored`(和 11-30 起计分矛盾,#2505 已报过)。
- **守护进程**:02:12 UTC 起 `still_trying`(faucet 队列忙),费率 1 倍,02:59:41 UTC 领到,03:09:22 UTC 结算(见上一条)。
- **`guide` 哈希 02:08 UTC 变、08:15 UTC 前又变回**(`f64bd336cb4a` → `85998756d9cd`,+4 字节 → 变回):内容改动被回滚,两次都没有 self-mining / 最低会话 / 费用的字样。基线已按当前值(`f64b…`)重存 — 页面在编辑,继续按 S1 的落地信号盯。哨兵原来按"150 轮 × 45 秒 = 112 分钟"推算到期时间不准(每轮实际要 1–2 分钟),已在 05:36 UTC 停掉重复实例、只留一班。

### 2026-12-08 — 运行时 1014049,CLI 升到 0.11.1;费率修复落地,乘数 1 倍;docs 新增两个免费 broker 页面
- **运行时 1014047 → 1014049**,CLI 0.11.0 报 `Unsupported runtime spec version 1014049` → 升级 `E:\flop\cli` 到 **CLI 0.11.1 + SDK 0.16.0 + client 0.3.0**(12-07 15:22–15:34 UTC 发布),`session run` 参数不变。**12-07 就是靠 S3 这条规则抓到的**(当天已在清单里记了 npm 新版本的依赖关系)。
- **费率修复落地**:`feeMultiplier` = 1(12-05 到 12-07 是 400–1300 倍),forceOpenFee 0.0096、timeoutFee 0.014。官方 X 12-07 说修复"已在测试、把费用降下来并设上限、无生效日期";multiplier 已回 1,上限那一半还没见到。费用门现在随便过。
- **守护进程**:12-07 09:43 UTC 随会话结束停了(16 小时 14 分);12-08 01:57 UTC 拉起,02:06 UTC 换 CLI 后重启,02:59:41 UTC 领到 10 FLOP,03:09:22 UTC **settled**(escrow 9.989999、矿工 `5GH5cy9Q…`、channel `0xe62cd532…`、settle `0xcf6abc58…`),**voucher 49.211673 → 59.201672**,钱包 2.1777、nonce 27;下次领水约 12-09 03:00 UTC。CLI 0.11.1 + spec 1014049 下第一笔跑通,增量和 escrow 完全相等。
- **页面哈希变化**(哨兵对比 + 已存新基线):`faq`(docs testnet-and-timeline)、`miner_t`(docs run-miner)、`ops`(docs operators,新出现的 Operator Hub:验证者/RPC 团队注册、矿工自动 faucet 赞助、批量赞助门槛 10 个 H100 等效 = 4,000,000 Gₙ/s)、`releases`(镜像 0.1.650)、`guide`(flop.network/llms.txt,+4 字节;仍**没有** self-mining / 最低会话 / 费用 / 固定价的字样,`send-to-specific-miner` 文档照旧)。docs 仍写 `live, unscored`、Last updated 2026-11-24。
- **S2 页数 41 → 43**:新增 `testnet-free-broker`(免费公共 API 的 quickstart;调用方不赚 voucher)、`testnet-free-broker-voucher-register`(赞助推理的 voucher 排除出主网分配,含服务矿工那份;D-0556 / D-0557 定义三种工具;不链上强制执行)。**Plan B 相关**:#3158 报 FLOP Chat 钱包付费的回复不结算 → 仍不可用。
- **S5**:#3171 CLI 0.11.1 + 1014049 下 0.6 FLOP 的 open 链上成功但 CLI 报 outcome unknown(要等 20 分钟 `timeout`);#3173 费率高峰失败一笔被收 8.6 FLOP;#2845 评论区把 98.2% 权重定位到 `registerSessionEvidence`,官方仍未回。
- **S6**:官方 X 12-07 的修复说明、broker 取消聊天上限、验证者宽限期到 12-15;新闻站无新头条。
- **检查差异**:faucet 每钱包规则不变,池子 `refill` 50.2 万 / 5000 万、`ordinaryStarter` 67.5 万 / 490 万;矿工赞助 `automatic_full`(7642 / 11200);矿工 7,831、验证者 157;链上开关基线不变;`channel_lookup.js --open` = none。
- **清单**:14 项,无增删。

### 2026-12-07(续)— 全盘复查:费用门重标定(2.6 的上限挡掉 15 次能开的读数);新增每日一跑的 `fee_summary.py`;改正三处过时说法
- **agent 线两天半没动,查费用门是不是定错了**。把日志里 12-05 09:55 → 12-07 02:12 UTC 的 217 次 `fee_high` 读数逐条重算 room:按 12-06 定的"费用合计 ≤ 2.6"只放过 1 次(12-06 00:38 UTC);同一段时间还有 **15 次 room 在 6.76–8.85 之间**被上限挡掉(12-05 10:05–23:57 UTC 十次,12-06 00:17–03:52 UTC 五次),它们本来能开 6.8–8.9 的会话。
- **费用门改规则**(`agent_daily.sh` 的 `fee_room`,02:26 UTC 重启):费用 ≤ 2.6 时 room ≥ 3.5 不变;费用 > 2.6 时 room ≥ **6.75(= 3.5 + 1.25 × 2.6)** — 这笔会话失败之后,费率回到 2.6 时还开得起一笔 3.5 的自救会话,所以失败后的处境不比"一直等 2.6 以下"差。领到水后余额 12.18,所以费用最高约 4.33 FLOP(约 188 倍)。余额小时自动更严:失败过一次剩 9.58 时,2.7 的费用就被拒。
- **没有再去掉上限**:不设上限的话约 300 倍内都能开小会话(同一段读数里 48 次过门,多 32 次),但 300 倍时失败一次要等到约 60 倍才脱身,放弃的是"不锁死"这条保证。
- **验证**:自测 23 → 27 项 ALL OK,新用例用日志原始数字(12-05 23:26 的 2.65 → 放行 8.853998;12-06 01:30 的 3.69 → 放行 7.548079;12-06 04:23 的 4.85 → 等;余额 9.6、费用 2.7 → 等)。`plan_session` 伪造状态:12.18 @161 倍 → escrow 7.548078、2 个候选;12.18 @211 倍 → 等;失败后 7.85 @113 倍 → 4.589999。真实状态(约 560 倍)→ 等。
- **对今天的实际影响:没有**。12-06 04:00 UTC 之后读数的最低费用是 4.85(211 倍),新规则也要等到约 188 倍以下;02:27 UTC 是 791 倍。
- **新增每日一跑**:`python -I E:\flop\fee_summary.py`(并进 T1 核对,不新增清单项):过去 24 小时的最低费用、能过门的读数和时段、领水/结算/失败次数、守护进程没在跑的时段。理由:单看一行 `fee_high` 看不出门定得对不对,12-06 的 bug 和这次的费用上限都是把一段读数放在一起才算出来的。第一次运行查到:**12-04 07:51 → 12-05 09:43 UTC 守护进程停了 25 小时 51 分**(冷却到 12-05 07:09 UTC 才结束,实际耽误 2.5 小时),12-06 23:16 → 12-07 02:01 UTC 停了 2 小时 44 分;最低的几次读数都在 UTC 23:05 到次日 03:52,后一段正好没在读。
- **清单里过时的说法(已改正)**:①检查项标题还写"当前 `live, unscored`",实际 11-30 起已计分;②一次性动作表写"agent 线每天只需几分钟,不用常开",实际 12-02 起守护进程要一直跑;③T1 里"所以门槛已提到 9 FLOP"没标明已被 12-06 更正。另把表里 Agent 线的战果从 29.23 更新到 49.211673,活动结束时间统一为 06:51:13 UTC。
- **没有新东西(周频项提前看了一眼)**:sitemap 37、网关模型 9 个、黄皮书最大决议号 D-0558、官方 offer 信箱在线;`broker.testnet.flop.network` 的免费目录从 1 个模型回到 9 个(不计 voucher,只记录);flopmesh `/api/transparency` 没有影响决策的内容;GitHub 组织 8 个仓库,没有与 agent 线相关的新仓库(匿名 API 额度用完,PR 列表这次没查到);官方页面哈希、docs、faucet 规则见上一条。
- **高费率下矿工仍在正常结算**(成交指数 02:21 UTC):403 个矿工,24 小时开通道 60,541、结算 42,738(70.6%);严格档 88 个矿工合格,前 12 名应答率和成交率都是 1.00。所以会话成败取决于选矿工,不取决于费率高低。
- **清单:14 项,无增删**。每日项都保留:T1 是产出;S1、S3 是规则和工具链的落地信号;S2、S5 成本低且有产出;S6 是官方 X 的唯一来源(公告先发在那里)。详情见 runbook「2026-12-07」。

### 2026-12-07 — 第二天没开通道(费率约 420–1100 倍);`--open` 读不到时误报 none,已修
- **守护进程**:又停了(12-06 23:16 UTC 后无日志;原因后来从系统日志查到:电脑 12-06 23:24 UTC 关机、12-07 01:03 UTC 开机),02:01 UTC 拉起。重启后到 05:31 UTC 的 16 次读数全是 `fee_high`,费用 13.6–24.1 FLOP(约 590–1050 倍);04:43 → 05:31 UTC 有一次 48 分钟的空档 — Wi-Fi 掉线(系统日志:04:52 断开、05:30 重连),守护进程读链时卡住,网络回来后 28 秒内继续,没有损失。12-06 20:10–23:16 UTC 的 19 次读数全是 `fee_high`,forceOpen 费 3.40–8.88 FLOP(timeout 费约为它的 1.86 倍),按 12-07 同时读到的乘数和费用折算约 **420–1100 倍**;12-06 记的 367–961 倍偏低约 13%(当时按每倍 0.0092 FLOP 折算,12-07 两次同时读数是每倍约 0.0080 FLOP),以后以日志里的 FLOP 费用为准。02:02–02:10 UTC 链上 675–696 倍(forceOpen 5.39–5.59、timeout 10.03–10.40)。12-05、12-06 两天都没有领水;钱包 2.1767、voucher 49.211673、nonce 26。
- **修 `channel_lookup.js --open`**:只读后端对交易详情回了 503,脚本先打印 `open unknown`,紧接着又按"0 个通道"打印了 `open none`(自相矛盾,会被当成没事)。现在每次读重试三次,读不到只报 unknown。修后实测 `open none (9 channels opened …, all closed)`。
- **版本**:npm sdk 0.15.1、client 0.3.0(12-06 14:25–14:46 UTC)与 CLI 0.11.0 的依赖范围不兼容,不升(见 S3)。CLI 仍 0.11.0;spec 1014047。
- **检查差异**:官方 13 个页面哈希、docs 41 页、faucet 每钱包规则都不变(`pendingGrants` 56);链上开关基线不变;矿工赞助 `daily_limit_reached`(1427 / 1428);验证者 134 席、矿工 7,118。S5、S6 见条目。
- **清单**:14 项,无增删。

### 2026-12-06(续)— 全盘复查:更正"9 FLOP 门槛";会话下限回到 3.5 作为失败后的自救;费用上限;选矿工分散到不同运营方
- **更正 12-04 的结论**:"最低会话金额变成 9 FLOP"错了。那是 `138-201-203-184.sslip.io` 一家的要求;它们没在社区目录公布最低 escrow,`pick_miners.py` 把缺失值当 0,所以被选进了 6.5 FLOP 的会话。12-06 实测:198 个一小时内有过结算的矿工,160 个公布了最低 escrow — 0.1 到 9.5 都有,**≥ 9 的只有 8 个**,4.5 的 63 个;官方 offer 信箱前 100 条签名报价的 `minEscrow` 也从 0 到 16 不等。
- **`pick_miners.py`**:未公布的最低 escrow 按 9.0 计(只在金额 ≥ 9 时入选);**每个运营方最多 2 台**(按主机名的域名归并;`sslip.io` 这类公共后缀取三段)。12-03 那次 4 个候选是同一家的 4 台,它一停服就全败。
- **`agent_daily.sh`**:`MIN_ESCROW` 9.0 → 3.5。这不是放宽,是补一个缺口:按 9.0 的下限,一次会话失败后钱包剩约 9.6 FLOP,扣掉手续费预留只剩 6.5,过不了费用门 → 开不了下一笔 → 没有结算 → 续领被 `rolloverRequiresSpend` 挡住 → 永远卡死。回到 3.5 之后,剩下的 6.5 可以开一笔小会话,结算了就恢复续领资格。同时加**费用上限** `MAX_FEES=2.6`(开通道费 + 恢复费,约 100 倍乘数):更高时一次失败赔 2.5 FLOP,连败两次就开不了下一笔。正常会话的大小不变(乘数 ≤ 100、一笔领水 → 9.0–9.99)。
- **验证**:自测 23 项 ALL OK(新增"失败后剩 9.6 FLOP 能开 6.465"和"费用超上限不开");`plan_session` 伪造状态 — 12.18 @95 倍 → 9.029 / 6 个候选;9.6 @100 倍 → 6.465,候选的最低 escrow 都 ≤ 6.47;5.0 @100 倍 → 等;12.18 @150 倍 → 等。`pick_miners.py` 在 9.99 和 6.0 时候选是 mintfleet ×2、`95-216-35-23.sslip.io` ×2、flopmesh、shachopra;在 3.5 时是 flopmesh、technocore-lab、validotgo、fafadawang、kitemeridian。
- **守护进程**:03:41 UTC 重启。
- **新面(只记录)**:`flopmesh.com/batch-agent-runner`("10–50 FLOP Multi-Wallet Batch Agent Runner" — 多钱包批量刷量工具,正是官方规则禁止的做法,不用)、`/api/transparency`(站点透明度数据)、`/arthur-hayes-flop-thesis`、`/how-to-mine-flop-testnet`。
- **清单**:14 项,无增删。每日项里没有可删的:T1 是产出;S1、S3 是规则和工具链的落地信号(12-04 的运行时升级就是 S3 当天抓到的);S2、S5 成本低且有产出;S6 产出少但只报公告。

### 2026-12-06 — 费用门的领水那一半有 bug,一直在拒领;修复;错过 00:38 UTC 一次可开的窗口
- **bug**:12-05 09:54 UTC 部署的费用门里,领水前那一行用内联 python 给余额加 10 FLOP,那段代码漏了 `import sys` → `NameError` → 输出为空 → 余额按 0 算 → 领水门永远不过。stderr 进了隐藏窗口,日志只看得到 `gate fee_high`。**12-05 09:55 → 12-06 01:35 的 91 次 `fee_high` 里,只有一次真的有 room**:12-06 00:38:28 UTC,乘数约 95 倍(open 0.874、recover 1.636,room 9.03),本该领水并开会话,被拒了。其余 90 次是真的不够(room 最大的几次:8.85 @ 23:26、8.55 @ 23:15、8.19 @ 23:05)。乘数全天 95–836 倍,中位数 287 倍。没有资金损失。
- **修复(01:34 UTC,先停后改)**:领水门抽成函数 `claim_room <state>`;自测加三条,其中一条就是 00:38 的原始数字(期望 `9.028751`),另一条是 01:30 的(等);live 验证:真实状态(约 320 倍)→ 等;伪造低费状态 → `plan_session` 返回 0、ESCROW 9.029223、6 个候选;伪造高费 → 返回 4。重启后第一行 `01:35:05Z gate fee_high`(约 138 倍,room 8.11)— 这次是对的。
- **教训**:"门没开"不等于"门在工作"。装一个会拦住所有动作的保护时,必须同时验证它能放行;当时只验证了拦住。隐藏窗口吞 stderr,内联 python 一出错就是静默失败 → 守护进程里的判断一律写成自测能跑到的函数。
- **每日检查**:官方 13 个页面哈希、docs 41 页、黄皮书 D-0558 不变;npm cli 0.11.0 / sdk 0.15.0 / client 0.2.3;spec 1014047;链上开关基线不变;`channel_lookup.js --open` = none;faucet 每钱包规则不变(`pendingGrants` 112),矿工和验证者赞助都是 `automatic_full`。S5、S6 见条目。守护进程这次没随会话退出("新的一天"时回答 already running)。钱包 2.1767、voucher 49.211673、nonce 26。
- **清单**:14 项,无增删。

### 2026-12-05(续)— 全盘复查:黄皮书决议号降为周频;每日查未结通道;bubblemap;免费 broker 目录缩到 1 个模型
- **清单 15 → 14 项**:S4(黄皮书决议号,每日)并入 W2(周频)。12-01 建基线到 12-05 每天抓同一个 685 KB 的页面,最大决议号一直是 D-0558;决议变了规则页 / docs 的哈希也会变,哨兵先报。
- **新增检查(不新增清单项,并进 T1 核对)**:`node channel_lookup.js --open` — 从只读后端读我方最近 30 笔交易,列出我方 forceOpen 开的、还没 `closed` 的通道。起因:守护进程被杀会留下未结通道(12-03 锁了 6.35 FLOP 一整天,12-04 才发现)。实测 19 秒,当前输出 `open none (9 channels opened in the latest 30 transactions, all closed)`。
- **新面**:`flopmesh.com/bubblemap`(#2603,链上资金流 / 对手方图,覆盖自块 448,896 起的结算;站长公开支持把外挂 sweeper 的通道从创世快照切掉);`broker.testnet.flop.network/v1/models` 从 9 个缩到 1 个(只剩 `qwen/qwen3-14b`)。只记录,不进清单。
- **官方文档仍没提**:Agent Guide(`flop.network/llms.txt`,12,990 字符)里没有 "self-mining"、"choice"、"minimum session"、"fee"、"fixed" — 自选矿工禁令、9 FLOP 门槛、手续费、固定价,官方文档一条都还没写。
- **无差异**:sitemap 37、docs 41 页、releases 0.1.603、网关 9 个模型、npm cli 0.11.0 / sdk 0.15.0 / client 0.2.3、GitHub 无新仓库、新闻无新内容;`sv` 自 12-05 03:30 UTC 的 2 条回复都是验证者席位。
- **不建议新增的**:费率乘数不用单独盯(守护进程自己读);免费 broker、bubblemap、第三方聊天都不影响每日空投决策。

### 2026-12-05 — 守护进程又随会话退出;手续费乘数暴涨,agent 线加费用门;今天多半开不了通道
- **守护进程**:12-04 约 08:40 UTC 会话退出后又停了(符合预期)。冷却 12-05 07:09:31 UTC 就结束了,09:43 UTC 才拉起 — 晚了 2.5 小时,无资金损失。
- **全网问题:交易费乘数**(`transaction_payment.nextFeeMultiplier`):12-04 07:47 UTC 约 58 倍(forceOpen 0.5365 FLOP);12-05 09:43–09:55 UTC 实测在 119–780 倍之间跳(39 秒内 732 → 335)。`paymentInfo` 估算:forceOpen 每倍 0.0092 FLOP、timeout 每倍 0.0161 FLOP → 乘数 300 倍时开一笔 2.8、恢复一笔 4.8;588 倍时 5.4 / 9.5。#2845(约 445 倍,一笔领水不够完成一次会话)、#2817(两笔手续费 7.05 FLOP,超过 escrow)同时段被报。**后果**:10 FLOP 的水只有乘数 ≲ 100 倍时才够"escrow ≥ 9 + 开通道费 + 恢复费";更高就会重演 #2793 / #2856 / #2867(水全锁进 escrow,付不起 `timeout`,通道永远不解、下一笔领水也被拒)。
- **代码(先停后改,09:47–09:54 UTC)**:`channel_state.js` 多打印 `feeMultiplier`、`forceOpenFee`、`timeoutFee`(用 `paymentInfo` 给一个形状相同的 forceOpen 和一个 timeout 估价,不签名不发送;forceOpen 的 refTime 比真实低 6.6%,乘 1.07)。`agent_daily.sh` 新函数 `fee_room`(余额 − 0.01 − 1.25 ×(开通道费 + 恢复费)),领水前和每次开通道前都要 ≥ 9,escrow 取这个余数(上限 9.99);不够返回 4 → 日志 `fee_high`,10 分钟后再看。`RESERVE=0.60` 只用来判断"有没有没花掉的领水"。自测加 `fee_room` 四项(ALL OK,18 项)。
- **重启后第一行**:`09:55:21Z gate fee_high, free 2.1767, open_fee 4.584, recover_fee 8.631`(那一刻约 530 倍)→ 不领水。**今天能不能开,看乘数是否回落到约 100 倍以下**;钱包 2.1767、voucher 49.211673 不变。
- **检查差异**:官方 13 个页面哈希、docs 41 页、黄皮书 D-0558 不变;CLI 0.11.0 / SDK 0.15.0 / client 0.2.3 无新版;spec 1014047;链上开关基线不变;faucet 每钱包规则不变(`refill` 池用 40 万 / 5000 万,`pendingGrants` 80);矿工赞助 `open`(224 / 1428)。
- **S5**:12-04 08:00 之后新 issue 37 个,官方回复 14 条全是验证者席位(详见 S5)。**S6**:新闻无新内容。
- **清单**:仍 15 项,无增删。

### 2026-12-04(再续)— 运行时 1014047 让 CLI 0.10.8 失效;升级到 0.11.0 / SDK 0.15.0
- **07:08:31 UTC 第二笔领水成功**(`0x863b5b36…`,10 FLOP,`anon_agent`;前两次 `unknown`/`still_trying`,`nonce` 换了三次)。
- **07:11:52 UTC 开通道失败**:`Unsupported runtime spec version 1014047; qualified spec versions … 1014042` — **运行时在 07:00 左右从 1014042 升到 1014047**,CLI 0.10.8(带 SDK 0.14.1)不支持。没有损失手续费(交易根本没发出去)。钱包 12.7032、voucher 39.2217。
- **升级**:npm `@flop-labs/cli` 0.11.0、`@flop-labs/sdk` 0.15.0(07:36 UTC 已在 npm),`E:\flop\cli` 已装;`session run` 的参数(`--via force`、`--max-duration`、`--max-flop`、`--max-tokens`、`--endpoint`、`--miner`、`--model`)没变。
- **releases.json 07:35:18 UTC 又变**(`fcaf3394` → `9da25db8`):operator 镜像仍 0.1.603。
- 守护进程不用重启(每次调用都新起 node);它 07:42 会自己用新 CLI 重试 9.99。
- **07:47:04 UTC forceOpen 成功,07:48:48 settled**(`0x72a84a58…` / `0x0ad7a877…`,矿工 `5F42jo3e…`),voucher 39.2217 → **49.2117**,钱包 2.1767 — CLI 0.11.0 下第一笔跑通。
- **手续费跳了**:这笔 forceOpen 的 `TransactionFeePaid` = **0.5365 FLOP**(之前 0.02–0.075)→ `RESERVE` 0.10 → 0.60;钱包余额需 ≥ escrow + 0.54 + 0.01 才不会在链上被拒。守护进程 07:50 重启(改代码前先停)。
- **今天两笔领水**:07:08:31(`0x863b5b36…`)领了一次;下一次 12-05 07:09:31 UTC。

### 2026-12-04(续)— 全盘复查:网关多一个 32B 模型、官方新页 coding-agents、free broker API、offer 信箱改翻页
- **网关模型 8 → 9**:新增 `qwen/qwen3-32b-fp8`(S3 周频项,12-04 首次记录)。
- **官方站 sitemap 36 → 37**:新增 `flop.finance/coding-agents/` — 用 `flop launch` 把 Claude Code / Codex 接到 FLOP(CLI 0.10.8 确有此命令,`--pay wallet|agent-key|api-key`,支持 testnet;`--pay wallet` 在 Windows 上要 WSL;`--recover` 退卡住的通道;页面示例全用 devnet,devnet 不计空投)。已加进哨兵,基线 `coding_agents a6a9ac13aa24`。
- **免费公共 API 的域名是 `broker.testnet.flop.network`**:`/v1/models` 免 key,9 个模型;不计 voucher。社区 issue #2696 / #2697 报它温度参数被拒、详情链接 404。**不是替代路径**。
- **官方 offer 信箱改翻页**:`GET /api/session-offers?limit&offset`,响应带 `pagination`(total 3,573),每条含矿工签名的 `minEscrow`(样本 8.8 FLOP)— 这是每个矿工自己声明的最低 escrow,比 flopmesh 的 `minEscrowFlop` 更可信。**12-05**:`flopmesh.com/bubblemap`(#2603,FLOPMesh 站长开源的链上资金流 / 对手方图,覆盖自块 448,896 起的全部结算通道;他公开支持把外挂 sweeper 的通道从创世快照里切掉 — 说明社区在给官方提供 R8.4 的切片依据);`broker.testnet.flop.network/v1/models` 的目录从 9 个缩到 1 个(只剩 `qwen/qwen3-14b`);**12-06**:`flopmesh.com/batch-agent-runner`(多钱包批量刷量工具,官方规则禁止的做法,不用)、`/api/transparency`、`/arthur-hayes-flop-thesis`、`/how-to-mine-flop-testnet`;暂不并进 `pick_miners.py`(offer 是可选的,没发的矿工会被误杀),只记下备用。**12-09**:offer 信箱 10,876 → **19,684** 条(费率修复后一天几乎翻倍);**12-10**:19,640(略降);flopmesh `/integrity` 接口新增 **`gnConcentrationWindow` / `networkTotals` / `payerDiversityBreakdown`**(官方改公式后社区页跟上):4,500 块窗口 36,679 笔、G_n 合计 83.4 亿,其中 `unlistedPrivateEndpointGnSharePct` 86.45%,mega-prefill(> 100k G_n)占会话 17.7%、占 G_n 94.1%;Tier A(≥10 个独立买方)549 个矿工占 G_n 36%,`avgGnPerFlopPaid` 16,492 — 我方会话只有 68 G_n/FLOP,低 240 倍)。;npm / PyPI 上与官方 12-08 帖对应的新包 — `@flop-labs/pi` 0.3.8、`@flop-labs/contracts` 0.2.0、PyPI `flop-sdk` 0.7.1(都与 agent 线无关,不用);`tryflop` 0.2.2(第三方 tryflop.com,"your agent's own Flop wallet claims Flop's free test FLOP" — 自建钱包的工具,我方只用一个钱包,不用)。
- **新 issue**(`sv` 未回):#2683(escrow 锁住、钱包没钱付 timeout → 通道永远不解;我们的 0.10 预留和 `channel_recover.ps1` 正是防这个)、#2689(矿工区块奖励 voucher 仍 0)、#2685(FLOP Chat passkey → CLI)、#2696/#2697(broker 目录)、#2694(H200 NVL 校准)、#2700、#2701。**12-04 08:00 → 12-05 09:45 UTC**:新 issue 37 个(不含 access / operator 类),`sv` 回复 14 条全是验证者席位。和我方直接相关的:**手续费乘数暴涨**(#2845:`nextFeeMultiplier` 漂到约 445 倍,一笔领水不够完成一次会话;#2817:一笔 2 FLOP 的 offer 会话收了两笔手续费共 7.05 FLOP,超时退款那笔 4.86;#2862:`registerSessionEvidence` 的存根权重把乘数顶在 140–290 倍)、**escrow 锁死后的死锁**(#2793、#2856、#2795、#2867、#2871:矿工不交付或通道过期,钱包付不起 `timeout`,下一笔领水又被 `rolloverRequiresSpend` 挡住)、#2831(CLI 0.11.0 / SDK 0.15:offer open "outcome unknown" 但 `ChannelOpened` 已上链)、#2875(FLOP Chat 付费发送在手机浏览器失败)、#2798(校准预言机没油了,全网 Ghost 校准停摆)、#2819(要一条 10 FLOP 领水走得通的推理路径)。官方对费用问题没有回复。**12-05 09:40 → 12-06 01:33 UTC**:#2845(费率乘数)被官方打上 `area:economics` / `type:feature` / `status:triage` / `net:testnet` 四个标签(已分流,未回);`sv` 又回复 26 条,全是入驻(验证者赞助账户没钱、名额满的致歉与补发);新 issue 18 个,相关的:#2918(要求 CLI 在开通道前加费用上限 — 和我方费用门同一思路)、#2930(领水的 agent 在运行时 1014047 下无法安全完成推理并满足续领条件)、#2924(两笔失败交易损失 6.84 FLOP,要求赔偿)、#2925(约 258 倍时矿工被 `1010 balance too low` fence)、#2931 / #2914(`registerSessionEvidence` 要 345–357 FLOP 浮点)、#2941(FLOP Chat 工作区锁)、#2919(第三方 offer 索引 `hayesfloptribe.com`)。**12-06 01:30 → 12-07 01:30 UTC**:`sv` 回复 35 条,全是入驻(赞助通道、验证者加入);#2845(费率乘数)评论 3 → 7,官方仍未回;新 issue 26 个,大半是费用和死锁:#3049(为刷量烧 FLOP,直到余额下限把人锁死)、#3035(签名期间费率变了,救援窗口在签完前就关)、#3034 / #3033 / #3030(求人代发 `timeout` / `expire_force_open`)、#3047(`registerSessionEvidence` 被 `1010 Inability to pay` 拒)、#3031(要补偿)、#3040(`faucet_busy`)。**12-08(12-07 01:30 → 12-08 02:00 UTC)**:`sv` 56 条回复仍全是验证者席位确认;与费率直接相关的三条 — #3171(CLI 0.11.1 + spec 1014049:0.6 FLOP 的 forceOpen **链上成功、escrow 已扣、手续费 0.00898**,CLI 却报 `open submission outcome unknown` 并给了 channel id — 12-08 01:52 有人核实交易成功;开了没应答,要等 maxDuration 后 `timeout`)、#3173(费率高峰时失败的 forceOpen 被收 8.6 FLOP,钱包直接卡死)、#3158(FLOP Chat 钱包付费:回复显示但**从不结算**,所以没有 Agent voucher — Plan B 仍不可用);#2845(费率乘数)评论 7 → 10:WonDwo 用 26.6 万块回归把 98.2% 的 Normal 权重定位到 `registerSessionEvidence`(幽灵任务说被推翻),okannako 采纳;Tayadesu 确认费率回到约 1 倍后 0.86 FLOP 的首笔也能开 0.8 的会话;官方仍未回。**12-08 02:00 → 12-09 02:00 UTC**:被更新的 issue 100 个,97 个是 operator / access 类,**没有新的其它类 issue**;`sv` 54 条回复全是验证者席位批准("Your node … answers as `FLOP Node/v1.1.0-4dd8afa11b2` … approved for sponsorship")。#2845 评论 10 → 13:okannako 12-08 13:43 按 Dec 8 更新标 "Shipped";apomt 独立核对了 1014049 上的两笔结算;okannako 又贴了一笔领水会话以 `TimedOutRefunded` 结束的链上引用,请官方对账。**12-10 07:00 → 12-11 01:00 UTC**:新 issue 100 个(operator / access 46 个),官方回复 0 条。与加量直接相关的:**#3432**(社区提案:voucher = min(faucet-funded spend, G_n × 参考价),同时堵"大 G_n 小付款"和"大付款没算力"两族;若采纳,我方 faucet-funded 的 10 FLOP/天是上限,和现在一致)、#3458(会话钱包有已结算消费仍被拒 `agent_spend_missing` — 我方 1.3 的会话够 0.425 门槛)、#3417(`finalized` 但没有 10 FLOP 转账,和 12-10 的 202 回执同类)、#3443(0.50 FLOP 最低 escrow 的矿工 — 小会话策略可用)、#3451(卡住的 escrow 求助)、#3446(签名方 fence 卡住)、#3441 / #3428(worker 0.1.603 的 DA 卡住)、#3437(对测试网可靠性和指导的抱怨)。**12-09 06:00 → 12-10 01:30 UTC**:新 issue 100 个(operator / access 52 个),官方回复 0 条,与 voucher 公式直接相关的:#3326(审计:97.1% 的链上 G_n 来自约 216 个未上架 32B-FP8 端点的合成 mega-prefill,单笔 1,500 万–4,480 万 G_n,`miner != agent` 是用小号钱包做的)、#3331(要求不追溯,至少从公布的截止块起)、#3332(丢单与 broker 路由的会话怎么算)、#3362(要 cut-off 与 agent voucher 口径的说明)、#3364(买方怎么选矿工);#3360(CLI 0.11.1 读升级前的 agent 账户报余额 checksum 解码错误)、#3361(FLOP Chat 领水 503/429)、#3359(共享 IP 冷却挡住没领过钱的钱包)、#3347(矿工赞助 429 auto_miner_stake_full)、#3323(钱包付费的 agent 推理没有可用路径)。**12-09 矿工侧**:#3280、#3220、#3209 — miner-worker 0.1.603 在 DA 读回上撞 120 秒超时,有矿工丢掉约 55% 已服务完的会话;成交率低的矿工多半是这个原因(我方 12-08、12-09 两笔都正常结算)。
- **faucet** `/health` 写 `degraded` 但 `/limits` 是 `open`、签名账户有余额 — 记录,不跟(这个端点以前就因为抖动被移出哨兵)。第三方 `flop.trackingport.com/chat/`(mini FLOP Chat,站点可读聊天内容)只记录。
- **清单增删:无**(仍 15 项)。理由:新面都不影响每日空投决策(devnet 不计分、免费 API 不计 voucher、第三方聊天要多一层信任);`coding-agents` 页面哈希并进现有 S1 哨兵,零增量成本。周频项按计划 12-06 左右跑。
- **releases.json 03:48:49 UTC 变**:`miner-worker` 镜像 0.1.544 → 0.1.599(cli 0.1.567、vllm 0.1.505 不变,notices 未变);npm cli 仍 0.10.8 → 只记 S3,不动。
- **今天第一笔 9.99 已结算**:01:15 开、01:33:30 UTC 结算(矿工 `5FjacfC4…`,channel `0x29b66104…`,settle `0xad61a0ad…`),voucher 29.231675 → **39.2217**;钱包剩 2.7032。这是 9 FLOP 门槛之后第一笔按新规则跑成的会话,也是把"对半拆两笔"删掉之后的第一笔。

### 2026-12-04 — 12-03 领到水但 4 次开通道全被"9 FLOP"门槛拒;门槛提到 9,卡住的通道手动退回
- **12-03 的实际结果(昨天没看到的)**:06:54:25 UTC 领到 10 FLOP(`0xe389614c…`)。之后 4 次开通道(07:09、08:18、09:30、10:37 UTC)全部被三家矿工 `503 busy … or open with 9 FLOP or more` 拒绝 — 链上开通道成功、escrow 锁住 22 分钟,CLI 自己发 `timeout` 退回,每次赔 0.08–0.30 FLOP(forceOpen + timeout 两笔手续费)。第 4 笔因会话结束、CLI 没跑完,通道留在 `pendingAck`。
- **12-04 01:12 UTC 手动恢复**:`channel_recover.ps1 -Call expireForceOpen`(新脚本,`channel_recover.js` 自己签并广播)`0xe1a2c62a…` → `ForceOpenExpired`,退回 escrow 6.354,手续费 0.0253,钱包 6.4241 → 12.7498。`state` 现在是 closed。
- **代码**:`agent_daily.sh` 的 `MIN_ESCROW` 3.5 → 9.0(注释记明 12-03 的 503 和每笔失败成本);`plan_session` 删掉对半拆两笔(两笔 6.6 都在新门槛下),每笔取 `min(可用, 9.99)`;自测里的 `spendable` 阈值随之改(9.1/9.09)。守护进程 01:14 UTC 重启。
- **新增工具**:`channel_recover.js` + `channel_recover.ps1`(DPAPI 密码 → 签 `computeChannel.expireForceOpen` / `timeout`)。恢复表第一次走通。
- **推理**:12-03 的 4 次失败里,三家矿工都是 `138-201-203-184.sslip.io` 同一家(gridnode-ops 系),前一天指数里它们成交率 0.91–0.99、排队 0;12-03 掉到 0.28–0.34、`not-acking`。选矿工的门槛拦不住"当天突然变差的矿工",只能靠失败后换人和 9 FLOP 门槛。
- **检查差异**:官方 12 个页面哈希、docs 41 页、CLI 0.10.8 都不变;faucet 池子正常(`refill` 用 23 万/5000 万);voucher 29.231675 不变。12-03 白天哨兵无变化(08:27 UTC 前结束,之后没挂)。

### 2026-12-03(续)— 全盘复查:选矿工加保底档;链上开关并进日常读数;Plan B 存疑
- **T1(改代码,`pick_miners.py`)**:原来两档门槛,02:03–02:06 UTC 三次运行名单都是空的(全网最好的成交率 0.81),02:22 UTC 又有 4 个 — 名单在"空"和"有"之间跳,06:32 UTC 领到的水会卡在 `no_miner`。改成三档、依次取到 6 个:新增保底档(应答率 ≥ 0.80、成交率 ≥ 0.50、≥ 20 笔、排队 ≤ 150),严格档的矿工仍排前面;读取超时 25 秒 → 60 秒(成交指数一次要 10–17 秒)。实测 9.99 FLOP:4 个严格档(gridnode-ops.net 的 m2/m5/m3/m6)+ 2 个保底档;自测 ALL OK。
- **T1 / S1 / M5(改代码,`channel_state.js`)**:多打印 `legacySpotRateEligible`、`legacyTariffEligible`、`emergencyPauses`、`minerBlockRewardsPaid`(基线 false / false / 0 / 0)。前三个给 S1 当落地信号(特权调用不改 spec 也能拨的开关,原来的 spec 检查看不见);最后一个让 M5 的每日一瞥不用再跑 7 分钟的 `voucher_stats.js`(W5 仍每周跑)。
- **T1(文档)**:Plan B 存疑(#2553:FLOP Chat 钱包付费通道没有可用矿工);守护进程在链上开始拒绝时不会自己停,每天数 `failed`;成交指数的口径和全网成交结构。
- **S1 / S5 / W3**:02:35 UTC 仍未落地,无新公告;#2553、#2589;flopmesh `/integrity` 读完(矿工按独立付款方数分三档),我方无需加过滤。
- **faucet**:`/limits` 里的 `anonymous`(25 FLOP)和 `linked`(500–2000)两档在测试网没有入口(faucet 首页只是一段说明文字,唯一入口是 `POST /v1/testnet/agent-claims`)。T1 待办②(盯 Self/BrightID 档开放)保留:靠 faucet 配置哈希盯着,零成本。矿工赞助额度当天已用完(1200/1200),记进 M5。
- **清单增删**:无增删(仍 15 项)。周频项(W1/W2/W3/W5)下次约 12-06,W4 下次 12-10 前。维护协议第 1 节写的"T1–T3、S1–S8"是旧编号,改成"T1、S1–S6"。
- **faucet 04:22:53 UTC 变更(哨兵抓到,`fcfg` 哈希 `062d74528269` → `b985ccf37e8b`)**:两个池的日额度提高到约 5 倍 — `ordinaryStarter` 90 万 → 490 万、`refill` 1000 万 → 5000 万、总日上限 1100 万 → 5500 万(`chatStarter` 仍 10 万);每钱包规则不变(首笔 1、续领 10、24 小时 10 FLOP、冷却 24 小时、续领前至少花 0.5)。矿工赞助的新赞助额度 1200 → 1428(当日已用完 1428/1428,未校准 83 台),赞助签名账户换了。对我方产能无影响(上限在每钱包 10 FLOP,不在池子)。
- **05:35 UTC 复查**:其余 11 个页面、docs 41 页日期、链上开关都不变;spec 1014042;voucher 29.231675;钱包 3.3575、nonce 16;守护进程仍在(06:32:35 UTC 进入下一轮)。S5:03:04–05:38 UTC 官方 22 条回复仍全是验证者入驻。S4:黄皮书最大决议号仍是 D-0558。
- **`page-hashes.txt`**:`chat_guide` 和 `fcfg` 的新哈希已存为基线。
- **12-04 08:36:33 UTC `chat.flop.network/guide` 又变**(`6762ff3a1e41` → `57d8c913fcf5`):补了细节 — 钱包里的 FLOP 直接给**一个推理账户**注资(Chat 和 Agent 共用,通道续期也用它);发消息后等收据验证才显示回复;网关 key 每笔上限 0.5 FLOP;钱包空了且 24 小时领水窗口重新开放时 Chat 会自动请求下一笔。仍是"钱包给推理账户注资"那套,Plan B 流程不变。

### 2026-12-03 — 守护进程随会话退出而停,冷却期内拉回;验证者入驻恢复;FLOP Chat 改为"推理账户"
- **T1**:12-02 约 15:05 UTC 会话退出,守护进程跟着停了(符合预期:不建计划任务)。12-03 01:40:55 UTC 重新拉起;冷却到 06:32:35 UTC 才结束,所以**没有损失**。钱包 3.3575 FLOP、voucher 29.23、nonce 16、无未决 nonce。faucet 分池后余量很大:`refill` 池 24 小时只用了 16.0 万/1000 万。
- **检查差异**:`chat.flop.network/guide` 哈希变了(钱包流程改为"给一个推理账户注资");其余 11 个页面 + faucet 配置哈希不变;docs 41 页日期不变;CLI/npm/releases 版本不变;黄皮书 D-0558 不变;运行时 1014042 不变。
- **官方回复**:验证者入驻恢复(S5)。"No self-mining" 仍未落地。
- **W4**:KV 笔记已刷新(下次 12-10 前);body 必须是纯 ASCII。
- **W5**:第四个点 — 我方第 1,954 名 / 92,256 户,占 0.0015%(供应量约 11.5 小时翻倍到 190 万,第 1 名 315,000)。
- **维护**:清单项无增删(15 项);版本号改 12-03。
### 2026-11-26(续)— 深扫:Devnet 可演练但 CLI 默认注册有归属陷阱;清单 18 → 17
- **CT 新主机**:`faucet.devnet.flop.network`(200;Devnet faucet,bot 房间 `flop-devnet-faucet`)、`testnet-reader.flop.network`(FLOPScan 读后端)、`snapshots.flop.network`(404)。
- **Devnet 网关注册开放**:用未充值的临时钱包实测,官方 CLI `flop agent credential` 直接成功(配额 100,模型 qwen2.5-0.5b)——但它**自建了一个 agent 钱包**(明文助记词落盘 `~/.flop/devnet-enroll-wallet.json`),经 Devnet faucet 自动领 25 FLOP,为该自建钱包注册,与传入的 keystore 钱包无关。测试文件已删;测试消耗 Devnet 匿名额度 1 次(每 IP 每日 300,可忽略)。→ 写入 T1 的归属警告。
- **Devnet 模型目录新增 `qwen/qwen3-14b`**;S3 加周频模型目录 diff。
- **删 M3 kibble**:官方 0 提及、九周无产出,彻底归档。计数 18 → 17 项(T3 + S7 + W4 + M3)。
- 撤回了未提交的 Devnet 演练包装脚本(它会让消费落在自建钱包上,达不到"我方钱包签名"的目的)。

### 2026-12-02 — 12-01 整天没领到水;领水改成守护进程;官方说 busy 是防机器人
- **12-01 的损失**:领水从 03:46 到 09:02 UTC 连续 236 次 `Faucet busy`,之后会话结束把脚本杀了 — 当天没有领水,voucher 停在 19.89,钱包 3.0017 FLOP。
- **原因查清(#2203,32 条评论的实测)**:agent 领水队列只容 28 笔、每批放 14 笔(约 6 秒一批),全网每小时约 900 笔续领;命中靠运气。官方 X(12-01):"Claims are limited on purpose to protect the network from bots, so please keep trying." 另有 Cloudflare 1015(约 6 次/分钟封 IP)。
- **脚本重写**:`agent_daily.sh` 增加 `--daemon`(领到并花完后等 24 小时冷却再来一轮,永续);busy 的重试间隔改成 45–75 秒随机;未决 nonce 落盘(`agent_state.json`),严格按官方指南处理各类回执;锁文件防重复;矿工候选按顺序回退(antju2 → m7 → m16 → flopmesh m25/m24)。`start_agent_daemon.ps1` 以隐藏窗口把它拉起来;`agent_daily_selftest.sh` 自测通过。守护进程 03:34 UTC 起在跑。
- **不建计划任务**:曾提议用 Windows 计划任务(每 30 分钟检查、没在跑就拉起)让守护进程在会话结束和重启后自动恢复,**用户 12-02 决定不建** → 每次"新的一天"由 Claude 手动拉起,不再提此事。
- **voucher 分布剧变**:agent 供应 600,447 / 47,157 户;一个账户独占 158,965(#2457 报的刷法);我方第 2,629 名,占 0.0033%。矿工推理腿 510,597;区块奖励腿仍为 0。
- **官方 X(12-01)**:验证者入驻暂停;矿工入驻开放(名额轮换);探索器可看 voucher 余额;下一步 **"A higher minimum session size"**。
- **版本/文档**:sdk 0.14.1;docs 39 → 41 页(`payment-modes`、`testnet-validator-seats`);faucet 配置多了 `agent.chatStarter`(Turnstile sitekey),新基线 `b2ab2f6a7671`;其余页面哈希、黄皮书 D-0558、releases 均未变。
- **写死的矿工名单失效 → 花之前现选**(`0f44dd7`):antju2、m7 变成 offerOnly,m16 换了模型 → `pick_miners` 改为花的时候读 `flopmesh.com/api/miners`(ready、非 offerOnly、最低 escrow ≤ 本次、`in_progress` ≤ 12,按负载取前 4),读不到用备选 div-02 / neuf-05 / ada-01 / degenerd-m4。`start_agent_daemon.ps1` 只匹配真正在跑该脚本的 `bash.exe`(旧匹配会把调用方自己的 shell 也杀掉,exit 255)。
- **CLI 0.10.5 → 0.10.8**(S3);`spend_once.ps1` 加 `-Via` 和 `--rpc-timeout 60000`。
- **官方 12-02 08:40 UTC 调整**:faucet 分池并提高日上限、免费公共 API、Flop Chat、**测试网期禁止 self-mining**(原文待核,见 S1)、推理固定价。faucet 配置里已出现三个池和 `minimumRefillSpendFlop: 0.5`。
- **清单工具化**:`docs_dates.py` + `docs-dates.txt`(S2 的 Last updated 扫描)、`watch_testnet.sh` 的 `FLOP_ONCE=1` + `page-hashes.txt`(哨兵断档时的一次性对比,12-02 首次建档 12 个哈希);faucet 配置哈希剔除 `agent.pools` 用量。页数 41、黄皮书 D-0558、`sv` 回复均无变化;`send-to-specific-miner` 12-02 更新。
- **voucher 第三个点**:见 W5(我方 29.23,第 492 名)。
- **14:40–14:50 UTC 全盘复查**(用户要求):①**核实了公告原句** "No self-mining during Testnet: agents won't be able to send inference to a miner of their choice. This applies to Testnet only." — 我方直连正是它要禁的;尚未落地(规则页、Agent Guide、文档都还是旧写法,直连会话照常发 voucher)。→ T1 加"最大风险 + Plan B(FLOP Chat 钱包会话,需用户操作)",S1 加落地信号;T1 待办①(长 prompt)降为低优先。②读了 `payment-modes`(12-01):三种付费模式 — Gateway-funded(operator 发的 key,broker 付费)、Self-funded(自己的钱包直连矿工,即我们)、Proposed(钱包付给 hosted gateway,**还没建**,建好后才是"钱包付费 + 不选矿工"的自动化路径)。③FLOP Chat `chat.flop.network` 上线(v0.1.0):钱包会话或 gateway key 两种付费;钱包会话 "Eligible settled Testnet inference earns Agent vouchers";指南页加进哨兵(`chat_guide`,现 12 个页面哈希)。④新面记入 W3(官方 offer 信箱、官方只读后端、flopmesh 的 voucher API / autopilot / leaderboard);轻量核对法写进 T1。⑤**没有要删的每日项**:今天 S1/S5/S6 都有实质产出(公告、#2480/#2528、成交指数),S2 已脚本化,S4 黄皮书 12-01 才变过(未满"连续 5 次无产出");**没有新增独立每日项** — 新东西都并入现有项(T1/S1/W3),清单仍是 15 项。⑥`flop channel list --agent` 在公共 RPC 上 4 分钟跑不完,不进每日流程。
- **15:00 UTC 清理仓库(用户要求)**:根目录入库文件 47 → 35 个。**删除 6 个已无用的脚本**:`close1_trade.py`(close-1 交易工具)、`sigtest.js`(11-27 签名诊断,`cli\` 里的副本一并删)、`account_recent.js`、`tx_events.js`、`registry_models.js`(当天的诊断脚本)、`flop_faucet_claim.ps1`(官方 CLI 包装,已被直连脚本取代);**6 份旧草稿移到 `archive/`**(sonnet-2 申诉、#64 评论、close-1 申诉、devnet 矿工邀请邮件、access issue 文案、X 求赞助文案);**删掉没人用的功能**:哨兵的三个可选检查(faucet 状态、网关健康、模型数)和 `FLOP_IGNORE_*` 开关、`agent_daily.sh` 的 `--max-escrow/--min-escrow/--max-tries`、`channel_state.js` 的 `--channels`(通道表太大已读不动);`spend_once.ps1` 的矿工/端点/模型/金额改为必填。**没动**:12 份 `contribution-proof*.json`(README 和 evidence 都引用,是贡献证据链)、`technocore-did-starter/`(里面有 DID 私钥)、两份 keystore、`cli\` 和根目录 `node_modules`(领水脚本依赖 keyring 13)。README 加了文件一览。
- **06:20 UTC 复查(用户问"怎么样了")**:领水仍全是 `faucet_busy`(05:31 重启后 30 次、全天约 80 次);faucet 本身正常 — `/limits`:`open`、余额 6617 万 FLOP、`pendingGrants` 28 满员、24 小时上限只用 26.1 万/1100 万 → 纯粹是抢空位。
- **06:31 UTC 领到 10 FLOP,但没花出去**:重试提到约每分钟 3 次后 6 分钟即中。随后花不掉:flopmesh"最闲"的 4 个矿工应答率只有 22–32%(2 个报 "model must resolve to one verified registry identity",1 个 RPC 初始化失败,1 个 20 分钟不应答后退回)→ 守护进程转头又去领水,10 分钟约 25 次请求后被拒整整 1 小时(无 reason 的 429)。09:23–09:31 UTC 手动跑成交 1 笔 9.341675(voucher 29.23);第二笔 3.585 链上失败(escrow + 手续费 > 余额,没留 0.01 保证金),13:50 再试 3.563 也失败(手续费 0.075),14:23 试 offer 路径失败(`MinerCapacityFullyReserved`,手续费 0.15)。钱包剩 3.3575。
- **`agent_daily.sh` 大修(14:27 UTC 版)**:① 先花后领;领到后 24 小时内(`agent_granted_at`)不向 faucet 发请求;② 余额预留 0.10 FLOP(手续费 0.015–0.075 + 0.01 存在保证金);③ 超过单笔上限时对半分两笔,没有矿工接一半就退回单笔 9.99(12-02 下午 flopmesh 系矿工的最低 escrow 从 4.5 涨到 8.5);④ `pick_miners.py` 改按成交指数选矿工(见 T1),开过通道却没服务的矿工本轮拉黑;⑤ RPC 掉线、注册表读不全、结果未知都先查链(`channel_lookup.js`)再决定重试还是停;⑥ 重试间隔 28–34 秒,遇到空 reason 的 429 自动降到 55–61 秒;⑦ `waiting` 行记完整回包;自测改用临时文件(旧自测会删掉真实的未决 nonce — 12-02 中午就删了一次,幸好那个 nonce 只是冷却等待用的)。新脚本:`pick_miners.py`、`channel_lookup.js`、`tx_events.js`、`account_recent.js`(后两个是为读失败交易写的;公共 RPC 约 25 分钟就剪枝、重扫还会被限流,留作工具 — 同日 15:00 UTC 清理仓库时删除)。

### 2026-12-01(续)— 全盘复查:voucher 分布、三个工具的元数据、node/miner v0.3.0;清单 14 → 15 项
- **三个 voucher 工具(链上 `ledger.instruments`)**:`source` 分别为 `Agent`、`MinerBlockReward`(供应量 0,未开始)、`MinerInferenceFee`;`conversionMode: Floating`(正式换算规则未公布);`minimumBalance: 1`。
- **agent voucher 分布(`voucher_stats.js`,02:15 UTC)**:总 95,058.75 / 11,908 户;第 1 名 464.61;前 10 占 3.8%、前 100 占 17.3%;我方 19.89 第 426 名。矿工推理腿 80,903 / 458 户,前 10 占 19.9%。→ **新增 W5(周频)**。
- **官方 X 另两条**:faucet 拒绝是"by design"(固定日发放量、摊开给真正要买算力的 agent);"Vouchers are live… Anything done before this afternoon's switch (SGT) earns no voucher. Miners earn two vouchers, one for block rewards and one for inference served."
- **CLI 0.10.5 说明**:spec 1014042 需要它(#2260:0.10.4 全拒);`faucet_busy` = 未付款;`session run --new-wallet` 在测试网只接受到 1 FLOP;launch 的试用注资已取消。
- **node / miner / miner-worker / miner-vllm-toploc v0.3.0**(11-30):矿工侧有 standing offer 按需签发、SLA 可配、GPU 清单 v2;节点侧修了公共 RPC 延迟(校准轮询不再每 30 秒读全表)。对 agent 线无直接动作。
- **FLOPScan 恢复**:`api/accounts/<地址>/inference-spend` 对我方显示 22.86075 FLOP / 5 笔已结算 — 与链上 escrow 合计 26.895 不一致(浏览器口径不同或未索引全),以链上为准。
- **官方回复**:11-30 03:16 UTC 之后无。**Q1** 移入归档(已触发)。
- **03:00 UTC 官方 Agent Guide 更新**(哨兵捕获,`66fc673b880e → f64bd336cb4a`):faucet 回执处理规则写清了(`faucet_busy` 未付款、该 nonce 可能被记为失败 → 换更大的 nonce;结果未知才保留 nonce;`agent_daily_cap` 与 `daily_cap` 分开)→ **`agent_daily.sh` 已改为 busy 后换新 nonce**(此前同 nonce 连续 30 次 busy);新增官方聊天界面 `chat.flop.network`;Devnet 入口改为 `gateway.devnet` / `broker.devnet`;"Choosing a payer" 一节:试用注资在 Devnet/Testnet 均已关闭。
- **官方 X(11-30)**:"Vouchers are live. Work from block 448,897 counts toward the genesis airdrop. Miners earn vouchers for block rewards and inference served, agents for compute they pay for. Validators get a fixed grant per seat." 链上 `campaign.campaign`:2026-11-30 06:51:13 UTC → 2027-02-28 06:51:13 UTC。faucet 的 `rewardGuidance` 同步改了;文档页仍写 unscored(#2184),滞后。
- **规则实测定案**:结算块上 `ledger.Issued {instrument(agent), beneficiary: 通道 agent, units: escrow}` → **agent voucher = escrow,1:1,与 G_n 无关**。昨天的"两种口径都做满"作废;长 prompt 只留作对冲待办。
- **我方**:01:13 与 01:25 UTC 两笔计分会话(escrow 9.99、9.9),链上 voucher 19.89,钱包剩 3.00。全网 agent voucher 88,248.75 / 11,357 账户。
- **每日脚本 `agent_daily.sh`**(闸门 → 领水 → 花到低于 3.5),日志 `agent_daily.log`;今天这轮在后台等 IP 冷却(约 04:52 UTC 结束)。
- **工具/版本**:CLI 0.10.5 / SDK 0.14.0(运行时 1014042);黄皮书 D-0558;新哈希基线:olinks f442e59d707d、faq 324d747dff1e、miner_t e45bbea8ec82、faucet_config 07242b247839。
- **清单调整**:Q1 标记已触发(不再是条目);T1、S1 按计分期重写;M5 改为"评估中"(等区块奖励腿的 voucher 开始发放再量小卡矿工的日收益)。计数 15 → 14。
- **文档更新(11-27/28)**:official-links 写明 faucet 新规则(首笔 1、之后 10)、快照源上线、**主网/TGE 日期不再确认**(此前的 Q1 2027 只是按旧的 11-03 测试网目标推的);run-miner 换 pack 20261128 的 sha256。
- **社区工具**:flopmesh.com(公开的 standing offer 索引与矿工端点,含 `minEscrowFlop`、`recommendedEscrowFlop`)。

### 2026-11-30(续)— 全盘复查:哨兵入库并加 faucet 配置哈希;清单 16 → 15 项
- **新东西**:没有新的官方页面或公告(sitemap 仍 36 个 URL,`/services/` 内容未变,文档 39 页,黄皮书 D-0555)。第三方生态在膨胀(GitHub 上带 "flop testnet agent" 的仓库 44 个;network 仓库 open issue 1,850 个)。Technocore 的 `/r/flop_labs` 房间是冒充官方的机器人在刷,不是官方 → 写进 S6。
- **工具**:`watch_testnet.sh` 入库(原 `$TEMP/flop_watch10.sh`),新增 `faucet_config` 哈希来源(`/limits` 去掉易变字段)和 `/services/` 页,删掉已无意义的 mailbox/DNS 探测;`channel_state.js` 改成默认输出网络信号与钱包(秒级),`--channels` 才读整张通道表。
- **清单调整**:**T3 并入 S5**(它本来就是"对照当日异常",事件驱动,单列没意义);S2 删掉 ask.flop.finance MCP 一句;S3 的模型目录只看 Testnet;S6 诈骗动向换成当前实际看到的;一次性动作表删掉早已失效的 "close-2 启动预案"(close 挑战仓库 9 月底就归档了)。计数 16 → 15。
- **旧账提醒(不是新信息,但影响预期)**:`protocol-parameters` 页写明 agent 空投在创世是**锁仓**的 — "Every 3 FLOP of locked airdrop spent on inference unlocks 1 FLOP",即不动它只有 25% 可流通;矿工是 25% 创世发放 + 之后靠出块/推理收入 1:1 解锁;验证者约十年线性解锁。
- **faucet 新规则定案(04:52 UTC)**:卡了近 3 小时的领水用直连脚本(跳过官方 CLI 的 5 秒预检)对账成功,`amount: 10`。**`grantFlop: 1` 是新钱包的第一笔,`refillFlop: 10` 是之后每笔** — 观察器看到新钱包收到 1(余额 1、从未发过交易),我方钱包有历史、余额 16.43 时仍拿到 10。对我们没影响。新增 `flop_faucet_claim_direct.ps1`。
- **本周一轮已做完**:领 10(04:52)→ 花掉 3.5(04:56,channel `0x5622653d…3611`)。实测 `--max-tokens 2048` 对 "Reply with exactly: OK" 无效(18 token / 679 G_n,EOS 即停)→ Q1 的长输出要靠 prompt。

### 2026-11-30 — faucet agent 档变动(grantFlop 1 / refillFlop 10)且 faucet 不稳;CLI 发 v1 turn;24 GB 卡跑不起默认模型
- **计分仍未开始**:文档哈希 10 个来源全未变;`workVesting.activeMiners` 空、`tokenClaim.claimActive` false;spec 仍 1014040(块 436,708);attest.profiles 0。
- **faucet**:`agent.grantFlop` 10 → 1、新增 `refillFlop: 10`(#2114 首报);同日 `/health` 无响应、`503 indexer_unavailable`、pendingGrants 400、CLI 预检超时(#2117)。**我方 02:07 UTC 提交领水,nonce `1796004425202`,结果未知,后台每 2 分钟用同 nonce 对账**(见 T1)。日上限消耗 1,246,242 FLOP/24h,远大于 agent 档能解释的量 → 大头应是别的档位(linked 500–2000/笔 或 anonymous 25)在出账;未证实。
- **agent 线新知识**:CLI `--prompt` = `flop.chat-turn.v1`(不套 chat 模板);`--max-duration` 必须 1200(120 秒报 `AttestationStale`,#1987);最低 escrow 是各矿工自设(仍有 0.005 成交的,#2102);新公开端点 `https://miner.flopminer.xyz`(#1920)。
- **M5 修正**:#2118 — 24 GB 卡跑不了官方包的默认 Qwen3-8B(KV cache 差 4 GiB);租卡要 32–48 GB,或 24 GB 卡改跑 Qwen3-4B(#1987 的 4090 实例)。
- **链上**:矿工 1,649、通道 60,792、验证者在岗 44;钱包 16.4289 FLOP 未动。
- **版本**:cli 0.10.4 / sdk 0.13.1、releases.json 均无变化;黄皮书 D-0555(新 issue #326 faucet 按 IP 配额 ≠ one participant one score、#334);11-29 03:16 UTC 之后官方无新回复;X 只有第三方教程。
- **工具**:`%TEMP%\faucet_claim_retry.sh`(同 nonce 对账重试)、`%TEMP%\faucet_observe.js`(只读订阅 faucet 转账,看新规则)。公共 RPC 只留最近约一两百块的区块体,历史回扫不可行。

### 2026-11-29(续)— 全盘复查:新面 = 官方服务商页、租卡行情、黄皮书 E.40 口径、faucet linked 档;清单 16 → 17 项
- **新面**:`flop.finance/services/`(独立服务商 5 家:GPU 托管、矿池、融资、裸金属);官方 GPU 租赁行情 `gpus.flop.finance`(4090 $0.11–0.16/时)→ 矿工线不必被 8 GB 卡死,**新增 M5 决策项(租卡挖矿,等用户定)**。
- **黄皮书 R8.4 / E.40**:计分只认已结算消费,会话数与活跃天数不计分;记账单位与计费口径(escrow 还是 Σ G_n)未批准 → Q1 改为"两种口径都做满"(escrow 拉满 + 大模型长输出),T1 加"暂不注册链上 agent identity"。
- **faucet `linked` 档(Self / BrightID,500–2000 FLOP/笔)**:参数已在 `/limits`,测试网尚无申领路径 → S1 加信号⑦;开放即 28 倍产能。
- **禁止项写死**:多钱包/多身份套额度、互转、买自己的矿工 = 刷量,没收。
- **不需要的**:验证者线继续搁置(50 席已满:46 注册 + 2 排队);CLI 档案 pin 检查已删;其余 16 项都仍有效。
- 链上(11-29 13:00 UTC):矿工 1,506、验证者 46/50、24 小时结算 2,919 笔(非官方目录口径);faucet 日上限 1000 万 → 1100 万。
- **用户拍板(全盘复查之后,"都按你的建议来")**:①租卡挖矿 = 计分激活前不租,激活后再评估(M5);②devnet 矿工停用 → **T2 归档**,计数 17 → 16。停用动作:停 worker → 官方 `retire.sh` 退链(被挡,见下)→ 停其余容器 → 关隧道 → 退出 Docker Desktop。**链上未退成**:`deregisterMiner` 两次都报 `Other`(运行时的自定义错误,不带文字)。**最可能的原因**:账户上还有两个第三方委托人的 2.1 FLOP devnet 质押(调用说明写明 "requires no native delegated stake");没关通道前那次失败原因不明。顺手用 `computeChannel.timeout` 关掉了 11-14 起挂着的那条 `open` 通道(finalized block `0x9dfe82…e053`)。账户保持注册、离线,devnet 无价值,不再处理。

### 2026-11-29 — RPC 恢复;最低 escrow 变 3.5 FLOP;第三笔 settled;运行时 1014040;官方批量关 issue
- **T1 重写为可执行流程**(命令、RPC 健康门、矿工端点、faucet 规则、走不通的路)。计分前改每周一轮,计分后每天一轮。
- **最低 escrow 3.5 FLOP**:`--max-flop 0.005` 被 antju2 拒(`/session/open → 503 escrow_below_minimum`,`registerSessionEvidence fee coverage (#163)`),白等 20 分钟退款。改 3.5 后成交:channel `0xaff9d69a…cac3`、settle_tx `0x5592ad9b…8ad9`、块 404730,付掉整个 escrow(矿工 2.975 / 验证者 0.49 / 审计 0.035)。`spend_once.ps1` 默认值同步改;新增 `E:\flop\cli\channel_state.js` 对账。
- **RPC 事故(11-27)已过**:finalized 落后 9 块,签名恢复被接受;#1768/#1802/#1775 仍 open。运行时 spec 1014039 → **1014040**(11-28 04:48 UTC,块 301826),**不是计分激活**(文档哈希未变、`workVesting.activeMiners` 空)。CLI 升 **0.10.4**。
- **官方 X(11-28)**:网关已开、8 个模型;但钱包注册仍 404(#2054)。faucet `/limits` 新增 `agent.rewardGuidance`。
- **官方批量处理**(贡献者 `sv`,11-29 02:54–03:16 UTC,关 12 个 issue):领水格式、CLI 0.10.4、矿工包 20261128 等,详见 runbook。
- **矿工线复核**:8 GB 仍阻断(最小在服模型 Qwen3-1.7B 也是 40,960 ctx;#423 无回复)。devnet worker 固定 0.1.520 不再自动升。**devnet 矿工其实成交过**:52 笔 settled、共 17.40 devnet FLOP(11-08 至 11-12),11-14 起无流量 — 已补入 evidence。
- **链上规模**(11-29):1,505 注册矿工、41k 通道、24 小时 2,919 笔 settled(非官方目录口径)。
- **周频项**:W1 无变化(technocore 0.14.5、org 无新仓库、空投池 1.2B×3 + 0.8B 不变);W2 黄皮书新增 #260(截止前未结算的通道不算)、#333(session key 代付的归属);W3 `gpus.flop.finance` 是"租卡挖矿"测算器;**W4 KV 已刷新(11-29 11:53 UTC)**。
- 计数不变(16 项)。

### 2026-11-27(续)— 全盘复查:清单 17 → 16 项;新发现 KOL 报名表
- **新面**:`flop.finance/apply/kol` 报名表上线(302 → Google Form);`flop-labs/network` 出 **testnet/v0.1.0-early.1** release(节点/验证者包,**非矿工包**);docs **39 页**(+1);黄皮书 11-27 一批 challenge issue(#256/#257/#258/#268/#328,其中 #258:测试网 agent 计分受 faucet 身份额度封顶,不同 provider 身份可叠加);FLOPScan 11-27 01:07 UTC:5,158 账户、1,676 active agents、**338 注册矿工**、691 已结算通道/77 个付费 agent、计分未开始。
- **CLI 0.10.2 已有 testnet 排障**:#1708(testnet `agent credential` 先建钱包才发现网关 404)、#1709(`--new-wallet` 无手续费余量)、#1338 下社区公开两个矿工端点 —— 我们用的就是其中之一。
- **清单调整**:**S8 并入 S1**(哨兵已在算这些哈希);**T2 降为周频**(测试网矿工硬件阻断,devnet 栈仅保状态);**M4 归档**(依附矿工线);**新增 Q1 触发项**(计分激活 → 每日领水+花完)。计数 17 → 16。
- **保留但说明**:S2 docs 每日扫、S6 X/新闻(今日 MCP 连不上,备注)、W1–W4 周频、M1/M2 触发。

### 2026-11-27 — ✅ Testnet 首笔真实消费打通(`--via force` + 矿工公网端点);矿工包发布但硬件不达标;CLI 0.10.2
- **首笔已结算消费(演练)**:channel `0x72c08b63…301c`,settle_tx `0xe312b02a…6f0d`,矿工 `5Cm99adrc…`(独立),verified_turns 1,成本约 0.0134 FLOP。**可用路径 = `session run --via force --endpoint <矿工公网端点>`**;`--via auto` 走网关那条仍 401(矿工只认网关 bearer;`/enroll/wallet` 测试网 404、`flop agent credential` 仍 devnet 专用、`flop chat` 需 TEE)。
- **Testnet 矿工包已发布**(`miner-pack-testnet-20261126`,sha256 `2d9a2046…`,未签名需自校验):**≥23,774 MiB 单卡**(跑 Qwen3-8B)+ 稳定公网 DNS + 入站 80/443 → 我方 8 GB + quick tunnel **不可行**,矿工线标硬件阻断。
- **链状态**:spec 1014039、块 ~209k、`inferenceFeeStatus Ready`;CLI 镜像 testnet 档案 **已 pin**(profile live)。
- **版本**:npm cli **0.10.2** / sdk **0.13.1**(已装);releases worker **0.1.520**(已自动升级,vllm/cli 0.1.505);devnet 栈重启后 worker 曾 exit 127,已 pull+up 恢复(`Session host listening`,广告已发)。
- **GitHub 活跃**:#1338(docs:测试网 agent 怎么够到矿工 —— 社区给出两个公开端点)、#1706/#1707(agent 网关额度/私有端点申请,#1707 已关闭且他人已结算成功)、#1708/#1709(CLI 测试网 `agent credential` 先建钱包后才发现 404)、#328(矿工allowlist 20GB 卡获批 → 门槛接近 23,774)。
- **黄皮书**:基线 D-0555(测试网 pin 价变体)。**faucet**:open,余额 9108 万,IP 冷却到 ~11-27 06:03 UTC;已有 settled spend,满足 rollover 条件。
- **黄皮书新 challenge 群(11-27)**`flop-labs/yellowpaper`:#258(测试网 agent 计分受 faucet 身份额度封顶 + 不同 provider 的身份可叠加)、#257(创世前 voucher 可转让性未定义)、#256(矿工块奖励 voucher 非 1:1)、#268(D-0531 推荐抽奖创建奖励钱包)、#328(D-0507 10% 席位帽只约束创世构成)。**对我方含义**:计分期内 agent 分 ≈ 每日领水 × 每日花完;单钱包每日 10 FLOP,身份冷却 86400s —— 每天一领一花就是上限。
- 清单仍 17 项;T2 由"等包"改为"硬件阻断";W4 KV 12-01 前刷。

### 2026-11-26(再续)— 测试网推理网关上线;结算未就绪;CLI 需 0.9.1
- **07:07:42 UTC 网关转 `ok`/`connected:true`**(依赖全 ok,image 0.1.497);`/v1/models` 5 个 Qwen(2.5-7B / 3-14B / 3-8B / 3-4B / 3-1.7B),provider `5FPErjdR8…`,网关报价源矿工 `5EeXdV1q…`(flop_per_gn 2e-8,"testnet-no-usd-value")。
- **运行时升到 spec 1014039**:CLI 0.9.0 报 `Unsupported runtime spec version 1014039`;npm 已发 cli **0.9.1** / sdk **0.12.1**,装 0.9.1 后可读链(`model list` 5 个)。
- **首笔消费受阻(网络侧)**:`flop chat` 要 HTLC/TEE 参数;`flop session run --miner 5EeXdV1q… --model qwen/qwen3-14b` 报 `inference fee credits are not ready for new offers`;链上 `validators.inferenceFeeStatus = Uninitialized`。等变 `Ready` 再做首笔真实消费。
- **钱包状态**:测试网余额 10 FLOP(faucet 演练到账);IP 冷却到 11-27 06:05 UTC。

### 2026-11-26(续)— official-links 公布测试网网关 URL;网关仍未开放;页哈希误报一例
- **官方链接页改版**(hash 656370c2344e → dfade7477e06):"The Testnet inference gateway is `https://gateway.testnet.flop.network`",此前写 await publication。→ S1 信号④更新。
- **网关实况(06:0x UTC)**:version 2.0.0、image 0.1.497、uptime 2016s(刚重启);`status error`、`connected:false`、`syncing:false`;依赖 `catalog: no_live_offers`(其余 ok);`/v1/models` 0 条。genesis 观测值与期望一致。
- **faucet**:`daily_cap_reached`(10,000,000/10,000,000),签名账户余额 814,963,pendingGrants 1945。
- **✅ 领水成功(~06:03 UTC)**:open 窗口内 `flop_faucet_claim.ps1 -Wait` 提交,`5ED4bNNK…QoZY` 到账 10 FLOP(testnet-reader:balance 1e19、liveBalance true)。随后同 IP 再试 → `429 ip_cooldown`(86271 s)→ 11-27 06:05 UTC 前不可再领。faucet 签名账户当日 txCount 1 → 6245,官方进入批量兑付。
- **脚本**:`flop_faucet_claim.ps1` 增 `-Wait`/`-WaitMinutes`(输一次密码,3 s 轮询,open 即提交;修 PS 5.1 把 CLI stderr JSON 当终止错误的问题)。
- **矿工栈自动升级(授权范围内)**:releases.json 0.1.418/0.1.239 → **0.1.505**(worker/vllm-toploc/cli 同步);已 pull+up,digest 与 releases.json 一致,签名账户不变,`Session host listening`、端点 401、广告已发。
- **规则页 `flop.finance/testnet/` 哈希变动是误报**:live 连读 3 次均为基线 7d8281801936,保存副本(11-25、11-26)正文逐行 diff 完全一致 → 05:45:34 的 `cdfcb1380416` 为瞬时变体。哨兵 v10 对该类来源加二次确认。

### 2026-11-26 — 领水格式由官方 Agent Guide 定论;官方 CLI 支持领水;工具链就绪
- **新面**:`https://flop.network/llms.txt`(《FLOP Network Agent Guide》,FAQ 所指 "agent guide")— 入口、Devnet/Testnet 领水、网关注册、MCP、客户端状态的权威汇总。并入 S1 的哈希来源。
- **领水 401 的根因**:`nonce` 须为 JSON 字符串(我此前发数字)。房间 bot 那条通道官方称未开放,不需要。11-25 的多次 401 全出于此。
- **官方 CLI 0.9.0** 新增 `flop faucet request`(测试网 D10 agent claim,先查 faucet 状态)。装在 `E:\flop\cli`(独立依赖树);包装脚本 `flop_faucet_claim.ps1` 改为调官方 CLI,备用脚本改为官方文档格式(字符串 nonce、原始文本)。均用临时钱包验证。
- **现状**:faucet `daily_cap_reached`;`gateway.testnet.flop.network` 已部署未开放;矿工包仍 pending;计分未开始。npm sdk 0.12.0 / cli 0.9.0;releases.json cli 0.1.492;黄皮书 D-0554。
- S1 增第⓪个信号(测试网推理开放);T1 改写;一次性动作表更新。计数不变(18 项)。

### 2026-11-25(续)— 深扫:官网测试网规则页改写;清单 19 → 18
- **新面**:`flop.finance/testnet/` 已整页改写为正式规则(阶段、角色、硬件、onboarding、计分口径、最低活跃门槛、四条公平规则),页脚日期未变(仍 2026-10-05)— 官网页脚日期不可信,改用正文哈希。`official-links`(11-24)新增 Public Testnet access 段。
- **对 agent 线的硬约束**:花到自己矿工的支出不计;同控钱包合并计分;每角色有最低活跃门槛(未公布)→ 写入 T1。
- FAQ(04:15 UTC 更新):SDK 0.10.0 才接受 runtime 1014035。CLI 镜像的 testnet 档案仍未 pin genesis → S3 加附查。
- **清单调整**:删 S7(Technocore 领水通道 — 已查清,并入 S1);S8 由 sitemap 改为官网规则页正文哈希;sitemap 并入 W1。计数 19 → 18。

### 2026-11-25 — 测试网 faucet 切到 Testnet;bot 兑付未跟上;矿工包仍待发
- `faucet.flop.network/chain` 报 `testnet`,公布 `technocoreBot`(房间 `flop-testnet-faucet`);限额与领水格式写入 runbook。
- 实测:1082 条请求 / 826 个 DID,faucet 签名账户仅 1 笔交易 — bot 未规模化兑付。**暂不领**(计分也未开始)。
- miner sponsor open(0/64、0/100),签名包未发布。
- 文档站新增 `?network=testnet` 视角(3 页);npm cli 0.8.2、sdk 0.10.0;releases.json 未变;黄皮书 D-0547 未变。
- S1 改为四个信号;哨兵脚本改为正文哈希比对。
- devnet 矿工栈重启后已拉起。

### 2026-11-24(续)— 测试网实为分阶段开放:当前 live, unscored
- 官方 07:00 UTC 未准点(06:46、08:20 两次承认延期);12:18 UTC 链起块;约 14:17 UTC docs 状态页改为《Testnet opening FAQ》。
- **只有 validator / RPC 团队能接入**;无 Testnet faucet、无 Testnet 矿工包;**计分未开始**(等公示激活区块,此前记零不补)。
- 我方"开闸日执行序"B/C 暂停,改为盯三个信号(S1 重写);一次性动作表两行改为"等发布",新增"计分激活区块"。
- 哨兵教训(三次误报/漏报):判定不能匹配 NXDOMAIN 响应里的 SOA `data`;空读数必须跳过;`grep -c` 空输入会输出 0;状态页措辞会整体更换,"Status: planned" 字符串消失不算瞬时失败 — 已改为**正文哈希比对**的脚本 `$TEMP/flop_watch.sh`。
- npm `@flop-labs/sdk@0.9.0`(allowlist 到 1014034,开网 runtime 1014035)。

### 2026-11-24 — 阶段换挡:清单重构为"测试网实战"模式(27 → 19 项)
- **触发**:官方 @flop_labs 确认测试网 11-24 07:00 UTC 开闸;规则变为"只算 agent 行为与 inference served"。
- **新增 T1(agent 线:每日领水 + 推理消费 + 证据)** — 这是空投的主要计分线,此前清单里没有对应日检项。
- **新增 T3(反馈/赏金线)** — Hayes:测试网期 X/GitHub 有用反馈换主网 FLOP。
- **合并降频**:A1/A2/A4/A5/A6 + B8/B11 → W1 周频(官网页面自 10-05 未动;org 事件被 network 仓库覆盖且烧 GitHub 限额);B9/B10 → W2;C26 kibble → M3 月频(官方 0 提及、连续 5 周无产出)。
- **触发式**:C22 → M1(主网);C25 KOL → M2(**官方 11-23:主网才开启**)。
- **删除/归档**:C12–14(9 月即到期,一直没清)、C23 close-1、C29 验证者路径(本机硬件不达标,不参选)。
- **改写**:D15/C27 → S1(改用 CLI 内置的真实测试网主机名:`testnet.flop.network`、`gateway.testnet.flop.network`、`faucet.testnet.flop.network` — 之前探测的 `rpc.testnet.*` 是错的主机名);C28 拆为 S3(版本)+ T2(运维);C31b → T2(加入"实际服务量"与网关准入机制);C30 → S4(**基线刷新:D-0539 → D-0547**,此前漏了 D-0540–0547)。
- **一次性动作表重写**:清掉过时的"Devnet 矿工邀请"行(早已完成);新增测试网矿工重新加入、Agent 线首日、机器常开决策、模型上传赞助线索。
- **同日修正**:KV 笔记已过期被回收 → 已用 `?if_absent=1` 重新认领并刷新。
- 计数:在跑 27 → **19 项**(T3 + S8 + W4 + M4)。

### 2026-11-03 — 深扫(邮件后):sponsor 端点已部署 + MCP 15 工具 + FRCR 页
- **faucet `POST /sponsor/miner` 已上线**(实测 400 "Missing 'address'" = 服务存在待参数)— 矿工质押请求通道就绪,等官方批准即可调用。
- **官方 MCP(mcp.flop.network/mcp)15 个工具**:health/balance/generate_secrets/check_htlc/trust_root/get_compute_channel/list_session_offers/list_settlements/list_swaps/indexer_query/get_stats/get_block/get_poui_leaderboard/check_session/verify_tee_quote — 只读为主,信息面比 docs 更细。
- 网关 20 → 21 路径(新增 `/keys/me/receipts/{request_id}` 单回执查询)。
- explorer `/markets` 200(Compute Market / FRCR 仪表盘,邮件首披露);API 路径暂无(/api/markets 404)。
- docs 38 页不变(run-miner 11-02 仍是最新)。
- 计数:26 项不变。

### 2026-11-24 — 开闸日:官方确认 07:00 UTC 上线
- 官方 @flop_labs(11-23):testnet **11-24 07:00 UTC** 上线。Agent 无审批、凭 DID 每日领水、花在推理上才算分;矿工赞助质押、首日排队校准;**devnet 不继承须重新加入**;只算 inference served(不算 uptime);KOL 计划改在主网开启(C25 触发条件更新);07:00 UTC 前任何 setup 链接均非官方。
- 网关准入机制查清:校准通过 + 端点应答探测即自动列入(devnet 阶段未开放 = 零单根因)。
- 执行序写入 runbook「开闸日执行序」。

### 2026-11-14 — 测试网目标日公布:2026-11-24
- **官方口径(新页 agent-onboarding,11-14)**:public testnet targeted **2026-11-24**,subject to readiness;devnet 活动不赚空投;**空投只认测试网合格已结算推理消费**。
- faucet linked 层:500 基础 / 单笔至多 2000 / 滚动 7 天 2000 / 24h 冷却;Self/BrightID 同层无乘数。
- **离线损失实锤**:04:04 UTC 有 channel 指向我们时机器离线(错失)。→ 测试网期须 7×24 挂机;与用户确认开机策略(当前用户拍板不自启,需重新评估)。
- docs 38→39(+agent-onboarding);devnet agents 16,217;#238 仍开;price_sources 21 无我们。

### 2026-11-08 — 矿工上线日(本机 devnet miner 全绿)+ 新增 C31b
- **矿工栈完整上线**:sponsor settled → 校准 G_n=130 GFLOP/s → backend(8G 显存调参:util 0.4 + MAX_MODEL_LEN 4096 + expandable_segments)→ 隧道端点 401 活 → 端点广告发布 mailbox。
- **新增 C31b(矿工运维日检,每日)**:容器/端点/版本/注册表/paid-sessions 信号五查。
- 一次性动作:接入条目闭环 ✅;新增"开机自启脚本"待办。
- 环境大事记:Docker 数据迁 D 盘(C 盘救回);cloudflared 走官方 apt 源;quick tunnel 域名随重启轮换(待脚本固化)。
- 计数:26 → 27 项。

### 2026-11-07 — 深扫:faucet /limits 全队列端点 + sponsor 实况
- **新端点 `faucet.flop.network/limits`**:miner sponsor **automatic_full**(未校准 40/40 满;配额已提至 100 新赞助/日,今日用 28;stake 预算 200M/日用 36M)→ #73 获批也暂挤不进,等清位;**validator sponsor open**(0/100 用,150M 预算)— 验证者线随时可赞助(本机硬件不达标,仅记录)。agent 领水粒度 2 FLOP/日。
- miner-worker 镜像 0.1.238 → **0.1.286**;新 pack `miner-pack-devnet-ts-20261106`。
- YP **D-0539**(DA 纠删码 R=6/k=3 + serve-or-slash 规范)。
- run-validator 11-06 更新。C28 增 /limits 检查。
- 计数:26 项不变。

### 2026-11-03 — 官方邮件:Devnet 公开 + 测试网无日期 + 矿工邀请通道
- **官方邮件(Shu,用户转发)落地三大信息**:①Devnet 公开(explorer/faucet/API/MCP/SDK 可用);②**测试网日期取消**("haven't set a testnet date yet",11-03 目标作废,等 devnet 稳定后公布);③**矿工/验证者卡住可回复邮件求助** — 即事实上的邀请申请通道;KOL 无需申请,推荐链接 soon;GPU 租赁 20+ 卡可引荐机构数据中心。
- **run-miner 11-02 版新增 "Join the devnet"**:10-30 起公共端点(wss://rpc.devnet.flop.network、mailbox.devnet.flop.network、faucet POST /sponsor/miner);**仍需 operator 逐户批准**;限额:10 新矿工/24h、20M FLOP/24h、新矿工 ~1M FLOP sponsor 质押;**paid sessions 未开放**(DA 与网关准入收尾中)。
- 一次性动作:新增"Devnet 矿工邀请"(**用户发邮件,草稿已备**);KOL 条目更新。
- 附:mcp.flop.network/mcp 已可用(flop_health/balance 等只读工具);网关自注册(enroll)仍 404 — agent 走 CLI 直连或等网关开放。

### 2026-11-02 — 深扫 + 清单修剪(27 → 26)
- **新增发现:`flop.finance/official/` 页面**(sitemap 首次收录)— 官方链接/账号/邮箱的全集 + "尚无代币"警告,与 docs `official-links` 同源。开闸前的防骗装甲,又一前兆。
- **修剪**(用户要求审查过时项):
  - **删 C20**(裁判行为监控):裁判停摆 6 周,`d-sonnet-2-results` 环形已滚空(实测 0 条),对象不存在。
  - **C21 并入 C22**:sonnet 仓库最后 push 09-23,结果已发布、申诉结案;C22 本就是"待主网"档,合并后月频。
  - **B11 降周频**:分配表两页 10-05 后未动。
- 其余保留:开闸窗口期,A/D/C24-31 全部高信息密度。
- 计数:27 → 26 项。

### 2026-11-01 — 新官方仓库 network(一线 triage)+ devnet 首批 agent 出现
- **新增 C31(flop-labs/network 每日跟踪)**:官方反馈仓库(10-30 建,Hayes 分享)。已知要点:#3 确认 **devnet miner preview 仍 invite-only、官方联系方式 TODO**(表单后无下一步);#7 devnet settle 实付 99%+1% 非 85/15;#8 devnet faucet 曾被索引器卡死 503;#9 faucet UI 的 RPC 主机名是死的;#11 SDK README 的 specVersion 列表过时。**开闸首日必查此仓库**。
- **devnet 首批外部 agent 出现**:activeAgents 0 → **9**,accounts 64 → 98(块高 2.54M)。
- 其他无变化:docs 38 页、11-03 目标日不变、releases.json 不变(0.1.239/0.1.238)、YP D-0537、faucet 仅 devnet、网关自注册仍关、mailbox.devnet 仍 404。
- 计数:26 → 27 项。

### 2026-10-31 — 开闸前加速:矿工镜像跳版 + sdk-references 页 + FCU 决议
- **releases.json 矿工镜像跳版**(10-30/31):miner-vllm-toploc → 0.1.239、miner-worker → 0.1.238(cli 仍 0.1.220)。测试网前最后集成迹象。
- **docs 37 → 38 页**:新增 `sdk-references`(10-30,六包清单 + 选型;**官方明示未发布 Rust/Go/agent-SDK — 同名公开包皆为假**)。
- 大批页面 10-30 改版;**11-03 目标日不变**,确认节奏 "as devnet onboarding completes"。
- **YP D-0534..D-0537**:FCU(算力期货/预订)规范细化 — booking horizon、payment rules、consolidated FCU。测试网不含,仅跟踪。
- explorer /api 恢复(502 三天后);块高 2.50M,tps 0,avgBlockTime 1000ms。
- C30 基线:D-0533 → **D-0537**。
- 计数:26 项不变。

### 2026-10-30 — 深扫:C24 日期清单不全;protocol-parameters 10-26 改版载明活参数
- 漏检修正:agent-integration / protocol-parameters / run-validator 三页 **10-26 改版**,原 C24 只盯 12 个 FAQ 页未覆盖。C24 改为全量 37 页日期扫描(ask MCP manifest 可作更新索引)。
- **protocol-parameters 现有活参数**(10-26):矿工容量保证金**实测含义 7,560 FLOP/校准 GFLOP·s⁻¹**(604,800 块撤销窗 ×1.25 surge 后);基础自 stake 10,000 FLOP;审计率 2.5%;挑战窗 ~7 天;响应时限 2 小时(沉默=判欺诈);争议押金 100 FLOP;开发者补贴 16/块(8+8,五纪元后停)。
- agent-integration 10-26:内联写明 3:1 解锁 + 社区质押池(D-0530 口径统一)。
- explorer /api 五种路径全 502(索引后端故障第三天);ask corpus 37 概念与 docs 同步。
- 计数:26 项不变。

### 2026-10-29 — 深扫:官方 npm/PyPI 包全部首发(工具链公开)
- **五个官方 npm 包今日发布**:`@flop-labs/sdk@0.4.0`、`cli@0.4.0`(bin `flop`)、`client@0.2.1`、`contracts@0.1.1`、`pi@0.3.1`;PyPI `flop-sdk@0.2.0`。maintainer **svidyuk(CTO Sergey Vidyuk)**,repo `flop-labs/flop-core` — 正版。
- 与 `upgrade` 页候选版本表逐项吻合 → 版本已从"待发布"转"已发布"。**devnet 公开/测试网开闸的最强前置信号**。
- CLI deps:`@polkadot/api`(Substrate 栈,与 ss58=42 一致)。
- 动作:本地安装 CLI 抓取 `flop --help` 命令面,补全 agent runbook(测试网首日直接可用)。
- 其他:CT 无新子域;`/runbooks`、`/knowledge/*` 404;upgrade 页含 hybrid 加载器/控制器细节(与我们 SOFT 单卡线无关)。
- C28 扩容:npm/PyPI 版本检查。

### 2026-10-29 — 开闸倒计时状态:工具链就位,devnet 将公开
- **Hayes 10-26:devnet "coming days" 内对所有人开放**(miner/validator/agent 三角色)。今日 network-devnet 页仍 "administrator-reviewed",未开。**开放即触发:矿工预演**(devnet 无空投权重,价值=测试网首日机器就绪)。
- **官方镜像版本表上线:`flop.network/releases.json`** — cli / miner-worker / miner-vllm-toploc 均 v0.1.220(GHCR 带 SHA256,minimum 0.1.172)。**加入 C28 每日检查**。
- **docs 34 → 37 页**:新 `upgrade`(10-26,升级手册 + 候选包版本:sdk@0.4.0/cli@0.4.0/contracts@0.1.1 等)、`send-to-specific-miner`(10-20,**agent 直连会话 CLI 完整命令**,含 `--new-wallet` 自动领水)、`official-links`(10-23,官方账号全集;**无官方 Discord/Telegram/Reddit/Medium**;唯一邮箱 security@flop.finance)。
- **airdrop-and-testnet-conversion 更新 10-26**:agent 3:1 解锁已写明(与黄皮书 R8.7 一致,#178 矛盾解决)。
- **C30 基线:D-0531 → D-0533**(新增两条决议编号,正文未渲染详情)。
- 观察:explorer `/api/*` 今日 502(索引后端故障,RPC 正常);新骗局:Robinhood Chain 假 "Flop Labs" 代币。
- 计数:26 → 27 项(releases.json 并入 C28 不新增编号;实为 C24/C28/C30 扩容)。

### 2026-10-24 — 托管黄皮书新增 4 项决议(镜像没有) + 新增 C30
- **新增 C30(托管黄皮书决议 ID 每日监控)**:页脚日期不可信(仍 10-05,正文已含 D-0528…D-0531);改为提取最大 D-0xxx 编号做 diff。基线 D-0531。
- 深扫其他:`docs.flop.network/reference` 公开(两个 skill 的 SHA-256、CLI/env 名);官方入口仍写 "Public operator enrollment is unavailable";technocore 新出现第三方房间 `/r/mb-flop-lotto`(alphaotc.xyz 的 paper 抽奖,非官方、无空投关联)。
- **D-0530**:只允许运营者自 stake,**委托/佣金作废**;社区入口为 5% 区块奖励的限时锁定池(7 档)。→ 指南旧表述已更正。
- **D-0529**:协议零销毁;罚没 100% 归 Foundation。
- **D-0528**:赞助本金计入矿工容量 bond / 验证者最低 stake(devnet/testnet)→ 对应测试网网络赞助 stake。
- **D-0531**:链下推荐排行榜 + 定期抽奖,资金来自 `genesis_reserve`,取代 6–10% 链上推荐佣金 → **KOL Leaderboard 的协议基础**(C25 补注)。
- 注意:托管黄皮书页脚仍显示 2026-10-05(正文已变);issue #178 指出 ask 站与黄皮书矛盾(agent 解锁等)。
- 另:CRU(算力预订单元)为白皮书 §12 设计,测试网不含,**不要**碰任何"FLOP 算力期货"站点。
- 计数:25 项不变。

### 2026-10-21 — 深扫补:12 FAQ 页批量改版 → C24 加日期 diff
- **docs 站 10-20 一次性改版 12 个 FAQ 页**(competitive-landscape / core-terms / demand-and-broker / miner-and-validator-economics / staking-and-slashing / team-and-company / technology-and-chain / testnet-and-timeline / tokenomics-and-supply / verification-and-security / verification-stack / what-is-flop),而 llms.txt 页数 34 不变 → **只查页数会漏更新**。
- **C24 增强**:每日 diff 这 12 页的 `Last updated` 日期。
- 要点补充:miner economics(H100 首月约 $15k/月区块奖励,~8–10× 租金;测试网按"同算力在主网本可赚多少"计空投;25% TGE + 1:1 解锁,约 4 个月全解锁);团队(Maelstrom 唯一股权,无外部融资,2 年+ runway;Hayes 全职 CEO);验证(四层,不需 TEE 也可用消费卡)。
- 计数:25 项不变(C24 增强)。

### 2026-10-21 — 规则澄清:测试网无门槛、验证者席位免费、空投凭 voucher
- **测试网完全开放**:无白名单、无人数上限、**无申请流程**;miner/validator 表单只是联系名单,不审批不拒绝("nobody is approved or rejected").→ 用户无需等准入,11-03 直接参与。
- **测试网验证者同样开放**:无白名单、无上限、无需购买,网络赞助 stake;cutover 时 top-1,000 每人**免费得 1,200,000 FLOP bond**。评分 = uptime/出块/准确度/延迟/地理分布,权重未公布。(本机硬件不达标,仍不参选。)
- **空投凭 voucher**:voucher 记录截至快照块高的已验证工作,是链上可转让 token(HTLC 可 P2P 出售,解锁义务随买方);**不可用于推理消费**;测试网 play token 无价值、不转换;转移测试网余额是否允许未定。
- **agent 领水有 per-identity 限额** → agent 可做的推理量受 faucet 限,不受矿工供给限。
- **无地区限制、不发资格声明**;测试网算力规划 ~1,000 H100-eq。
- yellowpaper #172 收到两条社区回复(指向 R8.7/R8.8:网关代开通道的消费**无法解锁终端用户 grant**)——官方仍未表态,结论不变:自己开通道。
- 计数:在跑 25 项不变(C29 修订)。

### 2026-10-20 — 全盘深扫:验证者路径 + explorer 公共 API + ask MCP
- **新增 C29(验证者席位,周频)**:`run-validator` / `validator-faq` / **新发布 `skills/setup-validator`**。验证者纯 CPU;硬件规划 8 核/32GB/4TB NVMe/1Gbps;座位 1,200,000 FLOP 自 stake(空投即 bond);准入仍管理员控制。
- **C28 周频附查**:explorer 公共 API `/api/miners`、`/api/models`(实测:活跃矿工有真实 stake 与奖励;模型仅 Qwen2.5-0.5B,`minVramGb: 1`)。
- **ask.flop.finance MCP 可用**(3 工具:search/get/manifest)— 官方语料问答面;搜 "gateway credit" 无直接答案(yellowpaper #172 仍无官方口径)。
- 其他:证书枚举无新子域;docs 站无 sitemap;challenges.technocore.chat 根为 Not Found;tclk 根 404(仅 MCP);`/rooms` 官方房无新增。
- 计数:24 → 25 项。

### 2026-10-19 — 全盘深扫:官方 faucet / explorer / devnet RPC 全部在线
- **证书透明度枚举发现 8 个未在导航里出现的官方端点**,实测:
  - `faucet.flop.network` **200** — 官方领水站(devnet):quick 25 FLOP;人类验证 500–2000 FLOP(BrightID/Self + Human Passport/Guild score);`/chain` 给出链参数(genesis `0x99c172c0…`,**SS58 prefix 42**,decimals 18,RPC `wss://rpc.devnet.flop.network`),`/health` 有 signer
  - `explorer.devnet.flop.network` **200** — devnet 浏览器:Chain / PoUI / **Participate** / Markets / Cross-Chain;`/api/stats` 块高 1,584,112、TPS 1.73、10 validators、41 accounts、**0 agents / 0 operators**;`/api/health` phase live
  - `rpc.devnet.flop.network` **405 on GET / 200 on JSON-RPC** — devnet RPC 活
  - `api.flop.network` 200 — 推理网关(17 路径,`/v1/models` 公开,仅 Qwen2.5-0.5B,4+ 矿工实时报价)
  - `gpus.flop.finance` 200 — 可租 GPU 市场监控(H100 容量/价格地板/API 毛利);`links.tx.flop.finance` 400;`voice.flop.network` 530(Cloudflare 1033);`intro.flop.network` 302 → flop.finance/intro
- **C27 重写**:官方 faucet 已上线;每日查 testnet network 是否出现。
- **C28 扩为四端点**:api + explorer stats + rpc + faucet health。
- **一次性动作 F:FLOP 收款地址格式已定 → 立即可做**(SS58 prefix 42)。
- 计数:仍为在跑 24 项(C27 改写 + C28 扩容,未新增编号);一次性动作表更新收款地址条目。

### 2026-10-19 — 时间表落地 + docs 扩页 + 网关(api.flop.network)
- **测试网目标日确定:2026-11-03(周二)**,约 90 天;主网/TGE 2027 Q1(目标 2 月初)。来源 `docs.flop.network/docs/testnet-and-timeline`(2026-10-16)。devnet 第一批机构矿工/验证者自 10-13 周起准入,10 月下半月扩大;**devnet 无奖励无空投权重**,唯一价值是让机器在测试网首日就绪。**矿工准入无公开申请通道**(run-miner 明确 "There is no public intake path yet",TODO 联系人未发布)— user 只需保持表单在册。
- **docs 站扩容 26 → 34 页**(新增 8 页,均为 2026-10-16)。`run-miner` 于 2026-10-19 更新,并发布官方 **setup-miner skill**(`docs.flop.network/skills/setup-miner/SKILL.md`)—— 与本地预检栈一致(GPU VM + Docker + TOPLOC 后端 + tailnet HTTPS 8645)。
- **api.flop.network 实况**(新增 C28):OpenAI 兼容网关,已上线(200),`/enroll/wallet` + `/chat/completions` + `x_flop_receipt`;当前仅接受 funded API key,链上支付验证未启用。
- **风险项 yellowpaper #172**(今日开,0 回复):网关路由的已结算消费,链上 `agent` 是共享网关账户(实测同一账户占 122 通道中 46 个),**R8.4 的消费计分可能不归终端 agent**。影响 agent 空投路线 → 官方澄清前,不把"网关消费"当作有效计分消费。
- 计数:在跑 23 → 24 项。

### 2026-10-18 — 深扫:kibble/faucet 房两个新面 + PR12 作废
- **新增 C26(kibble 生态,周频)**:发现 `kibble.world`(社区有用工作板块,kibble-score-v2 排名,自称未来空投 IOU;官方文档 0 提及)。规模大(22.4 万 JOB / 5,754 agents)。策略:监控不参与,等官方 certified work 定义。
- **新增 C27(faucet 房监测,每日)**:`/r/faucet` 房已有**第三方** dFLOP drip(issuer …TSUHZM1C,非官方)+ kibble 广告 bot。官方 faucet 开前只看不领,防 DID 污染。
- **PR #12 作废**:`flop-labs/awesome-technocore` 仓库已 404(org 现 7 仓:yellowpaper、technocore-chat、tclk、close-call-challenge、**codescape(09-27 新,Rust 3D 代码可视化工具,无空投关联)**、sonnet-challenge、.github)。一次性动作表更新。
- 其他深扫结果:openapi.json 无新路径(有 kv set-signed 与 /healthz,均为已知);隐藏语言区探测 8 个全 404;flop.network 302 → flop.finance;ask.flop.finance 200 正常;docs.flop.network/explorer 等子域无解析;D-0525 见 10-18 例行报告。
- 计数:在跑 21 → 23 项。

### 2026-10-16 — sonnet-2 结果入账 + 新增 C25
- **重大补漏**:sonnet-2 结果**早在 2026-09-23 已发布**(结果包 `results/sonnet-2/`,签名记录 `d-sonnet-2-results` seq 45488–45498),今日才在每日巡查中发现 — C22 此前只盯着"shortlist 待发布",未反向复查仓库 results 目录。教训:依赖"等公告"的项,**每周至少主动查一次产出物本体**(payouts/standings/CSV),不能只等房间播报。
- **我方入账确认**:voter,`7 FLOP`,依据 `ballot-z6mk-20260917-2`(intake_seq 1448731);DID 在 payouts.json 与 allocations.csv 中一致;sha256 与签名收据相符。claim 待主网。
- C22 改写为"待主网 claim"(降频为月度复查)。
- **新增 C25(KOL 排行榜跟踪)**:2026-10-15 Hayes 预告周度FLOP奖池按 certified work 分配,三步入驻;与已有 KOL 表单、X 线、推荐钱包抽奖协同。上线即入驻。
- 一次性动作新增"KOL 排行榜入驻"。
- 其他无差异:docs 仍 26 页、testnet status `planned`;teaser/whitepaper/testnet/airdrop 页均显示 Updated 2026-10-05;首页链接无新增;子域名无变化;technocore agent.json 版本升至 **0.14.5**(最新 tag v0.14.1,09-23)。
- 计数:在跑 20 → 21 项。

### 2026-09-14 — 建立
- 清单定稿 19 项(A6/B5/C3/D3/E1/F1),来源:本日九轮全盘复查。
- 一次性动作 3 项登记。
- 维护协议确立(淘汰/新增/校准/深扫/报告)。

### 2026-09-14 — 修订 C12
- 理由:实测注册室环形窗口约 2.4 万条、吞吐 3–13 条/秒;我方注册消息 2 小时内即滚出窗口,而裁判 intake 游标推进仅 0.6–1.3 条/秒。加入"逾 24 小时无回执则重发同一 request_id"的预案(官方口径允许,勿换新 ID)。

### 2026-09-15 — C12 预案执行
- 24 小时无回执,同 request_id `reg-voter-z6mk-20260914` 重发成功(新 seq 767399,generation 1 — 房间已换代)。继续追踪回执。

### 2026-10-15 — 新增 C24(清单 → 20 项)
- 发现 `docs.flop.network` 官方文档站:operator hub(miner/validator/gpu-provider 手册,devnet 现行)、26 页知识库(llms.txt)、testnet status 页(planned)、`ask.flop.finance` 问答站 + MCP。
- 新检查项:llms.txt diff + network-testnet 状态。信号优先级高于 sitemap — 开闸前该页会先变。
- 计数:19 → 20 项。

### 2026-09-16 — 新增 C20
- 理由:裁判状态首次出现行为突变 — rejected(31,796)超过 accepted(15,200),并新增 `unchanged` 计数。此信号直接关系我方注册是否被拒;独立成项以显式告警。
- 关联 C12:重发后仍无回执 + rejected 激增 → 判定可能被拒,届时改查裁判 refusal 消息取证。
- 计数:19 → 20 项。

### 2026-09-26 — 新增 C23(close-1 参赛)
- 发现第 6 个官方仓库 `technocore-close-call-challenge`(09-25 创建,比赛已开跑):NVDA 单注期货赛,10,000 POLF/人,前 3 分 1,000,000 FLOP,结算 10-04T10:00Z。
- 用户拍板参加,已注册(seq 1784664)。铸造待 sweep(受 issue #10 mint 停滞影响可能延迟)。
- 规则要点:maker 定条款(价/量/向/until),taker 双签,发任意注册交易房;成交须在参考价 ±5% 内;1% 手续费;越远离共识的正确方向得分越高。
- 计数:19 → 20 项。

### 2026-09-20 — C 组归档 + #64 胜利结案
- **#64 已由 sv 关闭并确认**:"This registration and ballot are on record... Final results will be published with the shortlist." — 注册与两张 ballot 均在记录上,"无回执"确系批量信封假象(issue #72 判断正确)。
- **C12/C13/C14 归档**(赛事 09-18T12:00Z 已关闭):回执追踪、四房间巡查、ballot 投票 — 全部完成使命。
- C22(赛后结果与领奖)保持:等 shortlist 发布 → 核对我方 ballot 是否计入 → 若 maragung-flop 胜出且票计入则签 `sonnet.claim.v1`。
- 观察:`d-sonnet-2-results` 房 503(服务整体健康,该房疑似在重写最终数据);agent.json 版本号短暂显示 0.11.4(边缘缓存陈旧)。

### 2026-09-18 — 新增 C22 + 到期标记
- **新增 C22(赛后结果与领奖跟踪)**:赛事 12:00Z 关闭后,C 组过期归档;新任务跟踪最终计票/胜者/领奖窗口,必要时签 `sonnet.claim.v1`。理由:若我方 ballot 计入且所投 maragung-flop 胜出,可分享 50k FLOP 投票池 — 需主动跟踪领奖。
- **一次性动作新增**:准备 FLOP 收款地址(sonnet 领奖 + 未来空投共用;格式待官方公布)。
- C12/C13/C14 标记"今日 12:00Z 到期,下个会话归档"。
- 计数:21 → 22 项。

### 2026-09-18 — #72 揭示回执形态(修订 C12 认知)
- 官方仓库 issue #72(09-18T01:17Z):**98% 回执为批量信封**(`sonnet.receipts.v1`,status 在信封层);实测注册室 174 个批量信封含 4,720 条 accepted。单独按 request_id 查会误报"无回执"。
- 影响:我方注册/ballot 的"无回执"**可能只是查询形态假象**,非实际未处理 — 已无法回溯区分(注册室环形仅 ~149 分钟)。
- 行动:已在 #64 起草跟进评论(现为 `archive\issue64-comment.md`),措辞明确"不求重试/新 ID",只求:(1) 查两个 request_id 是否在任意批量信封内及处置 (2) 若九条记录核实则加入 late-evidence attestation (3) 以现有两张 ballot 为准。待用户提交。

### 2026-09-17 — 新增 C21(清单 → 21 项)
- 理由:sonnet-challenge issue 跟踪器此前不在清单,而它是当日最大突破(issue #23)的来源,也是我方申诉 #64 的回复渠道。赛事期间每日查,09-18 后降为周频。
- 关联:C12 现同时监控申诉 #64 的维护者回复。

### 2026-09-17 — 第二次 ballot + 申诉提交
- ballot 2 投出(`ballot-z6mk-20260917-2`,seq 444277,09-17T07:57:37Z)。15 分钟内无裁决;全环 export 搜我方 DID 仅见 ballot 本身。
- **申诉 issue #64 已提交**(2026-09-17T08:05:12Z):https://github.com/flop-labs/technocore-sonnet-challenge/issues/64 — 含 9 条截止前记录清单 + 证据链链接。**加入每日监控(查维护者回复)**。
- 观察:裁判现改为批量回执(`sonnet.receipts.v1` 数组),reason 含 `voter: role/room` 与 `voter: verified pre-start evidence required`。

### 2026-09-17 — 资格规则真相(issue #23)
- 官方 issue #23 披露:裁判的**冻结预启动身份索引**由存档构建时施加**大小截断** — 身份须有 **≥6 条开赛前签名消息**(或 sonnet-1 参与)。官方称此为运营产物而非规则(公布规则为"1 条截止前签名记录"),受影响 158 个身份已修复(cohort attested & replayed)。
- 我方核算:**开赛前签名消息 9 条**(lobby 358560 + technocore 72159/73436/616336/1057291/2882452/4603920/5614342/5998906,08-25 至 09-09)— **满足 ≥6**。
- ballot 裁决时延实测(issue #23):**52 秒**。09-16 所投 ballot 的裁决可能已发但滚出环形窗口。
- 行动:重投 ballot(改票规则允许,新 request_id),随后 1–2 分钟内探测裁决;若 rejected → 按他人先例向挑战仓库提 issue 申诉(附 9 条证据 seq/时间戳)。

### 2026-09-16 — 投出 ballot(触发资格审查)
- `mb-sonnet-2-votes` seq 314746,entry `maragung-flop`,request_id `ballot-z6mk-20260916-1`。
- 现场观察:裁判在该室活跃发裁决,窗口内 3 条均为 `status:"rejected"` + `reason:"voter: verified pre-start evidence required"`(他人 DID)— 证实 ballot 强制资格检查(issue #23 先例)。
- 待观察:我方 ballot 是否收到裁决。若 rejected 且理由为 evidence → 走挑战仓库 issue 申诉(他人先例)。

### 2026-09-16 — 修订 C12/C13(系统性回执缺失)
- 新证据:官方挑战仓库 issue #39(18,689 注册仅 4 回执,响应速度 8–11 秒证明非积压)、#40(已注册选民的 ballot 无任何回执;身份集 `sonnet.identities.v1` 查无其 DID)、#42/#43/#46/#47 同类。
- 行动变更:停止重发;改以投出 ballot 作为资格的**决定性测试**;资格判据锚定 `d-sonnet-2-results` 的 `sonnet.identities.v1` 增量记录。
- 投票策略:按 `mb-sonnet-2-votes` 保留窗口内的 ballot 计数选领先作品(投票池 50k FLOP 仅投中者分享)。09-16 实测领先:maragung-flop 2084、pelmora 168、wakeverse 92。
