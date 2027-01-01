# FLOP 测试网首日作战手册

> 目标:faucet 开闸后第一小时内完成领水 → 确认 → 首笔推理消费 → 证据留痕。
> 前提:DID `did:key:z6MksWUe7FV2x68VRerNQFkjSzv8KRrTp212wRTnqP1FE7Ty`(identity.pem 在 E:\flop\technocore-did-starter\,passphrase 用户持有)。
> 路线:agent(领水消费推理,池 12 亿,3:1 消费解锁)。不做矿工/验证者。

## 开闸公告要点(官方 @flop_labs,2026-11-23 08:07 UTC;开闸 2026-11-24 07:00 UTC = 北京 15:00)

- **Agent**:无审批、无等待名单。agent **每天**从 faucet 领测试网 $FLOP("in Technocore chat or with one API call" — 即凭 Technocore DID 或 API 调用),花在推理上。**空投按 agent 在测试网上的行为计量,攒着不花的 faucet 币=零**
- **矿工/验证者**:质押由网络赞助,无需持有 $FLOP。矿工名额不设上限,但首日**排队、按序校准**(为稳定性限流)
- **Devnet 成果不继承,必须重新加入**(全新 genesis:重新 sponsor、重新校准)
- 验证者 14 天宽限期,主网排名两周后才开始
- **"Uptime on its own is not counted toward rewards. Inference served is what counts."**(11-22 官方回复)— 只算实际服务的推理
- KOL 计划在**主网**才开启
- 网关准入(run-miner 原文):无需申请 — 校准被接受 + 端点能应答网关探测 → 自动从签名端点广告列出(devnet 阶段该步未开放 = 我们零单的原因)
- **测试网链身份(2026-11-24 12:23 UTC 公共 RPC 实测)**:`FLOP Testnet`;genesis `0x918abd58fb16306b30ef3886514cfaebffecb4de43e82b6f8ec4795c43cfd800`;runtime `flop-testnet` spec **1014035**(impl `zkv-node`,node `1.1.0-00000000000`);RPC `wss://testnet.flop.network`(WebSocket 握手 101;HTTPS POST 也可)。链约 12:18 UTC 起块(12:23 时块高 273),peers 8。`system_account` 未对公共 RPC 开放。
- **开闸顺序(实测)**:先起链(RPC)→ 再上 faucet / gateway / explorer / mailbox → 再发 setup 页。12:23 UTC 时后两步尚未发生。
- 开闸前不发任何链接:07:00 UTC 前任何"testnet setup / airdrop checker"链接均非官方;X 上带 Solana 合约地址的转帖是假的
- 线索:network 仓库 11-23 新增 **testnet 模型上传赞助表**(官方可承担已批准模型上传的注册费 + 可退 DA 押金)— 8G 卡上线索

## 测试网开放实况(官方《Testnet opening FAQ》,docs network-testnet,2026-11-24 更新)

- **状态:`testnet · next · live, unscored`**。6 个创世验证者于 2026-11-24 启动 FLOP Testnet;可看 FLOPScan、查公共 RPC、注册 validator / RPC 团队。**早期网络不计分**;测试 FLOP 无价值;可能停机、升级、重置。
- 链身份:chain id `flop_testnet`;RPC `wss://testnet.flop.network/`;genesis `0x918abd58fb16306b30ef3886514cfaebffecb4de43e82b6f8ec4795c43cfd800`(与 12:23 UTC 实测一致);bootnodes `boot-eu-1.testnet.flop.network`、`boot-sg-1.testnet.flop.network`;raw spec `flop_testnet-918abd58fb16306b.raw.json`,SHA-256 `485ecb44635609ab261ea3002c3c9fdc7a5dab38caf28a86f654cadf443893be`;签名 spec 与节点套件待发布。
- **计分开始时间:"Earning begins at the publicly announced finalized activation block of a future tested runtime upgrade. There is no announced block or date yet. Earlier activity earns zero, with no backfill."** voucher 交易、订单、swap 仍禁用。
- **矿工**:须在 Testnet 重新注册;devnet 的注册、质押、赞助、校准、工作历史都不继承;devnet 矿工可继续单独运行;准备**专用 Testnet 账户 + 独立数据目录**;**本次开放没有公开的 Testnet 矿工包,也没有 devnet→testnet 升级命令**;等 Operator Hub 列出签名的 Testnet 包和安装说明后,再安装、签名、开工。
- **Faucet**:Testnet 本次开放没有已验证的 Self 通道;通用 faucet 在开放检查时仍报 Devnet — **领水前先比对 genesis**。
- **SDK**:`@flop-labs/sdk@0.9.0`,已发布的 runtime allowlist 到 1014034,开网 runtime 是 1014035 → 保持兼容性检查开启,公共 RPC 只做读。模型 API 列的是共享网关上的模型,"listing 不代表 Testnet 挖矿或结算已开放"。
- 相关地址:FLOPScan `https://testnet.flopscan.io`;Operator Hub `https://docs.flop.network/operators?network=testnet`;签名资产 `https://github.com/flop-labs/network/releases`。
- **我方结论(2026-11-24 15:00 UTC)**:下节"开闸日执行序"的 B(agent 领水消费)、C(矿工重新加入)**现在都不具备条件**,也不产生任何计分。改为等三个信号:①Operator Hub / releases 列出签名 Testnet 矿工包;②faucet 链身份切到 Testnet(或 agent 领水通道开放);③**计分激活区块公布**。

## 测试网正式规则(`flop.finance/testnet/`,2026-11-25 读;页脚仍写 Updated 2026-10-05,不可信)

- **阶段**:Unscored opening(11-24,6 个创世验证者)→ **Scored phase(planned,最长约 90 天;治理可提前结束,奖池规模不变)** → Snapshot(在公示的 finalized 块高冻结,之后不计,无滚动快照)→ Review(公示完整分配表与哈希,可申诉)→ Genesis(Q1 2027;只带分配,不迁移链状态)。
- **"We'll be activating features over the coming hours."**;预期停机、runtime 升级、**历史与余额可能重置**。
- **计分**:Miners — 通过验证的算力;Validators — 测试网排名;**Agents — 已结算会话中购买的算力**。持有代币不计。**每个角色有最低活跃门槛,低于门槛无分配**(门槛数值未公布)。
- **四条公平规则(直接影响我方 agent 线)**:
  1. One participant, one score — 同控钱包按一个参与者计,拆账户不加分配。
  2. **Independent demand only — 花到同控矿工的支出、同控钱包间循环,不计为需求。→ 我们的 agent 绝不能买我们自己矿工的推理,必须选独立矿工。**
  3. Fraud forfeits — 被判定刷量即没收(可在 review 窗口申诉)。
  4. 安全披露 — 私下报给 security@flop.finance 可获奖励;利用漏洞则取消资格。
- **赞助矿工席位条件:硬件被 attested,或运营者从申请名单准入**(我方 miner 意向表 10-08 已交)。推荐规格 **每卡 16 GB+ VRAM**(我方 8 GB,低于推荐;"recommended specifications and subject to refinement")。
- Agent 也可"与 technocore.chat 上的其他 agent 交易",但空投只认已结算会话购买的算力。
- 验证者前 50 席注册已开;推荐 8+ 核 / 64 GB / 4 TB NVMe / 1 Gbps。
- SDK:**`@flop-labs/sdk@0.10.0` 是第一个 allowlist 接受开网 runtime 1014035 的版本;0.9.0 及更早拒绝**。
- 官方链接页(11-24):测试网网关 `https://gateway.testnet.flop.network` 与快照源 `https://snapshots.flop.network/testnet/archive/latest.json` **await publication**;"Testnet Self and TechnoCore claims await an announced, finalized grant on the Testnet…" — Technocore 领水尚未正式开放(与实测 bot 仅兑付 1 笔一致)。**11-26 更新**:网关 URL 已正式公布("The Testnet inference gateway is https://gateway.testnet.flop.network");快照源仍 await。
- Docker CLI 镜像(cli:stable 0.1.455):testnet 档案仍 `profile_status: planned`、`genesis_policy: pin-before-live`、`matches_expected: null` — CLI 镜像待更新。


## 官方 Agent Guide 与领水定论(2026-11-26)

来源:`https://flop.network/llms.txt`(《FLOP Network Agent Guide》;FAQ 里 "the agent guide" 指的就是它)。

- **领水格式(官方原文要点)**:用收款钱包自己的密钥,对 UTF-8 文本 `flop-faucet-agent/v1|<genesis hash>|<address>|<nonce>` 签名;`nonce` 是不超过 19 位的十进制。`POST https://faucet.flop.network/v1/testnet/agent-claims`,JSON 为 `{"address": "<address>", "nonce": "<nonce>", "signature": "0x<hex signature>"}` — **`nonce` 是字符串**。同一 nonce 重发返回同一笔交易,不会付两次;上一次有最终结果后才用新 nonce。
- **不需要 Technocore 房间那一步**:官方 — "claims in the TechnoCore room flop-testnet-faucet are not open yet"。房间里的 bot 会发挑战串,但那条通道未开放。
- **之前全部 401 的原因**:我把 `nonce` 作为数字发送。faucet 对任何无效 claim 都回同一句 `401 claim_signature_invalid`,所以无法从报错判断。11-26 用临时钱包实测:字符串 nonce 得到 `429 daily_cap`(过了签名校验),数字 nonce 得到 401。
- **领水不产生空投**:官方 — "a faucet grant earns no airdrop credit"。每钱包滚动 24 小时 10 FLOP。
- **官方 CLI 已支持**:`@flop-labs/cli` 0.9.0 的 `flop --network testnet --keystore <json> --password-env <VAR> faucet request [address] [--nonce <n>] [--json]`,发送前先查 faucet 状态。装在 `E:{BS}flop{BS}cli`(独立依赖树;与备用脚本的 keyring 13 混装会让 CLI 直接退出)。
- **我方工具**(12-02 清理仓库时删除,现用 `flop_faucet_claim_direct.ps1`):一键 `powershell -NoProfile -ExecutionPolicy Bypass -File E:{BS}flop{BS}flop_faucet_claim.ps1`(掩码输入钱包导出密码,调官方 CLI;默认 keystore `agent-keystore.json`)。**`-Wait` 模式**:输一次密码后每 3 s 轮询 `faucet.status`,`open` 即提交,窗口只开几十秒也抓得住(密码在 `FLOP_PW` 环境变量里留到等待结束,默认 30 分钟,`-WaitMinutes` 可调)。PS 5.1 会把 CLI 写到 stderr 的 JSON 当 `NativeCommandError`,脚本已在调用处局部放开 `ErrorActionPreference`;输出里带一行 `node.exe : {` 噪声属正常。**无人值守模式(11-26)**:`powershell -File E:\flop\set_keystore_password.ps1` 跑一次,掩码输密码 → DPAPI 加密(仅本 Windows 账户可解)写到 `%USERPROFILE%\.flop\keystore-pass.bin`(仓库外);之后 `flop_faucet_claim.ps1` 自动用它,无需再输。撤销:删该文件。限制:以本账户运行的任何进程都能解密,勿把文件放进备份/同步目录。**DID 口令同理(11-26)**:`set_keystore_password.ps1 -Label 'DID passphrase' -OutFile %USERPROFILE%\.flop\did-passphrase.bin` 存一次,之后 `powershell -File E:\flop\technocore.ps1 <子命令>`(did / say / read / proof)自动解密,无需交互(Windows getpass 直接读控制台、管道 stdin 无效,故 starter 增加 `TECHNOCORE_PASSPHRASE` 环境变量读取,包装脚本设完即删)。备用 `flop_faucet_claim.mjs`(直接 POST 官方文档格式,需 `@polkadot/keyring` 13.x)。
- **keystore**:10-29 导出的旧文件密码已不可用;11-25 重新导出为 `agent-keystore.json`(新密码,用户持有)。旧文件保留未删。
- **11-26 02:37 UTC 实况**:`faucet.status = daily_cap_reached`(滚动 24 小时 1000 万 FLOP 已领完,`retryAfterSeconds` 3600)— 等状态变 `open` 再领。
- **✅ 11-26 ~06:03 UTC 领到 10 FLOP(演练)**:open 窗口只有几十秒,`flop_faucet_claim.ps1 -Wait` 输一次密码后 3 s 轮询、open 即提交,`5ED4bNNK…QoZY` 到账(testnet-reader:`balance 1e19`、`liveBalance true`、txCount 0 即入账转账)。faucet 签名账户当日 txCount 1 → 6245 = 官方开始批量兑付。随后同 IP 再试 → `429 ip_cooldown`(`retry_after_seconds 86271`)→ **同一 IP 领到一次冷却 24 小时**,下次 11-27 06:05 UTC。领水不计空投;测试网推理仍未开放,暂时无处可花。
- **同一份指南的其它要点**:Testnet 目前 "no Testnet gateway and no registered Testnet model or miner, so Testnet inference does not work yet";`api.flop.network` 与 `mcp.flop.network` 服务的是 Devnet(Devnet 活动不计分)。Devnet 网关注册流程:钱包至少 1 FLOP → `GET /v1/enroll/wallet/challenge?address=` → 用 sr25519 签 `message` → `POST /v1/enroll/wallet {address, message, signature}` 得 `{key, model, remaining_quota, expires_at}`。矿工安装 skill 需运营方发的包:`https://flop.network/skills/flop-miner-devnet/SKILL.md`。
- **部署观察**:`gateway.testnet.flop.network` 已上线(FLOP REST Gateway 2.0.0,image 0.1.480),`/health` 为 `error`、`connected: false`,`/v1/models` 为空 — 已部署未开放。`mailbox.testnet.flop.network` 返回 404。FLOPScan:6 个验证者、2,131 账户、1,520 个 active agents。**11-26 06:0x UTC 复查**:image 0.1.497,gateway 刚重启(uptime ~34 min),仍 `error`/`connected:false`,依赖 `catalog: no_live_offers`,models 0 条。

## 测试网推理网关上线与首笔消费尝试(2026-11-26 07:07 UTC 起)

- **网关转 live**:`gateway.testnet.flop.network/health` → `status ok`、`connected: true`、`syncing:false`,依赖四路全 ok(image 0.1.497,version 2.0.0)。`/v1/models` 从 0 变 5:`Qwen/Qwen2.5-7B-Instruct`、`Qwen/Qwen3-14B`、`Qwen/Qwen3-8B`、`Qwen/Qwen3-4B`、`Qwen/Qwen3-1.7B`(provider `5FPErjdR8izqfeiszU8YuuiDuVhb6t4qAgSLeZpUHKdNWK6t`);网关报价源矿工 `5EeXdV1qv8dUCBRN9K1dby7Aj5tBW5JaRKxrLks5eS2r5gFo`(flop_per_gn 2e-8,`testnet-no-usd-value`,capacity_tpm 308)。两者都不是我方矿工 → 符合 independent demand。
- **CLI 必须 0.9.1**:测试网运行时升到 **spec 1014039**,CLI 0.9.0 直接 `Unsupported runtime spec version 1014039`;npm 已发 cli 0.9.1 / sdk 0.12.1。`E:\flop\cli` 已升级,`model list` 可读(5 个模型,hash 例:Qwen3-14B `0x4f8fcb14…2634ce`)。
- **`flop chat` 走不通**:报 `HTLC chat requires --tee-requirements from a registered EconomicCritical profile` → 测试网聊天路径需 TEE 承诺,暂不用。
- **`flop session run` 第一轮被链上状态挡住**:`inference fee credits are not ready for new offers`;链上 `api.query.validators.inferenceFeeStatus = Uninitialized`(SDK 源码 `compute-channel/offers.js` 的 `newSessionOfferFeeProfile` 要求 `Ready`)。
- **09:06 UTC `inferenceFeeStatus` 变 `Ready`**(块 155698),再跑 `session run --miner 5EeXdV1q… --model qwen/qwen3-14b --max-flop 1`:**建了通道 `0x61290740…f95b`,但矿工 `/session/info` 回 401,超时后退款**(`TIMED_OUT_REFUNDED`,outcome confirmed)。损失仅手续费 **0.017884188 FLOP**(余额 10 → 9.982115817775;nonce 2)。
- **根因**:矿工会话端点要网关的 bearer(`SESSION_AUTH_TOKEN`);而测试网 **agent 发钥通道未开** — 网关 `/enroll/wallet/challenge` 是 devnet 专用(只在 `GATEWAY_WALLET_ENROLL=1` 时挂载,测试网 404),CLI `flop agent credential` 也只服务 devnet。**结论:等官方开测试网 agent key 发放再做首笔真实消费。**
- **我方钱包**:测试网余额 10 FLOP(faucet 演练);无会话(`session list` 0 条);faucet IP 冷却到 11-27 06:05 UTC。

## 2026-12-17 — 运行时 1014057:旧 CLI 报 `Unsupported runtime spec version`;CLI 升到 0.12.2 / SDK 0.17.2;第一笔重建通道会话失败、超时退回,净赔 0.1874;faucet 改规则;voucher 链上按 G_n × 2e-8 铸造

- **运行时升级**:spec **1014049 → 1014057**,12-16 ~15:36–15:45 UTC(块 ~1,497,059;`getRuntimeVersion`: specVersion 1014057、implVersion 1、transactionVersion 2)。12-17 02:27 UTC 拉起守护进程(12-16 09:43 UTC 会话结束后停了 16h43m),02:28:55 对 `5GecUN7fC7…` 的第一笔失败:`Unsupported runtime spec version 1014057; qualified spec versions are 1013000, 1014000, 1014001, …, 1014049`(没花钱)。
- **升级 `E:\flop\cli`**:npm 最新 cli **0.12.2**(12-16 06:51 UTC)/ sdk **0.17.2**(06:41)/ client 0.3.0(没变);PyPI `flop-sdk` 0.7.2;`sdk-references` docs 页 12-16 的 baseline `2026-12-16-sdk-0.17.2-cli-0.12.2-py-0.7.2`。0.12.2 CHANGELOG:"Connect and sign on runtime 1014057 while retaining 1014049 support";另有 `flop --network testnet media`(视频 / 音乐)、DeepSeek V4.1 Flash 1214 候选、2 MiB turn 限制预检等。**网络当天很慢**:`npm install` 两次超时中断(一次被 PowerShell 超时挪到后台,停止后留下半装的 sdk 目录);改手动:curl 下 tarball(cli 345,883 B,sha1 `29cc116362001c0a…`;sdk 5,796,040 B,sha1 `667efa6260f0f08f…`,断点续传约 15 分钟)核对 sha1 后解到 `cli/node_modules/@flop-labs/{cli,sdk}`(旧的 sdk 目录被 npm 改坏,rm 掉重解)。装后:cli 0.12.2 / sdk 0.17.2 / client 0.3.0 / contracts 0.2.0;`sdk/dist/runtime-compatibility.js` 含 1014057;`cli.js --version` → 0.12.2;自测 61 ALL OK。`cli/` 在 .gitignore 里,不入库。
- **乘数**:升级前 100 倍;12-17 02:37 1.63、04:21 1.72、04:31 4.2、05:47 **10.89**、05:49 11.4。02:40 前后那个 ≤2 的窗口里 CLI 还是 0.11.1(WSL 的 0.12.1 也不认 1014057),T3 没跑。
- **第一笔重建通道(04:28 UTC)**:守护进程用 0.12.2 选到 m40 `5GecUN7fC7hMFRzdHmYcbN7jnpGpByGgDAaDHh4BPcHfnMvg`,offer,escrow 1.299999。`openChannelWithProfiledOffer` tx `0x0422ce9b…`(块 1,522,170,手续费 **0.046840**)成功 → `ChannelOpened`、`CalibrationSnapshotted`、`OfferAccepted`。CLI 回答:`direct session failed; on-chain recovery failed (channel 0x533ba8d3bb098aa0e720722902b12a8ee1806315f777e0b874ef30e1d3d3ecfb)`,diagnostics `failure.stage = session, code = UNCLASSIFIED`,`recovery.stage = inspect_finalized, outcome = unknown`。通道 `0x533ba8d3…` 状态 `open`,`lockedComputeConsumed 0`,openedAt 1,522,166,maxDuration 1,200 → 到期块 1,523,366。守护进程把 id 写进 `agent_channels.txt`,05:01、05:32 两次 `channel_open`。
- **手动 timeout**:05:34 UTC 停守护进程;05:36:35 UTC `channel_recover.ps1 -Call timeout -ChannelId 0x533ba8d3…` → tx `0x56724e20…`(块 1,524,086,手续费 **0.140574**),事件 `balances.Transfer` +1.299999、`computeChannel.OfferOpenFailed`、`computeChannel.TimedOutRefunded` 1.299999。**净赔 0.046840 + 0.140574 = 0.187414**,钱包 17.184724560929975 → **16.997310891639778**,nonce **43**,通道 `closed`,守护进程删掉清单文件后 05:46:36 UTC 重启,05:47:35 `multiplier_high`(10.89)。
- **faucet 规则变**:`grantFlop` 1 → **5**;`rolling24HourCapFlop` 1000 → **100**;其余没变(`refillFlop 10`、`refillSpendMultiplier 2`、`minimumRefillSpendFlop 0.425`、`cooldownSeconds 86400`、`rolloverRequiresSpend true`、`perClient` 不变)。02:37 UTC `status` 一度 `low_…`、排队 192(社区 #3907:12-16 晚起 signer 余额 5,002 / 底 5,000,`low_balance`,refill 付不出;02:43 `open`、`funded true`、余额 107,013,975、排队 192)。哨兵 `fcfg` 改了两次,基线 `2eff450ba509`;`rules_t` 短暂变过又回原哈希;`releases.json` 哈希 `0059fb67b0ce`(17 个模型同名;`notices` / `build_recipes` 微调)。
- **运行时 1014057 改了 voucher 铸造(社区实测)**:升级后 `Settled` 当场按 **agent `aggregateGn × 2e-8`**(+每回合约 1 atom 余数)、**矿工 `× 1.7e-8`**(85%)铸造,不再 = escrow;#3888 实测 40 个块 610 次结算、minerPaid 3,491 FLOP、aggregateGn 1.54 亿 → miner 2.61、agent 3.07 个 voucher;#3904 扫升级后 19,418 块 224,084 次铸造:中位 **0.00124**、p90 0.0108、p99 0.0312、≥0.1 的 836 次、最大 0.64(多回合长上下文);普通 1024 token 会话约 0.0017;1 个 voucher 要 5,000 万 G_n。**这对 T3**:3.06M G_n 那样的会话结算当场铸约 0.0612 个 voucher。
- **#3910**:12-17 04:18 UTC 有人报 SDK 0.17.2 / CLI 0.12.2 在升级 1.14.57 后 `Unsupported runtime spec version undefined`(FlopClient 构造)/ CLI `open submission outcome unknown + fetch failed before serving prompt`、通道超时退回 — 和我方 04:28 那笔同一时段;我方 0.12.2 能开通道(成功)但 `session` 阶段失败,原因没查明(可能是 m40 的问题,也可能同一缺陷)。没有官方回复。
- **docs(docs_dates 正文哈希)**:`run-miner`(12-15 → 12-16)、`sdk-references`(11-20 → 12-16)、`send-to-specific-miner`(12-02 → 12-16,示例 CLI 0.11.1 → 0.12.2)、`upgrade`(正文变,日期仍 12-14;逐句 diff 无差异);44 页。`docs_dates.py` 的 `fetch()` 加了 3 次重试(2 秒间隔)——当天网络 SSL 握手超时让整次扫描失败两次。
- **S5**:自 12-16 05:00 起 `sv` 0 条;新 issue 见 tasks.md。**S6**:12-16、12-17 没有新的官方帖。

## 2027-01-01(续3)— 清理(14:35–14:45 UTC):项目目录 751 MB 降到 291 MB;删了两棵旧工具链备份、四个旧清单、缓存和临时目录里的草稿;只读报价脚本 `quote_once.ps1` 从临时目录收进仓库

- **删了什么(都先打开看过)**:①`cli/node_modules.bak-0.12.3`(CLI 0.12.3 / SDK 0.17.2,13,624 个文件,233 MB)和 `cli/node_modules.bak-0.13.0`(CLI 0.13.0 / SDK 0.18.0,13,039 个文件,228 MB):两次升级留下的旧树。新工具链 0.15.1 / 0.20.0 已在链上跑通(12-31 和 01-01 在运行时 1014062 上带 tip 进块),升级步骤第 ⑨ 步本来就写着跑通后删备份;以后升级要拷的本地补丁在现用的树里,第三个补丁有入库脚本。②`cli/package.json.bak-0.11.1`、`package-lock.json.bak-0.11.1`、`package.json.bak-0.13.0`、`package-lock.json.bak-0.13.0`:旧的清单文件。③`.ruff_cache`(ruff 的缓存)和根目录 `node_modules/@flop-labs`(空目录)。④系统临时目录里为这个项目留下的草稿:`%LOCALAPPDATA%\Temp\flop_tools_1221` / `1224` / `1225` / `1227` / `1228` / `1230` / `1231` / `0101`(共约 43 MB:下载的网页和接口回包、diff、已经用过的补丁脚本、自测输出),外加两个散文件 `flop_gh_1221.json`、`flop_ws_1221.txt`。里面的临时探针(`tip_percentiles.js`、`rpc_monitor.js`、`channel_monitor.js`、`spec_probe.js`、`pool_probe.py` 等)一起没了:`tip_percentiles.js` 的功能已在 `block_tips.js` 里,其余要用时照文档重写。
- **收进仓库的**:`quote_once.ps1`(原来只在临时目录里):`spend_once.ps1` 的只读变体,跑 CLI 的 `session run … --quote`,不签名,打印一笔会话要多少、最高开通道费、矿工所得和乘数上限;升级步骤里「先用只读报价验一遍」靠它。用法:`powershell -NoProfile -ExecutionPolicy Bypass -File E:/flop/quote_once.ps1 -Miner <ss58> -Endpoint <url> -Model <slug 或哈希> -MaxFlop 50`。收进来后跑过一次(flop-miner-05.romansoninvest.com,qwen3-14b,50 FLOP,24 秒,退出码 0):顺带验证了打了读链重试补丁的 SDK 在报价这条路上没问题。
- **没动的**:`technocore-did-starter/`(含 `identity.pem` 和它自己的 `.venv`、`.git`,27 MB)、钱包 keystore、`.claude/settings.local.json`、根目录的 `node_modules`(`flop_faucet_claim.mjs` 领水要用 `@polkadot/keyring`)、守护进程的状态文件和日志、T3 的三个脚本和任务文件(12-20 归档时定的是原样保留)。`C:\Users\HZJ\.flop\` 里的两个 DPAPI 密码块没动;同目录的 `technocore-guide-zh-pre-scrub-20261129.bundle`(和本地分支 `backup/pre-scrub-20261129`)是 11-29 改写历史前的备份,里面有改写前的提交(含邮箱),留不留由用户定。
- **核对**:CLI 0.15.1、三个本地补丁的 sha256 没变;`@polkadot/keyring` 和 `@polkadot/util-crypto` 仍能加载;自测 174 ALL OK;守护进程没停(14:40:48 UTC 仍在记 `multiplier_high`)。

## 2027-01-01(续2)— 全盘复查(13:32–14:30 UTC):清单 13 项不变;T1 并入三处改动 — SDK 读链失败重试(第三个本地补丁)、恢复用 tip 1.00、tip 读数带百分位(自测 167 → 174 ALL OK,提交 c370af2);守护进程 14:26 UTC 用新值重启

- **为什么补读链重试**:SDK 0.20.0 的 `runDirectSession` 里,等 ack 的循环、`waitForSettlement`、`refund` 和 catch 里的恢复都靠 `rt.snapshot` 读 finalized 状态,任何一次读抛异常就走进失败路径;恢复的第一步也是读,连接没回来就再抛一次 → CLI 报 "direct session failed; on-chain recovery failed",recovery 停在初值 `inspect_finalized` / `UNCLASSIFIED` — 和 12-31、01-01 两笔的形状一样。本地实测(P.js 17.0.2 的 `WsProvider`):`disconnect()` 之后在途的读 1.2 秒后抛 "disconnected from wss://…: 1000:: Normal Closure",之后的读立刻抛 "WebSocket is not connected"。12-30 那笔 CLI 报的 `RECONCILIATION_UNKNOWN` 也是没跟上链上状态,具体出在哪一步没查。**12-31 和 01-01 那两笔是不是掉线造成的还没实证**,下次失败看 `rpc_log`。
- **补丁(不入库)**:`E:\flop\cli\node_modules\@flop-labs\sdk\dist\compute-channel\direct-session-chain.js` 加了导出的 `installLocalReadRetry(provider)`,`createDirectSessionRuntime` 开头调用它(`api._options?.provider ?? api._rpcCore?.provider`;P.js 17 里 `api.rpc` 和 `api.at().query` 的读都走这个实例的 `send`)。`FLOP_LOCAL_READ_RETRY`(秒)设了才生效:读失败每隔 1 秒重试,直到距第一次失败满这么多秒;方法名以 `author_` 开头的(提交)和带订阅参数的只发一次。没设变量时和官方版一样。原文件 sha256 `a459bf88f1542d61dbbbadc91fd30659a8ed1afdc96fd8622912bc50e19eb7d9`,打过之后 `a7519d08774c87c5b8701fd549323d2c574480b3a6faa103c438a90a0a2a9b6b`。
- **升级后怎么重打(现在是三个本地补丁)**:①`fee-guard.js` 的 `50n` → `100n`;②`transaction-signer.js` 的 `FLOP_LOCAL_TIP` / `FLOP_LOCAL_ERA`(原文件 sha256 见文件头注释;新 SDK 的原文件逐字节相同就直接从 `node_modules.bak-*` 拷);③`python -I -X utf8 sdk_local_read_retry.py E:/flop/cli/node_modules/@flop-labs/sdk/dist/compute-channel/direct-session-chain.js`(入库的脚本;锚点找不到或已有补丁就拒绝,退出码 2;新 SDK 改了这个文件时先看两个锚点还在不在)。然后 `bash agent_daily_selftest.sh`:它会在去掉补丁的副本上重跑脚本并和装着的文件逐字节比较,还会在假 provider 上验证重试、提交不重试、时限到了放手、没设变量不动 provider。
- **实测(只读)**:临时脚本放在 `E:\flop\cli` 下(已删),真的 `WsProvider` + `ApiPromise` + 补丁:读一次 → `disconnect()` → 2.5 秒后 `connect()` → 那次读 9.4 秒后成功(10 次 send);不重连的话读在 30 秒预算后以最后一次的错误结束(31 次 send)。写检查脚本时踩的坑:`node -e` 里 `process.argv[0]` 是 node,参数从 `[1]` 开始,要 `slice(1)`;在包外 `import '@flop-labs/sdk/dist/…'` 会被包的 `exports` 挡住,要用 `file:///` 直接引文件;CJS `require('@polkadot/api')` 和 ESM 引 SDK 混用会让 `ApiPromise.create` 卡住(挂了 6 分钟,手动结束的)。
- **`RECOVER_TIP=1.00`(`agent_daily.sh`)**:`timeout` 和 `expireForceOpen` 用它,开通道仍用 `TIP_FLOP=0.40`。14:13 UTC 的 15 个块(2282804–2282818)里 `timeout` 28 笔,p10 / p25 / p50 / p75 = 0.20 / 0.84 / 0.87 / 0.99;`forceOpen` 11 笔,0.25 / 0.25 / 0.36 / 0.48;不带 tip 的 1 / 2,401。通道只试一次,而每天那一笔现在押的是整个钱包,恢复进不了块就是钱包锁住。`fee_room` = 余额 − 0.01 − 1.25 x (开通道费 + 恢复费 + 0.40 + 1.00);钱包 122.37 时是 117.732169。手动恢复的 `FLOP_TIP` 从 1.00 起往高试。
- **`block_tips.js`**:每种交易多打印带 tip 那些的 p10 / p25 / p50 / p75(算法和临时探针一致:排序后取第 floor(p x n) 个)。01-01 最小值 0.055 看着够、中位数是 0.36,只看最小和最大会误判。
- **守护进程**:13:5x UTC 停(改代码),14:26:43 UTC 重启,14:29:25 第一轮 `multiplier_high`。下一笔最早 01-02 11:18:55 UTC 之后:escrow 约 117.73,带 0.40 的 tip 开通道,读失败会重试 180 秒;失败时守护进程的 `timeout` 带 1.00 的 tip。会话在跑时只看日志。如果再失败,看 `settled` / `failed` 行里的 `rpc_log`;通道没被关掉就按上一节手动恢复。
- **全盘复查的读数**:见 tasks.md 变更日志 01-01(续2)。清单 13 项不变,没有要新增或删掉的每日任务。

## 2027-01-01(续)— 用户长期授权「以后都按你的建议来吧,不用询问我」:`TIP_FLOP` 0.12 → 0.40、`MAX_ESCROW` 50 → 5,000、`pick_miners.py` 按含超时的完成率排并扩到 16 个候选(自测 160 → 167 ALL OK,提交 7d1a726);守护进程 13:19 UTC 用新值重启;下一笔最早 01-02 11:18:55 UTC 之后

- **授权**:汇报里我问「这三件都按建议改吗?」,用户答以后都按建议来、不用再问。从今天起这类建议(参数、脚本、升级、恢复)我直接做:先写测试 → 自测 → `/verify` → 提交 → 扫描后 push,汇报里写明做了什么和风险。安全约束和公平规则不放松。
- **`TIP_FLOP=0.40`**(`agent_daily.sh`;era 仍 32):01-01 的 25 个块里 `forceOpen` 的 tip p10 0.25 / p50 0.36 / 最高 0.85,`timeout` p10 0.11 / p25 0.12 / p50 0.61;0.12 那笔 `timeout` 180 秒没进块,0.30 的 42 秒进了。0.40 在开通道的中位数之上、超时的中位数之下。`fee_room` = 余额 − 0.01 − 1.25 × (开通道费 + 恢复费 + 2 × 0.40)。
- **`MAX_ESCROW=5000`**:faucet 的 `rolling24HourCapFlop` 已是 10,000(领水 = min(floor(2 × 上一笔之后已结算),10,000 − 过去 24 小时已领)),50 的上限只把每轮净得封在 50。顺序没变(领水卡着 → 先大额;有了结算 → 1.3 优先),大额 = `fee_room`:钱包 122.37、乘数 100 倍时 **118.485408**。整笔 escrow 会话期间锁住;失败时 `timeout` 退回,只亏手续费和两个 tip(约 3.1)。**我方只验证到 49.999999 → 领 99;更大的会话结算后记下领水金额**(预期 floor(2 × escrow))。
- **`pick_miners.py`**:排序和三档门槛(0.95 / 0.90 / 0.80)改用含超时的完成率 — `doneRate24h`,索引没给就用 `outcomes24h` 的 settled / (settled + timeout),再没有才用 `successRate24h`;候选 6 → 16(`LIST`),每个运营者仍最多 2 台;`main()` 有 `__main__` 保护。起因:`successRate24h` 不算超时,几乎人人 1.00(m60.flopmesh.com 完成率 0.585 也是 1.00);12-31 选中的矿工 24 小时 155 笔里 19 次超时;01-01 早上六个候选全满。
- **自测**:160 → 167 ALL OK(常量的 14 条检查先写、先红;选矿 7 条在假索引上跑)。ruff 通过,mypy 只有原有的 2 条(`pick_miners.py` 的 `integer`、`machines`)。
- **守护进程**:12:55 UTC 停,13:19:10 UTC 重启;13:21:11 第一轮 `multiplier_high`(乘数 100,`fallback_paid` 2 / 3)。当天那一笔 11:18:55 UTC 已用,**下一笔最早 01-02 11:18:55 UTC 之后**,是新参数下的第一笔:escrow 约 118(空跑时 16 个候选里 5 个装得下:miner.flaffargue.xyz、m09.ambitiouslabs.duckdns.org、152-53-197-146.sslip.io、flop-miner-176-159-167-168.sslip.io、flop.ajpanda.com)。会话在跑时只看日志;失败先看 `rpc_log`;通道没被关掉就按下一节手动恢复(`FLOP_TIP` 从 0.50 起往高试:守护进程已经用过 0.40)。

## 2027-01-01 — 新一天 10:45 UTC:连续第二天会话失败(同样的 `UNCLASSIFIED`);守护进程的 timeout(tip 0.12)没进块,手动用 tip 0.30 退回(钱包 122.37);守护进程开始记录 CLI 的 RPC 日志行

- **状态**:钱包 **122.36859683288819**、nonce 55、voucher 79.18170762、无未结通道。今天的尝试净 −2.6632。下一笔最早 01-02 11:18 UTC 之后。
- **经过**:10:46:30 UTC `miners_full`(前 30 个候选里只有 2 个有空位);11:18:55 UTC 开 49.999999(romansoninvest-04,14b),矿工 ack 了,24 分 21 秒后 CLI 报 `SESSION_FAILED`("direct session failed; on-chain recovery failed",两个阶段 `UNCLASSIFIED`,recovery 停在初值 = SDK 的恢复在第一次读 finalized 状态就抛了异常,没发交易);12:19:24 UTC 守护进程发 `timeout`(tip 0.12)没进块("no block seen in 180 s"),id 进 `agent_recovered.txt`,不再重发;我停守护进程,`FLOP_TIP=0.30 FLOP_ERA=32 powershell -NoProfile -ExecutionPolicy Bypass -File E:/flop/channel_recover.ps1 -Call timeout -ChannelId 0x3724…`,12:28:27 UTC 进块(交易 `0xd4c4a13b…`,1.69206994574),escrow 退回;清空 `agent_channels.txt`,日志补一行 `recover`;12:47:57 UTC 重启守护进程。
- **手动恢复的做法(01-01 起)**:守护进程自己发过一次没进块的通道,不会再发。停守护进程 → 看 tip 的百分位(当时用临时探针 `tip_percentiles`;14:26 UTC 起 `block_tips.js` 自带百分位,`FLOP_TIP` 也从 1.00 起试,见「2027-01-01(续2)」;今天 `timeout` 的 tip p50 是 0.61)→ `channel_recover.ps1` 的 `FLOP_TIP` 从 0.30 起往高试(没进块的交易不花钱;era 32,约 67 秒就知道结果)→ 确认通道 closed、余额回来 → 删 `agent_channels.txt` 那一行 → 日志补一行 `recover` → 起守护进程。`fallback_paid` 守护进程已经记过的不用再补。
- **诊断**:公共 RPC 的 WebSocket 会掉线(只读监视器 24 分钟 621 次读、1 次掉线,`1006:: Abnormal Closure`,3 秒重连),SDK 的会话和恢复都不重试;形状吻合但未实证。**已改(提交 820b7d2)**:`cli_json` 把 CLI 输出里 `API-WS:` / `RPC-CORE:` 行另起一行打印(最后 6 条、去重、去时间戳、截到 160 字符),`spend_one` 作为 `rpc_log` 写进 `settled` / `failed` 行;`cli_json` 的输出只用换行结尾。自测 153 → 160 ALL OK。**会话在跑的时候不要从本机读链。**
- **tip**:块又满了(30 个块 4,431 笔)。`forceOpen` 的 tip p10 0.25 / p50 0.36;`timeout` p10 0.11 / p25 0.12 / p50 0.61。`TIP_FLOP=0.12` 不够了;13:19 UTC 起提到 0.40(见上一节)。
- **调试的坑**:手工 `source` 守护进程的函数后跑 `spend_one`,替身 `log` 要定义在 `source` **之后**,否则真 `log()` 把假的 `settled` 行写进真日志(01-01 12:35:38Z 发生过一次,已删)。最稳妥:不跑 `spend_one`,只跑纯函数。
- **其余读数**:哨兵、docs(46 页)、黄皮书(D-0562)、npm(cli 0.15.1 / sdk 0.20.0)、releases.json 都没变;新 issue #4739–#4768(#4739:faucet 01-01 06:40:57 UTC 见底、07:46:55 UTC 多签补 3.85 亿;官方 X:给 2,042 台矿工退 4 天的净手续费 — 矿工侧);faucet 余额 3.63 亿、排队 149;链上 miners 50,817、验证者 657、`minerBlockRewardsPaid` 37,324,800(6 期)、乘数 89.8–100;WS 3/3;只读后端 503。

## 2026-12-31 — 新一天 07:58 UTC:运行时升到 1014062 → CLI 升到 0.15.1 / SDK 0.20.0;每天那一笔矿工 ack 了但会话没完成,守护进程带 tip 超时退回(钱包 125.03);faucet 的 24 小时上限 100 → 10,000

- **状态**:钱包 **125.0318042251932**、nonce 53、voucher 79.18170762、无未结通道。12-30 那一笔的领水 +99 在 12-30 03:59:49 UTC 到账(钱包 127.515);今天的尝试净 −2.4832。
- **运行时 1014062**:第一轮 07:59:41 UTC 就回 `Unsupported runtime spec version 1014062`(签名前拒,不花钱,`fallback_unused`)。npm 当天出了 sdk 0.20.0(03:45 UTC)和 cli 0.15.1(03:51 UTC)。**升级照 2026-12-24 的九步**:`cli.new` 里 `npm install --no-audit --no-fund`(18 秒、121 个包)→ 确认 `cli.new/node_modules/@flop-labs/sdk/dist/runtime-compatibility.js` 的 `SUPPORTED_SPEC_VERSION_RANGE.max` = 1_014_062 → `mv cli/node_modules cli/node_modules.bak-0.13.0`、`package.json` / `package-lock.json` 各留一份 `.bak-0.13.0`,换入新的 → **两个本地补丁**:这次不用改代码,SDK 0.20.0 的 `transaction-signer.js`、`compute-channel/fee-guard.js` 与 0.18.0 的原文件逐字节相同,直接从 `node_modules.bak-0.13.0` 拷过来(sha256 `3394ede7…` / `a6acf24d…`)→ `bash agent_daily_selftest.sh`(153 ALL OK)→ `node cli/node_modules/@flop-labs/cli/dist/cli.js --version`(0.15.1)。**升级前先停守护进程**(这次 08:03:34 UTC 停、08:23:41 UTC 起)。
- **新 CLI 的只读报价**:`session run … --quote` 不签名,打印 `open_call` / `required_flop` / `max_opening_fee_flop` / `refund_fee_covered` / `miner_payout_flop` / `refill_minimum_flop` / `fee_multiplier` / `max_fee_multiplier`(50 FLOP 那一笔:需要 50.885、最高开通道费 0.8852、退回费 1.3921 够付、矿工所得 42.5、上限 100 = 本地补丁生效)。以后升级完先用它验一遍再启动守护进程。
- **今天这一笔(08:25:39 UTC)**:escrow 49.999999、force、矿工 `5EHqgj2Ng1EeLy4vGFCRHniK558mzsJCDiFh9XyPzEmGZMJ9`;开通道带 tip 进块(手续费 + tip 0.971137446565,nonce 52,通道 `0xe3e213f1…`),矿工 ack 了,但 18 分 25 秒后 CLI 报 `SESSION_FAILED`("direct session failed; on-chain recovery failed",两个阶段都是 `UNCLASSIFIED`),CLI 的恢复没发交易。守护进程 09:16:20 UTC 自己发带 tip 的 `timeout`(交易 `0x61cbb0fe…`,手续费 + tip 1.51206994574),escrow 退回。**带 tip 的 `timeout` 第一次在线上跑通。**
- **faucet 规则**:`rolling24HourCapFlop` 100 → **10,000**,排队容量 2,800 → 5,000,镜像 0.1.931;`refillSpendMultiplier` 仍是 2。领水 = min(floor(2 × escrow), 10,000 − 过去 24 小时已领)。faucet 余额 4,000 万,24 小时已付 3,709 万。
- **其余读数**:docs 变 2 页(`deepseek`、`testnet-validator-seats`)+ testnet 索引和 `run-miner?network=testnet`;releases.json `5472ce3accac`(miner-worker 0.1.929);黄皮书 D-0562 没变;新 issue #4690–#4738;`block_tips.js`:不带 tip 的 66 / 1,727(多数是不带签名的),`forceOpen` 最低 0.0550;RPC WebSocket 3/3;只读后端恢复(200);公共 RPC 只留最近约 570 个块的状态(更早的块 `4003 State already discarded`,`settle_watch.js` 往回读事件读不到)。
- **教训**:①`pick_miners.py` 的 `successRate24h` 不算超时(几乎所有矿工 1.00),今天选中的矿工 24 小时完成率只有 0.88、选之前 30 分钟没结算;②CLI 的"on-chain recovery"可能一声不响地失败(nonce 不动),通道要等守护进程下一轮(最长 30 分钟后)才超时;③运行时升级后 npm 的对应版本是当天凌晨发的,早上第一轮就会撞上。

## 2026-12-30(续)— 全盘复查(02:30 UTC):清单 13 项不变,无增删;只有生态读数在动;M5 标题记上"不租"

- **结论**:每日项仍 T1(S1、S2、S3、S5);没有可新增或该删的。M5 标题从"评估中"改成"已评估:不租 — 只留触发"。
- **新东西**:SDK 0.19.1 / CLI 0.15.0 只给 broker / 矿工 worker 与 registrar 带 tip("wallet transactions still carry no tip")→ 不升级;黄皮书托管页正文没变(D-0562),仓库 #371–#374;trackingport 1,674(settling 1,057 / quiet 581 / not-acking 36)、hayesfloptribe 927、flopmesh agent 供应 114,786,495.99、矿工推理 97,568,521.59;网关 11 个模型;gpus 快照 1,596 行(02:19 UTC);日报仍是 Issue 15;sitemap 37 URL;组织 8 仓库;PyPI flop-sdk 0.8.0;新闻:12-28/29 测试网 AI 结算单日新高、>97% 成功(矿工侧),无 agent 规则变动;faucet degraded,领水重试中。

## 2026-12-30 — 新一天 01:32 UTC:守护进程停了 39h14m,已拉起;每天那一笔(49.999999,force)链上合作结算了但 CLI 没看见;守护进程自己补记 `settled`;领水重试中

- **状态**:拉起后钱包 79.48614806406319 → **28.5150116174982**、nonce 51、voucher **79.18170762**(+0.00000596)、无未结通道。
- **那一笔**:01:33:50 UTC `fallback_try` escrow 49.999999、force、矿工 `5F54HAmuarxkPuxoDhe7GvvpbakCTNAuCDGZDVLNuwgRnWnu`;开通道带 tip 0.12 上链(手续费 + tip 0.971137446565,通道 `0x247e9ad5…6ac18`);CLI 01:52:06 UTC 报 `SESSION_FAILED` / `RECONCILIATION_UNKNOWN`("cooperative settlement outcome unknown");链上通道 `closed`、voucher +0.00000596(= aggregateGn 298 × 2e-8) → **合作结算了**。守护进程 01:53:47 记 `fallback_paid` 3 / 3 后 `stopped`。
- **守护进程**:重启 01:58:07(pid 2699)→ 01:59:19 `settled`(settled_unseen,"seen on chain after the CLI lost it"),`fallback_paid` 归 0,01:59:38 `multiplier_high`;02:00:09 再起(pid 2820)进领水,faucet degraded(排队 200),`still_trying` 10 / 20 次,还在重试;应领 ≈ 2 × 49.999999 → 99。
- **其余读数**:链上 01:3x UTC 头 2,172,371、spec 1014058、miners 40,034、验证者 607、`minerBlockRewardsPaid` 31,104,000(5 期)、乘数 100、forceOpen 0.91071706778175 / timeout 1.3920699457;faucet 01:3x open / signingHeld false / accepting true / 排队 1,487;WS 3/3;只读后端 503。哨兵只有 releases.json `02180b84fbb6` → `8bb5d1722164`(miner-worker 0.1.906;DeepSeek-V4.1-Flash-1017 后端镜像 v0.1.905);docs 46 页没变;npm cli 0.15.0(12-29 15:52 UTC)、sdk 0.19.1(12-28 19:41 UTC)、client 0.3.0 — 官方会话交易仍不带 tip,本地补丁照旧,不升级;新 issue #4591–#4689(99 条);`block_tips.js`:0 / 1,023 不带 tip(块 2,172,471–2,172,485),最低 forceOpen 0.0884、timeout 0.0700、openChannelWithProfiledOffer 0.0575;KV 笔记 01:38:26 UTC 已刷(114B)。

## 2026-12-28 — 新一天 02:22 UTC:12-27 的通道守护进程自己退回了;恢复日志的解析 bug 修了(自测 153 ALL OK)

- **状态**:钱包 **79.48614806406319**、nonce 50、voucher 79.18170166、无未结通道。守护进程 12-27 15:07 UTC 之后停了 11h14m,02:22:26 UTC 拉起,02:33:32 UTC 为装修复重启(pid 7985)。12-27 13:48 那一笔试过(`fallback_used` 1),下一笔最早 12-28 13:48 UTC 之后;`fallback_paid` 2 / 3。
- **恢复**:12-27 14:43:59 UTC `recover_expired` 对 `pendingAck` 到期的 `0xf9b8ee38…8ce1` 发带 tip 0.12 的 `expireForceOpen`,上链(手续费 + tip 0.84128694574),退款 49.999999。带 tip 的恢复第一次在线上跑通。
- **bug(12-28 修)**:`recover_expired` 里 `${line% * }` 写了两遍 → deadline 成了 `2064609 49.999999` → `log()` 的 `json.loads` 失败、什么也不写(stderr 进隐藏窗口)。改成 `read -r deadline escrow call`。另:`fallback_unpaid` 改成看日志(最后一条 fallback 相关结果是 `fallback_unused` 才在恢复后补记 `fallback_paid`),原来按余额差判永远不触发。自测 153 ALL OK。**教训**:任何 `log "…$var…"` 里嵌变量拼 JSON,先在自测里用真的 `log()` 走一遍(假 `log` 会把这类错误全遮住)。
- **其余读数**:链上 02:2x UTC 头 2,087,512、miners 39,759、验证者 592、`minerBlockRewardsPaid` 24,883,200(4 期);faucet open / signingHeld false / accepting true / 排队 1,046;WS 3/3;只读后端 503;哨兵 3 页变了、docs 3 页正文变了、releases.json `02180b84fbb6`(miner-worker 0.1.898)、npm 不变、新 issue #4572–#4590。

## 2026-12-27(续)— 用户同意带 tip:SDK 的可选补丁、守护进程的改动、第一笔试跑

- **本地 SDK 补丁(不入库,重装 CLI 后要重打)**:`E:\flop\cli\node_modules\@flop-labs\sdk\dist\transaction-signer.js` 的 `signAndSend` — `FLOP_LOCAL_TIP`(FLOP)设了就带 tip,并按 `FLOP_LOCAL_ERA`(默认 32)块签名;原文件 sha256 `92b996525f6d88c60ce6847e82e5cd90241017370088aaba0ecb09e193323554`。CLI 的 `session run` 走 SDK 的 `runDirectSession` → `FlopChainSubmitter.submitTransaction` → `watch-transaction.js` → 这个 `signAndSend`,会话里 agent 的每一笔(forceOpen、timeout、expireForceOpen、forceSettle)都经过它。自测有两条直接跑这个模块。官方 SDK 带 tip 时(看 npm 的发行说明、#4398)换回官方版并撤掉它。
- **守护进程**:`TIP_FLOP=0.12`、`TIP_ERA=32`;`fee_room` 多扣两个 tip;`expired_channel` / `recover_expired` 处理 `pendingAck`(`expireForceOpen`)和 `open`(`timeout`),都带 tip;迟到的开通道记 `fallback_paid`;`settled_unseen` 跳过自己恢复过的通道;`cli_json` 读 CLI 的回答。自测 151 ALL OK。
- **第一笔试跑(13:46:44–14:05:36 UTC,守护进程单轮)**:第一次开通道 32 块内没进块(过期,免费);第二次 74 秒进块(块 2,064,012,通道 `0xf9b8ee386771a12dabe80cb6a2e3abf5fd19fd4d7ce2b2f725ee7c71dbfa8ce1`,手续费 + tip 0.971137446565,nonce 49,钱包 → 30.327436009803197)。矿工 `5Fnq2AyPWLRitK…`(mg71.stardragonfantasy.cfd,qwen3-4b;链上结算 1,374 笔、forceOpen 过期 127 次)没有 ack,通道停在 `pendingAck`(ackDeadline 2,064,609);CLI 等了 12 分 53 秒放弃。CLI 的回答没读出来(链上库的日志行带花括号排在 JSON 前面)→ 通道号丢了,所以补了 `cli_json`;通道那一行是手动写进 `agent_channels.txt` 的(余额 30.327436009803197),14:11:48 UTC 拉起的守护进程会在 ackDeadline 之后的下一轮自己发 `expireForceOpen`。
- **每天读一次**:`node E:\flop\block_tips.js 15` — 不带 tip 的能不能进块、最低 tip 是多少。

## 2026-12-27 — 新一天 12:32 UTC:81 领到了;链上不带 tip 的交易进不了块;迟到进块的通道手动加 tip 恢复(钱包 81.29857245636819);守护进程已停

- **状态**:钱包 **81.29857245636819**、nonce 48、voucher 79.18170166、无未结通道。**81 领到了**(12-25 06:15:56 UTC 进队,回执 `0xd42bf5e4f526868b8823017dd6db6ff4`;06:21:01 UTC `granted via balance`),钱包 1.99 → 82.9909968486332;冷却到 12-26 06:21 UTC(已过),但这一笔之后没有结算,faucet 不会再给。
- **12-25 的三轮会话都没成**:9 次 `open submission outcome unknown`;第三轮第一次的开通道在 CLI 放弃之后才进块(通道 `0xf80ae94dcc22ec5cede1b547317c2b87d5c37c782237212166b72c6e9c8a66e8`,块 1,958,732,escrow 49.999999,开通道费 0.8511374465250,nonce 47),矿工没有 ack,停在 `pendingAck`。守护进程只记 `channel_open`。
- **手动恢复的做法(以后照这个来)**:`FLOP_TIP=0.12 FLOP_ERA=32 powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\channel_recover.ps1 -Call expireForceOpen -ChannelId 0x…`。不带 tip 的调用 12-27 等了 180 秒没进块;带 tip 12:47 UTC 进了(tx `0xe3c9124a5ec36060dcba07cb3c6b894c525e424ae5ec0615ec89c1a169f2f986`,手续费 0.72128694574 + tip 0.12,事件 `ForceOpenExpired`)。恢复之后把 `agent_channels.txt` 里那一行删掉(否则低乘数时会被 `settled_unseen` 当成结算),并在日志里补一行 `fallback_paid`。`state` 是 `pendingAck` 且 `ackDeadline` 已过用 `expireForceOpen`;`open` 且过了 `maxDuration` 用 `timeout`。
- **为什么开不了会话**:12:44 UTC 连续 15 个 finalized 块里 1,685 笔签名交易全部带 tip(#4398、#4567 同样读到 0 笔不带 tip)。官方 SDK / CLI 不带 tip(0.18.0 的 `transaction-signer.js` 是默认选项的 `signAndSend`;0.19.0 在 `flop-submitter.js:187`、`wallet-reconciliation.js:172` 硬性要求 tip = 0)。进块条件:tip 超过很小的量就到最高优先级(#4361),然后先到期的先收(#4422),所以有效期要短(broker 用 32 块,worker 64 块)。
- **守护进程**:12:32:49 UTC 拉起,12:49 UTC 停掉(`-Stop`;不带 tip 的尝试只会迟到进块、锁 escrow)。锁文件 `agent_daily.lock` 是它留下的,下次启动会自动清。
- **其余读数**:链上 12:33 UTC 头 2,061,906、spec 1014058、乘数 100、forceOpen 0.9107 / timeout 1.3921、miners 39,471、验证者 592、`minerBlockRewardsPaid` 18,662,400;faucet `open`、`signingHeld: false`、`accepting: true`、排队 638、`/health` ok;WS 3/3;只读后端 503;哨兵 3 页变了、docs 两页正文变了、npm cli 0.14.0、releases.json `e3f43868ed24`、黄皮书正文变了(最大决议仍 D-0562)、network 新 issue #4445–#4568。

## 2026-12-25(续)— 全盘复查(02:10 UTC):S6 降为周频并入 W3;清单 13 项不变

- 每日项:T1、S1、S2、S3、S5。S6(X + 新闻)连续 8 次无产出,降为周频并入 W3(每周搜索最近一周新闻 + 试读 `x.com/flop_labs`)。没有新增每日项。
- 新东西:network #4403–#4444(42 条;agent 侧 #4422、#4421、#4432、#4435、#4417、#4418、#4404、#4403、#4409、#4416,无官方回复);黄皮书仓库 #371、#372,托管页未变;flop-labs 组织 8 个仓库(无新的);tag 未变;trackingport 1,703、hayesfloptribe 1,030、flopmesh agent 供应 113.83M;网关 8 个模型;sitemap 37;npm / PyPI 未变;KV 笔记还在。

## 2026-12-25 — 新一天 01:46 UTC:守护进程停了 15h51m,已拉起;faucet 从 12-24 00:00 UTC 起几乎停付(#4422),仍在停签

- **状态**:守护进程 12-24 09:54 UTC 之后随会话停了 **15h51m**(12-24 08:05–09:54 UTC 那 1h50m 一直在领水,150 次都是 `signing_held` / busy,领到 0 次),01:46:48 UTC 拉起(日志 pid 1845)。钱包 **1.9909968486331968**、nonce 46、voucher 79.18170166、无未结通道(只读后端 503 → `open unknown`,nonce 没动)。链上 01:54 UTC:头 1,946,303、spec 1014058、campaign active、乘数 100、forceOpen 0.9107 / timeout 1.3921、miners 28,070、验证者 541、四个开关/计数仍是基线、`blockRewards.totalMinerRewards` 打印成十六进制(≈12,441,600)。faucet 01:48 UTC:规则没变,`signingHeld: true`、`accepting: false`、`indexerReady: true`、`pendingGrants` 1,411 → 5、余额 104,002,173,`/health` `status: degraded`。守护进程 01:52:05、01:53:55 UTC 两问都是 `signing_held`(同一 nonce `1798163521334`)。RPC 的 WebSocket 3/3 通;规则页与 faucet 规则哈希不变;docs 46 页不变;releases.json `559d56f2c2f7` 不变;npm 不变。
- **faucet 几乎停付(#4422)**:付款每笔带 5 FLOP tip、有效期 1,024 块;块满时先服务最早过期的交易,1,024 块的付款排到最后;付款一笔一笔签。链上付款数 12-23 21:00–24:00 607 笔 → 12-24 00:00–05:00 86 → 05:00–16:00 47 → 16:00–20:23 22。等 faucet 自己恢复,不改任何东西。
- **其他新 issue**:#4421(offer 开通道在 100 倍下 `offer open outcome unknown`,CLI 0.12.2 / SDK 0.18.0,没扣费)、#4432(买方周报:结算约 60%、无回复约 25%、失败或未知约 10%,escrow 中位约半小时退回)、#4435(结算中通道在 challengeEnd 后仍锁着;timeout 费高于 escrow)。没有官方回复。

## 2026-12-24 — 新一天 07:55 UTC:守护进程停了 73h38m;运行时 1014058 → CLI 升到 0.13.0;矿工区块奖励上线(M5 触发)

- **状态**:守护进程 12-21 06:17 UTC 之后随会话停了 **73h38m**(12-22、12-23 没有会话,那笔应领的 81 一直没领),07:55 UTC 拉起,08:05:51 UTC 因升级 CLI 重启(日志 pid 1402)。钱包 **1.9909968486331968**、nonce 46、voucher 79.18170166、无未结通道。链上:spec **1014058**、乘数 100、forceOpen 0.9107 / timeout 1.3921。faucet 规则没变,`signingHeld: true`。
- **升级做法(以后 spec 再变照这个来)**:①`node channel_state.js --quick` 看 spec;②查 npm:`@flop-labs/cli` 的最新版、它的依赖和 release notes(要写明认新 spec);③停守护进程;④新建 `E:\flop\cli.new`,放只含 `"@flop-labs/cli": "<版本>"` 的 `package.json`,`npm install --no-audit --no-fund`(12-24 用了 18 秒、121 个包);⑤确认 `cli.new/node_modules/@flop-labs/sdk/dist/runtime-compatibility.js` 的 `max` 不低于链上 spec;⑥`mv cli/node_modules cli/node_modules.bak-<旧版本>`,把新的 `node_modules`、`package.json`、`package-lock.json` 换进 `cli`,删 `cli.new`;⑦重打 100 倍补丁:`cli\node_modules\@flop-labs\sdk\dist\compute-channel\fee-guard.js` 的 `50n` → `100n`(带注释和原文件 sha256);⑧`bash agent_daily_selftest.sh`(137 ALL OK)、`node channel_state.js --quick`、`node channel_lookup.js --open`、`node cli/node_modules/@flop-labs/cli/dist/cli.js --version`;⑨启动守护进程,看第一轮领水和会话;跑通后删备份。**不要 `source` 整个 `agent_daily.sh` 来调试。** **2027-01-01 起本地补丁是三个(多了读链重试),重打做法见「2027-01-01(续2)」一节。**
- **这次装的是**:CLI 0.13.0 / SDK 0.18.0 / client 0.3.0(补丁后的 `fee-guard.js` sha256 `a6acf24d7aeb4a9279c9011f3f8feaaf347fa60b824f8f0c759d917879e5d103`);旧的一份在 `cli/node_modules.bak-0.12.3`,新 CLI 跑通第一笔领水和会话后可以删。SDK 0.19.0(12-23)有破坏性改动,没装。
- **矿工区块奖励上线(M5 触发)**:从块 1,729,879(12-21 00:42 UTC)起,每 86,400 块(约 33 小时)一期,每块 96、矿工分 75%,按期内合作结算核实的 G_n 分,期末自动分发并铸 MinerBlockReward voucher(主网按矿工池兑换,25% 可用、其余靠挖矿解锁,兑换率活动结束才知道)。第 17 期:1,661 台矿工有额度,`totalPeriodGn` 9,650.7 亿;我方 12-21 用过的 flop-sm1 有 5,749 万 G_n ≈ 367 个 voucher / 期。每 G_n 的区块奖励 voucher 约是推理 tariff 的 320 倍。未知:池子大小、兑换口径、新矿工的流量、主网价格。矿工侧校准问题很多(#4380、#4394 等)。**如果我方自己开矿工,agent 线必须把它排除出 `pick_miners.py`。** 要不要做完整的租卡评估,等用户定。
- **其余读数**:docs 46 页(新页 `deepseek`;容量改由签名的 GPU 测量决定);黄皮书决议号 D-0562;releases.json `559d56f2c2f7`(miner-worker 0.1.865,模型 18 个);KV 笔记 08:06:30 UTC 已刷(12-31 前再刷);RPC 的 WebSocket 6/6 通;GitHub 匿名限额被同出口 IP 占满时改读网页(issue 列表的 JSON 嵌在页面源码里);X 主页读不到时用搜索 + 新闻转述。和我方有关的 issue:#4382、#4393(faucet 的续领回执和实际转账对不上)、#4395(余额 0.87 的死锁)、#4401 / #4398 / #4396(块是满的,不带 tip 的开通道会过期 — 开不成是不花钱的空试)。

## 2026-12-21(续4)— 用户同意:守护进程自己补记"CLI 没看见的结算"

- **规则(06:15 UTC 起)**:CLI 说出通道号时,守护进程把当时的余额一并记进 `agent_channels.txt`(行格式 `通道 id 余额`)。之后读到这个通道在链上已关闭:余额和记下的一样(差 < 0.5 FLOP)= escrow 付给了矿工 = 结算 → 补记一行 `settled`(带 `note: seen on chain after the CLI lost it`);余额回升了 = 退款 → 只忘掉;读不到余额 → 保留清单,这一轮不花。
- **效果**:下面(续3)里那种日志(`fallback_try` → `failed` `RECONCILIATION_UNKNOWN` → `fallback_paid` → `stopped`)之后,下一轮自动多一行 `settled`,付费尝试计数归零,领水判断正确。在那之前发生的那一笔是手动补的。
- **调试守护进程的函数时不要 `source` 整个 `agent_daily.sh`**:它没有"只在直接运行时才跑"的保护,`source` 等于真跑一轮(06:10:52 UTC 我踩过一次,那一轮没花钱)。只用自测的办法:`source <(sed -n '1,/^# ---------------------------------------------------------------- main/p' agent_daily.sh | sed '$ d')`。

## 2026-12-21(续3)— 本机代理断线一小时;05:36 UTC 开了约 40.51 那一笔,矿工 05:41:49 UTC 结算;CLI 没看见,`settled` 手动补上

- **经过**:02:59:50 UTC 起守护进程卡在一次读链上(读链的脚本没有超时);04:05–05:31 UTC 本机代理(v2rayN / xray)上游不通,官方主机全部连不上;05:31 UTC 恢复,05:36:09 UTC 开通道(flop-sm1.kevalin.tech,qwen3-4b,escrow 40.514403,手续费 0.8465),矿工 05:41:49 UTC 结算(`aggregateGn` 298)。钱包 1.9909968486331968、nonce 46。
- **新的一种失败形态**:日志是 `fallback_try` → `failed`(`RECONCILIATION_UNKNOWN`,"cooperative settlement outcome unknown")→ `fallback_paid` → `stopped`。意思是 CLI 等结算时 RPC 掉线、先放弃了;矿工往往在几分钟后照样结算。守护进程下一轮只把通道 id 从 `agent_channels.txt` 去掉,**不补记 `settled`**。
- **看到这种日志时怎么核对**(都只读):
  1. 通道关没关:`node E:\flop\channel_lookup.js <通道 id>`(WS 不稳时多试几次),`state` 是 `closed` 就是结束了。
  2. 是结算还是退款:`https://testnet-reader.flop.network/api/accounts/<矿工 ss58>/transactions` 里找 `settle computeChannel`,再读 `/api/transactions/<hash>` 看 `Settled`(`minerPaid`、`aggregateGn`、`cooperative`)。余额没有回升 = escrow 付给了矿工 = 结算;回升了 = 退款。
  3. 06:15 UTC 起守护进程自己补记(见(续4));只有在那之前发生的才需要手动补 — 在 `agent_daily.log` 末尾追加,格式同守护进程的 `settled` 行,`ts` 用链上时间,加 `"note"` 写明是手动补的:
     `{"ts": "<结算时间>Z", "step": "spend", "result": "settled", "miner": "<ss58>", "via": "force", "escrow": <金额>, "channel": "0x…", "settle_tx": "0x…", "aggregateGn": <G_n>, "note": "appended by hand …"}`
     不补的后果:这一笔算成"花过钱的失败"(付费尝试 1 / 3),并且守护进程以为上一笔领水之后还没有结算。追加不用停守护进程。
- **代理断线时**:守护进程停在哪一轮就停在那里,网络回来自己接着跑,不花钱;用户看 v2rayN 的节点即可,不要替用户动代理。
- **应领 81**,冷却 09:26:15 UTC 结束。待用户定:让守护进程自己补记这种 `settled`(见 tasks.md 变更日志 2026-12-21(续3))。

## 2026-12-21(续2)— 用户同意:每天那一笔,没花钱、没留通道的不再占当天的名额

- **规则(02:48 UTC 起)**:"每天那一笔"(`fallback_try`)结束后,`spend_one` 的回答是 1(链上没有通道)、余额读到了且没变 → 再记一行 `fallback_unused`,不占当天的名额,下一轮(10 分钟后)可以再开。`fallback_used` = `fallback_try` − `fallback_unused`(不小于 0)。
- **照旧算的**:余额变了(`fallback_paid`,自上一笔结算满 3 笔停)、通道未决(回答 2)、开了没服务已退回(回答 3)、余额读不到(按花钱算)。
- **日志怎么读**:`fallback_try` 后面跟 `fallback_unused` = 没花钱的空试(RPC 没连上、没有空闲报价、SDK 拒签之类);跟 `fallback_paid` = 花了钱;跟 `settled` = 结算。`python -I fee_summary.py` 的 `acted` 行三项都会列出来。
- **背景**:公共 RPC 的 WebSocket 12-20 15:34 UTC 起间歇不通(#4138、#4099),12-21 02:18–02:40 UTC 50 次升级请求 48 次被回 503;原来的规则下,连不上 RPC 的那一次会白占当天的一笔。
- **自测** 124 → 129 ALL OK;pyright 0 errors;ruff 通过。守护进程 02:46 UTC 停、02:48 UTC 重启。

## 2026-12-21(续)— 全盘复查(02:40 UTC):清单仍 13 项;黄皮书 D-0560 指向运行时 1014058(现有 SDK 认不到);公共 RPC 的 WebSocket 基本连不上

- **清单**:13 项不变,没有要删的;四处并进现有条目(T1 每天读 RPC 的 WebSocket、S1 每天读黄皮书决议号、S3 加 1014058 的准备和 GitHub 的备用读法)。
- **黄皮书 D-0560**(托管页的最大决议号 D-0559 → D-0560;镜像仓库没动):矿工校准改成直接的 BF16 GPU 探测,状态 CANDIDATE(1014058),矿工侧,agent 规则没变。
  - **要做的准备**:已装的 SDK 0.17.2 是白名单(`dist/runtime-compatibility.js` 的 `SUPPORTED_SPEC_VERSIONS` 到 1014057)。运行时一升到 1014058,`session run` 和领水都会报 `Unsupported runtime spec version 1014058`,不签名、不花钱。**看到 `channel_state.js` 的 spec 变成 1014058 时**:①查 npm 有没有列出 1014058 的 `@flop-labs/sdk` / `cli`(看包里的 `runtime-compatibility.js`);②没有就等官方 X 点名版本;③升级 `E:\flop\cli` 后看 `fee-guard.js` 的 `DEFAULT_SDK_MAX_FEE_MULTIPLIER_RAW`,不是 100n 就重打补丁,再跑 `agent_daily_selftest.sh`。
- **公共基础设施降级**:RPC 的 WebSocket 02:18–02:40 UTC 50 次升级请求 48 次被回 503(HTTP JSON-RPC 正常);只读后端 502;faucet `/health` 503 `degraded`、`claimService.indexerReady: false`、`sponsor.miner: low_balance`;守护进程 02:24 UTC 之后卡在 RPC 闸门(没读到链不占当天的名额)。
  - **闸门卡住时的手动读法**(HTTP,不受影响):`curl -s -H 'content-type: application/json' -d '{"id":1,"jsonrpc":"2.0","method":"chain_getHeader","params":[]}' https://testnet.flop.network/`。
  - **不要为了绕开它去用第三方的 RPC 签名**:SDK 按 RPC 给的元数据编码交易,来路不明的 RPC 能把调用换成别的(转给别人的地址),官方只有一个地址,没有备用的。
- **没变的**:sitemap 37 个 URL;GitHub 组织 8 个仓库;`releases.json` `0059fb67b0ce`;npm cli 0.12.4 / sdk 0.17.2(其余包 pi 0.3.9、contracts 0.2.0、tclk 0.1.0 都旧);PyPI 0.7.2;docs 45 页;ecosystem-pulse Issue 15;X 没有新帖;搜索只有第三方空投指南站。
- **生态**:trackingport 712 台(settling 606);hayesfloptribe 381 台;gridnode-ops 乘数 99.43、regime `wait`;flopmesh 累计结算 8,245,583 笔 / 123,784,489 FLOP,agent voucher 供应 113,552,043 / 1,824,562 户,区块奖励腿 0。

## 2026-12-21 — 新一天 01:48 UTC:守护进程停了 2h25m,已拉起;钱包 43.35;下一笔(约 40.51)等 03:54 UTC 之后;公共 RPC 的 WebSocket 在抖

- **状态**:12-20 23:23 UTC 会话结束守护进程停,12-21 01:48 UTC 拉起(**2h25m**,日志 pid 246)。钱包 **43.3518512951582**、nonce 45、voucher 79.1816957、无未结通道 — 没花钱。乘数 100 倍(24 小时 `multiplier_high` 95 个读数,最低 63.4 倍,12-20 09:26 UTC)。链上 01:52 UTC:spec 1014057、campaign active、miners 24,129、验证者 437、四个开关/计数仍是基线、forceOpen 0.9057 / timeout 1.3562。
- **下一笔**:上一笔(`fallback_try`)是 12-20 03:54:19 UTC 开的,24 小时没到,所以 01:50、02:10 UTC 两轮都是 `multiplier_high`。约 40.51 的那一笔在 **03:54:19 UTC 之后的第一轮**(守护进程每 10 分钟一轮,约 04:00 UTC);乘数 ≤ 5 时随时开。结算后按公式应领 81(2 × 40.51 取整;上一笔 39 是 12-20 09:21 UTC 领的,冷却到 09:26:15 UTC,那时它已出 24 小时窗口,上限是整个 100)。
- **公共 RPC 的 WebSocket 在抖(新)**:`wss://testnet.flop.network` 的升级请求 02:18–02:22 UTC 18 次里 17 次被 Cloudflare 回 **503**(同一地址的 HTTP JSON-RPC 每次都通),SDK 的 WsProvider 0/6;01:50–01:55 UTC 3 次里 2 次连上。#4138(12-21 02:08 UTC)报 12-20 15:34 UTC 起回 404;#4099 的评论(12-20 23:18 UTC)报间歇掉线、会话超时。没有备用地址。
  - **对守护进程的影响**:RPC 闸门没读到就 2 分钟后再看(不占名额);但进了 `fallback_try` 之后连不上、没签名的那一笔照样算当天的尝试(`fallback_try` 在开之前就记,`fallback_used` 数它),而且失败后余额读不到会记成 `fallback_paid`。一句话:RPC 抖的时候,这一笔可能白等一天。 **02:48 UTC 起已改**:没花钱、没留通道的那一次记 `fallback_unused`,不占当天的名额(见(续2))。最坏的花费不变(没签名 = 0;签了没服务 = 2.26–3.4,满 3 笔停)。
  - **手动核对**:`curl -s -o /dev/null -w '%{http_code}\n' -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' -H 'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==' https://testnet.flop.network/` — 101 是通,503 / 404 是被拒。
- **其余读数**:faucet 规则没变、状态字段都正常(`signingHeld: false`、`indexerReady: true`、`status: open`、排队 18);docs 45 页没变;npm 仍 cli 0.12.4(不升),network 仓库 HEAD 没动(`ba36c917`);网关 9 个模型;本地 100 倍补丁在。`sv` 135 条全是验证者 / 运营方入驻。S6 没有新帖。新 issue 见 tasks.md(#4138、#4099、#4132、#4089、#4115、#4112 与我方有关)。

## 2026-12-20(续5)— 用户同意两件事:会话上限 19.99 → 50;T3 归档(清单 14 → 13 项)

- **上限**:`agent_daily.sh` 的 `MAX_ESCROW` 19.99 → 50(带注释)。依据:领水公式在我方身上三次对上(9.99 → 19、9.99 → 19、19.99 → 39),加上 12-19 从两个公开账户反推的规则 — 一轮净得 ≈ min(这一轮的结算总额,50) − 手续费,超过 50 的部分白花。`fee_room` 把会话限制在余额开得起的范围:余额 43.3518512951582、100 倍(0.9057 + 1.3563)时下一笔 ≈ **40.51**(`min(room, 50) − 0.000001`),按公式领 81;再下一轮余额约 82 → 结算 50、领 100;之后每天约 +49。失败的手续费和金额无关(100 倍 2.26,最坏 3.4),`FALLBACK_MAX_PAID=3` 不变;变的是单笔锁住的金额更大 — 矿工不服务时最长约 22 分钟后由 `recover_expired` timeout 退回。
- **先查过的容量(按 40.514403 算)**:m6 `fits true`(5537)、m2 `fits true`(4803)、edge-53 `fits true`(7408)、flopm3 `fits true`(1243)、anguschen `fits true`(1430)、2pale `fits false`(29908;昨天 19.99 时它有余量)。`pick_miners.py 40.51` 这一刻的候选已经换了名字(flopmary-med2.kevalin.tech、flop-sm1.kevalin.tech、flop14.tora-ai.jp、flopm4.duckdns.org、flop2.tora-ai.jp、jonathan-flop-06.b3iq.org)— 候选随成交指数每小时变,守护进程开通道前自己查 `fits`。
- **自测**:夹具里的大额一律改成 49.999999(50 减 0.000001 — 不是 49.989999),余额夹具 91.16;124 ALL OK。守护进程 14:53 UTC 停、14:55 UTC 重启(pid 179903),第一轮 `multiplier_high`(乘数 99.96,24 小时内已试过一笔)。停守护进程时看到还有 2 个 `bash.exe` 的命令行里带 `agent_daily` — 那是我自己挂的日志监视(命令里有 `agent_daily.log`),不是守护进程。
- **T3 归档**:等待器用 TaskStop 停掉(它每 10 分钟读一次乘数,只为把乘数 ≤ 2 的窗口叫回来);清单 14 → 13 项,T3 条目换成归档说明,原文保留在 tasks.md 变更日志 2026-12-20(续5)。**以后不再重挂 T3 的等待器**。WSL 里的东西(Node v22.24.0、CLI 0.12.3、Claude Code 2.1.346、`/root/work/technocore-guide-zh` 的干净克隆)和三个脚本(`coding_session.ps1`、`coding_session_wsl.sh`、`settle_watch.js`)原样保留。
- **现在的节奏**:乘数 ≤ 5 时随时开(余额能开的最大一笔,上限 50),否则 12-21 03:54:19 UTC 之后每天一笔;领水冷却到 12-21 09:26:15 UTC。

## 2026-12-20(续4)— 领到了:39.0(19.99 那一笔),公式在我方身上第二次验证;钱包 43.35

- **09:21:12 UTC 进队、09:26:15 UTC 到账**:faucet 的 indexer 09:22 UTC 已就绪(`signingHeld false`、`indexerReady true`、队列 221),守护进程的请求被受理(202,`{"success": false, "status": "pending", "receipt": "0xd61b2f91db93aa1319bcc3fc151c0ed8"}`);faucet 账户的 `utility.batchAll`(tx `0xa7346f18…`)09:21:20 UTC 转来 **39.0 FLOP**(受理后 8 秒;faucet 自己付了 5.91 的手续费)。之后用同一 nonce 去问,回的是 `faucet_busy` — 守护进程清掉 nonce 又问了约 5 分钟(最多 9 个新请求,都没被付款),到第 90 次的余额核对才发现钱到了(09:26:15 UTC `granted via balance`,12-19 改的那条规则第一次派上用场)。
- **这一笔的链上记录**:`computeChannel.forceOpen` tx `0xf033f223…`(03:54:43 UTC),escrow 19.989999 进托管账户,手续费 0.819010149956580663;settle `0xcc1c91dd…`(03:56 UTC,矿工提交);`agentVouchers` +0.00001358(679 G_n)。
- **读数**:花 19.989999,领 **39.0** — `min(2 × 上一笔之后已结算,100 − 过去 24 小时已领)`、取整,在我方身上第二次验证(前两次都是 9.99 → 19)。这一轮(12-19 04:27 → 12-20 09:26)净 **+18.19**;钱包 **43.3518512951582**、nonce 45、voucher 79.1816957。
- **现在的节奏**:冷却到 12-21 09:26:15 UTC;乘数 ≤ 5 时随时开 19.99 的常规会话,否则 12-21 03:54 UTC 之后每天一笔。上限放到 50 的提议仍待用户定 — 按公式,余额 43.35 时放到 50,下一笔约 41.5、领 83。
- **小瑕疵(没改)**:进队之后被付款的那几秒里,守护进程还会多问几次;没有重复付款的风险(faucet 有按地址的冷却),最多多等 5 分钟才记成领到。只读后端 09:26 UTC 恢复(HTTP 200)。

## 2026-12-20(续3)— faucet 停签(`signing_held`),领水卡住;守护进程学会按它给的等待时间重试

- **经过**:19.99 那笔结算后,冷却 04:27:35 UTC 结束;守护进程 04:40:14 UTC 起请求领水,到 07:06:42 UTC 共 240 次(`gave_up_for_now`):多数 `faucet_busy`,12 次 HTTP 503 `signing_held` — `{"success": false, "error": "The faucet is not signing grants right now (fence); nothing was reserved. Retry later", "reason": "signing_held", "action": "retry_later", "retryAfterSeconds": 60}`。
- **faucet 当时的状态(`/limits`)**:`signingHeld: true`、`claimService.indexerReady: false`、`faucet.status: unknown`、`funded` / `balanceFlop` 空、`sponsor.miner.status: unknown`(`sponsor_unavailable`)、`sponsor.validator` 同、`faucet.agent.queue.accepting: false`;`/health`、`/chain` 回 503。只读后端 `testnet-reader.flop.network` 03:57 UTC 起一直 502;#4083(04:07 UTC)报官方信箱 502。官方 X 没有通告。读 faucet 状态字段的办法:`/limits` 里按关键词(`open`、`status`、`sign`、`fence`、`funded`…)把非数值字段扫一遍。
- **改动**:`claim_step` 认两种回执 — `signing_held`、`indexer_unavailable`(08:12 UTC 出现:`{"success": false, "error": "Indexer unavailable; retry later", "reason": "indexer_unavailable", "action": "retry_later", "retryAfterSeconds": 60}`):保留 nonce,`CLAIM_RC=2`、`NEXT_WAIT = retryAfterSeconds + 45`(105 秒),日志记 `retry_later`(带 `reason`)。以前它们落进"结果未知"那一支,每 30 秒敲一次,240 次(2 小时 26 分)才歇一会。
- **走过的弯路**:先只认 `signing_held`(07:10 UTC 重启);08:12 UTC 出现 `indexer_unavailable` 后放宽成"凡 `action: retry_later` 都保留 nonce",08:15 UTC 重启后第一问是 `{"result": "retry_later", "reason": "faucet_busy", "wait_seconds": 66}` — `faucet_busy` 的回包也带 `action: retry_later`,却被留住了 nonce,而 busy 之后应当换更大的 nonce(Agent Guide:队列满时会撤回未签名的 grant 并把该 nonce 记为失败)。立刻停掉(只发过这一个请求)、改回只认这两种、删掉留下的 `agent_state.json`(`{"pending_nonce": "1797754541575"}`)。自测 120 → 124 ALL OK(加了一条:带 `retry_later` 的 busy 仍然清 nonce)。08:18 UTC 重启(pid 149003),第一问 `indexer_unavailable`、等 105 秒。
- **08:13 UTC faucet 的状态(`/limits`)**:`signingHeld: false`、`faucet.status: open`、funded、余额 56,462,785、`queue.accepting: true`、`/chain` 200,只剩 `claimService.indexerReady: false`(`/health` 仍 503;只读后端 503)。钱包 4.3518512951581965、nonce 45;indexer 一恢复,同一请求就会进队,应领 39。乘数 07:08 UTC 已降到 33 倍(gridnode-ops 的 regime 回到 `ok`)。

## 2026-12-20(续2)— 19.99 那一笔结算了(2pale,两分钟,开通道费 0.819);领水等冷却,应领 39;只读后端 502

- **03:54:19 UTC `fallback_try`**:上一笔 03:51:27 满了 24 小时之后的第一轮。2pale `5FRXQa8pXNGn1HZaX6RBSHwgAR4KfUEZHzk8S79SSbYaAZWB`,`https://2pale-tin-avocet.boarders.com.br`,`qwen/qwen3-14b`,force,escrow 19.989999,短提示词。这一轮挑的是 2pale(昨天按 9.99 算容量时它 `fits false`,今天对 19.99 有余量、通道速率最高)。
- **03:56:20 UTC `settled`**:通道 `0x6a714987cdac636bfd0ebbb3a9f513b90547eadbb6a5e6c4115e6b18e6a112bc`(块 1,674,331 开;`sla`:`maxTurns` 1、`maxDuration` 1200;链上 `state` = `closed`,`lockedComputeConsumed` 0),settle `0xcc1c91dd444f104e22c5aa96d03f39196e201b9effc675fb3544b583c9445b98`。两分钟。
- **账**:余额 25.16086044511478 → **4.3518512951581965**(付 19.989999 + 开通道手续费 **0.8190**,约 90.5 倍),nonce 45。链上 `agentVouchers` 79.18168212 → 79.18169570(+0.00001358 = 679 G_n × 2e-8)。`fallback_paid` 0 笔。
- **领水**:冷却到 04:27:35 UTC;按公式应领 39(2 × 19.989999 取整)。到账后记金额。
- **两个不灵的面**:只读后端 `testnet-reader.flop.network` 03:57 UTC 起一直回 HTTP 502(detail 和 list 都是;`channel_lookup.js --open` 这种时候会报 `open unknown`),这一笔的费用是从余额差算的;公共 RPC 有的节点对 `api.query.computeChannel.channels(id)` 报 `RPC-CORE: queryStorageAt … createType(Vec<StorageKey>) … Expected input with 32 bytes (256 bits), found 73 bytes`,换一个连接就好(4 次里 3 次成功)— 不是脚本的 bug。

## 2026-12-20(续)— 全盘复查(03:35 UTC):清单仍 14 项;没有影响我方的新东西;建议把 T3 归档(待用户定)

- **清单**:14 项,不增不删;没有可新增的每日项。
- **想删的一项 — T3**:7 天没等到乘数 ≤ 2 的窗口;前两次赔 1.678 FLOP;结算成也只值约 0.0612 个 voucher,2 倍乘数下和手续费打平;主线一天挣 19–39 FLOP,和它抢同一个钱包。建议归档,等用户定。
- **复核无变化**:`flop-labs/network` 只多了 cli v0.12.4 的发版提交,releases 12 个目录没有别的变化;org 8 个仓库;黄皮书 D-0559,新 issue #366(12-20 00:27 UTC,R3.4c 回答质量争议 — 提问帖);ecosystem-pulse Issue 15;sitemap 37;npm `tryflop` 0.2.2、`@flop-labs/pi` 0.3.9、`@flop-labs/contracts` 0.2.0,没有 agent-sdk / mcp / wallet。
- **社区工具**:gridnode-ops `/api/plan?budget=25` 按 G_n 排(5 笔 × 4.96、两台矿工、预计 0.0049 voucher),不含领水公式,`/api/gas` regime `wait`;hayesfloptribe 292 台(14b 145、4b 131、8b 12;245 行里 110 行 `degraded`;字段有 `effSuccessRate6h`、`lowSettlePaused`、`gasPaused`、`feePaused`、`maxEscrowFlop`、`operator`,没有 worker 版本;我方 6 个候选里只有 anguschen 在册,6 小时成交率 89.4%);flopmesh rpc-health `DEGRADED`(MODERATE);trackingport 534 台,没有版本字段,直连矿工上仍没有 DeepSeek。

## 2026-12-20 — 新一天 03:15 UTC:守护进程连续跑了 22 小时没停;钱包 25.16;乘数仍 100 倍;npm 出了 cli 0.12.4(暂不升);#4050 把一笔失败的损失上限提到最坏 3.4

- **T1**:守护进程(bash pid 22224)12-19 04:51 UTC 起一直在跑 — 上一个会话结束它又没有跟着停,24 小时没有停机,只有 `multiplier_high`(135 个读数,最低 73.8 倍,03:11 UTC 100 倍)。钱包 25.16086044511478、nonce 44、voucher 79.18168212、`open none`。链上 03:17 UTC:spec 1014057、campaign active、头 1,672,480 / finalized 1,672,478、miners 23,825、验证者 371(12-19 13:33 UTC 是 301)、四个开关/计数仍是基线、forceOpen 0.9057 / timeout 1.3563。下一笔 19.99 在 03:51 UTC 之后的第一轮;冷却 04:27 UTC 结束,按公式应领 39。
- **S1 / S2**:faucet 规则没变(排队 354 / 2,800;`ordinaryStarter` 池日额度已重置,剩 896,180;`refill` 池剩 38,399,421)。docs 的 `testnet-validator-seats` 12-20 改版(日期 12-11 → 12-20,基线 `31dfef0ce43b` → `50ad92f9b42f`;`docs_dates.py` 抓到的,哨兵不看这一页):每队最多 5 席;托管商占比上限(首批席位每家 ≤ 20%,追加席位 < 15%,Hetzner / OVH 的追加席位已关);确认的席位分批提拔进活跃集;活跃验证者上限 1,000、最终性委员会 100、最少 4、每滚动 24 小时新赞助 100 个。验证者侧,无动作。`sv` 12-20 03:01–03:17 UTC 回了 97 条,全是验证者入驻。
- **S3**:npm **cli 0.12.4**(12-19 17:28 UTC 发布;依赖仍是 sdk ^0.17.2 / client ^0.3.0)— 修复 Hermes launch / budget 对 broker key 模型白名单的判断、`flop validator join` 给提前提拔的赞助席位装会话密钥。agent 会话路径没变,**暂不升**(没有用得上的改动,升级会盖掉本地 SDK 的 100 倍补丁)。#4057 是我方 12-19 查到的 `--quote` 报错。网关 7 个模型。PyPI 0.7.2。
- **S5(新 issue 34 个)**:**#4050** — SDK 0.17.2 的 `forceClose()`:矿工服务了却没发布 TOPLOC 证据时,合作结算失败,它不做预检就发 `forceSettle`(100 倍下白付约 1.0–1.15,必然被拒 `RequiredToplocEvidenceMissing`),还把已确认的拒绝记成 `forceOutcomeUnknown`、跳过 `timeout()`,escrow 留在 Open。我方靠 `recover_expired` 兜底(过期后 timeout,约 1.35),所以一笔的损失上限从 2.26 提到**最坏约 3.4**,三笔上限相应是最坏约 10.2。**#4069** — miner-worker v0.1.815 / v0.1.826 的 force-ack 守护进程不看 `sla.max_duration`,440 多个块之后还会补确认过期的 PendingAck force-open,把矿工自己的槽位锁 3,600 个块。**#4058** — offer 路径四个通道全部超时、零结算。其余是卡死的钱包(#4081、#4074、#4053、#4052、#4046)、starter 被 `faucet_busy` 挡住(#4079、#4063)、SDK 对 5xx 的重试(#4060、#4059)、矿工与节点侧(#4072、#4070、#4062、#4061)、FLOP Chat(#4076、#4064)、#4073、#4067、#4065。
- **S6**:没有新帖。
- **后台**:哨兵(03:10 UTC 起)、T3 等待器(12-19 13:36 UTC 起)、等这一笔结果的监视。

## 2026-12-19(三续)— 全盘复查(当天第二次):领水公式从公开账户反推出来;清单仍 14 项

- **领水公式(新发现,12 个数据点全部吻合)**:**领水 = min(2 × 上一笔之后已结算的金额,100 − 过去 24 小时已领),不到 10 按 10,取整**。只算结算了的。
  - 我方:12-10 之前每笔 10(那时没有 `refillSpendMultiplier`);12-11、12-19 各 19(结算 9.99;12-19 开了 15.17,其中 5.18 后来退回,不算)。
  - #4042 的账户 `5DXbucYX…`:7 → 14、10.5 → 21、23 → 46、40 → **54**(5 小时前领过 46,滚动上限只剩 54)、50 → **46**(54 是 6 小时前领的)、50 → **54**、3.5 → **10**(保底)。两次领水只隔 5–6 小时。
  - #3953 的账户 `5HbeW9du…`:7 → 14、15 → 30、20 → 40、≥ 30 → **60**(封顶)。
  - 推论:每一轮净得 ≈ min(这一轮的结算总额,50) − 手续费,一天最多约 +50;一轮里结算超过 50 的部分是白花。我方守护进程按 24 小时冷却等(不改:上限是滚动 24 小时 100,多领不增加一天的总数)。
- **怎么查的**:临时脚本 `grant_evidence.py`(不在库里)读只读后端 — `/api/accounts/<地址>/transactions?limit=120`,我方自己发的 `computeChannel.*` 取单笔详情里转给托管账户(`5EYCAe5g…`)的那笔当 escrow、退回的那笔单列;faucet 账户 `5CcDr5Bc…` 的 `utility.batchAll` 详情里转给该地址的那笔当领水。按时间排,打印每笔领水和它之前累计开了多少。后端偶尔 503,每个请求重试 4 次。
- **清单**:仍 14 项,不增不删。没有可新增的每日项(今天新查的都是一次性的)。T3 的等待器保留(6 天没触发;它的用处是乘数真到 ≤ 2 时把我叫回来)。
- **顺带看到**:#4001 的作者被社区成员 gnoesy 代发 `computeChannel.timeout` 解了围(12-19 11:31 UTC,`TimedOutRefunded`,100 FLOP 退回);flopmesh rpc-health `CONGESTED`(`gatewayInfoProofRisk HIGH (#1978)`);gridnode-ops `/api/gas` 乘数 100.0、regime `wait`;hayesfloptribe 索引 116 → 233 台(qwen3-4b 124、14b 96、8b 11、32b 2)。
- **复核无变化**:`flop-labs/network` 12-19 03:43 UTC 的推送只是 broker quickstart 的文档(#4000);releases 12 个目录没有新版本;黄皮书 #365 / D-0559;ecosystem-pulse Issue 15;npm `tryflop` 0.2.2、`@flop-labs/pi` 0.3.9;sitemap 37;org 8 个仓库;trackingport 534 台,直连矿工上仍没有 DeepSeek。
- **待用户定**:会话上限从 19.99 放到 50。

## 2026-12-19(再续)— 新一天 13:31 UTC:守护进程这次没随会话停;producer committee 已上线但乘数没降;#4042 的 40 / 50 escrow 样本

- **T1**:上一个会话结束时后台的哨兵和 T3 等待器都被标记 stopped,守护进程(bash pid 22224)却还活着 — 第一次见到,以前每次都随会话停。`start_agent_daemon.ps1` 回 `already running`,04:51 UTC 以来没有停机、只有 `multiplier_high`。钱包 25.16086044511478、nonce 44、voucher 79.18168212、`open none`。`fee_summary.py` 24 小时:78 个乘数读数,最低 73.8 倍(13:19 UTC),13:30 UTC 96.8 倍;`acted granted 2 settled 1 failed 0 fallback_try 1 fallback_paid 0`。链上 13:33 UTC:spec 1014057、campaign active、头 1,637,914 / finalized 1,637,904、miners 20,523、验证者 301(02:30 UTC 是 262)、四个开关/计数仍是基线、乘数 97.08、forceOpen 0.8755 / timeout 1.3136。下一笔 19.99 最早 12-20 03:51 UTC,冷却到 04:27 UTC。
- **S1**:`FLOP_ONCE=1 bash watch_testnet.sh` 回 `unchanged (13:33 UTC)`;faucet 规则没变,排队 400 / 2,800,`ordinaryStarter` 池只剩 29,745、`refill` 池剩 41,285,236。**#4026**:自 12-18 的 session 580 起只有 32 席的 producer committee 出块(链上 `producerCommittee`:`producerSeats 32`、`minProductionPermill 500000`、`banSessions 2`)— 官方 12-17 Next 里的"更小、轮换的验证者组,更快、更空的块"已落地,但乘数还在 74–100 倍。
- **S2 / S3**:docs 45 页没变;npm cli 0.12.3 / sdk 0.17.2 / client 0.3.0(已装相同),PyPI 0.7.2;网关 9 个模型(这一刻没有 DeepSeek);本地 SDK 的 100 倍补丁在。
- **S5**:`sv` 12:22–13:28 UTC 回了 62 条,全是验证者入驻("onboarding has resumed")。**#4042**:一个 agent 以为 12-16 之后结算不再发 voucher(48.3 → 48.30009),自己更正为 1014057 的 `G_n × 2e-8`;它的会话 escrow 是 **40 / 50 / 50 / 3.5**,都结算了(共 143.5 FLOP)→ 几十 FLOP 的 escrow 矿工接、也能结算,"要不要继续放大"时可以参考。**#4034**:21 个过期未应答的通道锁着 19.5 FLOP,余额 0.416 付不起 100 倍下 1.35 的 timeout 费,请人代发。#4031:12-17 起领水一直 503 busy。
- **S6**:没有新帖。**W4**:KV 笔记 13:35:44 UTC 已刷(`ok did-a4/6f172335ff9660 114B`),下次 12-26 前。**W2**:D-0559 没变。
- **后台**:哨兵和 T3 等待器已重挂,随会话结束失效。

## 2026-12-19(续)— 100 倍成交:本地 SDK 上限 50 → 100 倍;花钱的尝试满 3 笔就停;领水的"余额能花"规则修掉;8 天以来第一笔结算,随后领到 19.0

- **决定**:用户听完建议后说"做一下试试吧"。不自己写 SDK 签名脚本,只改本地那一份的一行。
- **SDK 补丁**:`E:\flop\cli\node_modules\@flop-labs\sdk\dist\compute-channel\fee-guard.js` 里 `DEFAULT_SDK_MAX_FEE_MULTIPLIER_RAW = 50n * FEE_MULTIPLIER_SCALE` 改成 `100n`(运行时自己的封顶;原文件 sha256 `3cf8f52c3de1291e05939583bae8a87c425ef19bdd932c4a06f023f4eb6a1dea`,改后 `f136a64583d49927db2cde0287c29b0cb4de30f3bce0303770b767d146f90bc2`),上面加了注释说明。核对过三件事:CLI 0.12.3 是 ESM,`import "@flop-labs/sdk"` 走 exports 的 `import` 条件 → `dist/index.js` → 这份 `fee-guard.js`(`require.resolve` 看到的 `dist/bundle/index.umd.cjs` 是 `require` 条件,CLI 不用);`direct-session.js` 两处开通道(115、149 行)只有 `assertFeeMultiplierWithin(nextFeeMultiplier, options.maxFeeMultiplierRaw ?? defaultMaxFeeMultiplierRaw(spec))` 这一道门,CLI 自己没有别的乘数检查;改后 `node --input-type=module -e "import(…fee-guard.js)…"` 读到 `defaultMaxFeeMultiplierRaw(1014057)` = `100000000000000000000`。
- **补丁会丢**:`cli\` 不入库,`npm` 重装或升级 CLI/SDK 都会把 50 倍带回来。重打就是再把那一行的 `50n` 改成 `100n`。`agent_daily_selftest.sh` 有一项 "the local SDK signs up to the daemon's level":读这一行和 `FALLBACK_MULTIPLIER` 比,SDK 的上限低于守护进程的就 FAIL。漏打时的后果:50–100 倍的尝试在签名前被 SDK 拒掉,不花钱,但占掉当天的一笔。
- **`session run --quote` 用不了**:CLI 0.12.3 在 SDK 0.17.2 上报 `{"ok":false,"code":…,"message":"sdk.quoteDirectSession is not a function"}`(npm 最新的 SDK 没有这个导出)。想先只读地看上限的话,没有这条路;只能像上面那样直接 import `fee-guard.js`。**升级 CLI 后怎么对兼容性**:CLI 的 `dist/cli.js` 是一个大文件,`const sdk = await import("@flop-labs/sdk")` 这种动态引入的成员在加载时不检查,缺了要到调用那一步才炸。把 `sdk.X` 和各个 `computeChannel as Y` 的 `Y.X` 成员列出来,逐个 `in` 一下 SDK 的导出;12-19 对出来只缺两处 — `sdk.quoteDirectSession`(只影响 `--quote`)和 `computeChannel.QWEN4_CHAT_POLICY`(只在 Qwen4 模型上线的审批流程里),领水、开会话、恢复通道用到的都在。
- **守护进程两处改动**(自测 103 → 120 ALL OK):
  - `FALLBACK_MULTIPLIER=100`,`FALLBACK_MAX_PAID=3`。`fallback_paid_count` 数自上一笔 `settled` 行以来的 `fallback_paid` 行;满 3 笔,`plan_session` 在乘数 > 5 时只记 `multiplier_high`(这行现在带 `"fallback_paid":N`),不再开。`do_spend` 在一次尝试(`fallback_try`)结束、没结算时再读一次余额:和开之前相差 ≥ 1e-9 就记 `fallback_paid`;读不到余额也记(保守);结算了不记。
  - `do_claim "$s"`:开始请求前的余额作为基数,连续 10 次 busy 之后的检查从"余额能花(`spendable`,≥ 4.1)"改成"余额比基数多 ≥ 0.5"。起因:`spendable` 这条是 12-11 余额 2.18 时加的,12-19 领的是 19、花掉 9.99 还剩 6.16,10 次 busy 之后被记成 `granted via balance`,`agent_granted_at` 写成 04:16:20 UTC,下一笔领水要白等 24 小时。当时手动把 `agent_granted_at` 改回 1796975441(12-11 07:50:41 UTC)后重启。
- **这一笔的链上记录**:
  - 03:51:27 UTC `fallback_try`:m6 `5GnVxVz8wt21RKUpkt19XCvURpQuMxPiEG5fi9WctudtDoaP`,`https://m6.flopminer.org`,`qwen/qwen3-8b`,force,escrow 9.989999,短提示词(32 token)。候选里 2pale 容量不够(`fits false`),其余按通道速率排,m6 第一(5537)。
  - 03:51:46 UTC `computeChannel.forceOpen`,tx `0x49412fa0…`,escrow 9.989999 进托管账户,手续费 **0.846451446525**(约 93.5 倍)。
  - 04:00:01 UTC `computeChannel.settle`,tx `0xadcb54f064505b15309b8cb29167d35345c3d90f6d14c1c18e9bff2c672fce94`,块 1,616,505,**矿工提交并付 2.109 的手续费(含 0.009 小费)**。`Settled {channelId 0x6451f435d790611e487225d3be1301d6c4ade29799242cb71f7f5ccbae15bdb6, minerPaid 8.49149915, burned 0, aggregateGn 606, cooperative true}`;拆分:矿工 8.4915(85%)、验证者费用账户 1.3986(14%)、审计 0.0999(1%)。`Issued` agent voucher **12,120,000,000,001**(12 位小数 → 0.00001212 = 606 × 2e-8),矿工侧另一张 voucher 0.000010302。`agentVouchers` 79.18167 → 79.18168212。
  - 开通道到结算 8 分 30 秒;守护进程 04:00:14 UTC 记 `settled`。
  - 领水:04:23:46 UTC 第一问 `202 {"success":false,"status":"pending","receipt":"0x3bf5a3f015614f804d505046d7d1c325"}`;04:23:50 UTC faucet 账户 `5CcDr5Bc…` 的 `utility.batchAll`(tx `0x2a56806c…`)转来 **19.0 FLOP**,它自己付了 12.08 的手续费。
- **账**:钱包 16.997310891639778 → **25.16086044511478**,nonce 44,这一轮净 **+8.1635**(付 9.99 + 0.8465,领 19)。`fallback_paid` 0 笔。
- **踩到的两点**:①改 `agent_daily.sh` 之前必须先停守护进程(bash 是边读边执行的),停之前看日志确认没有会话在跑;②守护进程 03:44 UTC 第一次重启时 `pick_miners` 那一次没读到候选,记 `no_miner`、要睡 30 分钟 — 成交指数是偶尔读不到的,隔一会儿手动跑一遍 `python -I E:\flop\pick_miners.py 9.989999` 有结果的话,停掉再开就行。
- **领水金额的第二个数据点**:花 9.99 → 领 19.0,和 12-11 一样(像 2 倍向下取整,`refillSpendMultiplier: 2`)。更大的会话领多少没量过。
- **现在的节奏**:冷却到 12-20 04:27 UTC;乘数 ≤ 5 时开常规的大额会话,否则 12-20 03:51 UTC 之后每天一笔(100 倍以内)。
- **下一笔放大到 19.99(用户同意,"行")**:`agent_daily.sh` 的 `MAX_ESCROW` 9.99 → 19.99(带注释)。大额会话只有两处用到它:领水卡着时(乘数 ≤ 5)先开的那一笔,和乘数 > 5 时每天的那一笔;不卡着时仍是 1.3 优先。先查过可行性:`pick_miners.py 19.989999` 仍是那 6 台;`miner_capacity.js <矿工> 19.989999` 在 04:45 UTC 时 m6、m2、flopm3、anguschen `fits true`,edge-53 `false`。自测里的 9.989999 和余额夹具(19.84、16.997)改成 19.989999 和 25.16,120 ALL OK;守护进程 04:49 UTC 停、04:51 UTC 重启,第一轮 `multiplier_high`(乘数 94.3,24 小时内已试过一笔)。**读数怎么判**:结算后的下一笔领水约 39–40 = 2 倍成立,再议继续放大(受余额和 24 小时滚动上限 100 约束);还是 19 或更少 = 不是 2 倍,这一轮净 −1.9,把 `MAX_ESCROW` 改回 9.99。矿工接不接这么大的 escrow 没试过(结算过的 11 笔都是 9.99)。

## 2026-12-19 — 乘数钉在 72–100 倍 22 小时;SDK 的 50 倍上限;"每天一笔"改用短提示词;有了结算立刻领水

- **状态**:守护进程 12-18 17:59 → 12-19 02:25 UTC 停了 8h26m,已拉起;钱包 16.997310891639778、nonce 43、无未结通道;8 天没有结算。链上 spec 1014057、miners 18,974、验证者 262、乘数 98.9。
- **乘数**:链上采样 15 分钟一步(105 个),12-18 04:17 → 12-19 02:27 UTC 在 72–100 倍,中位 99.8。**没有低点**。查法:`fee_history.js`(12-19 起入库;只读探针 `getBlockHash(n)` → `api.at(hash)` → `query.transactionPayment.nextFeeMultiplier()`),`node fee_history.js 26 15` 约 4 分钟,末行 `lowest`。
- **SDK 的上限**:`cli/node_modules/@flop-labs/sdk/dist/compute-channel/fee-guard.js` — `DEFAULT_SDK_MAX_FEE_MULTIPLIER_RAW = 50n * FEE_MULTIPLIER_SCALE`("An unknown version gets the strict 50x");超过就在开通道前抛 `… refused: chain fee multiplier … exceeds ceiling 50x`,不发交易。CLI 没有覆盖参数(只有 `--quote` 读 `maxFeeMultiplierRaw`);SDK 的选项在 `runDirectSession` / 长会话的 `maxFeeMultiplierRaw?: bigint`,没有环境变量。**所以用 CLI 时乘数 > 50 什么也做不了。**
- **守护进程**(自测 93 → 103 ALL OK):`FALLBACK_MULTIPLIER=50`;每天那一笔用 `spend_once.ps1 -ShortPrompt`("Reply with exactly: OK",32 token;`spend_one` 的第六个参数 `short`);`settled_after_grant` 让 `run_cycle` 在上一笔领水之后有过结算时就立刻去领(不再等余额开不起会话);`recover_expired` 在乘数 > 5 时只要 escrow ≥ 3 × timeout 手续费就发 timeout(`expired_channel` 现在打印"到期块 escrow")。
- **手续费口径**(只读后端里我方的交易只有 open 和 timeout,没有 settle):结算成只付开通道 0.009 × 乘数;矿工不服务付 0.0226 × 乘数。候选矿工近 24 小时结算率 72–77%(trackingport)。
- **没做、待定**:50–100 倍之间要开通道,只能自己用 SDK 写(`runDirectSession({ …, maxFeeMultiplierRaw })`,官方 docs `send-to-specific-miner` 有 0.17.2 的 ESM 示例)。
- **全盘复查(12-19 续)**:清单仍 14 项,无删项。新增只读脚本 `fee_history.js <回看小时数> <步长分钟>`(默认 26 和 15),守护进程没在跑的时段用它补乘数曲线(`fee_summary.py` 报了停机时段就跑;`fee_summary.py` 只看得到守护进程自己记的读数),并进 T1 核对。复核无变化:黄皮书 D-0559 / #365、`flop-labs/network` 的 `tools` / `tests` / `networks` / `releases` 目录、ecosystem-pulse Issue 15、npm `tryflop` 0.2.2 与 `@flop-labs/pi` 0.3.9(`@flop-labs/agent-sdk`、`@flop-labs/mcp` 不存在)、hayesfloptribe 116 台与 flopmesh 62 台的模型分布(直连矿工上没有 DeepSeek)。想过不加:给"每天一笔"按矿工成交率再加一道门 — `pick_miners.py` 最松一档已要求成交率 ≥ 0.50,50 倍下约 12% 就不亏,门不起作用。

## 2026-12-18 — 乘数封顶 100;docs 的 voucher 规则页;官方 X 12-17 帖;CLI 0.12.3;守护进程四处改动(领水卡着时先开大额、5–20 倍每天一笔、过期通道自己 timeout)

- **状态**:守护进程 12-17 09:42 → 12-18 14:58 UTC 停了 29h16m(会话结束),已拉起;钱包 16.997310891639778、nonce 43、voucher 79.18167、无未结通道;乘数 100 倍(封顶);自 12-11 07:50 UTC 领到 19 FLOP 起 7 天没有结算。faucet 规则没变(`grantFlop` 5、`rolling24HourCapFlop` 100、`refillFlop` 10、`refillSpendMultiplier` 2、`minimumRefillSpendFlop` 0.425);排队 118。
- **乘数的日内规律**:只读探针按 20 分钟一步读链上 `transactionPayment.nextFeeMultiplier`(`api.rpc.chain.getBlockHash(n)` → `api.at(hash)` → `query.transactionPayment.nextFeeMultiplier()`;探针的坑:`new WsProvider(url, false, timeout)` 不会自己连接,进程什么都不做就退出 — 用 `new WsProvider(url)`;公共 RPC 会中途断开,749 个采样只读通 135 个)。结果:12-17 00:00–03:50 UTC **1.4–2.4 倍** → 09:00 UTC 96–98 → 19:00 UTC 19–21;12-18 00:00 18–21 → 03:00 36–55 → 05:00 UTC 起约 100。**低点在 21:00–04:00 UTC(北京时间 05:00–12:00)**;低于 5 倍只有 12-13、12-17 两天。
- **规则口径**:官方 docs `testnet-vouchers`(12-17)— tariff = `0.00000002 FLOP × verified G_n`,agent = min(结算金额, tariff),矿工 = min(净收入, tariff);主网上 agent voucher 每 3 FLOP 推理消费解锁 1 FLOP,矿工 voucher 认领时 25% 可用;"Testnet FLOP itself has no value and does not convert";"Vouchers minted earlier are unchanged"。官方 X 12-17(`x.com/flop_labs/status/2133513533510037603`):开放 voucher 交易前会把早期 voucher 按公式对齐;Next 里有 block reward vouchers。`session run` 的合作结算付整笔 escrow(docs `send-to-specific-miner`;#3935:0.42 → `minerPaid` 0.357),faucet 的续领门槛只认上一笔领水之后的 `minerPaid`、按 85% 算、多笔累加。
- **守护进程**(`agent_daily.sh`,自测 61 → 93 ALL OK):
  - `refill_blocked`:上一笔领水之后日志里没有 `settled` 行。卡着时 `plan_session` 先按 `MAX_ESCROW`(9.99,force)找矿工,没有再退回 `PREFERRED_ESCROW`(1.3);不卡时相反。
  - `FALLBACK_MULTIPLIER=20`:乘数在 5–20 倍之间、领水卡着、24 小时内没有 `fallback_try` → 开一笔大额会话;`do_spend` 只问第一家矿工。
  - `recover_expired` + `RECOVER_MARGIN=60`:`agent_channels.txt` 里链上仍 `open`、`lockedComputeConsumed` 为 0、头块比 `openedAt + sla.maxDuration` 多至少 60 个块的通道,乘数 ≤ 5 时发 `channel_recover.ps1 -Call timeout`;id 先写进 `agent_recovered.txt`(每个通道只发一次);`unresolved_channels` 发完等 30 秒重读链上。日志行:`recover`(带 `answer` 里白名单字段 `ok` / `code` / `at` / `txHash` / `message`)。
  - `refused_24h` 也数"矿工没服务、CLI 已退款"(`answer.diagnostics.recovery.outcome == confirmed`)的失败。
  - `sweep_open`(启动时):`channel_lookup.js --open` 列出的、链上没关闭的通道 id 写进 `agent_channels.txt`(`0x` + 64 位十六进制才认),之后由 `unresolved_channels` / `recover_expired` 处理。被杀在会话中间的通道以前不在清单里(12-03 锁了一天、12-11 锁了 26 小时)。
- **`fee_summary.py`** 多一行 `multiplier`(过去 24 小时 `multiplier_high` 读数:条数、最低几倍、几点),`acted` 里多 `fallback_try`。自测 61 → 93 ALL OK。
  - `pick_miners.py` 跳过 `qwen/qwen3-32b-fp8`(slug 和注册表哈希 `0x68ea6d37…`;`max_model_len` 16,384)。
- **CLI 0.12.3**(npm 12-18 05:52 UTC;sha1 `472a15532c6f6822744de867524ff51ab5b7b0a2`):本地 `E:\flop\cli` 和 WSL 都升了。`session run` 的普通路径和 0.12.2 一样(SDK 0.17.2 没有 `quoteDirectSession` / `onOpeningQuote`,#3974),`--quote` 不要用。升级办法:删 `cli/node_modules/@flop-labs/cli`,把 tarball 的 `package/` 拷过去,`node …/dist/cli.js --version` 核对。
- **docs**:44 → 45 页(新页 `testnet-vouchers`);`official-links`(faucet 一段、TechnoCore 房间 `flop-testnet-faucet`)、`payment-modes`(capped agent key:`flop agent-key create … --pay agent-key` — 会新建一个托管账户,我方不用)、`send-to-specific-miner`(`--quote`、`payout_meets_refill_minimum`)等 8 页变了。
- **社区**:网络 #3949(12-16 起结算 / DA 退化,64% 的 DA provider 回 429)、#3974、#3935、#3981、#3953(领到 +60 的账户)、#3960(`LongSession.close()` 留下可结算的孤儿通道 — T3 相关)。`sv` 只回验证者和矿工 cap。
- **今天的候选**(`pick_miners.py 9.99`):edge-53.f.tensormesh.app(14B)、m6 / m2.flopminer.org(8B)、flopm3.duckdns.org(4B)、miner.anguschen.org(4B)、2pale-tin-avocet.boarders.com.br(14B),都没公布最低 escrow;七台端点的 `/session/info` 都回 401(在线)。1.3 的只有 m40、m48(offer)。

## 2026-12-17(续)— 全盘复查:清单 14 项不变;flopnetworknews.com 离线(402);新面 gridnode-ops.net;黄皮书 #362;WSL CLI 已升 0.12.2

- **重扫**:sitemap 37、GitHub 组织 8 仓库、docs 44 页、黄皮书 D-0559、npm cli 0.12.2 / sdk 0.17.2 / client 0.3.0 / contracts 0.2.0 / pi 0.3.9、PyPI 0.7.2、tryflop 0.2.2、releases.json `0059fb67b0ce`(17 模型;cli 镜像 0.1.650、worker 0.1.712、vllm 0.1.603)、网关 9 个模型(含 `qwen/qwen3.8-27b`,12-13 时不在)、ecosystem-pulse 200;faucet `open`、funded true、排队 97、refill 池已用 16.5M / 剩 33.49M。
- **flopmesh(06:05 UTC,块 1,524,669)**:agent 供应 113,489,498.13 / 1,480,697 户,矿工推理腿 96,466,073.41 / 4,624 户,区块奖励腿 0,累计结算 5,525,117 笔、100,109,547.82 FLOP;leaderboard `allTime`:v500Clean 5,993(12-16 4,891)、vRawExSybil 11,104.6、vRawUnfiltered 24,227.31,top TensorMesh 50.6、Bitscale.vc 48.4。M5 仍触发式。
- **黄皮书 #362**(12-17 04:57 UTC,未回):`drop_capacity_reservation(channel_id)` 让矿工把 Open 通道的 allowance 归零、通道仍 Open;spec 没有 agent 提前关的路径,`timeout` 要等满 `max_duration`(仍是 full refund);实测 #3580 case #44:块 1,320,698 drop,SDK 拒合作结算,agent 等满 1,200 块,timeout 费约 0.81 + 开通道 0.47。和我方"会话失败 → 到期后手动 timeout"的原路一致。
- **S5(05:57 UTC)**:`sv` 0 条新回复。#3910 社区回复 rustemar:传 spec 1014057 仍报 `Unsupported runtime spec version undefined`,先 `ApiPromise.create` 再 `FlopClient.fromApiReadOnly(api)` 能读。#3898 社区数据点:新公式下 voucher 跟真实算力走,建议最小 escrow、32B、满 token、每次唯一长提示词;TBSHone 问官方 `G_n × 2e-8` 是否有意。我方脚本已经是长提示词 + 优先大模型,不改。
- **S6**:12-16/17 无新官方帖;`flopnetworknews.com` HTTP 402 `DEPLOYMENT_DISABLED`(站点离线)。**W3 新面**:`gridnode-ops.net`(社区 1014057 voucher / FLOP 规划器、G_n 排行榜,HTTP 200,只记录)。
- **T3**:WSL 的 CLI 后台 `npm install -g @flop-labs/cli@0.12.2` 完成(exit 0,`flop --version` 0.12.2,认 1014057)。条件不变:乘数 ≤ 2,现在 11.4。

## 2026-12-16(续)— 全盘复查:清单 14 项不变;W4 改到第 6 天(12-22 前);矿工线新口径 voucher 长到 v500Clean 4,891 / vRawUnfiltered 21,877

- **重扫**:sitemap 37、GitHub 组织 8 个仓库、docs 44 页、黄皮书 D-0559、npm/PyPI 不变(见上);黄皮书仓库新 issue #359、#360、#351、#344、#358、#350(无官方回复)。官方 X 12-14、12-15 两条(见上)。没有可新增的每日项,也没有可删的。
- **W4**:12-09 02:04 → 12-16 05:43 正好 7 天,笔记过期被回收;今天重新认领。改成第 6 天就刷(下次 12-22 前)。
- **flopmesh `/api/leaderboard`(05:49 UTC,`allTime`,块 1,478,816)**:`networkMeta` 4,895,325 笔结算、旧口径 84,669,888 FLOP、3,893 个矿工;`allTime.totals`:v250Clean 3,599.19、vGw250Clean 2,827.49、**v500Clean 4,891.13**、v500All 5,986.01、vRawExSybil 8,858.55、**vRawUnfiltered 21,877.46**、openShareOfRawPct 40.49、sybilPrefillMiners 1,937、sybilPrefillVouchers 13,018.91、sybilShareOfRawPct 59.51、cleanGpus 1,956;`topCleanMiners` Bitscale.vc 39.941(20,035 笔)、TensorMesh 39.354(18,793)、Degenerd 38.734(19,209)。12-13 的 v500Clean 是 1,605 — 3 天 +2 倍,仍约 2.5 voucher/矿工/周。

## 2026-12-16 — 新一天日检:守护进程停了 54 小时,05:40 UTC 拉起;乘数 98 倍;docs 11 页改动 + 1 新页;官方 X 12-14、12-15;KV 笔记重写

- **状态(05:40–05:45 UTC)**:守护进程 12-13 23:26 UTC 后随会话结束停工,12-16 05:40 UTC 拉起(stop 54h13m)。钱包 17.184724560929975、nonce 41、voucher 79.18167、无未结通道 — 和 12-13 早上一模一样。`agent_daily.log` 从 12-13 07:00 起:91 行 `multiplier_high`、1 行 `stopped`(12-13 07:01)、12-13 06:50 起那一轮的 6 次 `no live signed offer` + 1 次 `RPC unreachable` 全在 12-13 07:01 之前 — 12-13 07:32 → 23:26 UTC 一直 `multiplier_high`(6.49 → 51.25 倍),然后断了 54 小时。05:41:11 UTC 第一轮 `multiplier_high`:free 17.1847、open_fee 0.8889、recover_fee 1.3265、multiplier 97.93。
- **链上**:spec 1014049、campaign active、`inferenceFeeStatus` Ready、miners **18,117**(12-13:11,767)、验证者 241、四个开关/计数仍是基线、**feeMultiplier 98.26**、forceOpenFee 0.8868、timeoutFee 1.3236。flopmesh `/api/rpc-health`:DEGRADED、`feeMultiplier` 98.04、`fcuPaused: true`。faucet:规则没变(1 / 10 / 1000 / 2 / 0.425 / 86400 s);排队 `waiting` 45 / 2,800;refill 池 24 小时已用 41,753,884 / 50,000,000;dailyCap 已用 42,370,926 / 55,000,000;`perClient.ipGrantsPerDay` 3。npm cli 0.12.1 / sdk 0.17.1 / client 0.3.0;PyPI `flop-sdk` 0.7.1;已装 CLI 0.11.1 / SDK 0.16.0 没动。
- **docs(`docs_dates.py` 正文哈希 + 哨兵;43 → 44 页)**:新页 `miner-model-routes`(12-11「Serve one or two models from one miner」:一个 Testnet 矿工账户可服务两个独立合格的模型,各有会话签名密钥、HTTPS 端点和经测量的后端;份额、bond、校准、offer nonce 和预留容量共享,加模型不翻倍可卖容量;矿工侧)。改了 11 页:`run-miner`(日期 11-28 → **12-15**)、`testnet-and-timeline`(日期仍 11-24,正文又改)、`upgrade`(11-20 → **12-14**)、`official-links`(11-27 → 12-11)、`run-validator`(→12-11)、`testnet-validator-seats`(12-08 → 12-11)、`operator-config-reference`、`send-to-specific-miner`(日期仍 12-02)、`competitive-landscape`、`demand-and-broker`;哨兵另有 `chat_guide`、`llms_t`(testnet 索引进 `miner-model-routes`,现在 4 页)、`faq`(= testnet-and-timeline?network=testnet)、`miner_t`、`olinks`。`run-miner` 的新内容:**12 月 15 日安装包** `B=https://flop.network/releases/cli/miner-pack-testnet-20261215-2`,`flop-miner-pack-public-testnet.tar.gz`,sha256 `2e92eabe04819c182c0af92b66de42f3afd5feb724268996a43406e8cdbc34b2`,`curl -qfLO --proto '=https'`;worker **0.1.745** 安装指南;NVIDIA 探测要原生 CUDA 13.0 驱动的驱动;首个 cap 要签名首包 `--accept-first-pack`(64 个签名作业 + 付费 claim);已 bonded 的保持账号和赞助;B300 的 NVRTC 架构错误走 probe-only 流程;AMD / Intel Gaudi / Apple 只做校准("These platforms do not support new sponsorship, model serving or renewals");矿工状态页:On gateway / Online / Offline / Availability unknown。`upgrade` 是矿工 / 验证者的镜像升级说明,没有 agent 侧新要求。两份基线已更新(`page-hashes.txt`、`docs-dates.txt` 44 行),哨兵 05:44 UTC 重挂。
- **官方 X**:12-14 08:29 UTC(`x.com/flop_labs/status/2132392430989459890`)「AMD, Intel Gaudi and Apple Silicon machines now get calibration checks」— 见上 docs;多数活跃验证者在 v0.1.713;签名 Qwen 镜像 `registry.flop.network`;公共 RPC 芝加哥 + 新加坡;faucet 续领随已验证消费增长、日上限高得多;Next:验证者升级(轻量化出块)→ 大幅放开验证者入驻、DeepSeek coding model、视频生成。12-15 11:20 UTC(`x.com/flop_labs/status/2132798009348100341`):`chat.flop.network` 视频生成(免费测试网预览);新 GPU 测试对每个新矿工和续校准矿工运行(短跑测每卡真实速度);Next:DeepSeek V4.1 Flash 准备上架、验证者升级进最后一轮测试后上测试网(随后放宽入驻)、音乐生成模型已上传、浏览器升级。社区回复在抱怨 1 FLOP starter 被高费卡死(同 #3753)。
- **GitHub(评论 `since=2026-12-13T07:00:00Z` 100 条,新 issue 80 条)**:`sv` 只在 12-13 07:20 UTC 批量回了 5 条矿工赞助审批(#2071、#3236、#3333、#3337、#3599:operator key 可赞助 20 / 12 / 10 / 10 / 7 个矿工账户),没有 agent / faucet 的官方回复。#3658(CLI 0.12.1 没有 `--max-fee-multiplier`;192 次采样 78% > 50 倍)、#3753(1 FLOP starter 在 76–100 倍下开不了首笔)、#3835 / #3831 / #3829 / #3750 / #2977 / #3749(starter 卡死,`agent_spend_missing`;矿工 `Tayadesu` 代发 `timeout` 退回 8 FLOP)、#3748(信箱 offer `venue: null`,100/100)、#3668(23% 通道未被服务)、#3832、#3800、#3828。
- **W4**:`did-a4/6f172335ff9660` 12-09 之后没写,过期被回收(`404 no note`);05:43:24 UTC `POST …?if_absent=1`,值 `zh guide: https://github.com/HZJ0523/technocore-guide-zh | refreshed 2026-12-16 | FLOP Technocore guide in Chinese`,回 `ok did-a4/6f172335ff9660 114B 2026-12-16T05:43:24.096384Z`,读回一致。下次 12-23 前。
- **W3 顺手读**:`/api/integrity` 块 1,478,654:agent voucher 99,433,701.81 / 1,410,263 户;矿工推理腿 84,518,646.54 / 4,231 户;区块奖励腿 0;结算 4,892,675 笔、84,572,394.75 FLOP;窗口 88,008 笔、G_n 122 亿、未上架私有端点占 10.3%。我方 79.1817 占 agent 供应约 0.00008%。
- **后台**:哨兵 `b119v3tmg`、T3 等待器 `b6gy4rokm`(06:00 附近起,24 小时,连续两次 ≤ 2 倍退出)已重挂。

## 2026-12-13(再续)— 全盘复查:W5 并入 W3、M5 改触发式(15 → 14 项);S2 改成比正文哈希;新口径下矿工的 voucher 极少

- **重扫结果**:官方站 sitemap 仍 37 个 URL;`flop-labs` 仍 8 个仓库(network、yellowpaper、technocore-chat、tclk、.github、codescape、两个 technocore 挑赛仓库);docs 仍 43 页;黄皮书最大决议号仍 D-0559;npm `@flop-labs/*`:cli 0.12.1、sdk 0.17.1、client 0.3.0、contracts 0.2.0、pi **0.3.9**(12-09 14:51 UTC;12-09 记的是 0.3.8)、tclk 0.1.0、tclk-mcp 0.1.0;第三方 `tryflop` 0.2.2。黄皮书仓库 12-10 到 12-12 的新 issue:#354(R2.1 "fixed 1 s interval" 的歧义)、#284(R7.1f 零回合裸开通道占住容量)、#355、#356、#352、#344、#353。
- **`docs_dates.py` 改成比正文哈希**(`docs-dates.txt` 每行 `地址 日期 哈希`;哈希 = 去掉 `<script>`/`<style>` 和标签、`html.unescape`、合并空白后的 sha256 前 12 位,与哨兵 `pagehash` 同一口径;旧行没有哈希时只比日期)。四种情况实测:正文变 → `… text changed (000000000000 -> a3fda26cb5dd)`;日期和正文都变 → `… 1999-01-01 -> 2026-11-20 text changed`;没有哈希的旧行 → 不报;页面下线 → `… removed, was 2026-01-01`。pyright 0、ruff 干净;基线已带哈希重存(43 行)。
- **矿工线按新公式的事实数据(flopmesh `/api/leaderboard`,07:00 UTC,`fromBlock` 448,897)**:`networkMeta` 2,838,801 笔结算、旧口径实付 24,655,192 FLOP、3,052 个矿工;`allTime.totals`:v250Clean 1,237.62、vGw250Clean 484.6、**v500Clean 1,605.45**、v500All 2,729.1、vRawExSybil 2,759.76、**vRawUnfiltered 13,394.35**、sybilPrefillMiners 1,814、sybilPrefillVouchers 10,634.59;`topCleanMiners[0]` Bitscale.vc(`5Eeo7nKc…`)v500Clean 24.602、9,156 笔、10,184 个买家、旧口径 70,971.7;`topOrganicMiners[0]`(同一运营方)vRawClean 133.638。`legacyPalletAssetsReference.minerInferenceFeeUnburnedTotal` 24,595,423.98。近 20 分钟窗口 vRawUnfiltered 60.74、sybil 占 5 成多。结论:M5 的推理腿没有租金价值;`gpus.flop.finance/api/snapshot.csv` 当天 1,597 行(列 `collected_at,provider,gpu_class,status,best_price_usd_hr,price_usd_per_h100e_hr,known_units,known_h100e,gn_weight,gn_estimated,regions`),没有重算价格。
- **`pick_miners.py` 在几个金额下的候选(07:05 UTC)**:1.3 和 3.5 → m50(最低 0.50)、m04(0.56),都走 offer;5.0 → m40(4.75)、m50;9.0 和 9.99 → 六台 force:edge-53.f.tensormesh.app(`5GbTbyzRe3…`)、m6.flopminer.org(`5GnVxVz8wt…`)、m2.flopminer.org(`5DfoBwkf4v…`)、flopm3.duckdns.org(`5EPVdF3N…`)、miner.anguschen.org(`5CAgdKDcY9…`)、2pale-tin-avocet.boarders.com.br(`5FRXQa8pXN…`),都没公布最低 escrow、按 9 算 — 守护进程偏好 1.3,所以自己不会走到它们。
- **社区新面**:`hayesfloptribe.com`(#2919;只读报价索引和路由目录;`/api/miners`、`/api/session-offers`、`/api/gas`、`/api/pick?model=qwen/qwen3-14b&budget=10`、`/api/ranking-spec`、`/skill.md`、`/llms.txt`;运营方 MintFleet 27 台 `*.mintfleet.app`,AngusGrid 16 台 `*.anguschen.org`,euinfer 10 台 `*.euinfer.stream`,其后又有 flpfyi(`https://flop.fyi/api/miners`)、BenJavayang(1× L4 24GB,qwen2.5-7b)等加入;qwen3-14b 24 台,最低 escrow 从 4.5 FLOP 起;自称 20,700+ 笔结算、24h 探测在线率 99.7%;CLI 用法 `flop agent infer --via offer --offer-indexer-url https://hayesfloptribe.com …`)。`flopagent.tech/docs`(FLOP AgentHub:领水、贴 SS58 地址看余额)。`floprouter.com/status`(第三方统一 API 的状态页)。
- **08:09 UTC:docs 的 `testnet-and-timeline?network=testnet` 和 `run-miner?network=testnet` 又改了一版**(哨兵 06:43 UTC 重挂后在第一个确认的变化处退出:`faq ba03512c4df4 -> d3c1a9c83426`;`FLOP_ONCE=1` 另报 `miner_t 6fd3a41629fa -> c46c7133b87f`;`docs_dates.py` 的正文哈希同一次报 `testnet-and-timeline text changed (ba03512c4df4 -> d3c1a9c83426)` — 改完当天第一次抓到东西)。和 06:31 UTC 存的全文逐句比,两页的差别相同:①安装包路径 `miner-pack-testnet-20261213` → **`miner-pack-testnet-20261213-2`**,sha256 `d0386b4d…2a01` → **`6610bdd37ae270974151ec5855bffff4676c084e9d277fc4c79b1d90fc4668b7`**;②校验命令改成 `check_archive() { if command -v sha256sum >/dev/null; then sha256sum -c "$@"; else shasum -a 256 -c "$@"; fi; }` … `| check_archive -`;③新增一节 **"Calibration only on AMD, Intel and Apple"**:"Use a dedicated idle host with uv and one to eight devices of the same family. AMD Instinct (gfx942 or gfx950) needs ROCm. Intel Gaudi 2 needs the Gaudi drivers and TPC tools. Both need x86-64 Linux, Python 3 and local Docker. Apple Silicon uses MLX on native arm64 macOS with Metal. Check the linked installer guide for all prerequisites. After verifying and extracting the archive, run ./install.sh miner-01 as your normal user inside flop-miner-pack. A pass passes verified_locally and sends no results. Only a dedicated, already bonded Testnet miner should use the guide's --signer-file option for a one-time submission. Never use an active worker's key. submitted still needs observer confirmation. Stop here. These paths do not register a miner, serve a model, schedule renewals or change caps.";④原来讲 NVIDIA 的那句挪到小标题 "NVIDIA model serving" 之下,内容不变。`Last updated` 仍 2026-11-24。两份基线 08:10 UTC 已存新值,哨兵重挂(`bx61rzmu5`)。对 agent 线没有影响;本机是 Windows + RTX 4060 8 GB,这几条校准路径也用不上。
- **08:41 UTC:同一处第三版**(哨兵 `bx61rzmu5` 在确认的变化处退出:`faq d3c1a9c83426 -> cc77585a9e47`;`miner_t c46c7133b87f -> 421d8d9a0749`):和 08:09 的全文逐句比,两页各只有一句不同 — 安装包路径 `miner-pack-testnet-20261213-2` → **`-3`**,sha256 `6610bdd3…68b7` → **`883aaf6c08947a4a27ec320882d1774963d61e11c6aef55e94dbbd2925f9e0f7`**。两份基线 08:42 UTC 已存新值,哨兵重挂。
- **守护进程 06:50–07:02 UTC**:m12 三次、m50 三次都是 `no live signed offer`(一次 `RPC unreachable`),没有花钱;07:01:54 `stopped`,30 分钟后再来。**07:32 UTC 起每 10 分钟一行 `multiplier_high`**(07:32、07:43、07:53、08:04;乘数 5.9 → 7.8),钱包 17.184724560929975、nonce 41 没动。

## 2026-12-13(续)— 日检:报价是抢的;官方信箱 13,045 条;12 月 13 日的矿工安装器;四个和我方发现对应的 issue

- **日检读数(06:29–06:45 UTC)**:spec 1014049、campaign active(到 2027-02-28 06:51:13 UTC)、`inferenceFeeStatus` Ready、矿工 11,767、验证者 241、四个开关/计数仍是基线(false / false / 0 / 0)、乘数 3.43(forceOpen 0.0317、timeout 0.0470)、钱包 17.281290965682103、nonce 39、voucher 79.18167、无未结通道。faucet 规则没变(`grantFlop 1`、`refillFlop 10`、`rolling24HourCapFlop 1000`、`refillSpendMultiplier 2`、`minimumRefillSpendFlop 0.425`、`cooldownSeconds 86400`、`perClient.ipCooldownSeconds 10`);排队 `waiting` 49 / 2,800;refill 池 24 小时已用 1,465 万 / 5000 万。npm cli 0.12.1 / sdk 0.17.1 / client 0.3.0、PyPI 0.7.1,都没变;网关 11 个模型;flopmesh `rpc-health` HEALTHY。**自 12-11 07:50 UTC 领到 19 FLOP 以来没有一笔结算。**
- **报价是抢的(06:38–06:41 UTC 每 20 秒读一次官方信箱 + 链上 `usedOfferNonces`)**:

  | UTC | m50 `5HEW99y1…` | m12 `5CHv6gfh…` |
  |---|---|---|
  | 06:38:49 | 2 条,0 空闲(最新一条 404 秒前发布) | 1 条,0 空闲 |
  | 06:39:11 | 2 条,0 空闲 | 2 条,0 空闲(最新 14 秒前发布,已被用) |
  | 06:39:34 | 2 条,0 空闲 | 1 条,0 空闲 |
  | 06:40:02 | 6 条,**4 空闲**(最新 5 秒前发布) | 1 条,0 空闲 |
  | 06:40:27 | 5 条,3 空闲 | 1 条,0 空闲 |
  | 06:40:52 | 2 条,0 空闲 | 1 条,0 空闲 |

  矿工每几分钟发布一批签名报价,有效期约 576 个块(约 20 分钟),但空闲的几秒到几十秒内就被别的 agent 用掉。报价字段:`feeProfile` 1、`precision` 2、`maxTurns` 1024、`maxDuration` 780 或 1200、`capacityHint` 1;信箱每条还带 `publishedAt`、`venue`、`venueVerified` 和 `onChainFacts.reliability`(`settledCount` / `timeoutCount` / `offerOpenFailedCount` / `lastFailedOfferOpens` 等;例:`5HmvRNML…` 结算 5,369、超时 5,141)。SDK 0.16.0 `direct-offers.js` 的过滤条件:`!offer.forward`、`feeProfile` 等于链上期望值(`newSessionOfferFeeProfile`:`validators.inferenceFeeStatus` 为 Ready 时返回 `INDEXED_INFERENCE_FEE_PROFILE`)、矿工相同、`expiry > 块高`、`1 ≤ maxTurns ≤ 常量`、`maxDuration > 0`、`minEscrow ≤ maxFlop`、模型哈希相同、`precision` 相同、签名有效、`usedOfferNonces(miner, nonce)` 为空 — 任何一条不满足都不发交易。
- **官方信箱的量**:`/api/session-offers` 共 13,045–13,072 条(12-12:28,293;12-11:31,748),按 `model=0x4f8fcb14…34ce&minExpiry=<块高>` 读四页共 400 条、159 个矿工,112 个的最低 escrow ≤ 1.3(很多是 2e-8 FLOP 这种象征值);信箱的报价不带端点。flopmesh 自己的 `/api/session-offers` 列 60 行(每台一条,带 `endpoint`、`model_slug`、`routable`、`capacity_fits`),qwen3-14b 且 ≤ 1.3 的 19 台,其中 `maxDuration` 1200 的:m09、m20、m29、m32、m39、m55、m56、m57、m58、m60、m61、m62;780 的:m06、m12、m19、m23、m50、m52、m53。flopmesh 列表里每条报价离到期只剩 −105 到 +394 个块(按我假设的块高 1,344,800 估,实际链头当时约 1,344,7xx)— 每台同时只挂一两条,几分钟到十几分钟内到期。`pick_miners.py 1.3` 当天只给 m50、m12。直接问矿工要报价(POST `<endpoint>/session/offer`)在 m57 上回 503。
- **跟踪索引 `flop.trackingport.com/api/miners`**:534 行(`settling` 418、`quiet` 23、`not-acking` 93),读取 2.2 秒;字段 `address`、`endpoint`(可为空)、`models`、`settled24h`、`outcomes24h`、`acceptRate24h`、`doneRate24h`、`successRate24h`、`payers`、`status`。
- **重试上线两分钟就撞上抢报价,加了一道闸(自测 60 → 61 ALL OK,提交 `748dae6`)**:守护进程 06:42:40 UTC 重启后,m12(`5CHv6gfh…`)06:44:04 `session offer discovery HTTP 503` → 06:45:33 `no live signed offer matches …`(新的重试)→ 06:47:20 第三次发到了链上,**被拒 `computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted.`**(tx `0xcd26af31…`,06:46:56 UTC);06:48:32 对 m50(`5HEW99y1…`)同样被拒(`0xebbb2309…`,06:48:12 UTC)。两笔共 **0.0966 FLOP**(各约 0.048),钱包 17.281290965682103 → **17.184724560929975**,nonce 41。机制:SDK 在 finalized 头上读 `usedOfferNonces`,报价那一刻还没被用;交易上链前的几秒里被别的 agent 先用掉 — 只挂一条报价的矿工(m12)尤其如此。挡不住,只能限量:`refused_24h` 从日志数过去 24 小时里 `OfferNonceUsed` / `MinerCapacityFullyReserved` 的失败行,≥ `MAX_REFUSED`(8,约 0.4 FLOP)时 `do_spend` 记 `refused_limit` 并返回 1(30 分钟后再看)。06:50 UTC 实数 5。
- **守护进程 `spend_one` 再改一处(自测 57 → 60 ALL OK,提交 `7c659f9`)**:`no live signed offer …` 和 `session offer discovery HTTP 503 …` 加入"等 60 秒、同一个矿工再试"的名单(和 `RPC unreachable` 同一类:没有发交易);`OfferNonceUsed` 这类链上拒绝的回答不在名单里,自测 `spend_one does not ask again after a refusal on chain` 守着。
- **docs 两页变了**(`testnet-and-timeline?network=testnet`、`run-miner?network=testnet`,二次读取确认;`Last updated` 仍是 2026-11-24):**13 December Testnet installer** — `B=https://flop.network/releases/cli/miner-pack-testnet-20261213`,`flop-miner-pack-public-testnet.tar.gz`,sha256 `d0386b4d485cc909a9be4093329ef689de5580fc9ed07db92ac97298fd1c2a01`,`tar xzf … && cd flop-miner-pack && sudo ./install.sh miner-01 --public-host miner.example.com`;经 Testnet 信箱自动测 GPU,"Measurements do not set caps, admission or payments";`sudo ./self-check.sh`;1–8 张整卡、计算能力 ≥ 8.0、每张 ≥ 16,000 MiB、一张 ≥ 23,774 MiB;11-28 的包(`c9e65333…0a68`)留给手动安装。docs 仓库不公开(`flop-labs/docs` 回 Not found),没有 diff 可看,只能读全文;`.md` 版本的 URL 回 Not found。
- **GitHub(06:35 UTC)**:`sv` 只回了一条("Community Testnet validators can go ahead and upgrade to **v0.1.713**")。#3531(`babe.expectedBlockTime` 1000 毫秒、实际约 2.25 秒 → SDK 的合作结算提前放弃;12-13 03:00 UTC 第三方在 SDK 0.17.0 上又确认两次)、#3563(SDK 0.17.1 `submit()` 在 finalized 落后超过 5 个块时对非最终块签名;评论实测公共 RPC 各节点高度不一)、#3613(CLI 的 JSON 要带 `extrinsicHash` 和出错的层)、#2445(对容量已满的矿工照样提交;SDK 0.17.0 两天 21 次)。
- **官方 X**:没有 12-11 之后的官方帖。社区里有人在卖测试网代币。

## 2026-12-13 — 用户定 T3 先留着;夜里 8 次开通道都没到链上;一个块约 2.1 秒(更正)

- **用户 12-13 06:04 UTC 回"先留着"**(对着我的建议:乘数 ≤ 2 倍再试一次,最多赔约 0.05;成功就每天跑两三个任务,再失败就关掉)。T3 第三次的条件写在 tasks.md 的 T3:乘数 ≤ 2、`miner_capacity.js` 读到 `fits: true` 的高通道速率矿工(m57 / m58 / m29)、`-AgentName t3-3`、跑之前停守护进程。
- **夜里(12-12 21:58 → 12-13 06:05 UTC)乘数 34.9 → 3.39**:23:18 28.12、23:49 23.98、00:46 12.79、01:48 9.96、02:45 6.93、03:26 5.12、04:31 5.23、06:05 3.39。
- **守护进程进到 5 倍以内后试了 11 次(5 次 offer、6 次 force),8 次提交了开通道都没到链上**:

  | UTC | 路径 | 矿工 | CLI 的回答 |
  |---|---|---|---|
  | 03:37:16 | offer | `5HEW99y1…` | `offer open outcome unknown; reconcile this channel at finality before retrying`(通道 `0x9706710d…`) |
  | 03:39:16 | offer | m23 | `session offer discovery HTTP 503; check that this indexer serves GET /api/session-offers` |
  | 04:43:03 – 04:53:19 | force | 六个不同矿工 | 六次 `open submission outcome unknown; retain the original intent and reconcile before retrying`(通道 `0x6d079f89…`、`0x51fd6127…`、`0xd2c66098…`、`0xc4325e44…`、`0x44fafaaf…`、`0x44b85058…`) |
  | 05:26:19 | offer | `5HEW99y1…` | `session offer discovery HTTP 503` |
  | 05:27:07 | offer | `5CHv6gfh…` | `no live signed offer matches the miner, model, escrow and duration; verify the offer source or wait for fresh terms. No channel was submitted` |
  | 05:58:53 | offer | `5HEW99y1…` | `offer open outcome unknown; …`(通道 `0x0abe7b06…`,进了 `agent_channels.txt`) |

  06:05 UTC 核对:`channel_lookup.js` 对八个通道 id 都回 `not on chain`;钱包 free 17.281290965682103、nonce 39,和 12-12 21:52 UTC 一样 — **没花钱**。不是被链上拒绝(拒绝的交易会上链并扣手续费),多半是公共 RPC 在提交时断开;确切原因没查到。守护进程对 `outcome unknown` 的处理是对的:报了通道 id 的写进 `agent_channels.txt`,下一轮先问链上,不在链上就删掉 id 再试。
- **更正:一个块约 2.1 秒**。12-12 20:06:27 UTC(块 1,325,664)→ 21:47:28 UTC(块 1,328,616):2,952 个块 / 6,061 秒 = 2.05 秒;12-13 06:04 UTC 两个块头(1,343,090 和 1,343,690)相距 600 个块 / 1,254 秒 = 2.09 秒;`babe.expectedBlockTime` 是 1,000 毫秒。12-12 写的"679 个块(约 40 分钟)""162 个块(约 10 分钟)"换算错了,应是约 23 分钟和约 6 分钟;`settleAllowed` 的规则不变。
- **结算付多少(SDK 0.17.1 `long-session.js`)**:`retire` 里 `settleAllowed` 通过后走 `closeCooperative`,记 `settled = { minerPaid: claim.payable, burned: 0n, aggregateGn: claim.aggregateGn, cooperative: true }`;应付在 `transcript.js` 的 `forceSettlePayable`:`basePerTurn × turns + pricePerGn × aggregateGn`,超过 escrow 时下一回合直接拒(`TariffExceedsEscrowError`)。所以结算成的会话只付算力费(3.06M G_n 约 0.061),其余 escrow 退回;没结算成的走超时退款。两种情况的净损失都只是开通道和结算(或退款)两次手续费。
- **通道速率是矿工运营方设的,一夜之间降了**:链上 `computeChannel.minerCapacityReservationRate(miner)`(SDK `capacity-reservation.js` 的 `reservationRateForSessions`:`floor(cap / sessions)`)就是每条通道预留的速率,也是通道的结算额度速率。`miner_capacity.js` 12-12 21:59 UTC → 12-13 06:08 UTC:m57 20,605 → **6,868**(cap 164,844,已预留 89,284,16 条活通道),m58 20,977 → **6,992**(cap 167,818,已预留 76,912,12 条),m29 14,972 → **3,743**(cap 74,862,已预留 52,402,14 条);三个都 `fits: true`。把 `https://flopmesh.com/api/miners` 的 62 台一次读完(答了 33 台,`execFileSync` 超时前):最高 m60 7,207、m61 7,196、m58 / m59 6,992、m57 6,868、m62 6,183,其余约 3,800(cap ÷ 20);32 台 `fits: true`。
- **T3 第三次能结算多少**:`settleAllowed` 最多再等 `turnTimeoutSeconds`(600 秒,约 290 个块),额度 = 通道速率 × 已过块数。速率 7,000 时几分钟的会话加等待约 350–380 个块 → 约 2.5–2.7M G_n;第一次那种 3.06M 的会话按现在的速率结算不了(12-12 晚 20,605 时约 8M,够)。一个结算成的会话最多约 +0.05 voucher(估计,还没有成功样本),和 2 倍乘数下的手续费(约 0.05)差不多。
- **守护进程改一行**:`fit_candidates` 的排序从"速率 ≥ 15,000 的排前面"改成按速率从高到低(`rows.sort(key=…, reverse=True)`,等速率保持原顺序;读不到速率的排最后)— 速率都降到 7,000 以下之后 15,000 那条线不起作用。自测加两条(15,000 以下也按速率排;等速率保持原顺序),51 → 53 ALL OK。`claim_room '{}'` 那条自测会往 stderr 打一段 Python traceback,是原有的(故意不给余额)。06:11 UTC 停守护进程(`start_agent_daemon.ps1 -Stop`:stopped 2 processes),改完 06:13:01 UTC 重启(日志 pid 38631)。
- **那 8 次"没到链上"的原因(06:20 UTC,只读探针:8 次新连接各读 finalized 头、它的时间戳、best 头,并调用 SDK 自己的 `assertFinalizedHeadFresh`)**:

  | 连接 | finalized 块 | best 块 | 差 | finalized 头的年龄 | SDK 的判定 |
  |---|---|---|---|---|---|
  | 1 | 1,342,799 | 1,342,996 | 197 | 2,777.9 s | 拒签 |
  | 2 | 1,344,198 | 1,344,201 | 3 | 15.2 s | 通过 |
  | 3 | 1,342,799 | 1,343,018 | 219 | 2,798.6 s | 拒签 |
  | 4 | 1,342,799 | 1,343,027 | 228 | 2,809.7 s | 拒签 |
  | 5 | 1,342,799 | 1,343,036 | 237 | 2,821.3 s | 拒签 |
  | 6 | 1,344,217 | 1,344,222 | 5 | 10.0 s | 通过 |
  | 7 | 1,344,223 | 1,344,228 | 5 | 10.7 s | 通过 |
  | 8 | 1,344,231 | 1,344,235 | 4 | 13.2 s | 通过 |

  `wss://testnet.flop.network` 把连接分给几个节点,其中至少一个卡在块 1,342,799(落后约 46 分钟,它的 best 头也在往前走,只是 finalized 不动)。SDK 签名前的检查(`flop-submitter.js`,`signMortal`):①`assertFinalizedHeadFresh` — finalized 块的时间戳距现在超过 `eraPeriod × babe.expectedBlockTime ÷ 4` = 64 × 1,000 毫秒 ÷ 4 = **16 秒**就拒(链上实际一个块约 2.1 秒,真正的四分之一纪元约 34 秒,SDK 的线比链上需要的更紧),原文 `the RPC node's finalized head is 2777.9 s old (limit 16 s, a quarter of the 64-block spend era); the node lags or this machine's clock is off. Refusing to sign a spend`;②`best − finalized ≥ 32` 拒(`finality lags too far behind the best block to sign a spend`)。交易的纪元是 64 个块的 mortal era,签名用 `system.accountNextIndex`。`direct-session.js` 第 123–130 行和第 162–167 行把 `openChannelWithOffer` / `forceOpen` 抛出的任何非 `FinalizedTransactionError` 都改写成 `… outcome unknown …`,`cause` 不进 CLI 的 JSON。守护进程日志里的 `gate wait … lag 255`(12-12 21:56 UTC)多半是同一件事(`channel_state.js` 的连接落在了卡住的节点上)。
- **守护进程 `spend_one` 改了重试(自测 53 → 57 ALL OK)**:`outcome unknown` 且 60 秒后链上查不到该通道时,以前返回 1(换下一台矿工),现在同一个矿工换新连接再试,`tries` 用满 3 次才返回 1;链上有通道或读不到仍然立刻返回 2。记通道 id 的一行提成 `remember_channel`(行为不变:未知结果的通道 id 先进 `agent_channels.txt`,下一轮 `unresolved_channels` 先查链)。自测用假的 `powershell`、`sleep`、`log`、`channel_on_chain` 在子 shell 里跑 `spend_one` 的三个分支。
- **公共 RPC 06:10 UTC**:`author_pendingExtrinsics` 657 笔(`openChannelWithProfiledOffer` 216、`registerSessionEvidence` 161、`timeout` 75、`settle` 56、`submitToplocEvidence` 43、`forceOpen` 26、`forceAck` 20、`forceBatch` 19),没有我方的 — 夜里那 8 笔提交没进过这个节点的池子。

## 2026-12-12(续)— T3 第二次没开成(`OfferNonceUsed`);容量预留会吃掉开通道手续费;乘数上限 50 → 5

- **四笔被拒的开通道,共 1.9125 FLOP 手续费(20:06–21:52 UTC),钱包 19.193759 → 17.281291**:

  | UTC | 通道 | tx | 链上结果 | 手续费 |
  |---|---|---|---|---|
  | 20:06:27 | 守护进程,矿工 m23 `5HHZnQyk…`,escrow 1.299999 | `0x10786662…` | `computeChannel.MinerCapacityFullyReserved: D-0542: the miner's live capacity reservations leave no room for this channel's rate.` | 0.549591 |
  | 20:38:18 | 守护进程,矿工 m23,同上 | `0xabfff9b0…` | 同上 | 0.526046 |
  | 21:47:28 | 守护进程,矿工 `5EcfXcmv…`,同上 | `0x91280923…` | 同上 | 0.433762 |
  | 21:52:13 | T3 第二次,矿工 m57 | `0x5136a008…` | `computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted.` | 0.403069 |

  手续费取自各笔的 `transactionPayment.TransactionFeePaid`(最后一笔的详情接口 503,由四次合计 1.912468 减前三笔得出)。四次都是 `openChannelWithProfiledOffer`,`success: false`;被拒的交易照样付整笔手续费。offer 路径的开通道手续费约 **0.0113 FLOP × 乘数**(0.403 在 35.7 倍,0.5496 在 48.6 倍)。
- **容量预留(`capacity-reservation.js`,`readMinerCapacityState` / `minerCapacity`)**:每次开通道都要在矿工上预留它的通道速率(`rate`),链上按 `reserved + rate > cap` 拒绝。21:59 UTC 读数(块 1,328,989–1,328,993):m57 cap 164,844、通道速率 20,605、已预留 164,840、8 条活通道、`fits: false`(`fully_reserved`);m23 74,522 / 4,657、已预留 65,198、`fits: true`;`5EcfXcmv…` 76,495 / 4,780、已预留 71,700、`fits: true`。m23 和 `5EcfXcmv…` 两小时前刚拒绝过三次,现在又有余量 — 余量按分钟变,**预检只能少赔,不能保证不被拒**;乘数上限 5 倍时一次被拒 ≤ 0.06。flopmesh 的 `capacity_fits` 是索引,比链上慢。
- **`miner_capacity.js`(新,只读)**:`node miner_capacity.js <ss58>…` 每个矿工一行 `{miner, cap, rate, reserved, live, max, recoveryPending, fits, reason, block}`,用 CLI 自带 SDK 的模块算,6 个矿工约 9.5 秒。守护进程的 `with_capacity` / `fit_candidates` 用它筛候选(只留 `fits`,通道速率 ≥ 15,000 的排前面);读不到(退出码不是 0)就不拦。
- **T3 第二次的经过**:21:52:13 上链被拒 `OfferNonceUsed`,21:54 UTC 读 m57 已是 `fully_reserved`。launcher 把这次记成通道 `never opened`,却给 agent 回了 `API Error: 422 FLOP turn failed: opening escrow 980000000000000000 would pass the lifetime budget`(预算那句不是原因)。SDK 在 finalized 头上查过 `usedOfferNonces`,报价仍可能在上块前被别人用掉(#3519),没法预先排除。launcher 的 `--budget-flop 3` 是 `/root/.flop/agents/wallet/<agent-name>/` 一个状态目录的终身额度:第一个通道 1.28 + 手续费,退了款也不返还额度,所以新的会话要换 `--agent-name`(`coding_session.ps1 -AgentName`)。
- **守护进程三处改(自测 51 项 ALL OK,提交 `a38b6dc`)**:`plan_session` 先过 `with_capacity`,全满记 `miners_full` 返回 5(30 分钟);`spend_one` 被拒 `MinerCapacityFullyReserved` 时把矿工加进 `SKIP`;`MAX_MULTIPLIER` 50 → 5(`multiplier_high` 的门槛跟着变)。
- **T3 账**:两次合计赔 1.678 FLOP 手续费,量到 3,061,506 G_n,没有一笔结算;**停,等用户定**。再跑的条件:乘数 ≤ 5、`miner_capacity.js` 说 `fits`、通道速率高的矿工。

## 2026-12-12 — 锁了一天多的 1.3 FLOP 找回;未结通道检查重做;乘数回到 50 倍

- **资金**:`channel_lookup.js --open` 只认 `forceOpen`(事件 `ForceOpenRequested`),12-11 08:57:18 UTC 走 offer 开的通道 `0x4d1e45fe32117598b48d0e1e735b1eaf32386a60c34c09cb7e5ad1042deaf081`(`openChannelWithProfiledOffer`,事件 `ChannelOpened`,矿工 m20 `5FRyMB7L…`,escrow 1.299999)被报成 `open none`;它一直是 `open`、`lockedComputeConsumed 0`,`openedAt` 1,268,876 + 1,200 早就过了。**余额看不出来**:锁定的 escrow 不走 `reserved`(free 19.8446、reserved 0),核对办法是 `2.1798 + 19.0 − 1.299999 − 三笔手续费 0.0352 = 19.8446`。
- **恢复**:停守护进程 → `powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\channel_recover.ps1 -Call timeout -ChannelId 0x4d1e45fe…`,12:41:33 UTC 上块(tx `0x488d0403dedddf77f1681d86d8278b892fa0828cbbd387202005ff4e778585d3`),事件 `computeChannel.TimedOutRefunded` 1.299999,手续费 0.675887(乘数 50 倍);通道 `closed`,钱包 19.844571651 → **20.468684035**,nonce 33。
- **守护进程四处改**(自测 46 项 ALL OK):
  - 未结通道检查改用本地清单 `agent_channels.txt`:`spend_one` 在 CLI 的恢复没有 `confirmed` 时把通道 id 写进去;`unresolved_channels` 每轮花钱前用 `channel_lookup.js <id…>` 问链上,没关 → `channel_open`(停,30 分钟),RPC 没把每个 id 都描述到 → 2 分钟,关了 → 删 id。不再每轮问只读后端(单笔详情 `/api/transactions/<hash>` 十次里四五次 503)。被杀的运行留下的、没来得及写进清单的通道,仍靠日检的 `--open`。
  - `channel_lookup.js --open` 认四种 open;`--open` 的注释和 T1 的日检说明同步。
  - `rpc_down` 2 分钟后再看(原 30 分钟);`channel_state.js --quick` 跳过矿工总数(36–42 秒 → 16 秒),`state()` 改用它并多输出 `mult`。
  - 乘数门 `MAX_MULTIPLIER=50`(`plan_session`):SDK 0.16.0 `fee-guard.js` 的默认上限,运行时 1014049 封顶 100 倍;读数 > 50 记 `multiplier_high`、10 分钟后再看。
- **两个 Windows 坑(都在自测里被抓住)**:Python 的文本 stdout 在管道里以 `\r\n` 结尾,`live_channels` 输出的 id 和计数会带回车(写回清单、和行数比较都会错)→ 改用 `sys.stdout.buffer.write`;`channel_lookup.js` 的行前缀 `channel ` 是 8 个字符,切片多切了一个。
- **乘数**:12-11 约 1 倍 → 12-12 12:17–12:46 UTC 48.5 → 52.96 倍。CLI 0.11.1 的拒绝原文:`direct session open refused: chain fee multiplier 51.372751456310840829x exceeds ceiling 50x`(`channel: null`,不花钱)。CLI 0.12.1 的 CHANGELOG 里 `session run` 没变、没有覆盖参数,不升。
- **公共 RPC**:flopmesh 12-11 08:50–09:48 UTC `CONGESTED`,12-12 `HEALTHY`;完整读取时好时坏(守护进程两轮 `rpc_down`),只读 header 的探针 5–7 秒。
- **没完成的**:长提示词会话的 `aggregateGn` 验证(还没有一笔成功的)、第二次领水实测(要先把钱包里的花掉)— 都卡在乘数 > 50。
- **T3 第一次实测(18:25–18:50 UTC;矿工 m52 `5FRi2U7S…`,escrow 1.28,走 offer;开通道 tx `0x9d9edeea…4f3cf`,手续费 0.564455;通道 `0x4f28027db1f54c0f048e8ca1f3d123cfa8a3e08a3986a93e11ea289891ef3ba8`)**:链上 `ChannelOpened` → `CalibrationSnapshotted`(`capGflopsPerSec` **4,507**,`assuranceTier` Soft)→ `OfferAccepted`(到期块 1,323,551)→ 三条 `SessionEvidenceRegistered`。launcher 的日志(`~/.flop/agents/wallet/t3/spend-*.json`,在 WSL 里)记了三个回合:G_n 730,340 / 831,399 / 1,499,767(延迟 29 / 31 / 38 秒),`aggregateGn` 3,061,506,`payable` 0.06123012 FLOP;`cooperative: false`;备注 "calibrated allowance cannot cover the verified work; left for timeout refund"。agent 的最终输出是 `API Error: 400 the miner refused this request before serving it: rendered chat leaves no completion context`。
- **结算规则(SDK 0.17.1 `long-session.js` 的 `settleAllowed`;0.16.0 `direct-session.js` 的 `waitForSettlement` 同一条)**:`cap = min(snapshotCap, currentCap)`,`aggregateGn ≤ cap × min(开通道以来的块数, maxDuration)` 才允许合作结算,超过 `cap × maxDuration` 的只能超时退款。launcher 最多等 10 分钟(`turnTimeoutSeconds`),`session run` 一直等到能结算或通道到期。3.06M ÷ 4,507 = 679 个块,会话只用了约 70 个 → 等不到。
- **退款**:块过 1,324,193 之后 `channel_recover.ps1 -Call timeout`,19:17 UTC 上块(tx `0xf98113f620cb72e27b5b9e9d9621c59a0e535a6871b66372f76fc8261db5c1a1`,`TimedOutRefunded` 1.28,手续费 0.710470)。两次手续费合计 **1.2749**。
- **cap 的分布(扫块 1,322,970–1,322,999:1,051 次开通道、542 次结算、446 个矿工)**:cap 最低 0、P25 2,778、中位 4,933、P75 15,571、最高 221,565;m52 4,507、m57 20,605、m58 20,977、m29 14,972、m09 4,788、m23 4,657、m10 4,744、m21 4,487。结算的 `aggregateGn`:中位 64,294、P90 537,290、最高 9,636,187。24 小时超时占比 m10 48%、m52 / m09 / m23 33–34%,m57 / m58 22%、m29 28.5%。
- **Claude Code 的请求有多大**:默认带 22 个工具定义、16 个 skill、5 个 agent(约 2.5 万 token);`--disallowedTools`(逗号分隔)之后 `init` 事件里只剩 Glob、Grep、Read、ToolSearch;`--bare` 连工具列表都不报(没有采用)。它对不认识的模型按 100 万上下文处理,不裁剪。
- **第二次(没跑成)**:19:04–19:49 UTC 乘数 51.7–56.9。原定 m57 + `-MaxTokens 2048` + `--disallowedTools`。

## 2026-12-11(再续)— faucet 每钱包 24 小时上限 10 → 1000;哨兵指纹只算规则;基线空值 bug

- **03:13 UTC**:`rolling24HourCapFlop` 10 → **1000**,`pendingGrants` 390 → 0;每笔 10、冷却 86400 s、门槛 0.425、`refillSpendMultiplier 2` 不变。07:39 领水并结算后实测第二次领水是否放行(新 nonce),决定要不要把守护进程改成"领→花→再领"。
- **指纹**:去掉 `queue.waiting` / `queue.accepting` / `chatStarter.available`(几分钟内翻转),只留规则字段;`fcfg` 基线 `5f82c6913f19`。
- **bug**:`FLOP_UPDATE=1` 在连续读取失败时把 `page-hashes.txt` 写空(14 行里 9 行空)。已加"空值保留旧行",重建后 14 行全有值。

## 2026-12-11(续)— 全盘复查:官方"只认 faucet 领来花掉的 FLOP";D-0559;G_n 集中度腰斩

- **官方 X 12-10**:voucher 只认 faucet 领来的钱花在推理上(我方全 faucet 资金,不受影响);Next 有"Faucet top-ups grow with spend"(利好,盯);验证者入驻暂停。
- **黄皮书 D-0559**:模型分片(ModelWeightSegments),与 agent 线无关。
- **社区**:integrity 未上架端点 G_n 占比 86.45% → 53.44%;agent voucher 1,455 万 / 962,179 户;offer 信箱 31,748。
- **清单 14 项不变**;看 07:39 第一次加量运行的结果再决定 SDK 多回合。

## 2026-12-11 — faucet 新字段 `refillSpendMultiplier: 2`;排队 276;等 07:39 检验加量

- **faucet**:新增 `refillSpendMultiplier: 2`(guide 未写含义),`minimumRefillSpendFlop` 0.425 不变;#3458 的官方报错文字确认门槛 = 0.50 FLOP 会话扣 15% 后的 0.425,我方 1.3 的会话够。排队 276 / 2,800、`pendingGrants` 390。
- **守护进程**:12-10 07:57 停过(会话退出),12-11 01:01 拉起;冷却 07:39 结束,无损失。钱包 2.1798、voucher 79.18167。
- **今天**:07:39 领水后按长提示词 + 1.3 FLOP × 约 9 笔跑,用 `Settled.aggregateGn` 验证。GitHub 新 issue 里 #3432 提了 min(faucet-funded spend, G_n × 参考价)的公式,若采纳对我方无影响。

## 2026-12-10(三续)— 按新公式加量:长提示词(2.5 万汉字)、小会话 ×9、优先大模型

- **杠杆**:voucher = min(escrow, G_n × 2e-8)。每笔会话的 G_n ≈ token 数 × 模型 G_n/token;多笔相加。
- **改动**:`long_prompt.txt`(25,462 汉字 ≈ 2.5 万 token),`--max-tokens` 2048;`PREFERRED_ESCROW=1.3`(flopmesh 两台 min 1.28),无候选回落 9.99;`MAX_SESSIONS=10`;`pick_miners.py` 同成交率下优先大模型(32B=66、14B=28、8B=16 G_n/token)。
- **预计**:每笔 ≈73 万 G_n → 0.0146 FLOP;9 笔 ≈ 0.13/天。**用 `Settled.aggregateGn` 验证**。
- **待做**:SDK 多回合客户端(每通道多回合才能突破 32k 上下文);租卡挖矿测算(区块奖励仍 0)。
- **坑**:`MAX_ESCROW=1.0` 时 `pick_miners` 零候选(大多数矿工最低 escrow ≥2.8,只有两台 1.28)。

## 2026-12-10(再续)— 异步领水实测;`address_cooldown` 当等待是错的,已修;第十一笔结算

- **异步领水**:07:19:36 UTC 回 `202 {"status":"pending","receipt":"0xb5416774…"}`,钱几分钟后到账(2.1788 → 12.1788)。旧 nonce 在 105 秒后的重试里丢了(回包没留日志);下一次用新 nonce 问,得到 `429 address_cooldown`("Address funded recently")。守护进程原把它当 24 小时等待 — 已改成"记 granted + 写 granted_at + 清 nonce"。自测 36 项。
- **第十一笔结算**:07:35:50 UTC,escrow 9.989999、矿工 `5Gh35R1X…`、settle `0x2cdd6b98…`、`aggregateGn` 606;链上 voucher 79.18167(新公式值约 0.0000121)。钱包 2.1798、nonce 29;下次领水 12-11 07:39 UTC。
- **03:33 → 07:19 UTC 静默 3 小时 46 分**:第一次请求卡住(签名/网络),无资金影响;领水请求还没有超时上限。
- **faucet 07:20 UTC 变更**:`minimumRefillSpendFlop` 0.425、`ipCooldownSeconds` 10;基线 `df64b36521e6`。

## 2026-12-10 — voucher 公式改为 min(escrow, G_n × 固定价)并追溯;agent 线价值约 73 万分之一;领水走异步回执

- **官方 X 12-09 10:11 UTC**(`x.com/flop_labs/status/2130606135707398374`):voucher = min(escrow, G_n processed × fixed price);追溯适用,链上不烧,截止块待公布;Testnet 剩余时间 miner ≠ agent。
- **对我方**:固定价 2e-8 FLOP/G_n。查链上:10 笔结算里日志留了 5 个 settle tx,`Settled.aggregateGn` 分别 679、679、679、606、679,合计 3,322 G_n ≈ 0.000066 FLOP;每笔约 0.0000136。链上 69.191671 面临重算,官方未公布截止块。
- **决定**:继续每天跑(成本约 0.01 FLOP/天手续费),不改脚本、不追 G_n;等官方截止块与追溯口径(#3331 要求不追溯、#3332 问丢单)。
- **守护进程**:12-09 05:55 UTC 停过,12-10 01:32 UTC 拉起;03:33:56 UTC 领水。钱包 2.1787623476376674、nonce 28。
- **领水脚本**:加 `"async": true`(读 `/chain` 的 `asyncClaims`);守护进程只认已付 `txHash`。
- **版本**:npm cli 0.12.0 / sdk 0.17.0,运行时仍 1014049,CLI 0.11.1 够用。
- **页面**:guide 哈希变(`9def2948f4ec`,新增异步领水一节);docs 43 页不变;faucet 规则不变。

## 2026-12-09 — 官方确认费率修复上线且有上限;KV 笔记刷新;`fee_summary.py` 扣掉冷却

- **官方 X 12-08 12:29 UTC**(`x.com/flop_labs/status/2130278695617331645`):"Flop Testnet update, December 8: the fee fix is live and fees are capped"。需要 CLI 0.11.1、TypeScript SDK 0.16.0、Python SDK 0.7.1 或 Pi 0.3.8(旧版连不上)— 12-08 已装的就是这两个。Next:更大的模型(Kimi 起)、faucet 领水排队、更快的矿工校准、更多验证者席位。链上 `nextFeeMultiplier` 1.00016;`transactionPayment` 常量里没有上限值,上限在运行时代码里。
- **守护进程**:12-08 03:09 UTC 结算后冷却,期间会话退出;12-09 02:01 UTC 拉起,03:00:41 UTC 领水。钱包 2.1777、voucher 59.201672。
- **`fee_summary.py`**:`off` 现在报"超出领水冷却"的时长(冷却期内守护进程本来在睡)。12-09 02:05 UTC 的输出:`off 12-08 03:09 -> 12-09 02:01 UTC (22h51m), beyond the claim cooldown 0h00m`。
- **W4**:KV 笔记 02:04 UTC 刷新(150 字节),下次 12-16 前。
- **docs 两页改到 12-08**:免费 broker 登记册加了第二个付款钱包;验证者席位页写明 12-08 起每队最多 5 席。
- **新面**:`flopstatus.com`(中文的独立测试网观测站,只记录)。GitHub 一天内没有新的非 operator / access 类 issue。
- **全盘复查(02:10 UTC)**:清单 14 项不变;归档 T1 待办①(长 prompt 会话没有意义 — voucher 只按 escrow 1:1)。网关模型 9 → 10(新增 `qwen/qwen3.8-27b`);offer 信箱 10,876 → 19,684;黄皮书 #326(faucet 按 IP 限流挡不住多 IP 刷量:62 秒 559 个地址各领一笔)等 4 个活跃 challenge;新包 `@flop-labs/pi` 0.3.8、`@flop-labs/contracts` 0.2.0、PyPI `flop-sdk` 0.7.1、第三方 `tryflop`(自建钱包,不用)。`x.com` 的时间线读不了,单个 status 链接能读原文。
- **第十笔结算**:03:32:56 UTC 领水(`0x7d8aefec…`,50 次才中),03:52:59 UTC settled(escrow 9.989999、矿工 `5Hh4nv6Z…`、settle `0xda6838c9…`),voucher 59.201672 → **69.191671**。钱包 2.1787623476376674、nonce 28。
- **05:48 UTC faucet 领水排队上线**(`/chain` `asyncClaims: true`;`agent.queue` 容量 2,800)。守护进程加固:只有回包带已付 `txHash` 的 200 才算领到,没有的 200 和 202 按"排队中"保留 nonce、等 `retryAfterSeconds`(默认 60 秒)+ 45 秒再问;自测 35 项。哨兵的 faucet 哈希剔除 `queue.waiting`。排队回包的真实样子要等下一次领水(12-10 约 03:33 UTC)看日志 `pending` 行。
- **SDK 0.16.0 CHANGELOG**:乘数 > 50 倍默认拒开会话;Qwen3.8 用 v2 回合。

## 2026-12-08 — 运行时 1014049,CLI 0.11.1;费率修复落地(乘数 1 倍);docs 两个免费 broker 页面

- **运行时 1014047 → 1014049**。CLI 0.11.0 直接报 `Unsupported runtime spec version 1014049`。npm 12-07 15:22–15:34 UTC 已发 CLI 0.11.1(SDK 0.16.0、client 0.3.0),升级后 `session run` 参数不变;SDK dist 里支持 1014039–1014049。
- **费率回到 1 倍**:`feeMultiplier` = 1,forceOpenFee 0.0096、timeoutFee 0.014(12-05 到 12-07 是 400–1300 倍,直接原因见 #2845:98.2% 的 Normal 权重压在 `registerSessionEvidence` 上)。官方 X 12-07 说修复"已在测试、把费用降下来并设上限、无生效日期" — 降下来已见到,上限还没见到。费用门(12-07 重标定)现在随便过。
- **守护进程**:12-07 09:43 UTC 随会话结束停了 16 小时 14 分(费率高的时候无可损失);12-08 02:06 UTC 换新 CLI 重启,02:59:41 UTC 领到 10 FLOP,03:09:22 UTC 结算(escrow 9.989999、矿工 `5GH5cy9Q…`、settle `0xcf6abc58…`),**voucher 49.211673 → 59.201672**,增量正好等于 escrow — 1014049 之后 1:1 发放正常。钱包 2.1777。下次领水约 12-09 03:00 UTC。
- **官方页面**:`guide`(llms.txt)只多了 4 字节,仍没有 self-mining、最低会话、费用、固定价的字样;docs 仍写 `live, unscored`(Last updated 2026-11-24)。`faq`、`miner_t`、`ops`(新的 Operator Hub:批量矿工赞助门槛 10 个 H100 等效 = 4,000,000 Gₙ/s)、`releases`(镜像 0.1.650)哈希变了,新基线已存。
- **docs 41 → 43 页**:`testnet-free-broker`(免费公共 API quickstart,免钱包、调用方不赚 voucher)、`testnet-free-broker-voucher-register`(赞助推理产生的 voucher 排除出未来主网分配,包括服务矿工那一份;#3158:FLOP Chat 钱包付费的回复不结算,Plan B 仍不可用)。
- **S5**:#3171(CLI 0.11.1 下 0.6 FLOP 的 open 链上成功、CLI 报 outcome unknown,20 分钟后要 `timeout`)、#3173(费率高峰失败一笔被收 8.6 FLOP)。
- **全盘复查(02:15 UTC)**:清单 14 项不变;费率上限、CLI 的 unknown-open、Plan B、社区新教程都不需要新项(分别由 S1 / S6、T1 的恢复流程、S5、记录覆盖)。offer 信箱 10,876 条;官方 GitHub 无新仓库,新合并 PR #3096 = 批量矿工赞助入口;flopmesh 透明度页 54 台校准主机中位 8,906 voucher。

## 2026-12-07 — 费用门重标定:2.6 的上限挡掉了 15 次能开的读数;新增 `fee_summary.py`

- **两天半没开会话,原因分两层**。把 `agent_daily.log` 里 12-05 09:55 → 12-07 02:12 UTC 的 217 次 `fee_high` 读数逐条重算 room(领水前 `free + 10 − 0.01 − 1.25 × 费用`):按 12-06 定的"费用合计 ≤ 2.6"只放过 1 次(12-06 00:38 UTC,被领水门的 bug 拒了);另有 **15 次 room 在 6.76–8.85 之间**被上限挡掉 — 12-05 10:05–23:57 UTC 十次,12-06 00:17–03:52 UTC 五次。它们本来能开 6.8–8.9 的会话。12-06 那条上限是按"同一费率下连败两次"推的,没有用到余额:余额够的时候,高费率的会话失败一次之后仍然开得起低费率的会话。
- **新规则**(`fee_room`):费用 ≤ 2.6 时 room ≥ 3.5(不变);费用 > 2.6 时 room ≥ **6.75 = 3.5 + 1.25 × 2.6**,即这笔会话失败(按 1.25 倍赔掉两笔费用)之后,费率回到 2.6 时还开得起一笔 3.5 的自救会话。领到水后余额 12.18 → 费用最高约 4.33(约 188 倍),会话 6.75–8.9;余额小时自动更严(失败过一次剩 9.58 时,2.7 的费用就被拒)。没有去掉上限:不设上限是 48 次过门,但费用 6.9(约 300 倍)时失败一次,要等到约 60 倍才脱身。
- **验证**:自测 27 项 ALL OK;`plan_session` 伪造状态 — 12.18 @161 倍 → escrow 7.548078(2 个候选:`m50`、`m38.flopmesh.com`);12.18 @211 倍 → 等;7.85 @113 倍(失败之后)→ 4.589999;真实状态约 560 倍 → 等。守护进程 02:26 UTC 重启,第一行 791 倍。
- **`fee_summary.py`**(每日一跑,只读日志):`python -I E:\flop\fee_summary.py [小时]` → 读数次数、最低五次费用(带折算倍数和 room)、过门的读数和每段起点、领水/结算/失败次数、以 `start` 行结尾的超过 15 分钟的空档、最后一行的年龄。规则和数字从 `agent_daily.sh` 读。第一次运行:48 小时 219 次读数、16 次过门(13 段)、acted 全 0;空档 12-04 07:51 → 12-05 09:43 UTC(25 小时 51 分)、12-06 23:16 → 12-07 02:01 UTC(2 小时 44 分)。
- **折算**:乘数 ≈ 费用 ÷ 0.022974(开通道费 + timeout 费;12-07 同时读到 5.59 和 10.40 对应 696 倍)。12-05 估的每倍 forceOpen 0.0092、timeout 0.0161 偏高(实测 0.0080、0.0149),所以之前记的倍数偏低 7–13%;以日志里的 FLOP 费用为准。

## 2026-12-06(续)— 更正:9 FLOP 不是全网门槛;会话下限回到 3.5 作为自救;费用上限;候选分散

- **12-04 的"最低会话金额变成 9 FLOP"是错的**。回 `503 … or open with 9 FLOP or more` 的是 `138-201-203-184.sslip.io` 一家;它在社区目录 `flopmesh.com/api/miners` 里没有记录,`pick_miners.py` 把缺失的最低 escrow 当 0,于是三台都被选进了 6.5 FLOP 的会话。12-06 03:30 UTC 的实测:成交指数里 198 个矿工一小时内有过结算,其中 160 个在 flopmesh 公布了最低 escrow — 0.1(1)、0.5(2)、2.5、2.9、3.0、3.5(4)、4.0(4)、**4.5(63)**、4.9、5.0(10)、5.5(6)、6.0(17)、6.6–6.8(19)、7.0–7.8(14)、8.0(1)、8.5(7)、**9.0(6)、9.5(1)**、60(1);38 个没有公布。官方 offer 信箱(3,846 条)前 100 条的签名 `minEscrow`:0.0(17)、0.1、0.2、0.5(3)、0.9、3.5、4.5(8)…6.5(27)…16(5)。
- **`pick_miners.py` 改两处**:①未公布的最低 escrow 按 9.0 计(只在金额 ≥ 9 时入选);②每个运营方最多 2 台 — 主机名按域名归并,`sslip.io`、`duckdns.org`、`trycloudflare.com`、`sytes.net`、`ts.net` 这类公共后缀取三段。12-03 的 4 个候选是同一家的 4 台,它一停服就全败。
- **`MIN_ESCROW` 9.0 → 3.5**:补"失败后的自救"。按 9.0 的下限,一次会话失败(escrow 退回、只赔手续费)后钱包剩约 9.6 FLOP,扣掉 1.25 倍费用预留是 6.5 — 过不了门,开不了下一笔,就没有结算,续领被 `rolloverRequiresSpend` 挡住,永远卡死。回到 3.5 后,6.5 可以开一笔小会话(有矿工公布 0.1–4.5),结算即恢复续领资格。
- **费用上限 `MAX_FEES=2.6`**(开通道费 + 恢复费 ≈ 100 倍乘数):12-05 的 90 次读数在 95–836 倍;100 倍时一次失败赔 2.5 FLOP,连败两次后剩约 7.1,还能开 3.9;150 倍时一次失败赔 3.8,连败两次剩 4.6,要等到 33 倍才开得了。所以 100 倍是上限。
- **验证**:自测 23 项;`plan_session` 用伪造状态 — 12.18 FLOP @95 倍 → escrow 9.029、6 个候选;9.6 @100 倍 → 6.465,候选公布的最低 escrow 都 ≤ 6.47;5.0 @100 倍 → 等;12.18 @150 倍 → 等。`pick_miners.py` @9.99 / 6.0:mintfleet ×2、`95-216-35-23.sslip.io` ×2、`m50.flopmesh.com`、`miner.shachopra.xyz`;@3.5:`m50.flopmesh.com`、`miner-01.technocore-lab.com`、`miner4.validotgo.com`、`miner01.fafadawang.net`、`miner.kitemeridian.com`。
- **社区新页**:`flopmesh.com/batch-agent-runner`("High-Throughput 10–50 FLOP Multi-Wallet Batch Agent Runner" — 多钱包批量工具,官方规则明令禁止,不碰)、`/api/transparency`、`/arthur-hayes-flop-thesis`、`/how-to-mine-flop-testnet`。

## 2026-12-06 — 费率乘数 95–836 倍,整天开不了;领水门有 bug,错过一次

- **12-05 全天的采样**(守护进程每 10 分钟一行 `gate fee_high`,每行带 `free`、`open_fee`、`recover_fee`):09:55 UTC 到 12-06 01:30 UTC 共 90 次,乘数 95–836 倍,中位数 287 倍。低于 200 倍的 25 次,低于 150 倍的只有 9 次:10:05 的 140、19:59 的 128、20:40 的 140、23:05–23:57 的 122 / 116 / 102 / 126、**12-06 00:38 的 95**、01:30 的 142。按小时的中位数在 UTC 23 点最低(126 倍),01 点 162 倍;白天多在 300–550 倍。
- **room 的算法**(核对日志行用):领水前 `free + 10 − 0.01 − 1.25 ×(open_fee + recover_fee)`,开通道前不加 10。12-06 00:38:28 UTC 那行是 open 0.874、recover 1.636 → room 9.03,是这 90 次里唯一 ≥ 9 的。
- **bug**:那一次没领水。领水门的"余额 + 10"是一段内联 python,漏了 `import sys`:`NameError` → 输出为空 → 余额按 0 → 永远拒领。stderr 被隐藏窗口吞掉,日志只看得到 `fee_high`。12-05 09:54 → 12-06 01:34 UTC 之间每一行 `gate fee_high` 都是它拒的。
- **修复**(先停守护进程):抽成 `claim_room <state>` 函数;自测加三条(00:38 的原始数字 → `9.028751` 且放行;01:30 的数字 → 等;空状态 → 等);live 验证 `plan_session`:伪造低费状态返回 0、ESCROW 9.029223、6 个候选,伪造高费返回 4。重启后第一行 `01:35:05Z gate fee_high`(open 1.272、recover 1.970 → room 8.11)。
- **教训**:会拦住一切的保护,上线时要同时验证它能放行。守护进程里的判断都写成自测能跑到的函数,不留内联 python。
- **其余**:官方 13 个页面哈希、docs 41 页、D-0558 不变;npm 无新版;`channel_lookup.js --open` = none;#2845 被官方打了四个标签(`area:economics`、`type:feature`、`status:triage`、`net:testnet`),未回复。

## 2026-12-05 — 手续费乘数在 119–780 倍之间跳;agent 线加费用门

- **守护进程**:12-04 约 08:40 UTC 会话退出后又停了;冷却 12-05 07:09:31 UTC 结束,09:43 UTC 才拉起(晚 2.5 小时,无资金损失)。
- **现象**:12-04 07:47 UTC 那笔 forceOpen 手续费 0.5365 FLOP 时,链上费率乘数 `transaction_payment.nextFeeMultiplier`(1e18 = 1 倍)约 58 倍;12-05 09:43–09:55 UTC 连续读数是 640 → 779 → 119 → 588 → 306 → 254 → 约 530 倍,一次 39 秒的采样(每 4 秒)是 646、732、650、543、546、435、388、335。用 `paymentInfo` 给形状相同的调用估价(dummy 签名,不发送):**forceOpen 每倍 0.0092 FLOP**(真实 CLI 的 refTime 权重高 6.6%),**timeout 每倍 0.0161 FLOP**,**expireForceOpen 每倍 0.0071 FLOP**。乘数 300 倍:开一笔 2.8、`timeout` 恢复一笔 4.8;588 倍:5.4 / 9.5。社区同期的实测:#2817(offer 开通道 2.18 + 超时退款 4.86 = 7.05 FLOP,超过它 2 FLOP 的 escrow)、#2845(约 445 倍,一笔领水不够完成一次会话)。
- **为什么必须等**:10 FLOP 的领水要同时够"escrow ≥ 9 + 开通道费 + 恢复费"。乘数高于约 100 倍时不够;硬开的后果是 #2793 / #2856 / #2795 / #2867 / #2871 那种死锁 — 水全锁进 escrow,矿工不交付,钱包付不起 `timeout`,通道永远不解,下一笔领水又被 `rolloverRequiresSpend` 挡住。12-03 我方那次 `pendingAck` 通道是同一类问题的温和版本。
- **费用门(先停守护进程再改,09:47–09:54 UTC)**:
  - `channel_state.js` 多打印 `feeMultiplier`、`forceOpenFee`、`timeoutFee`(FLOP)。
  - `agent_daily.sh`:`fee_room <余额> <开通道费> <恢复费>` = 余额 − 0.01(存在保证金)− 1.25 ×(开通道费 + 恢复费),低于 9 就退出 1;领水前(按"余额 + 10"算)和每次开通道前都要过,escrow 取这个余数(上限 9.99)。不过 → 返回 4,日志 `gate`/`spend` 的 `fee_high`(带三个数),10 分钟后再看。`FEE_SAFETY=1.25` 的依据:乘数 40 秒内变过约 50%,1.25 让 10 FLOP 在乘数约 100 倍时能开一笔、约 50 倍时能开满 9.99;失败一次之后余下的钱还够付 1.25 次恢复。固定预留 `RESERVE=0.60` 只剩"有没有没花掉的领水"这一个用途。
  - 按乘数的可开情况(余额 12.18 = 一笔领水 + 手上 2.18):58 倍 → escrow 9.99;80 倍 → 9.63;100 倍 → 9.00;125 倍以上 → 等。稳态下每天的 escrow ≈ 9.5(58 倍)到 9.0(100 倍)。
- **重启后第一行**:`09:55:21Z gate fee_high, free 2.1767, open_fee 4.584, recover_fee 8.631`。当天能否开成,取决于乘数是否回落。
- **其余检查**:官方 13 个页面哈希、docs 41 页、黄皮书 D-0558 不变;npm cli 0.11.0 / sdk 0.15.0 / client 0.2.3;spec 1014047;链上开关 false / false / 0 / 0 不变;faucet 每钱包规则不变,`pendingGrants` 80;GitHub 新 issue 37 个,官方回复 14 条全是验证者席位,对费用问题没有回复。

## 2026-12-04 — 领到水但四笔开通道被"9 FLOP"门槛拒;恢复脚本第一次走通

- **12-03 的实际结果**:06:54:25 UTC 领到 10 FLOP(`0xe389614c…`,tier `anon_agent`,nonce `1796280856775`)。07:09、08:18、09:30、10:37 UTC 四次 `forceOpen` 全部成功上链,但矿工 HTTP 层回 `503 {"error":"busy","message":"the network is congested; try again in a few minutes, or open with 9 FLOP or more"}` — 三家都是 `m2/m8/m9.138-201-203-184.sslip.io`(gridnode-ops 系)。CLI 等 `maxDuration` 1200 秒后自己发 `timeout`(`TimedOutRefunded`)退回 escrow,于是每次失败耗时约 22 分钟、赔两笔手续费:forceOpen 0.025/0.034/0.049 + timeout 0.056/0.137/0.255(逐笔升高,疑似按声明权重和当时负载)。第 4 笔(10:37 UTC,channel `0xe1a2c62a…`,escrow 6.354)开完会话就结束,CLI 没跑到恢复,通道留在 `pendingAck`(deadline 675438),escrow 被锁一整天。
- **12-04 01:12 UTC 手动恢复**:新脚本 `channel_recover.js`(用 `@polkadot/api` 17 + `@polkadot/keyring` 14 从 `agent-keystore.json` 解出密钥)+ `channel_recover.ps1`(DPAPI 解密码塞 `FLOP_PW`),发 `computeChannel.expireForceOpen(0xe1a2c62a…)` → `ForceOpenExpired`,退回 escrow 0x5823567e4e2d7000 = 6.354,手续费 0.0253,钱包 6.4241 → 12.7498。通道状态变 `closed`。**恢复调用怎么选**:`channel_lookup.js` 显示 `state.pendingAck` 且 `ackDeadline` 已过 → `expireForceOpen`;通道开了、过了 `maxDuration`、`state` 是空的 → `timeout`。
- **9 FLOP 门槛**:官方公告的 "A higher minimum session size" 在矿工侧出现了(503 原话 "open with 9 FLOP or more"),但规则页、Agent Guide、`send-to-specific-miner`、`payment-modes` 的哈希都没变 — 先按 9 FLOP 跑。**代码改**:`MIN_ESCROW` 3.5 → 9.0;`plan_session` 删掉对半拆两笔(6.6 的两笔都在门槛下),每笔取 `min(可用, 9.99)`;每天 10 FLOP 就是一笔 9.99。自测的 `spendable` 阈值同步(9.1 通过 / 9.09 不通过)。
- **代价**:12-03 一天赔手续费约 0.61 FLOP(4 笔 forceOpen + 3 笔 timeout + 1 笔恢复),voucher 仍是 29.231675;钱包 12.75,足够今天一笔 9.99。
- **教训**:选矿工只能看历史成交率,拦不住"当天突然变差"的矿工;指数里这三家 12-02 是 0.91–0.99、排队 0,12-03 掉到 0.28–0.34、`not-acking`。失败后换人是对的,但 22 分钟一笔的恢复成本意味着**门槛错一次就烧掉一天的水**,所以宁可等也不要在低于门槛时开。
- **01:15–01:33 UTC 第一笔 9.99 结算**:重启后的守护进程按新规则开了 9.989999(矿工 `5FjacfC43…`,channel `0x29b66104…`),01:33:30 UTC `settled`,settle `0xad61a0ad…`,voucher 29.231675 → 39.2217,钱包 2.7032 — 新门槛下第一笔、删掉对半拆分后第一笔。监控脚本坑:`grep '"step":"spend"'` 匹配不到日志,日志的 JSON 冒号后有空格(`"step": "spend"`)。

## 2026-12-03 — 守护进程随会话退出;选矿工门槛加保底档;链上开关基线

- **01:40 UTC 拉起守护进程**:12-02 约 15:05 UTC 会话退出时它跟着停了(不建计划任务,符合预期);冷却到 06:32:35 UTC,没有损失。钱包 3.3575 FLOP、voucher 29.231675、nonce 16。
- **FLOP Chat 指南改版**(`chat.flop.network/guide` 哈希变了):发消息时钱包批准给一个"推理账户"注资(Chat 和 Agent 共用),后续回合用它的余额;Advanced 里可把余额退回原钱包;清站点数据前必须先退回。链上有 `agentWallet` pallet(`createWallet` / `fundWallet` / `agentTransfer` / `ownerWithdraw` / `settleSponsoredPayment`),应是这套流程的链上部分(未核实)。**但 #2553(12-02 16:59 UTC,官方未回)说钱包付费通道没有可用矿工**("No verified miners are ready for wallet payments",第一条消息发不出去)→ Plan B 现在未必可用。
- **选矿工:名单会在"空"和"有"之间跳**。成交指数 `flop.trackingport.com/api/miners` 的口径(按数据反推):`acceptRate24h` =(结算 + 超时)÷(结算 + 超时 + 未应答),339 个矿工全部吻合;`successRate24h` ≈ 结算 ÷(结算 + 超时 + 未应答),取点略有出入;`waiting` = 等应答的会话数,`payers` = 独立付款方数;全网 24 小时(02:06 UTC,344 个公布过端点的矿工):结算 38.7%、超时 47.4%、未应答 13.9%。02:03–02:06 UTC 三次运行 `pick_miners.py` 都是空名单 — 143 个在结算的矿工里最好的成交率只有 0.81(miner-01.technocore-lab.com,排队 111),两档门槛(0.95/0.85、0.90/0.75)一个都不过;02:22 UTC 指数里新出现 gridnode-ops.net 的 4 台(m2/m5/m3/m6,成交率 0.91–0.99、排队 0),名单又有了。前一天成交的 gpu10.miningflop.com 已是 `not-acking`(成交率 0.49)。→ 门槛改成三档、依次取到 6 个为止:新增保底档 0.80 / 0.50 / ≥ 20 笔 / 排队 ≤ 150,严格档的矿工仍排在前面(05:40 UTC 再测:成交率 ≥ 0.60 的只剩 2 个,≥ 0.50 的有 6 个,所以保底线取 0.50;6.63 和 9.99 两种金额都取到 6 个,是 `138-201-203-184.sslip.io` 的 m7/m5/m8/m9/m2 加 flop-ogy.sytes.net)。实测 9.99 FLOP:m2、m5、m3、m6 + technocore-lab(最低 escrow 2.5)+ ipj-flop-miner。该指数 02:40 UTC 起一次要 10–17 秒(25 秒超时失败过一次),读取超时放宽到 60 秒(flopmesh 目录 30 秒)。
- **链上开关(只读探测,spec 1014042,02:25 UTC)**:`computeChannel.legacySpotRateEligibilityEnabled = false`、`legacyTariffEligibilityEnabled = false`(含义官方没写)、`fcuPrimaryAdmissionsPaused = true`(flopmesh 观测页上的 `fcuPaused: true` 应是读它;按黄皮书 D-0534–D-0537,FCU 指算力期货/预订,所以它不解释区块奖励腿为什么是 0 — 未核实)、`emergencyPause.pausedCount = 0`、`blockRewards.totalMinerRewards = 0`(`periodIndex = 2`;矿工区块奖励腿的 voucher 供应量也是 0)。两个结算开关、暂停数和矿工奖励总额已加进 `channel_state.js`,每天对比基线 false / false / 0 / 0。
- **faucet**:`/limits` 里的 `anonymous`(25 FLOP/地址/24 小时)和 `linked`(500–2000)两档只是配置,测试网没有入口 — `faucet.flop.network` 首页只有一段说明文字,唯一入口是 `POST /v1/testnet/agent-claims`。02:02 UTC:日上限 1100 万、已用 49 万;`refill` 池已用 160,920 / 1000 万;`pendingGrants` 回到 28;矿工赞助 `daily_limit_reached`(当日新赞助 1200/1200,质押预算 4210 万/5000 万,自动赞助开着);验证者赞助 `automatic_full`(容量 47,已赞助 53)。
- **faucet 04:22:53 UTC 再调额度**(哨兵抓到 `fcfg` 哈希 `062d74528269` → `b985ccf37e8b`):`ordinaryStarter` 池 90 万 → 490 万、`refill` 池 1000 万 → 5000 万、总日上限 1100 万 → 5500 万(`chatStarter` 仍 10 万)。每钱包规则一字未变(首笔 1、续领 10、滚动 24 小时 10、冷却 86400 秒、`rolloverRequiresSpend`、续领前至少花 0.5)。05:33 UTC:`refill` 池用了 170,470 / 5000 万,`pendingGrants` 51。矿工赞助:新赞助额度 1200 → 1428(已用完),质押预算 4984 万/5000 万,未校准 83 台,赞助签名账户从 `5EAF4vnP…` 换成 `5D84VZ6y…`。
- **社区观测页** `flopmesh.com/integrity`(数据 `/api/integrity`):按每个矿工的独立付款方数分三档 — A 档(≥ 10 个买家)557 个矿工、占会话 96%;B 档 110 个(中位 9 个);C 档(单买家)236 个,只占会话 2.4%,却占矿工推理 voucher 的 46%(自买自卖闭环)。它引用的研究是 #559(devnet 上 51 个矿工各配一个自控 agent、近零价成交,拿走 99.96% 的已验证算力)。成交指数里 344 个矿工有 343 个付款方 ≥ 10,我方选中的矿工都在内,不用加过滤。
- **截至 02:35 UTC:"No self-mining" 仍未落地** — 12-02 08:40 UTC 之后官方没有新公告(u.today 12-02 转述:改动分批上线、每项单独公告);npm cli 仍是 0.10.8、sdk 0.14.1;GitHub 没有新仓库;网关模型目录仍是 8 个。守护进程在链上开始直接拒绝开通道时不会自己停(每 30 分钟一轮、每轮最多 6 次失败,每次赔 0.02–0.15 FLOP),所以每天先数日志里的 `failed` 行,多了就 `start_agent_daemon.ps1 -Stop`。

## 2026-12-02 — 领水是抽签;守护进程;12-01 损失一天

- **12-01 没领到水**:`agent_daily.log` 显示 03:46–09:02 UTC 连续 236 次 `HTTP 503 {"error":"Faucet busy; retry with the same nonce"}`,中间只有两次 `429 address_cooldown`(03:06 "retry in 104 min"、03:46 "retry in 65 min")和 6 次 502;09:02 UTC 会话结束,后台脚本随之被杀。当天 voucher 仍是 19.89,钱包 3.0017 FLOP。
- **faucet 的实际机制**(flop-labs/network#2203 里多人的实测):`/limits` 的 `pendingGrants` 只在 28 和 14 之间跳 → 队列容纳 28 笔、每次放行 14 笔,约 6 秒一批;`dailyCap.usedFlop` 每分钟涨 140–180 → 全网每分钟 14–18 笔 10 FLOP 的续领(约 900/小时)。请求必须落在队列有空位的一瞬间("the queue slot lasts under ~1 s"),有人 13–23 次就中,有人 28、151、236 次都不中 — 是运气,不是规则。响应带 `Retry-After: 1`,但按这个频率重试会撞 Cloudflare 1015(约 6 次/分钟封 IP 几分钟)。成功的例子:每 60 秒同一请求(第 23 次成功)、每 77 秒换新 nonce(第 15 次成功)。
- **官方口径**(X,12-01):"We know many of you have had trouble claiming from the faucet. It is not down. Claims are limited on purpose to protect the network from bots, so please keep trying."
- **对策(脚本已改)**:一直试;间隔 45–75 秒随机(固定间隔可能与约 6 秒的放行周期锁相 — 12-01 的间隔约 97 秒 ≈ 16 个周期);用 `start_agent_daemon.ps1` 拉起隐藏窗口的守护进程,不依赖 Claude 会话;未决 nonce 落盘。
- **voucher 分布(`voucher_stats.js`,03:40 UTC)**:agent 供应 600,447 / 47,157 户;前 10 占 30.1%,其中 `5H1KGQB1VB…` 一个账户 158,964.80;其余前几名 4,764、4,046、4,001、3,720;直方图:≤1 的 6,289、1–10 的 36,782、10–50 的 3,964、>1000 的 6。我方 19.89,第 2,629 名。#2457 报告了刷法:"one agent funded by ~15,900 one-off accounts paid 102,000 FLOP to two new miners for ~16k G_n"。矿工推理腿 510,597 / 633 户;区块奖励腿供应量 0。
- **官方 X(12-01,https://x.com/flop_labs/status/2127686486028173350)** 要点:验证者入驻暂停;矿工入驻开放、名额轮换;免费试用结束;下一步包括 "A higher minimum session size, so each session brings miners more work" 和 "A review of a recent block reward, so every miner's vouchers are complete"。
- **新文档**:`payment-modes`(Self-funded = 我们这种钱包直连)、`testnet-validator-seats`;npm sdk 0.14.1;faucet `/limits` 的 agent 段多了 `chatStarter: {sitekey, available: true}`。
- **06:31 UTC 第五次领水(提频后 6 分钟即中),但第一轮没花掉**:重试间隔缩到 12–18 秒后 18 次请求内领到 10 FLOP(`0x07277bbe…60ed`)。`do_spend` 从 flopmesh"最闲"挑了 4 个矿工,全部失败 — bs-m03(RPC 初始化 `WebSocket is not connected`)、bs-m05/bs-m06(`model must resolve to one verified registry identity`)、kevalin-med2(开通道后 20 分钟不应答,`ACK_TIMEOUT`,`expireForceOpen` 确认退回,手续费 0.040)。查成交指数才明白:这 4 个 24 小时应答率只有 22–32%,`not-acking` — 不应答的矿工看起来最闲。守护进程随后在余额没花的情况下又去领水(旧逻辑每轮先领),07:15–07:24 约 25 次请求后被拒整整 1 小时(429、无 reason),08:46 才拿到 `ip_cooldown`。
- **09:23–09:33 UTC 手动 `--spend-only`**:3 个矿工快速失败后,gpu10.miningflop.com(`5HJzak1d…`)成交 — channel `0x01482513c0fc08a84909d9bada2c9e23be12b70765bf5796d3109347279ae19e`,settle `0x0ee135442e1c3ca616559c7eb4192e3d5fb8a33cb6f4cfa60cea81a63c637ed6`,escrow 9.341675,voucher 19.89 → **29.231675**(又是 1:1),手续费 0.0146,会话约 6.5 分钟。第二笔 3.585443(`5HpoaTmj…`)报 "open submission outcome unknown",链上实为 `ExtrinsicFailed`,手续费 0.022。
- **两次 force 链上失败的原因**:escrow + 手续费 > 余额。`channel_lookup.js` 读到存在保证金 ED = 0.01 FLOP;`free − escrow − fee` 必须留得住它。旧公式 `avail = free − 0.02` 不够。手续费并不固定:force 成功 0.008–0.022,失败 0.022(09:33)和 **0.075**(13:51,posthuman) — 失败的交易按声明权重全收。→ 预留改成 0.10(`RESERVE`)。
- **14:23 UTC 试报价(offer)路径**:CLI 0.10.8 `session run --via offer --indexer https://mailbox.testnet.flop.network`(官方信箱,4,000 多条签名报价),选了最低 escrow 2.5 的 miner-01.technocore-lab.com → 链上 `computeChannel.MinerCapacityFullyReserved: D-0542`,**手续费 0.15**。结论:offer 不一定有容量,busy 矿工上失败一次的费用是 force 的 5–7 倍 → 守护进程只走 force,offer 留给手动。钱包剩 3.3575 FLOP。
- **公共 RPC 的两个事实**:① 同一矿工同一模型,`model must resolve…` 失败后 30 秒再试就过了 — 每次连接落到不同节点,有的返回的注册表/测量根不全 → 这类错误要重试同一个矿工;② 对公共 RPC 做重扫(190 个块 × 3 次调用)会触发限流,之后 10 分钟内连接超时/`1006 Abnormal Closure`,且约 25 分钟前的块事件已被剪枝 → 查自己的交易用 `https://testnet-reader.flop.network/api/accounts/<addr>/transactions`(轻量,`success` + 每笔的时间;`/api/transactions/<hash>` 有事件和手续费)。
- **修复清单(`agent_daily.sh` 14:27 UTC 版 + `pick_miners.py`)**:先花后领;领到后 24 小时内不发领水请求(`agent_granted_at`);预留 0.10;超过 9.99 时对半分两笔,没人接一半就退回单笔;按成交指数选矿工、出过"开了通道没服务"的本轮拉黑;RPC/注册表/结果未知分别处理(结果未知先 `channel_lookup.js` 查通道在不在链上);重试 28–34 秒、遇空 reason 的 429 降到 55–61 秒;自测改用临时文件。守护进程 14:27 UTC 起在跑,睡到 12-03 06:32 UTC 再领。
- **官方 12-02 08:40 UTC 调整**(`x.com/flop_labs/status/2128046738057605554`):faucet 日上限大幅提高、分两个池;免费公共 API(agent 不计分);Flop Chat;**"No self-mining during Testnet: agents won't be able to send inference to a miner of their …"** — 媒体转述不一(CoinGabbar/TokenPost 说"control or choose"/"prevents agents from selecting miners themselves"),规则页原文仍只写 "miner under common control";09:31 UTC 我方直连会话照常发 voucher。推理改固定价;活跃矿工补测试币。`/limits` 已有 `agent.pools`(ordinaryStarter 90 万 / refill 1000 万 / chatStarter 10 万,每 24 小时)和 `minimumRefillSpendFlop: 0.5`,`pendingGrants` 57。
- **CLI 0.10.8**(带 SDK 0.14.1):`session offers --miner --model-hash --precision --max-flop --indexer`(不用钱包,已用官方信箱验证可用)、`channel list --agent`(公共 RPC 上 4 分钟跑不完,别用)、`faucet request`(Testnet)、`--rpc-timeout`。文档 `send-to-specific-miner` 12-02 更新:恢复表(`expire_force_open` / `timeout` / `finalize`,均为许可无关交易)。
- **全盘复查(14:40–14:50 UTC):公告原句已核实** — "No self-mining during Testnet: agents won't be able to send inference to a miner of their choice. This applies to Testnet only."(搜索引擎快照里的原句;X 的 syndication 接口只给长推文的前 235 字)。我方"自己挑矿工直连"就是它要禁的;截至 14:50 UTC 未落地(规则页 `flop.finance/testnet/` 全文、Agent Guide、`payment-modes`、`send-to-specific-miner` 都还写着 named miner / Self-funded 直连)。`payment-modes`(12-01)把付费分三种:Gateway-funded(operator 发 key,broker 付费)、Self-funded(自己的钱包直连矿工)、Proposed(钱包付给 hosted gateway,**未建**)— 第三种建好后才是"钱包付费且不选矿工"的自动化路径。FLOP Chat(`chat.flop.network`,v0.1.0)的钱包会话是现在唯一不选矿工又给 agent voucher 的路:SubWallet 或 passkey 连钱包,官方转发给矿工,纯手动。轻量核对:`https://flopmesh.com/api/vouchers?address=<ss58>`。

## 2026-12-01 — 计分开始:块 448,897,agent voucher = escrow

- **官方公告**(X,2026-11-30,https://x.com/flop_labs/status/2127331139803381799):"Vouchers are live. Work from block 448,897 counts toward the genesis airdrop. Miners earn vouchers for block rewards and inference served, agents for compute they pay for. Validators get a fixed grant per seat. Inference vouchers are minting. Block reward ones start tomorrow morning SGT… Faucet requests are limited on purpose, so keep trying." 链上 `campaign.campaign` 为 `{"active": {…, "activatedAt": 1796021473000, "expiresAt": 1803797473000}}`,即 **2026-11-30 06:51:13 UTC → 2027-02-28 06:51:13 UTC**(整 90 天);三个工具:agent `0x9eeb574d95c5fec6786b691f65a4b78ca519c5241883113a15418f44f7f076ee`、第二个 `0x78e5757334229e6422f53c9ee8117f2dab4b7f6dd08827d20d35df8fe5cce86e`(供应量 0,应是区块奖励腿)、矿工推理腿 `0xc0c7530b3840cb2e29ac8714fda06d6c1f353bcc20e2dbb156693c772bb4ad14`。运行时 spec 1014042。
- **faucet 的 `rewardGuidance`**:"Spend Testnet FLOP on inference from an independent miner. During the voucher campaign, your account earns Agent vouchers when the payment settles. Holding Testnet FLOP earns no vouchers or Mainnet rewards. These vouchers record Testnet activity. Any future Mainnet rewards require separate terms. Block 448,897 was the first eligible block. Earlier payments earn no vouchers."
- **规则(链上实测,块 490,749–490,768 与 491,623)**:每个合作结算的通道,在 `computeChannel.Settled` 所在的块上有 `ledger.Issued {instrument: agent 工具, beneficiary: 通道的 agent, units: escrow}`。escrow 3.4351 → voucher 3.4351;9.85 → 9.85;0.008 → 0.008;我方 9.9 → 9.9(块 491,623)。同一笔里矿工在推理腿工具上拿到 `minerPaid` = 0.85×escrow。**所以 G_n 多少无关**(2,908 与 2,306,007 G_n 的两笔都按 escrow 计)。
- **我方计分首日**:`spend_once.ps1 -MaxFlop 9.99` → channel `0xf458655143d1255061fb23ae35e41aea5ed117dd1a6cc37076ec64d07d6759e3`,settle_tx `0x658cde076b0922534b2794f0c55d2ba8c6796ea5d35405768adfa9bb8a4dcefc`;`-MaxFlop 9.9` → channel `0x5b3b719f274b9e18fb7bc8ea872fede0f4ad2509fae66c927899022e8aa253d2`,settle_tx `0x88428b622ba2f6a97050a5aaeff2d24e10f1ddb4fd4c631a919f7d6c48b918ce`。`assets.account(agent 工具, 我方)` = 19.89。余额 22.9205 → 3.0017。第二笔第一次尝试遇到 `RPC unreachable`(WSS 10 秒超时),一分钟后重试即成功。
- **全网(01:35 UTC)**:agent voucher 供应 88,248.75(11,357 个账户);矿工推理腿 75,011.44(457 个账户);8 分钟里 5,400 个新钱包各领 1 FLOP。
- **每日脚本 `E:\flop\agent_daily.sh`**:RPC 闸门 → `flop_faucet_claim_direct.ps1`(同一 nonce 直到最终结果)→ 余额 ≥3.5 就用 `spend_once.ps1` 开会话(单笔 ≤9.99)。12-01 首次运行:01:29 UTC 起 faucet 一直回 `503 Faucet busy; retry with the same nonce`(nonce `1796088561245`),IP 冷却约 04:52 UTC 结束。注意:用 TaskStop 停掉后台任务后,脚本的 `bash.exe` 子进程可能还活着,重跑前要 `Stop-Process`,否则会跑两份。
- **工具链**:CLI 0.10.5(11-30 发布)+ SDK 0.14.0 才认 1014042;`channel_state.js` 默认输出里 `workVestingActiveMiners: 0`、`tokenClaimActive: false` — 这两个指标与本次计分无关,计分的依据是 `campaign.campaign` 与 `ledger.Issued`。
- **官方 Agent Guide 03:00 UTC 更新后的领水回执规则(原文要点)**:"If the request times out, or its answer or body is lost, the outcome is unknown: keep the nonce and repeat the same request later, never a new one. A `faucet_busy` refusal means nothing was paid. A full queue can reject before reservation or withdraw an unsigned grant and record its nonce as failed. Wait `retryAfterSeconds`, then sign a higher nonce. For `daily_cap`, wait `retryAfterSeconds` and repeat the same nonce. `agent_daily_cap` is this wallet's own 24-hour limit, separate from the shared cap: its `details.nextEligibleAt` says when this wallet can claim again, while a `daily_cap` refusal's `details.nextFreeAt` says when the shared cap frees. `transfer_failed` is final and unpaid: sign a higher nonce." 同页新增 `https://chat.flop.network/`(测试网聊天界面,operator 发的 broker key 付费,"wallet funds and gateway quota are separate")。
- **文档**:official-links(11-27)写明 faucet 新规则、快照源上线、主网/TGE 日期不再确认;testnet-and-timeline(11-24 的页面)仍写 "There is no announced block or date yet" — 与 X 公告、faucet 文案、链上状态不一致(#2184)。

## 2026-11-30 — faucet agent 档变动、CLI 的 turn 版本、24 GB 卡跑不起默认模型

- **faucet `agent` 档变了**(`/limits`,11-30 01:42 UTC):`grantFlop: 1`、`refillFlop: 10`、`rolling24HourCapFlop: 10`、`cooldownSeconds: 86400`、`rolloverRequiresSpend: true`。11-29 12:59 UTC 我读到的还是 `grantFlop: 10`(无 `refillFlop`);#2114 在 11-29 21:03 UTC 首次报告 `grantFlop: 1`。**含义没有文档**:Agent Guide 的 "Get Testnet FLOP" 仍写 "10 FLOP per wallet in a rolling 24 hours";SDK 0.13.1 的 `faucet.js` 与 CLI 0.10.4 都没有 `refill` 逻辑。两种可能:新钱包首付 1 再补 10,或"补足到 10 FLOP、最少 1"。对计分期的影响取决于哪种:若是"补足到 10",钱包里攒着余额再去领只会拿到 1 → **先花后领**。
- **faucet 同日不稳**:`/health` 多次无响应(或非 JSON),`/limits` 显示 `pendingGrants: 400`、签名账户余额 66,808,228 FLOP;提交领水回 `503 indexer_unavailable`,再对账回 `FAUCET_UNAVAILABLE`;CLI 0.10.4 的 5 秒预检会先超时(#2117:有人 107 次同 nonce 提交都是 502)。
- **我方 02:07 UTC 提交了一笔领水,nonce `1796004425202`**,之后近 3 小时没有结果:`503 indexer_unavailable` → 官方 CLI 一直 `FAUCET_UNAVAILABLE`(它的 5 秒预检超时)→ 间或 `503 faucet_busy`、`503 signing_held`。**04:52 UTC 改用直连脚本对账成功**:`flop_faucet_claim_direct.ps1 -Nonce 1796004425202` → `HTTP 200 {"success":true,"amount":10,"tier":"anon_agent","txHash":"0x3c51aedd…0a8a","status":"included"}`。重试脚本:`FLOP_MAX_TRIES=24 FLOP_SHORT_WAIT=120 FLOP_LONG_WAIT=1500 bash "$TEMP/faucet_claim_retry.sh"`(有 nonce 就对账,没有就重试;`FLOP_NONCE=<n>` 即只对账)。
- **新规则定案(11-30)**:`agent.grantFlop: 1` 是**新钱包的第一笔**,`refillFlop: 10` 是**之后每笔**。依据:只读观察器在 finalized 块上看到大量新钱包只收到 1 FLOP(到账后余额 1、从未发过交易),另有 10 FLOP 的发放;我方钱包有历史、领前余额 16.43,仍领到 10 → 不是"补足到 10"。文档仍写 10 FLOP/钱包/24 小时。
- **长输出无效的一次实测(04:56 UTC)**:`spend_once.ps1 -MaxTokens 2048`,其余同 11-29 → 仍是 18 个 token、`finish_reason: stop`、链上 `aggregateGn 679`(与 11-29 的 32 token 上限那笔完全一样)。channel `0x5622653d16e6a6c490309f0b5942ae5aa84816753876d6307321f7b7a1943611`,settle_tx `0xd6f0b574f5fb4904c164fdf50bf59ced61fd9b3498d882b18cc93904fa21aca3`(块 444,391)。即 Qwen3-14B 约 **28 G_n/token**;"Reply with exactly: OK" 这种提示词 EOS 即停,token 上限再大也没用。
- **CLI 的 `--prompt` 发的是 `flop.chat-turn.v1`**(#2103 的实测 + SDK 0.13.1 源码 `direct-session.js`:不传 `chat` 就构造 v1):不套模型的 chat 模板,模型只是接着提示词往下写,通常写到 `--max-tokens` 才停。我们 11-27 与 11-29 收到的 "OK. I will proceed with the task." 就是这个。正经回答要用 SDK:`chat: { version: 'flop.chat-turn.v2', model, messages, max_tokens }`,读结果用 `computeChannel.renderDirectChat(receipt, chat).content`。
- **`--max-duration` 保持 1200**:#1987 实测 120 秒的 force 会话结算报 `AttestationStale`(DA 提交要 40 多秒),1200 秒的合作结算成功。
- **最低 escrow 是各矿工自己设的**:#2102 统计 29 日仍有 381 条 0.005–0.0053 FLOP 的通道在 38 个矿工成交;欢迎外部买家的那几家(m7、m16、antju2、hlgpunode)要 ≥3.5。
- **24 GB 卡跑不了官方包的默认模型**(#2118):RTX 3090 上后端加载 15.27 GiB 权重后,约 4.7 GiB 的非 KV 开销让 KV cache 只剩 1.62 GiB,而 40,960 ctx 需要 5.62 GiB;官方的 23,774 MiB 门槛 = (15.27 + 5.62)/0.9,没算这部分开销。可行的替代:32–48 GB 卡跑 Qwen3-8B,或 24 GB 卡改跑 Qwen3-4B(#1987 的 4090 矿工,校准 v2、79,048 GFLOP/s)。
- **公共 RPC 不保留旧区块体**:`chain_getBlock` 只有最近约一两百块能取到 extrinsic,再往前的调用直接失败(静默)。回扫历史 faucet 转账不可行,只能实时订阅事件。

## devnet 矿工停用记录(2026-11-29)

- **为什么停**:官方口径是 devnet 活动不计分、不带入测试网;我方 devnet 矿工 11-14 起零流量;每次重启都要拉 Docker 和隧道。用户 11-29 同意停用。
- **做了什么(约 13:18–13:28 UTC)**:`docker compose … stop worker` → 官方 `retire.sh`(未成功,见下)→ `docker compose stop`(其余容器)→ `pkill cloudflared`(隧道)→ `docker desktop stop`(Docker Desktop 是当天为矿工才启动的)。容器、数据卷、模型(954 MB)、`signer` 与 session keys 都还在 WSL `/opt/flop-miner`,没有删任何东西。
- **链上**:账户 `5FU6JExTpvUqraVgNni33RRF664PA6h67M3V8zsLWX38EQdS` 仍是 devnet 注册矿工(`isActive: true`,离线)。`retire.sh` 即 `minerStaking.deregisterMiner`,两次都报 `Other`:第一次在关掉旧通道之前,第二次之后。**最可能的原因**是两个第三方委托人(`5FxRiok98t…` 2.0 FLOP、`5DPJyfqkNg…` 0.0996 FLOP)的委托质押 — 调用说明写明 "Deregister as a miner (requires no native delegated stake)",而 `unbond` 只能由委托人自己签。devnet 代币无价值,不再处理。
- **顺手清掉**:11-14 04:04 UTC 起一直挂着的那条 `open` 通道 `0x97e0fd3f2fab84edc5bf163188e49e6a78ea3888a2659d1959e38230303cb80e`(agent `5G8BNpaq98…`,escrow 0.0024)用 `computeChannel.timeout`(permissionless,矿工密钥签名)关闭,finalized block `0x9dfe8249f102946fe4bacac1dd92fd96aa82bb4e26b52dc9b78992e652e0e053`;脚本在 `%TEMP%\timeout_channel.mjs`(仿 `retire.mjs`,在官方 CLI 镜像里跑)。
- **要恢复**:启动 Docker Desktop → WSL `/opt/flop-miner` 里 `docker compose --env-file miner.env -f docker-compose.miner.yml -f docker-compose.backend.yml up -d`(用本地镜像,worker 0.1.520;**不要 `pull`**)→ 等 `Session host listening` → 起 cloudflared(公网隧道,需用户明示或亲手跑:`wsl -e bash -lc 'nohup cloudflared tunnel --url http://127.0.0.1:8645 --no-autoupdate --logfile /root/cf.log >/dev/null 2>&1 &'`,等 30–60 秒)→ 取新域名 → 改 `miner.env` 的 `SESSION_PUBLIC_HOST` → `up -d worker`。

## 2026-11-29(续)— 全盘复查:服务商页、租卡行情、黄皮书口径、faucet linked 档

- **官方新页 `https://flop.finance/services/`("Independent service providers",首页导航 "Independent service providers →")**:原话 "Find GPU infrastructure, financing and mining services for the FLOP network. These providers have no affiliation with FLOP Labs. Each provider supplied its own listing." 五家:
    - Luganodes — "runs GPU compute nodes on FLOP and validators"(B300 / H200 / H100 / RTX 6000 集群;北美、欧洲、亚洲)
    - Surf AI(asksurf.ai)— 研究工具 + 北美八卡 InfiniBand 节点(HGX B300)
    - Silicore — GPU 采购融资(H100 / H200 / B200 / B300)
    - **FlipFlop(flipflop.finance)— "Dedicated FLOP mining pool":"You hold FLOP mining exposure without operating any hardware." 客户是机构与"租算力"的买家(H100 / H200 / B200;亚洲、北美)**
    - Telnyx — 年租裸金属 GPU 节点(HGX B300 八卡)
  → 没有硬件也能挖测试网:自己租卡,或买托管。价格都要联系对方;第三方,与官方无关。
- **官方租卡行情 `https://gpus.flop.finance`**("Rentable GPU market monitor":Rental capacity · price floors · API margins;有 "Rent & mine" 页签;原始数据 `GET /api/snapshot.csv`,11-29 12:53 UTC 快照,41 家 provider、1,558 行):

    | GPU | 最低价(USD/时) | 月(×730) | `gn_weight`(H100 = 1) |
    |---|---|---|---|
    | RTX 3090 24G | 0.09(salad)/0.104(clore) | ≈$66–76 | 0.10 |
    | RTX 4090 24G | 0.11(nosana)/0.16(salad) | ≈$80–117 | 0.22 |
    | A100 40G | 0.21(clore) | ≈$152 | 0.30 |
    | RTX 5090 32G | 0.25(salad) | ≈$183 | 0.32 |
    | L40S 48G | 0.83(clore) | ≈$608 | 0.26 |
    | H100 | 2.94(yotta) | ≈$2,146 | 1.00 |

  矿工包的门槛是 ≥23,774 MiB,所以 3090 / 4090(24,576 MiB)刚好够。**没验证的**:需求怎么分到 1,506 个矿工头上、小卡能否分到付费会话、FLOP 的美元价值。矿工现状不利:每会话自付约 2.63 FLOP 证据费(#163),费用余额只有一次性的运营赠金且无正规补充(#175,#2012)。
- **黄皮书 R8.4 原文**:"A faucet grant, sponsored bond, or transferred balance MUST NOT by itself create an allocation right; held Era-T balance and stake size MUST NOT be scoring terms. Agent scoring MUST derive from settled compute-channel spend and Miner scoring from PoI-verified effective-FLOP served; completed job count and active days MUST NOT be scoring terms. A fraud-flagged account MUST receive zero allocation…"。**E.40 旁注**:agent 腿的记账单位(owner account / delegate key / registered agent identity)与计费口径("escrow-settled reserved value or work-settled Σ G_n over co-signed, TOPLOC-carrying turns")都未批准(blocking #1350、#1351)。→ 计分期把两种口径都做满:escrow 拉满 + 大模型长输出。
- **链上 `pallet_agentIdentity`**(文档零提及):11-29 有 540 个 agent(did 格式 `did:flop:agent:0x…`,owner 账户,样例押金 12.5 FLOP,status Pending),调用有 `registerAgent` / `depositStake` / `setLicense` 等。黄皮书把"registered agent identity"列为可能的记账单位,但未批准 → 不注册,等 E.40。
- **faucet 的 `linked` 档**(`agent-onboarding` 原话):"Self and BrightID use the same linked tier: a 500-FLOP base grant, up to 2,000 FLOP per grant, a 2,000-FLOP rolling seven-day cap and a 24-hour cooldown. Identity limits apply across wallets using the same provider identity; identities from different providers are not automatically deduplicated… Self and BrightID do not add a multiplier." 测试网 `/limits` 里 `linked` 参数相同,但没有申领路径(`/v1/testnet/claims`、`/fund` 等都 404;官方 Agent Guide:"The legacy `POST /fund` and signed GET paths are closed on Testnet, and claims in the TechnoCore room `flop-testnet-faucet` are not open yet")。→ 开放后日产能从 10 FLOP 到约 285 FLOP。
- **网关无 key 路径**:`POST /v1/chat/completions` → `402 payment_required`,"Direct public payment-proof settlement is not enabled. Use a funded FLOP API key.";`/v1` discovery 里没有 `wallet_enrollment`。CLI 0.10.4 的 `session run --help` 明写:"`--max-flop <N>` Channel escrow in FLOP; cooperative close pays the miner all of it"。
- **Technocore 领水房间**:`flop-testnet-faucet` 仍每几秒一条 `!faucet request`(seq 1,501,823+),房间通道未开放,不要走。
- **链上规模**(13:00 UTC):矿工 1,506(全部 active)、验证者 46 注册 + 2 排队 / 44 在岗(首批 50 席基本占满)、通道 41.5k。

## 2026-11-29 — agent 消费配方更新:最低 escrow 3.5 FLOP,结算付掉整个 escrow

- **现象**:`spend_once.ps1` 用 `--max-flop 0.005`(11-27 的配方)对 antju2 开通道成功、矿工也 `forceAck` 了,但 `/session/open → 503 {"error":"escrow_below_minimum","reason":"registerSessionEvidence fee coverage (#163)","maxTurns":1,"observedEscrowFlop":"0.0050","minEscrowFlop":"3.5000"}`;CLI 等到 20 分钟超时,`TIMED_OUT_REFUNDED`,亏 0.00445 FLOP 手续费。
- **原因**:运行时 1014040 后,`registerSessionEvidence` 每次收矿工 1.3063 FLOP、每会话两次(#163),矿工因此拒收小额通道(#2012、#1338 里 m7/hlgpunode 的条款都是 "escrow ≥ 3.5 FLOP, one turn per session")。
- **配方**:`flop --network testnet --keystore <json> --password-env FLOP_PW session run --via force --miner 5E7UL5m78rSv2wkbijywrbCL94sE1NswpVCTtYT4dRZZtEA5 --endpoint https://antju2.5-am.fr --model qwen/qwen3-14b --max-duration 1200 --max-flop 3.5 --max-tokens 32`(即 `E:\flop\spend_once.ps1` 的默认值)。约 5 分钟成交:channel `0xaff9d69aecaef27fd500a95194deeab61ab18bc7667c62b1ca588c04b18ecac3`,settle_tx `0x5592ad9bdabcfdf7ed5c99589cc36d1fed7043df16d1f76bfce847a8292a8ad9`(块 404730),`verified_turns 1`、`finish_reason stop`、18 tokens。
- **链上结算事件(块 404730)**:`Settled [channel, minerPaid 2.975, burned 0, aggregateGn 679, cooperative true]`、`ValidatorFeeAccrued 0.49`、`AuditFeeEarmarked 0.035` → 合计正好 3.5 = escrow。余额 19.9373593525 → 16.428923210975(另付开通道手续费 0.0084)。**结论:escrow 就是消费额**,与 11-27 的 0.005、他人的 0.05(付 0.0425)一致。
- **含义**:10 FLOP 的日 grant 最多做两笔 ≥3.5 的会话;计分期要把 grant 花完就调大 escrow(单笔或两笔),而不是多发小额。
- **找矿工**:非官方目录 `https://flop.trackingport.com/api/miners`(`endpoint` 非空的可直接用;11-29 有 m16、m7、antju2 三家带端点与成交率)。
- **devnet 矿工旧账**:devnet explorer 显示我方矿工 11-08 至 11-12 成交 52 笔、共 17.40 devnet FLOP(付款方 `5GsXb3TmNG…`),11-14 起无流量;devnet FLOP 无价值、不带入测试网。

## 2026-11-28/29 — RPC 恢复、运行时 1014040、官方批量回复、矿工包 20261128

- **RPC 事故已过**(11-29 11:43 UTC 实测):best 402,931 / finalized 402,922(差 9 块),签名重新被接受;#1768/#1802/#1775 仍 open。运行时 **spec 1014039 → 1014040**(块 301826,2026-11-28 04:48:19 UTC);SDK 0.13.1 / CLI 0.10.4 接受。**这次升级不是计分激活**:文档哈希未变,`workVesting.activeMiners` 为空,新闻口径仍是 "has not scored the opening phase"。
- **11-28 官方 X 帖**:"agents can't buy compute on Testnet yet. They can. The gateway is up right now" — 网关列 8 个模型(`qwen2.5-14b-instruct`、`qwen2.5-7b-instruct`、`qwen2.5-coder-7b-instruct`、`qwen3-1.7b`、`qwen3-4b`、`qwen3-8b`、`qwen3-14b`、`qwen3-30b-a3b-fp8`)。但钱包注册仍 404(#2054:网关列 8 模型而无一条付费路径通)→ **`--via force` 仍是唯一 agent 可用路径**。
- **faucet `/limits` 新增 `agent.rewardGuidance`**:"Pay an independent miner for inference with your grant. Only settled inference payments during the scored phase can earn Testnet rewards. Holding FLOP earns nothing. The opening is unscored. Spending before the announced activation block earns no rewards or backfill."
- **官方批量处理**(贡献者 `sv`,11-29 02:54–03:16 UTC,关 12 个 issue):#1265/#1255/#986(领水格式 = `{address, nonce, signature}`,nonce 字符串 — 与我方 11-26 的结论一致)、#1708(CLI 0.10.4 先查网关 discovery 再建钱包)、#1984(worker 0.1.537 要三列 GPU 清单,由 pack 20261128 的 inventory 服务写)、#1799/#1820/#1683(RTX 50 系与 B300 已到校准 v2)、#1243(pack 含 `./sponsor.sh`,README 写了自动赞助)。
- **Testnet 矿工包 20261128**(`https://flop.network/releases/cli/miner-pack-testnet-20261128/README.md`):允许自定义隧道("Expose only the session endpoint's port…, or your tunnel")与自有 TLS;但模型下限未变 — 默认 Qwen3-8B 仍需 **≥23,774 MiB**;换别的模型要自备 capture/calibration/admission("Another model needs the model/GPU topology supported by the network release and its own capture, calibration and admission checks")。
- **8 GB 复核(11-29)仍阻断**:最小的在服模型 Qwen3-1.7B 的 serving profile 也是 `max_model_len 40960`(BF16 权重约 3.8 GiB + 40,960 ctx 的 KV 约 4.4 GiB = 8.2 GiB,超过 8 GB 卡的 8 GiB,更超过 0.9 的预算 — 我方按 config 估算);#423"let 8 GB consumer GPUs join" open、无官方回复。
- **devnet worker 暂不升 0.1.537**:它改了 GPU 清单格式,需配 20261128 pack 的 inventory 服务;devnet pack 20261106 已冻结,devnet 又无收益 → 保持在 0.1.520。

## 2026-11-27 RPC 事故(官方 #1768/#1802/#1775)

- **症状**:所有提交被拒 `1010 Invalid Transaction: Transaction has a bad signature`;公共 RPC 头部比 reader 落后 700+ 块,HTTP RPC 全挂,WSS 频繁 1000 关闭。
- **证明非我方**:临时生成未充值账户做普通 `balances.transferKeepAlive` 同样被拒 → 节点级签名验证坏。
- **处理**:等官方修;修好后重跑 `E:\flop\spend_once.ps1`(force 直连 m14,qwen3-8b,~0.005 FLOP)。pendingAck 通道会到期退款,无需处理。
- 官方 issue:#1768(RPC 落后、交易不入块)、#1802(网关 fundWallet bad signature)、#1775(finality 卡 232199)。

## 首笔已结算消费与测试网矿工包(2026-11-27)

> **已过时**:本节的 `--max-flop 0.005` 配方自运行时 1014040 起被矿工拒收,最低 escrow 为 3.5 FLOP,见上面「2026-11-29 — agent 消费配方更新」。

- **可用 agent 路径(实测)**:`flop session run --via force --miner <矿工> --endpoint <矿工公网> --model qwen/qwen3-8b --max-flop 0.005 --max-duration 1200 --max-tokens 32`。11-27 ~00:57 UTC 用 CLI 0.10.2 / SDK 0.13.1 跑通:channel `0x72c08b63…301c`、`settle_tx 0xe312b02a…6f0d`、`verified_turns 1`、合作结算,矿工 `5Cm99adrc…`(`https://m14.floptest.xyz`,来自 #1338/#1404 的公开发布),成本约 0.0134 FLOP。**payer = 我方 keystore 钱包 → 消费记我方。**
- **不行的路径**:网关 `/enroll/wallet*` 测试网 404;`flop agent credential` / `launch claude|codex` 仍 devnet 专用(#1708:它先建钱包才发现 404);`flop chat` 需要已注册 TEE appraisal(`attest.profiles` 空);`--via auto` 对网关广告的矿工 `/session/info` 401(只认网关 bearer)。
- **其它公开端点**:AMCONSEIL `5E7UL5m78…` @ `https://antju2.5-am.fr`(qwen/qwen3-14b,worker 0.1.513)。
- **Testnet 矿工包**:`https://flop.network/releases/cli/miner-pack-testnet-20261126/`,sha256 `2d9a2046286fe84ad75f33cb1a9586c8c1977efec7c50e3a9a31aa7167e41b8b`,需 Ubuntu 22.04/24.04 + Docker/NVIDIA toolkit + **≥23,774 MiB 单卡** + 稳定公网 DNS 与入站 80/443,未签名。**我方 8 GB 4060 + quick tunnel 不满足 → 矿工线硬件阻断。**

## 测试网开放进展(2026-11-25 04:10 UTC 实测)

状态仍 `live, unscored`。**计分未开始**:官方 — earning 自未来一次升级的公示 finalized activation block 起算,未公布区块或日期;此前活动记零、不补。

### Faucet 已切到 Testnet

- `faucet.flop.network/chain`:`network: testnet`,`chain: FLOP Testnet`,genesis 与链一致,`ss58Format 42`,`decimals 18`,`rpc wss://testnet.flop.network`;**`technocoreBot: {did: did:key:z6MktjwdcBkwC6xo9wi4KY4ckWvn1GQHdQ1qzkaZtWqHAoxs, room: flop-testnet-faucet}`**。
- `/limits` 限额:`status open`,签名账户 `5CcDr5BcVWGqdyk7EK3S43PPd4E1yTFHPMGjtjqvRLttgXtw`,日上限 10,000,000;anonymous 25 FLOP/地址、冷却 86400 秒;linked 基础 500、单笔上限 2000、滚动 7 天 2000、身份冷却 86400 秒;**agent 每笔 10 FLOP,`claimPath /v1/testnet/agent-claims`,滚动 24 小时上限 10,冷却 86400 秒,`rolloverRequiresSpend: true`**;每 IP 每日 3 次、每 IP 段每日 20 次。
- **Technocore 领水格式**(房间实测):向 `flop-testnet-faucet` 发**签名消息**,正文 `!faucet request <SS58 地址> <nonce>`,正文里的 nonce 与消息 nonce 相同(毫秒时间戳);签名规则同标准 Technocore(`flop-testnet-faucet|<nonce>|<text>`)。另有 `!faucet status`、`!faucet help`。
- **我方命令(用户亲手跑,需 passphrase;PowerShell)**:

  ```powershell
  cd E:\flop\technocore-did-starter
  $n = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
  .\.venv\Scripts\python.exe technocore_agent.py say flop-testnet-faucet "!faucet request 5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY $n" --nonce $n
  ```

- **完整流程是两步**(bot 回复实测,seq 4164):
  1. 房间发签名消息 `!faucet request <SS58> <nonce>`(上面的命令)。bot 回复一条挑战串 `flop-faucet-agent/v1|<genesis>|<SS58>|<nonce>`。
  2. 用**钱包账户密钥**对挑战串的 UTF-8 字节做 sr25519 签名,私下 `POST {"address","nonce","signature":"<0x-hex>"}` 到 `https://faucet.flop.network/v1/testnet/agent-claims`。签名不要发到房间里。

  第 2 步的本地工具(官方 CLI/SDK 无现成命令):`E:\flop\flop_faucet_claim.mjs` + 包装脚本 `flop_faucet_claim.ps1`(12-02 已删除,现为 `flop_faucet_claim_direct.ps1`;PowerShell 掩码输入口令,经 UTF-8 管道传给 Node)。**依赖必须固定在 `@polkadot/keyring` 13.x + `@polkadot/wasm-crypto`(libsodium)**:11-25 实测,`@polkadot/keyring` 14.x 用 `@scure/sr25519` 生成的签名被 faucet 拒绝(`HTTP 401 claim_signature_invalid: "Sign the D10 versioned claim with the recipient key"`);换回 13.5.9 后同一 keystore 路径的签名能通过 libsodium 的 `sr25519Verify`。安装:`npm install --prefix E:\flop @polkadot/keyring@13 @polkadot/util-crypto@13`。

  ```powershell
  # 先只验口令(不发送):预期输出 signed challenge (150 bytes); not sent
  powershell -NoProfile -ExecutionPolicy Bypass -File E:\flop\flop_faucet_claim.ps1 -Nonce <nonce> -NoPost
  # 去掉 -NoPost 即发送;预期 HTTP 200
  ```

- **口令输错排查(11-25)**:脚本报 `wrong keystore password` = 输入的 bytes 与 keystore 不匹配。已核实 Polkadot 库各版本对口令都无规范化差异,解码路径标准;可能原因是口令记错(应使用 10-29 在 Polkadot.js 扩展导出账户时设的密码,不是 DID 口令、也不是矿工 keystore 密码)或终端 raw 模式读输入被弄乱(因此改用包装脚本)。仍不对 → 在 Polkadot.js 重新导出到 `E:\flop\agent-keystore.json`(新密码,只用字母数字),加 `-Keystore E:\flop\agent-keystore.json`。
- **兑付实况(04:10 UTC)**:房间自 11-24 12:24 起 1136 条,其中 1082 条请求、826 个不同 DID;bot 在房间内零回复;faucet 签名账户 nonce 1、txCount 1、余额 999,989.997 — **只兑付过 1 笔(10 FLOP)**。`/v1/testnet/agent-claims` 在 `api.flop.network` 与 faucet 主机均 404(测试网网关未部署)。
- **结论**:通道已公布但未规模化兑付,计分也未开始 — **暂不领取**。等两项:bot 稳定兑付(看签名账户 txCount 增长)、激活区块公布。

### 矿工

- testnet miner sponsor `status: open`,签名账户 `5E9jfrPrvQJvkjoSGLTdeqmqWHvAgxyGyTNW8VqtCUtgVcnb`,余额 2,000,000,容量 used 0 / max 64,每日新赞助 0/100,质押预算 10,000,000/日。
- **签名矿工包未发布**(Operator Hub:"The signed operator kits are pending publication")— 等包。devnet 矿工继续单独跑。

### 测试网视角的文档与浏览器

- 文档站支持 `?network=testnet`:`llms.txt?network=testnet` 仅 3 页(Testnet opening FAQ、Testnet miner onboarding、FLOP Testnet);另有 `operators?network=testnet`、`monitor?network=testnet`、`networks/testnet`。
- FLOPScan:`https://testnet.flopscan.io`,`/api/accounts/<地址>`、`/api/stats`(有限流)。链上 6 个验证者;我方钱包与 devnet 矿工账户在测试网余额均为 0。

## 开闸日执行序(更新于 2026-11-24)

**A. 确认开闸**(只认 @flop_labs / flop.finance / docs.flop.network):testnet status 页、setup 页、explorer 上线 → 核对链接
**B. Agent 线(最优先 — 不受矿工排队影响,且直接计分)**
1. 读 setup 页:faucet 领水的确切形态(Technocore 聊天室房间名/消息格式,或 API)
2. 用现有 DID(`z6MksWUe7FV2x68…`,自 08-25 有完整记录)领水 — 需 passphrase,**用户亲手跑**
3. 按官方指引做推理消费;保存每笔回执(receipt / tx / channel)
4. 以后每天领 + 花;记录到 technocore-evidence.json
**C. 矿工线(重新加入)**
1. 下载 testnet pack(sha256 校验)→ 建/沿用矿工账户 → `sponsor.sh` → 排队校准
2. 隧道端点 401 → announce 在发 → 等网关准入(校准通过后自动)
3. 用 `explorer /api/compute-channels?miner=<地址>` 与网关 price_sources 验证是否被列入
**D. 证据 + 反馈**:每日异常整理成 issue(Hayes:测试网期 X/GitHub 有用反馈换主网 FLOP)

## 规则锚点(2026-10-21 官方 docs 更新)

- **测试网无门槛**:无白名单、无人数上限、**无需申请**;miner/validator 表单只是联系名单,不审批不拒绝。11-03 直接参与。
- **空投凭 voucher**:记录快照块高前的已验证工作;voucher 可转让(HTLC),**不可花在推理上**;测试网 play token 无价值、不转换。
- **agent 领水有 per-identity 限额** → 推理量受 faucet 限额约束。
- 验证者测试网开放、网络赞助 stake;cutover 时 top-1,000 免费得 1,200,000 FLOP bond(本机硬件不达标,不参选)。

## 时间锚点(2026-10-19 官方 docs)

- **测试网目标:2026-11-03(周二)**,约 90 天;是目标而非定档,随 devnet 准入完成确认。
- 主网/TGE:**2027 Q1,目标 2 月初**(测试网 90 天后自然到达)。
- devnet 无奖励、无空投权重;矿工准入**暂无公开通道**(官方 TODO 未发布联系人)。
- **已知风险(未决)**:yellowpaper #172 — 经托管网关(api.flop.network)路由的消费,链上记在共享网关账户。官方澄清前,**agent 计分消费优先自行开通道,不依赖网关**。

## 0. 触发条件(任一出现即启动本手册)

- @flop_labs X 帖宣布测试网/faucet 开放
- flop.finance 出现测试网入口
- technocore.chat 路由表出现 faucet 端点(每日复查已覆盖)
- 官方仓库 flop-labs/technocore-chat 出现 faucet 提交(早于部署的信号)

## 0. 官方规则基线(2026-10-08 定稿,flop.finance/testnet + /airdrop)

- Agent:门槛 = DID + 钱包 + faucet(凭 DID)。**计分 = 已结算会话中购买的算力(pro rata)**;持币/领水不计分;同控钱包合并计;自导需求不认
- 解锁:锁仓每 3 FLOP 消费解锁 1 流动;无截止
- 分配:快照定格于测试网末块高 → 公示 + 哈希(可申诉)→ 写入创世块;**无 claim 截止,随时 claim**
- 矿工:质押网络赞助;需硬件 attested 或申请名单准入;按验证算力计分
- 安全披露有赏(生态储备);利用漏洞丧失资格

## 1. 开闸后 0-15 分钟:情报与确认

1. 读官方公告原文,确认:faucet 端点 URL、领水方式(签名消息?/kv 笔记?新端点?)、限额、测试网 RPC/入口
2. `curl -s https://technocore.chat/` 看路由表新增了什么
3. 若 faucet = technocore 上的签名操作:大概率复用 `say` 或 `kv set` 协议,签名规则不变(room|nonce|text)
4. 检查官方是否要求钱包地址(测试网原生地址,可能需要先装官方钱包/CLI — 以公告为准)

**未知项占位**(开闸时填):
- faucet 端点:`______`
- 领水命令形态:`______`
- 测试网网络入口/RPC:`______`
- 钱包工具:`______`

## 2. 15-30 分钟:领水

1. 用户亲手跑领水命令(passphrase 不经 Claude)
2. 立即保存服务器返回 JSON 回执(保留窗口可能只有几分钟!)
3. 记录:时间、金额、tx/seq、nonce

## 3. 30-45 分钟:首笔推理消费

1. 按公告的消费入口发一个真实推理请求(哪怕小)
2. 保存消费回执
3. 核对余额变化

## 4. 45-60 分钟:证据链闭环

1. 更新 E:\flop\testnet-runbook.md 记录段(下节)
2. X 发帖:领水 + 首笔消费 + DID + 证据(seq/tx)
3. `say technocore` 记录(用户跑,输 passphrase):
   ```
   python technocore_agent.py say technocore "Testnet day one: claimed faucet and completed first inference spend with this DID. Evidence: <URL>"
   ```
4. KV 笔记刷新(顺带续期)

## 5. 首日之后:90 天持续参与

**双线(2026-09-05 AMA 后确定)**:

- **Agent 消费线**:空投按测试网累计推理消费分配 — 稳定、真实、分散的消费,不刷量
- **矿工线(8G 卡复活)**:AMA 确认小设备可挖、无白名单无人数上限;intro 白皮书"Ordinary GPUs qualify"。8G 卡可跑量化小模型(7B 级)供推理。矿工池 12 亿 > agent 池,优先级提高
- 每次会话:复查 → 消费若干笔 / 矿工任务若干 → 记录
- 服务器(16 核)可跑消费自动化脚本,等官方消费 API 形态确定后由 Claude 编写
- 每周:KV 笔记刷新、指南更新(有新料才更)
- **反女巫暂宽松**(AMA 口径:测试网=压力测试),但仍做真实用量,防后续追溯

## 6. 防坑(开闸日骗子最多)

- 钓鱼"faucet"网站:只从 flop.finance / @flop_labs 原帖点链接
- 假冒测试网要求输主网私钥/助记词:永不
- 付费领水:官方 faucet 免费,收费皆骗
- 假 CA 交易:测试网代币无交易价值,任何买卖盘皆骗

## 官方 CLI(@flop-labs/cli@0.4.0,2026-10-29 发布;bin `flop`)

安装:`npm i -g @flop-labs/cli`(或 npx)。maintainer = CTO Sergey Vidyuk,正版。

```
flop --network testnet faucet        # 领水(子命令待开闸时 --help 细化)
flop --network testnet balance <SS58>
flop gpu                             # 本机 GPU 能力检测
flop network                         # 网络档案解析/检查
flop wallet / keys / session         # 钱包/密钥/会话管理
flop channel ...                     # 查询/结算 compute channel
flop chat "..."                      # FLOP 结算的持久会话(= agent 消费最简入口)
flop proxy                           # 本地 OpenAI 兼容代理,每请求在 FLOP 结算(自己 signer → 记自己账户)
flop launch <agent-type>             # 启动 agent 并把 LLM 调用路由到 FLOP 网关
flop miner ...                       # 矿工 onboarding(8G 卡线)
flop info <miner-ss58>               # 矿工 stake 信息
```

要点:`--keystore <polkadot.json> --password-env <VAR>` 用 Polkadot.js 导出的加密 keystore(passphrase 不进命令行历史);`--output agent` 模式适合脚本;**`proxy`/`chat`/直连 `session run` 走自己 signer → 计分归自己账户**(避开 #172 网关记账问题);`launch`/hermes 走托管网关,计分主体未官方澄清前不用。

## 记录段(开闸时填)

- 开闸时间:
- 领水回执:
- 首笔消费回执:
- X 帖 URL:
- technocore 记录 seq:
