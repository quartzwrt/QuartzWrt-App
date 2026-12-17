# Changelog

## 0.12.0 — 2026-12-18

评测优化批次（配套固件 app-api r38）：无线、蜂窝、软件包、诊断、设备与首次连接全面升级。

- **无线三层 IA**：频段列表（摘要 + 同信道冲突横幅）→ 频段详情（SSID 列表 + 基础/高级折叠）→ SSID 编辑；信道 / 频宽 / 加密 / 发射功率 / 国家 / 密度选择器（按频段约束、DFS 与推荐提示）；支持中文 SSID（1–32 字节）；单一保存条 + 审阅旧→新 + 90 秒回滚。
- **蜂窝与 5G**：用量套餐三本账（50 / 100 / 200GB / 未设，按路由器与模组保存）+ 80% 提醒；已连接频段 chips；PIN/PUK 与短信隐私提示；邻区表与小区锁定/解锁（含 FM350 `AT+EMMCHLCK` 与需重启模组提示）；频段锁定保留当前 RAT 偏好。
- **软件包安全更新中心**：应用 / 驱动 / 系统组件分层计数与体积、安全批串行队列与失败重试、驱动单独确认、系统组件只读并引导固件升级、包详情元数据；支持未安装包安装（`packages.install`）；应用目录安装/卸载后状态自动刷新。
- **诊断中心与网络质量**：一键体检（网关 / DNS / IPv4 / IPv6 / WiFi 信道冲突 / 系统）+ 结构化与原始输出 + 复制报告；WAN / 5G 质量页新增 Bufferbloat 测量卡与 SQM 限速建议（实测带宽 85–90%）。
- **设备控制**：风扇曲线预设（静音 / 均衡 / 性能 / 恢复默认）+ 温度-PWM 曲线预览 + 审阅影响说明；最低转速 ≥30 联锁；写后读回不一致自动恢复。
- **远程与配对生命周期**：远程就绪 4 步卡 + 端到端「测试远程连接」；「当前连接与信任」sheet、已配对设备重命名 / 忘记 / 清令牌、登录记录（短 ID / 已吊销）。
- **固件与更新**：固件页接入签名 OTA 清单检查（`firmware.ota_check`，已最新 / 有可用更新 / 检查失败三态）；配置会话过期可输入 root 密码新开会话（`config.reauth`），不丢配对。
- **首次连接与外观**：欢迎/准备清单、中性「首次连接」文案、可展开完整证书指纹；分段 tab 统一为胶囊样式（应用/软件包、蜂窝、诊断、LAN/远程切换）。
- **数据与修复**：eth2 蜂窝主上行不再误标为 WAN；温度 0 视作未知；服务名称统一（QuartzModem）；AT 空响应文案；设备在线三态（未知 / 在线 / 离线）；审阅显示旧→新值；小区锁定未锁定态文案修正。
- **测试**：228 项全绿；`flutter analyze --fatal-infos` 0 告警；配套固件 app-api r38。

## 0.11.0 — 2026-12-14

设备选择入口 + 路由器 Tailscale 远程管理。

- **冷启动设备选择**：新增 `/devices` 入口（局域网 / 远程分段）；已配对设备一键进入，未配对设备走密码 + 证书指纹配对。旧 `/discover` 重定向到新入口。
- **远程 tailnet 设备**：内嵌 tsnet 登录后枚举 peer，经本地 CONNECT 代理调用未认证 `info` 探测 QuartzWrt；远程配对保存为 `remoteOnly`，同 tailnet 设备可直接选择。
- **切换设备**：概览右上「切换设备」sheet；已配对列表、当前设备与管理全部设备入口。
- **数据层**：`PairedRouter` 增加 `remote_only`；注册表按证书指纹/主机去重；tsnet 引擎新增 `TailnetNetInfo`（self + peers JSON）。
- **测试**：173 全绿；`flutter analyze --fatal-infos` 0 告警；Go 引擎 `go test ./...` 通过。
- **启用/停用闭环**：远程管理页新增「停用 Tailscale」（确认后 `config_set enabled=0` + apply，保留身份/状态）；启用后自动轮询到 Running 再 apply 一次，修复 helper 在 daemon 尚未 Running 时提前 apply 导致 firewall/MagicDNS 胶水缺失的问题。NL68K 真机 App 内「停用 → 启用」通过，自检恢复 6/6。
- **设置 · 远程管理重做**：接入路由器端 `quartz.tailscale`（WP-20 / luci-app-tailscale-quartz v2.0.0）实时 `status/self_check/login/logout/apply/config_set`；支持一键启用、生成登录 URL、退出登录、应用配置与自检。内嵌 tsnet 与远程设备列表收口到设备选择页，设置页不再重复登录。
- **长动作超时**：`ApiTransport` 增加可选 `TimeoutApiTransport`，`tailscale.login/apply` 使用 30/35s 接收超时（转发层 25/30s）。
- **NL68K 退出/重新登录实测（2026-12-12）**：路由器端退出后 `NeedsLogin`；App 重新生成登录 URL，浏览器授权后自动轮询到 `Running` 并 apply；tailnet IP 恢复为 `100.x.y.z`，自检 6/6，远程列表/远程选择恢复。发现 `tailscale.logout` 的 app-api 默认 5s 超时会先截断响应；App 已改为动作结束后以 status 刷新为准；包侧已加 15s（app-api r32 已构建并热装 NL68K，实测 logout 1.9s）。重登录后 tailscaled 可能出现 `13 add route failures` health，重启 tailscaled + helper apply 或 `tailscale set --accept-routes=false/true` 可清空并恢复 table 52；包侧后续可把该 reapply 收进 login/apply。
- **NL68K 真机验收**：LAN 手动添加 `192.168.1.1` + `quartz` 配对、在线状态、概览与切换设备通过；内嵌 tsnet 授权后远程列表只显示 `quartzwrt`，远程选择与 `prefer_remote` 生效。真机发现并修复 LAN 探针 2s 超时（→4s）与 NetInfo peers 晚到被缓存为空态的竞态。

## 0.10.1 — 2026-12-09

更新说明支持 Markdown 渲染。

- App 更新与固件更新页的 GitHub Release notes 改用 `flutter_markdown` 渲染，
  不再显示原始 `**` / `-` / 反引号；标题、列表、粗体、行内代码、链接、代码块、
  引用、图片按 GFM 展示。
- 说明区仍限制最大高度并内部滚动；链接经系统浏览器打开。
- 固件页/Markdown 说明沿用 Quartz 主题字体与颜色。
- 测试：154 全绿；`flutter analyze --fatal-infos` 0 告警。

## 0.10.0 — 2026-12-05

WP-19：App 自更新 + 固件更新检测。

- **App 自更新**：设置 →「应用更新」从 GitHub Release（`quartzwrt/QuartzWrt-App`）
  检测最新版本，展示更新说明；应用内下载 arm64 APK，校验 `.sha256`（发布附带）
  与原生包名/签名证书后，经 FileProvider 拉起系统安装器。
- **权限与安全**：新增 `REQUEST_INSTALL_PACKAGES` 与 app 自有 FileProvider；
  安装前校验签名与已安装应用一致；tag 构建强制 release keystore（CI 硬门禁）。
- **固件更新检测**：固件页新增「检查固件更新」，从 GitHub 检测
  `quartzwrt/QuartzWrt-Builder` 最新 Release，展示版本/说明/开发构建状态；
  升级按钮只引导到路由器 LuCI「系统 → QuartzWrt 更新」（签名 OTA），不在
  App 内触发高危刷机。
- **未配对入口**：发现页底部增加 App 版本与「检查更新」；`/settings/update`
  豁免未配对重定向。
- **镜像与缓存**：默认直连 `api.github.com`；设置页可填 GitHub API/下载镜像前缀；
  检测结果缓存 6 小时，降低未认证 API 限额消耗。
- 测试：154 全绿；`flutter analyze --fatal-infos` 0 告警；release APK
  `app-arm64-v8a-release.apk` 签名证书与已发布版本一致。

## 0.9.1 — 2026-12-05

对齐 2026-12-05 daemon r16 / Dashboard v2.5 / QuartzModem 0.2.1 的展示口径。

- **服务 `enabled` 语义**：daemon r16 的 `services.<id>.enabled` 接入；手动停用
  （`running=false, enabled=false`）不再触发「服务停止」Attention；服务卡显示
  「已停用」灰点，异常停止仍为红点。
- **Bandix 客户端口径**：契约 12-05 注（`top/devices/online` 含路由器自身）；
  概览/路由器/设备页/流量页统一剔除路由器行与计数，名称去 `.lan`、空 host 用
  clients MAC 映射补齐；修复「1 在线 · 2 活跃」与把 `quartzwrt.lan` 当设备。
- **RSRP 五档评级**：与 Dashboard/QuartzModem `frontend-shared` 同阈值
  （≥-80 优秀5格 / ≥-90 良好4格 / ≥-100 一般3格 / ≥-110 较弱2格 / 其余差1格）；
  蜂窝卡/概览卡改用 RSRP，不再用 `quality_pct` 三档。
- **软重启 45s**：软重启后进入「重启中，约 45 秒」并轮询模组恢复（硬重启约
  1 分钟）；不再立即 `_load` 导致「action failed/模组消失」；容忍 qmodem ubus
  响应丢失。
- **QuartzModem 文案**：蜂窝页/服务卡可见名由 QModem 改为 QuartzModem；
  `qmodem.*` API/app-api 不变。
- **刷新**：本地端点跟随 daemon `interval`（默认 1s，clamp 1–5s），远程端点
  仍 5s；`CellularSeries` 上限注释更新为 120 点（2 分钟窗口）。
- 测试：141 全绿；`flutter analyze --fatal-infos` 0 告警。

## 0.9.0 — 2026-12-05

Phase 2 设备/诊断版本：屏幕/风扇/CPU 读写、Ping/Traceroute/Nslookup、
无线信道分析、进程列表、固件状态。配套 app-api **r30**。

- **M0 后端**：app-api 新增 `device.caps` / `device.screen.get` /
  `device.fan.get` / `device.cpufreq.get`（UCI + sysfs 只读，能力缺失
  `supported=false`）。
- **M1 App**：设置 · 设备只读页（屏幕 / 风扇 / CPU 频率），按 `device.caps`
  条件显示；无硬件整组隐藏。
- **M1 真机验收**：app-api r19（补 rpcd ACL）部署 NL68K；设备页读到
  Screen 80%/dark/180°/8s、Fan 33.1°C/PWM 151/255/曲线 25→40°C、
  CPU schedutil/1992 MHz/min 816/max 1992。
- **M2a 屏幕亮度写**：`device.screen.set`（10–100，UCI set/commit +
  quartz-screen reload），App 设备页新增亮度滑块；NL68K 实测 80→89→80。
- **M2b 屏幕主题/旋转**：`device.screen.set` 扩展 theme(auto/light/dark)/
  rotate(0/90/180/270)；App 编辑层加主题与旋转分段；NL68K 实测主题
  dark→light→dark，旋转保持 180°。
- **M2c 屏幕页面**：`device.screen.set` 支持 pages(overview/network/cellular/
  system，非空/去重/白名单)；App 多选页签；NL68K 实测 4→3→4 页面恢复。
- **M2d 风扇/CPU 写**：`device.fan.set`（曲线/转速，失败 PWM=255 兜底）与
  `device.cpufreq.set`（governor/min/max，UCI+sysfs，失败回滚）；App 加风扇
  曲线与 governor 编辑。NL68K 实测 start_temp 25→30→25、schedutil→ondemand→schedutil。
- **M3 网络诊断**：app-api `diagnostics.ping/traceroute/nslookup`（host/server
  白名单、argv 执行、15s/64KiB 上限、/bin 绝对路径兜底）；App 路由器 · 工具 ·
  网络诊断页。NL68K 实测 ping/traceroute/本机解析全部返回。
- **M4 无线信道扫描**：app-api `wifi.scan`（iwinfo ubus、设备名白名单、
  15s/100 条上限、按信号排序）；App 无线 · 信道分析页（需用户点按）。
  NL68K 实测 10 个邻区；按中心频率修正 2.4/5/6 GHz 标签。
- **M5a 进程列表**：app-api `system.processes`（`ps w` 只读，最多 500 行，
  无 kill）；App 设置 · 路由器系统 · Processes。NL68K 实测 148 个进程。
- **M5b 固件状态（只读）**：app-api `firmware.status`（quartz-release /
  openwrt_release / OTA 源）；App 设置 · 维护 · Firmware，长描述与 OTA URL
  换行展示。备份/刷机仍留 WP-9 高危流程。

## 0.8.0 — 2026-12-03

IA v3 收口版本：网络域拓扑/主上行、蜂窝四页签、设置归位、配置审阅、
发布 arm64 split 与质量门禁。

- **空闲链路红屏修复（RangeError）**：`formatBitRate` 的单位下标从 `-1` 起算，
  WAN/蜂窝速率低于 **1000 bit/s**（约 125 B/s，空闲时常见）时 `units[-1]` 抛出
  `RangeError (length): Invalid value: Not in inclusive range 0..2: -1`，概览/蜂窝页
  随机整页红屏。改为从 `bps` 起算，低于 1 Kbps 显示 `400 bps` 等；补全区间单测。
- **SIM 槽位修正（真机体验轮）**：`get_sim_slot` 返回带前导换行的 0 基值（Fibocom
  `"\n0"`），旧页面按字符串读取导致「槽位空白、1/2 都不选中」。现按能力表
  `simSlots` 判定进制：0 基厂商显示 1/2、1 基厂商（Quectel）原样；当前槽正确高亮，
  未取到槽位时禁用「应用切换」，并且**原样回传厂商槽位值**，避免把 SIM1 切到 SIM2。
  概览/蜂窝首页的槽位显示按厂商判别（Fibocom 0 基，其余 1 基）。
- **app-api 槽位白名单**：`qmodem.set_sim_slot` 允许 `0/1/2`（原仅 `1/2`，
  Fibocom 0 基槽位无法切换）；单测补 0/1 正例。
- **概览 Uptime 截断修复**：`1 days 2...` 改为紧凑 `1d 2:06` / `1天 2:06`，
  三列布局下不再省略。
- **体验轮小修**：高级页 USB 拨号模式读取失败时回退快照值（与概览卡一致）；
  邻区锁频空值显示「—」；短信计数英文单复数（`1 message`）。
- **IA v3 第一步（路由器/设置归位）**：路由器 tab 收敛为「网络 + 安全」两个域，
  **上网设备提到网络组首位**；系统/管理权/启动项/挂载点/计划任务/LED 迁入
  「设置 · 路由器系统」；移除「原生/通用表单」内部能力 chip。
- **P2 网络域**：路由器 tab 顶部新增**实时拓扑卡**（Internet → WAN·wwan0 →
  路由器 → LAN，按实际快照渲染）；显示运营商/网络制式/主上行、实时吞吐与
  **2 分钟峰值**；概览 Hero 在蜂窝主上行时显示 `Uplink · 5G SA`；WAN 断开或有服务停止时补 Attention 横幅。
- **P1 门禁**：CI 增加 `dart format --set-exit-if-changed lib test` 与
  `flutter analyze --fatal-infos`；新增 4 张组件级 golden（卡片浅/深、列表组、
  tab bar），固定 390 宽与 Linux 测试环境，不做整页 golden。
- **P3 蜂窝内部页签（IA v3）**：蜂窝首页拆为**概览 / 连接 / SIM 与短信 / 系统**
  四个内部页签；概览保留 KPI + 拨号卡，连接放 Radio/Cell/Connection 明细，
  SIM 页签放槽位状态与短信/SIM 入口，系统页签放硬件与 AT/维护入口。
- **模组温度哨兵修复**：qmodem 偶发返回 `-300 °C`，模型层将 < -50 / > 150
  的越界值归一为 null，界面显示「—」，不再出现负绝对零度。
- **P4 配置审阅**：所有配置写面在保存前统一弹出「审阅变更」，列出字段标签与
  新值；敏感字段只显示 `•••`；取消即不写、不进入 90s 确认。System 页也接入，
  不再各自实现。
- **设置维护组**：重启路由器 / 重启服务 / 移除路由器从「连接」组迁入独立
  「维护」组；连接组只保留已配对、远程访问、已配对设备、添加路由器。
- **P5 性能小步**：壁纸 `Image.file` 按屏宽 × DPR 解码（上限 1920），
  避免全分辨率照片常驻内存；无壁纸仍走噪点 asset。
- **P5 发布基线**：修复 release `abiFilters` 与 `--split-per-abi` 冲突；
  CI 改为 `--split-per-abi --target-platform android-arm64`，arm64 APK
  **42.2 MB**（原 universal 65.7 MB，约 -36%）。
- **v0.8.0 文档收口**：README 重写为 0.8.0 IA（网络拓扑/蜂窝四页签/设置归位/
  配置审阅），截图更新为脱敏后的 v0.8.0 深色实机；Apps 计数改为 `3 apps`。
- 测试：`displaySimSlot` 进制/换行/厂商判别、app-api 白名单正例、设置页系统入口、
  拓扑卡（上行/断网/峰值）、概览 WAN/服务 Attention、组件 golden；
  `flutter analyze --fatal-infos` 0 告警、**131 测试全绿**；NL68K 模拟器逐页复验。

## 0.7.4 — 2026-12-03

- **速率单位对齐网页端**：WAN / 蜂窝拨号按 **bit/s**（Kbps/Mbps/Gbps）展示；
  契约里的 `rx_bps`/`tx_bps` 是 Byte/s，App 侧 ×8 后显示。Bandix 设备流量仍按 Byte/s（KB/s）。
- **流量口径修正**：蜂窝流量是 **模组累计**（qmodem `get_stats`），不再标成「本月用量」；
  注明「来自模组统计，非运营商账单」。首页/蜂窝页同步。
- **在线 / 活跃客户端**：新增 `clientsOnline`（`clients.total`）与 `clientsActive`（`bandix.online`）；
  概览客户端卡、路由器入口、上网设备页显示「N 在线 · M 活跃」。
- **蜂窝空态**：条件 tab 的 sticky 场景给完整空态（标题/说明/三步排查/重试），
  明确「qmodem 未预装/未检测到模组」；从未见过蜂窝的固件不显示 tab。
- **外壳加固**：`shell_tabs` 纯函数固定 5 branch，只隐藏蜂窝按钮；补 4/5 tab 映射单测。
- 测试：`formatBitRate`、`clientsOnline/Active/Devices`、`shell_tabs` 单测；
  analyze 零告警 + 全量测试；真机 NL68K 模拟器验收（见 docs/REFACTOR-DRAFT.md）。

## 0.7.3 — 2026-11-24

- **概览电池卡（Photonicat 一代）**：`battery.available === true` 才显示，
  含状态/充电器/化学体系/电量/电压/能量；无电池设备（如 XiGuaPi/NL68K）不显示。
- **修复无电池设备的假电池卡**：固件 daemon（r15 起）对无电池设备仍输出
  `battery` 节（`available=false`），旧版 App 不认识该节，走 L1 通用兜底把原始
  字段渲染成一张「Battery」卡。本版起电池节由专属条件卡消费；同时通用兜底
  忽略显式声明 `available=false` 的未知节，防止后续新增可选节再出同类假卡。
- 验证：`flutter analyze` 0 告警、**107 测试全绿**；XiGuaPi（daemon r15）
  v0.7.2 → v0.7.3 实机对比确认假电池卡消失。

## 0.7.2 — 2026-11-02

- **局域网扫描真机修复（2026-11-02）**：Android 真机此前只声明
  `CHANGE_WIFI_MULTICAST_STATE` 权限、未持有 `WifiManager.MulticastLock`，Wi-Fi 栈会
  丢弃 mDNS 组播包（模拟器/VM/有线环境不暴露）→ 扫描期间经 `quartz/multicast` 原生
  通道持锁；Android 端仅对 LAN 接口 joinMulticast（排除 rmnet/tun 等，避免个别设备
  join 抛错导致整次发现失败）；扫描异常与「同网段无宣告」分开提示；扫描结束后不再
  一直显示「正在扫描」。
- **QModem/蜂窝卡修正（2026-10-21，非 H5000M 验收项）**：累计流量按宿主视角归一
  （Quectel 上游 `get_stats` 为模组视角，修复上下行流量显示反转）；USB 拨号模式
  解析 `get_mode` 的对象形态（`{"qmi":"1",...}`）；新增 USB 链路速率/版本显示
  （`usb_speed_mbps`/`usb_version`）。`flutter analyze` 0 告警、**100 测试全绿**。

## 已知问题（2026-10-21）

- **Docker（H5000M / FNet3399）**：docker 变体默认数据目录 `/opt/docker` 位于
  squashfs+overlay 根分区上，`docker run` 会报
  `overlay ... invalid argument`（overlay-on-overlay）。请在网页端
  LuCI → 服务 → Docker 重新选择 Docker 数据目录到非 overlay 文件系统，或在
  `/etc/docker/daemon.json` 设 `"storage-driver": "vfs"` 后重启 dockerd。
  Dashboard 的 Docker 卡在引擎正常时显示“运行中”（0 个运行容器不再被误判为 stopped，
  2026-10-21 修复）。
- **App 概览 Docker 卡同步修复（2026-10-21）**：引擎状态改按 `available` 判定，
  0 个运行容器不再显示 stopped；`flutter analyze` 0 告警、99 测试全绿。

## 0.7.1 — 2026-10-19

- **蜂窝首页中文化**：射频参数 / 小区与 SIM / 连接 / 硬件四栏的字段名全部改为中文
  （频段、频点、物理小区、上下行带宽、子载波间隔、双工方式、跟踪区、小区 ID、SIM 状态/槽位、
  可切换、CQI/AMBR 上下行、USB 拨号模式、网络偏好、厂商、版本、AT 端口、电压、温度、连接状态）。
- **状态值中文化**：SIM `ready` → 就绪；`Yes/No` → 是/否；连接状态 `Yes/No/connected`
  → 已连接/未连接；邻区 `unlock/locked` → 未锁定/已锁定，`intra/inter` → 同频/异频。
- 技术缩写（PCI/ARFCN/MCC/MNC/TDD/NR/LTE/CQI/AMBR）保留原文。analyze 零告警、99 测试全绿。
- **外观壁纸修复**：壁纸路径接入应用全局背景（此前只在设置页预览生效）；同一路径换图后失效图片缓存；超过 2 MB 的图片拒绝保存并给出提示。
- **UI 门禁补齐**：蜂窝高级页 USB 模式选择由 Material `ChoiceChip` 改为 `QzChoiceChip`；`tool/ui_lint.dart` 增补 ChoiceChip/FilterChip/Checkbox/Radio/Slider/DropdownButton/Card 等禁用项，防止同类回归。

## 0.7.0 — 2026-10-19

- **QModem 功能层级对齐网页端**：蜂窝首页入口改为「拨号 / 高级模组设置 / 短信与 SIM」分组
  （拨号日志、网络配置、邻区信息、AT 调试、模组维护、短信、SIM），不再使用平铺宫格；
  与网页端 QModem Information / Dial Overview / Advance Modem Settings / SMS / SIM 的层级对应。
- **AT 调试补齐（网页端 AT Debug 同款能力）**：端口选择包含 `ports` / `other_ttys` 并标注
  “无效/非本模组”；预置命令与网页端同源；发送、二次确认、累积输出（命令 + 端口 + 响应 +
  错误）、清空输出、清空命令。加载拆为「快照 `at_port` + `tty_ports` 快路径」与后台 `at_cfg`，
  避免上游端口探测慢时整页白屏；预置命令随后补齐。
- **邻区信息页**：读取 `qmodem.neighborcell`，按 LTE/NR 展示 PCI/ARFCN/RSRP/RSRQ 与锁小区状态；
  App 只读（小区锁定仍归网页端）。
- **流量重置计划**：模组维护页新增启用/每天/每月/小时/日设置，写
  `qmodem.set_traffic_reset_schedule`，实时回显并刷新概览卡的重置计划文案。
- **InfoBanner 修复**：圆角 + 非均匀边框在 Flutter 中直接抛
  `A borderRadius can only be given on borders with uniform colors`，导致提示框整块白底不显示文字；
  改为统一边框 + 内层左侧色条，AT/邻区/防火墙/维护等提示恢复正常。
- **路由器 tab VM 验收**：VM 升级到 app-api r13（cron/firewall/fstab/dropbear 注册表）；
  `vm-accept-config.sh` 17/17、`vm-accept-router.sh` 15/15；AVD 逐页走查接口/无线/DHCP/静态路由/
  防火墙/系统/启动项/挂载/计划任务/LED/上网设备，并在 VM 实测计划任务写入 + 清理。
- 验证：analyze 零告警、99 测试全绿；App v0.7.0 (16)。

## 0.6.2 — 2026-10-19

- **蜂窝 KPI 等高**：概览蜂窝卡与蜂窝 tab 的「信号 / 速率」及「本月用量 / 服务小区」两行改为
  `IntrinsicHeight + stretch`，同一行两张卡底边对齐；信号卡多出的副文本/RSRP 曲线不再把速率卡压短。
- **IP 展示对齐 Dashboard `IpValue`**：新增 `QzIpValue`（虚线底、点按展开/收起、Tooltip），
  打码口径改为 Dashboard 同款（IPv4 `10.9.*.*`、IPv6 前两组 + `:*:*:*:*:*:*`）。
  接入概览 Hero WAN、网络卡 IPv4/IPv6、蜂窝详情 IPv4 与拨号卡；`maskAddress` 委托 `maskIp`。
- 验证：analyze 零告警、99 测试全绿；AVD 实测点按 IPv4/IPv6 展开与收起、两处 KPI 等高。

## 0.6.1 — 2026-10-19

- **系统卡对齐与占比条**：`KvRow` 非占比行改为「标签 + 右侧自适应值列」，负载/进程/交换/温度
  与 CPU/内存/存储数值统一右缘；三条占比条固定同一起止点；存储条改回 accent（不再用绿色）；
  数值列用 `FittedBox` 缩放兜底，长值不截断；补交换分区行（未启用灰显）。
- **概览卡补齐 Dashboard 数据密度**：Bandix 卡增加连接（TCP/UDP）与 DNS 摘要，设备行改为
  「名称 + 策略 + 下行/上行/累计」；Docker 卡增加引擎状态/版本/驱动/根目录、容器列表
  （名称/镜像/状态/状态文本）；服务卡补 quartz-daemon（采集周期/耗时）；蜂窝概览卡速率拆为
  下行/上行两列并对齐 Dashboard（运营商 PLMN → 名称、重置计划文案、信号单位）。
- **蜂窝 tab 与 Dashboard QModem 卡对齐**：状态头显示运营商名称；速率 KPI 拆下行/上行；
  信号副行带单位并固定两行；本月用量显示重置计划；IPv4 在 dial 为空时回退 WAN IPv4；
  详情四栏补 UL/DL BW、CQI、AMBR、MCC/MNC、TAC、Cell ID、AT Port、Voltage、Connect Status。
  数据模型补齐 daemon 2026-10-19 加法字段（`cell_info`、`network_type`、`at_port` 等）。
- **文本框白底修复**：`QzField` 的 `CupertinoTextField` 显式 `decoration: null`，去掉内层
  默认白底圆角框，仅保留 Quartz 外框；深/浅双模表单实测一致。
- 验证：`flutter analyze` 零告警；`flutter test` 99/99；`dart run tool/ui_lint.dart` 通过；
  AVD 深/浅双模复核（概览上/中/下、蜂窝、管理权表单）。

## 0.6.0 — 2026-10-19

- **UI 基座重建（Dashboard 卡面）**：token/主题改为显式色板 + 系统/等宽/衬线字体栈；卡片统一
  `panel + 1px 描边 + 12px 圆角 + 14/16 padding`，标题 13/600 次级色；Hero 改衬线主机名 +
  Uptime/WAN/Collected；系统/网络卡改 KV 行 + 内联 6px 占比条 + 等宽数值；网络卡大号上下行 +
  EMA/降采样/Catmull-Rom 平滑曲线；蜂窝新增概览卡（KPI 2×2）；底部 tab 改平底 chrome。
- **Quartz UI kit**：按钮/输入/选择/开关/复选/页签/分段/chip/占比条/滑块/加载/下拉刷新/底部层/
  Toast/图标全部走 `lib/widgets/quartz/`；feature 层 Material 可见组件由 `tool/ui_lint.dart` 拦截。
- **本机外观设置**（`/settings/appearance`）：外观模式（跟随系统/深色/浅色）、界面不透明度
  50–100%、模糊强度 0–40px、本机壁纸（选择/更换/移除，≤1920px/JPEG/≤2MB，默认石英噪点）；
  实时预览；**不写路由器 `/etc/config/quartz`、不上传壁纸**。`image_picker` + 应用私有目录。
- 动效：按压 90ms scale .975/opacity .9、开关 180ms、复选/单选 140–160ms、页签 180ms、
  底部层 240/180ms、Toast 160/180ms、页面 220/160ms、进度 300ms；无 Material ripple。
- 验证：`flutter analyze` 零告警、`flutter test` 96/96；AVD 深/浅双模走查（概览/路由器/应用/
  蜂窝/设置/外观）。

版本与 `pubspec.yaml` `version`、`lib/core/version.dart` 同步维护（DESIGN §9）。

## 0.4.0 — 2026-10-17

- **bandix 流量面（WP-8 bridge 链路 L2/L3）**：应用列表 bandix 行富化（在线设备数，
  数据 = 快照 `bandix` 节，与 Dashboard 同字节）；应用详情新增「流量与限速」卡
  （在线/速率/连接/DNS 摘要 + 动作条目）；新增**流量明细页**（`/apps/bandix`：
  摘要 + 设备流量 Top≤8 + 下拉刷新）。
- **动作条目（WP-5「ubus 转发项」链路）**：默认限速（KB/s 显示 → Byte/s 转发）、
  限速白名单（开关 + 增删）、主机名绑定（从在线设备快选 MAC）三个底部对话框；
  当前值经唯一读条目 `bandix.limits` 读取；写动作经 `bandix.*` 转发项。
- 机制：`lib/features/registry.dart`（UI-DESIGN §4.2 `ServiceRowSpec` 首个落地——
  列表富化 / 详情扩展单点注册）；模型层 `Snapshot.bandix/bandixTop` 容忍解析。
- **限速策略轮（用户反馈）**：详情卡与流量明细页删「WAN 速率」行（与概览「网络」卡
  重复）；新增**总体限速策略**（默认限速 ↓/↑ + 白名单开关 + 规则/配额/设备计数，
  数据 = 快照 `bandix.limits`）；设备列表改「速率（设备侧 WAN，B/s 口径）+ 累计·占比
  + 限速策略徽标」（白名单/限速 N/配额/默认，优先级取值；完整规则在网页 Bandix 页）。
- 测试 77 项（模型容忍/富化行文本/详情卡与不可用态/流量页与不可用态/速率与策略徽标）；
  App v0.4.0（构建 5）。

## 0.3.0 — 2026-10-14

- **软件包管理面（WP-5 `packages` 扩展的 App 侧落地）**：应用 tab「软件包」子段——可升级
  （版本 diff + 单包/全部升级）/ 已安装（版本·大小，行内升级/卸载）/ 全部（名称搜索，含
  已安装徽标）；「刷新索引」（apk update）；「操作记录」页（升级/卸载/刷新结果与失败原因，
  近 30 条，失败附 apk 错误摘录）；应用详情新增「软件包」卡（版本/占用/可升级→单包升级）。
- 数据层 `lib/api/packages.dart`（契约容忍解析：错类型/缺字段降级不抛）；危险动作（卸载、
  全部升级）走底部确认层；分页「加载更多」。
- 旧固件（quartz-app-api < v1.1，无 packages 方法）→ 软件包面降级说明卡（行为保持）。
- 测试 71 项（新增 14：模型容忍/分页累积/四态渲染/动作链路/错误分类）；`tool/e2e_vm.dart` 增软件包
  四 scope 链路与 history 形态断言；对真固件 ALL PASS。
- **走查修复**：重刷固件换证书后，严格 pin 的握手失败被 Dio 归为通用传输错误（'transport'）
  → 只弹「连接中断」自动重试、不提示重配对。现按底层 `HandshakeException` 判定为
  `bad_certificate` 并映射 needRepair（「配对已失效，请重新配对」横幅）——DESIGN §3.4 阻断语义补齐。

## 0.2.0 — 2026-10-13

- **内嵌直连（实验）**：App 进程内嵌 tailnet 节点（tsnet userspace）+ 本地 CONNECT 代理——
  手机无需安装 Tailscale 客户端即可经 tailnet 远程管理路由器；设置→远程访问新增开关与登录引导；
  远程端点连接顺序 = 内嵌代理 → 直连 → 局域网回退。发布只带 arm64-v8a；`native/tailnet/`
  引擎（c-shared，Dart FFI）+ `scripts/build-native.sh`；`config.json` 为本地联调钩子。
- 远程访问页新增「内嵌直连」卡（可用性/状态/本机 tailnet 地址/登录按钮/复制链接）。
- 版本 0.2.0（构建 2）；新增 `THIRD_PARTY_NOTICES.md`（BSD-3-Clause 等的分发声明）。

## 0.1.0 — 2026-10-13

首个开发版（W6.1–W6.6；W6.7 真机验收待做）：

- **W6.1** 工程骨架与 CI（analyze/test；tag 出 release APK + Release 附件）；主题 token（WP-2 同源）；zh/en i18n。
- **W6.2** 局域网发现（mDNS `_quartz-app._tcp`）；配对（TOFU + sha256(DER) 证书 pin + 管理员密码一次输入）；令牌（access 内存 / refresh 安全存储 / 单飞刷新防旋转复用自吊销）。
- **W6.3–W6.4** 四 tab 界面（概览/网络/应用/设置）与快照轮询（前台 5s / 后台停取 / 四态降级）；应用页双子段（控制面 + 软件包面降级）；控制面动作（重启/服务启停/设备吊销）。
- **W6.5 远程链路**：远程访问引导页（路由器端 Tailscale 真实状态与 tailnet 地址、四步引导）；手动添加 tailnet 远程地址（严格 pin 的 `info` 测试后保存）；**远程识别徽标**（已连接 · 局域网 / 远程）；端点传输级失败自动切换（局域网优先、回前台探测切回）。
- **W6.6 打磨**：品牌启动图标（切面宝石，自适应/单色/遗留位图）与启动屏（双模底色）；tab 状态保留（`StatefulShellRoute.indexedStack`）；详情页上滑淡入过渡；次要文字对比度与 tab 语义标注；文案定稿；版本单一来源 + 本 CHANGELOG。
