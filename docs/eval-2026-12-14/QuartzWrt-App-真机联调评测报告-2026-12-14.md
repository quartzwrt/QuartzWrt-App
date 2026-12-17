# QuartzWrt App 真机联调评测报告

**日期**：2026-12-14
**评测对象**：QuartzWrt App v0.11.0（构建 27，Android arm64-v8a，debug 构建）
**运行环境**：Android 模拟器 `Medium_Phone_API_37.0`（Android 17，x86_64，1080×2400，WHPX）
**被测路由器**：NLnet XiGuaPi V3（NL68K，RK3568），`192.168.1.1`，QuartzWrt v0.2.7（ImmortalWrt 25.12，Linux 6.12.112）
**路由器侧组件**：`quartz-app-api 0.1.0-32`、`quartz-daemon`（1s 采集）、`quartz-modem-api 0.2.2`、`quartz.bandix 0.12.12`、`quartz.tailscale 1.104.1`
**蜂窝模组**：Fibocom FM350-GL，USB 3.0 / RNDIS（`eth2`），5G SA n78，中国联通
**证据目录**：`/home/nrxboat/quartzwrt-app-eval-2026-12-14/shots/`（62 张模拟器截图 + UI 树导出；**在仓库外，含未脱敏信息，不入库**）
**配套设计草稿**：`docs/eval-2026-12-14/QuartzWrt-App-优化设计草稿-2026-12-14.md`
**配套原型**：`docs/eval-2026-12-14/原型/QuartzWrt-App-优化设计草稿-可交互原型.html` · `...-无限画布.html`

---

## 0. 结论摘要

**一句话**：这是一款「架构与数据面完成度很高、工程纪律好」的配套 App——契约容忍、TOFU+证书 pin、令牌单飞刷新、90 秒回滚、能力门控这些底座在真机上都真实可用；但**UI 的信息架构仍偏「网页 Dashboard 的手机版」**，且存在 **3 个会直接让用户认为「App 坏了」的联动/状态缺陷**（配置会话 12 小时过期、蜂窝主上行被标成 WAN、设备选择页误报离线）。修完这三类问题后，它有能力进入同类产品第一梯队。

**评分（10 分制，主观但基于实测）**

| 维度 | 得分 | 依据 |
| :--- | :--- | :--- |
| 功能覆盖 | **8.5** | 概览/网络/无线/DHCP/防火墙/路由/诊断/蜂窝/短信/AT/设备控制/OTA 检测/远程，覆盖度接近 LuCI |
| 与路由器联动 | **7.0** | 快照/动作/配置/回滚全通；但会话过期、接口语义、带宽口径 3 处不一致 |
| UI 视觉完成度 | **7.5** | 双模 token 统一、等宽数字、卡片层级清楚；信息密度偏高，首屏结论不突出 |
| 交互与 IA | **6.5** | 四个常驻 + 条件蜂窝方向正确；「路由器」仍是 12 项配置目录，诊断/信道/设备分散 |
| 稳定性/容错 | **7.5** | 空态/降级/错误文案普遍到位；但离线误报、0.0 °C、空 AT 响应会误导 |
| 安全设计 | **8.0** | TOFU+pin、独立令牌、危险动作确认、敏感值掩码；配置会话续期是缺口 |
| 工程与可维护性 | **8.5** | 契约容忍 + 注册表扩展 + 173 测试 + 严格 pin；god file 与命名映射仍是债 |
| 竞品对标 | **7.0** | 数据深度超过多数家用路由 App；客户端管理、告警、引导、云账号体系弱于头部产品 |

**三个必须优先修的缺陷**

1. **P0 · 配置会话 12 小时后静默失效**：`config.*` 依赖 app-api 在配对时登录得到的 rpcd 会话（`config_sid_exp` 为 12 小时）。令牌刷新不会续期该会话；过期后所有保存操作弹「配置会话不可用，请重新登录路由器」，而 App 内**没有重新登录入口**，只能删除配对重来。实测：旧记录 `config_sid_exp` 已过期 77 小时；重新配对后 12 小时内保存成功。
2. **P1 · 蜂窝主上行被标成 WAN**：NL68K 的 FM350-GL 走 `eth2`（RNDIS），daemon 已给出 `net.wan.cellular=true`、`cellular.modems[0].network="eth2"`，但 App 仍用 `ifname.startsWith('wwan')` 判断，概览 Hero 因此显示 `WAN` 而不是 `主上行 · 5G SA`。代码位置：`lib/features/overview/cards.dart:49`、`lib/features/cellular/cellular_page.dart:167-172`。
3. **P1 · 设备选择页误报「离线」**：同一页面点击该设备可立即进入并显示 `Collected: just now`，说明在线探测与真实链路不一致；用户会以为路由器掉线。

---

## 1. 评测方法

- **真机链路**：模拟器与路由器同网段（`ping 192.168.1.1` 6 ms），App 通过 HTTPS + 证书 pin 直连 `quartz-app-api`（443），数据面走 daemon 快照。
- **对照基线**：每一步同时采集三类证据——模拟器截图、`uiautomator` UI 树、路由器 SSH 侧真实状态（`uci get`、`/etc/quartz-app-api/state.json`、`logread`、`ubus call`）。UI 上显示的数字必须能在路由器侧找到同源值，才算「联动通过」。
- **写面验证**：修改 `dhcp.@dnsmasq[0].cachesize` 8000→8100，走「审阅→应用→90 秒确认条」，**不点保留**，等待自动回滚，再用 `uci get` 验证回到 8000。
- **只读边界**：不重启路由器、不改网络/无线/防火墙关键配置；AT 只执行只读命令；蜂窝锁小区/锁频段未做写入。
- **竞品部分**：桌面调研（官方页面/文档/商店页/公开评测），与实测结论分开陈述。

### 1.1 路由器基线快照（节选）

| 项 | 值 |
| :--- | :--- |
| 主机 | `quartzwrt` · NLnet XiGuaPi V3 · QuartzWrt v0.2.7 (ImmortalWrt 25.12) · Linux 6.12.112 |
| 运行时间 | 8:59（评测开始时） |
| 系统 | 4C ARMv8，负载 0.95/1.00/0.94，内存 380 MB/3.84 GB，存储 371 MB/7.95 GB，温度 32.5 °C，190 进程 |
| WAN | `eth2`，`cellular: true`，static，IPv4 `10.11.100.233`，IPv6 `2408:8459:…`，下行/上行 141/79.1 Kbps |
| 蜂窝 | FM350-GL，5G SA，中国联通，RSRP -87/-89 dBm，RSRQ -11，SINR 25/26，n78，PCI 900，ARFCN 620640，TAC 7914240，Cell ID 32416137860 |
| 客户端 | 3 在线/3 活跃：Xiaomi-13 (.142)、REDMI-K80 (.211)、quartzboat (.172) |
| Bandix | 5 设备/4 在线，连接 437（TCP 296/UDP 141），DNS 24,216 |
| 服务 | Bandix 0.12.12 运行、qmodem 运行、Tailscale 1.104.1 Running（3 节点）、OpenClash 已停用 |
| 软件包 | 62 个可升级（含 base-files、dnsmasq-full、hostapd-common、ath11k/iwlwifi 固件） |

---

## 2. 联动链路与验证矩阵

### 2.1 架构回顾

```text
Flutter UI (Riverpod + go_router)
      │  HTTPS + 证书 pin（TOFU）
      ▼
quartz-app-api（rpcd exec 插件 + uhttpd 443）
      │  ├── 快照代理 ← quartz-daemon /api/v1/status（1s）
      │  ├── 动作白名单（service/packages/bandix/qmodem/tailscale/device/diagnostics）
      │  └── 配置面 config.*（rpcd session + staged uci + apply/confirm/rollback）
      ▼
OpenWrt / ImmortalWrt（uci、rpcd、qmodem、bandix、tailscale）
```

### 2.2 联动验证矩阵（真机实测）

| # | 场景 | App 操作 | 路由器侧证据 | 结果 |
| :-- | :--- | :--- | :--- | :--- |
| L1 | 手动地址配对 | 输入 `192.168.1.1` + root 密码 | `state.json` 新增设备、`config_sid_exp` +43200s | ✅ |
| L2 | 快照读取 | 概览自动刷新 | daemon `ts` 与 App `Collected` 一致；Uptime/负载/内存/温度逐项一致 | ✅ |
| L3 | 客户端列表 | 概览/上网设备 | `clients.total=3`、三条 MAC/IP/主机名一致 | ✅ |
| L4 | Bandix 流量 | 概览卡/流量明细 | `bandix.top` 累计值与占比一致（quartzboat 9.78 GB/58.7%） | ✅ |
| L5 | 蜂窝读数 | 蜂窝四页签 | 运营商/制式/PCI/ARFCN/TAC/Cell ID/RSRP/SINR 与快照一致 | ✅ |
| L6 | 邻区 | 连接→邻区信息 | `qmodem.neighborcell` 返回 NR 邻区 1 条（PCI 900） | ✅ |
| L7 | AT 调试 | 预置 `ATI` → 二次确认 → 发送 | `logread`：`fwd action=qmodem.send_at ok dur_ms=2465` | ⚠️ 执行成功但响应为空 |
| L8 | 诊断 | Ping `192.168.1.1` | 输出 4 包 0% 丢包，RTT 0.129/0.175/0.193 ms | ✅ |
| L9 | 设备控制 | 屏幕/风扇/CPU 只读 | `quartz-screen` 亮度 80%、风扇 PWM 115/255、governor performance | ✅ |
| L10 | 远程管理 | Tailscale 状态/自检 | Running、`100.117.77.124`、6/6 自检项 | ✅ |
| L11 | 配置写面 | DHCP 缓存 8000→8100 → 审阅 → 应用 | `uci get` = 8100、dnsmasq 重启 | ✅（会话新鲜时） |
| L12 | 90 秒回滚 | 不点「保留更改」 | 倒计时结束 `uci get` 回到 8000 | ✅ |
| L13 | 会话过期 | 设备闲置 >12h 后保存 | `config_sid_exp` 过期 → `data_unavailable` | ❌ P0 |
| L14 | 设备在线探测 | 设备选择页 | 页面显示「离线」，点击后即时可读 | ❌ P1 |
| L15 | 主上行语义 | 概览 Hero | daemon `wan.cellular=true`，App 显示 `WAN` | ❌ P1 |
| L16 | mDNS 发现 | 局域网发现 | 模拟器收不到 `_quartz-app._tcp`（环境限制待确认） | ⚠️ 未确认 |

---

## 3. 逐模块实测

### 3.1 设备选择与配对

**做得好的**

- 冷启动先进入「选择设备」，局域网/远程分段，已配对设备一键进入；「按地址添加」保留了旧固件/跨网段兜底。
- 配对 sheet 明确展示「证书指纹（SHA-256）」与「未验证指纹」状态（手动地址场景），并说明「配对后手机以独立令牌免密登录，可在路由器上随时吊销」——安全模型讲清楚了。
- 配对成功后直接回到概览，链路顺畅；重新配对会创建新的设备记录（旧记录保留，见问题）。

**问题**

- **离线误报（P1）**：`Current / Offline` 与「点击即进、`just now`」矛盾。在线状态应来自与进入时相同的 `info` 探测，或直接以最近一次成功快照的 `ts` 判断；现在像是另一个更短超时/不同端点的探针。
- **mDNS 列表为空（待确认）**：模拟器网络下 mDNS 组播通常不可靠，`logcat` 显示「no _quartz-app._tcp.local responders within 4s」。真机手机需复测；若真机也空，需要检查 umdns 宣告与 MulticastLock。
- **指纹展示层级**：手动地址显示「未验证指纹」，对普通用户是劝退项；应改为「首次连接，将信任此路由器」+ 展开看指纹，而不是把「未验证」当主状态。
- **重复设备记录（P2）**：多次重新配对后 `已配对设备` 出现多条同名 `Quartz App`（含未吊销旧记录），建议配对时自动吊销同机旧令牌或标记「旧记录」。

### 3.2 概览

**信息与层级**

- Hero 卡：衬线主机名 + 型号/发行版/内核 + Uptime/WAN/采集时间，信息密度合适；IPv4/IPv6 默认打码、点按展开，隐私处理到位。
- 卡片顺序：系统 → 网络 → 蜂窝 → 上网设备 → 流量明细 → 服务与核心。**问题：首屏先看到系统指标，而不是「通不通/谁在用/有没有事」**；蜂窝卡出现在系统卡之后，主上行结论被埋。
- 系统卡 7 行（负载/CPU/进程/内存/交换/存储/温度）已接近一屏上限；网络卡 6 行 + 曲线，蜂窝卡 2×2 KPI + 服务小区，信息量偏大但可读。

**联动问题**

- Hero `WAN` 标签错误（P1，见 §5.1）。
- 网络卡标题 `网络 · WAN / 在线 / eth2 · static`，但 eth2 实际是蜂窝拨号接口；应显示「主上行 · 5G SA」并保留 `eth2` 作为技术细节。
- 蜂窝卡「速率」区显示「已连接」，与拨号状态重复；可改为「拨号时长 / 本月流量」等结论性信息。

### 3.3 路由器（网络与安全）

- **拓扑卡**是本轮最亮眼的设计：Internet → WAN·eth2 → 路由器 → 局域网，按快照实时渲染，下行/上行大数字 + 曲线 + 2 分钟峰值 + 运营商/制式/主上行。**但节点仍写 `WAN · eth2`，与下方「中国联通 · 5G SA · 主上行」自相矛盾。**
- 上网设备页：主机名/IP/MAC/最近/接口，3 条真实数据；缺少「在线/离线」区分、限速/暂停上网等高频动作（Bandix 限速在应用详情里，入口深）。
- 接口页：LAN 静态地址 `192.168.1.1/24`、WAN DHCP；字段完整，但设备行 `eth0 / eth1` 对普通用户是噪音；缺少「当前地址/租期/网关」只读摘要。
- 无线页：radio0/1/2 + 每个 wireless interface 的 SSID/加密/密码/网络/隐藏/隔离/WMM，**SSID「垃圾网卡」、sae-mixed 等真实值可见**；密码字段「已设置，留空保持」符合安全习惯。缺少关联终端列表（assoclist）与信道占用可视化。
- DHCP 与 DNS：dnsmasq 全量字段（域名/本地域/强制/过滤/权威/仅本地/重绑定/展开主机名/缓存/记录查询）+ DHCP 服务器段，接近 LuCI 完整度。
- 防火墙：默认策略、SYN-flood、FullCone NAT、软件/硬件卸载、三区域（lan/wan/tailscale）+ 转发规则，**硬件卸载开关在 NL68K 上可读可写**，是差异化能力。
- 网络诊断：Ping/路由追踪/域名解析三页签，输出等宽字体 + 退出码/耗时，真机返回真实结果；**这是「手机比网页更方便」的典型场景**。
- 信道分析入口存在，但未在本次评测中触发扫描（避免影响无线）。

### 3.4 蜂窝 / 5G

- 四个内部页签（概览/连接/SIM 与短信/系统）把原来 650 行的单页拆开，**方向正确**；每页 1 个主卡 + 1 组入口，滚动长度可控。
- 概览：信号大数字 + 五段质量条 + RSRP 迷你曲线、速率双列、模组累计（注明「来自模组统计，非运营商账单」）、服务小区；信息层次清楚。
- 连接：射频参数/小区/连接三组 KV，`子载波间隔`、`双工方式`、`CQI`、`AMBR` 在 FM350 上显示 `—`，诚实不编造。
- SIM 与短信：SIM 状态/槽位 1/可切换；SIM 管理页提供槽位 1/2 切换（危险确认）；短信页未实测收发。
- 系统：厂商/版本/AT 端口/温度/连接状态 + AT 调试 + 模组维护。
- **问题**：`模组温度 0.0 °C`（FM350 不上报温度，0 被当成有效值）；`上行/下行带宽 20/20 MHz` 与 `服务小区 100/100 MHz` 矛盾（daemon `cell_info` 与 `serving_cells` 两个来源）；AT 发送成功但响应为空，UI 只显示「已完成」，用户无法判断是模组无返回还是失败。

### 3.5 应用与软件包

- 应用列表 4 条（Bandix/Qmodem/Tailscale/Openclash），状态点 + 版本/在线数；详情页有状态/核心/状态来源 + 动作（重启/停止）+ Bandix 流量与限速 + 四个二级入口。
- 软件包：可升级 62 / 已安装 / 全部 三视图，版本 diff + 大小 + 单包升级；「全部升级（62）」+「刷新软件源」+「记录」。数据真实（与路由器 `apk` 索引一致）。
- **问题**：
  - 命名不一致：应用页 `Qmodem`/`Openclash`，概览页 `QuartzModem`/`OpenClash`（`apps_page.dart` 的 `_prettyName` 只做首字母大写，未走 `cards.dart` 的 displayName 映射）。
  - 「全部升级（62）」把 base-files、dnsmasq-full、hostapd-common 等**系统级包**与固件包混在一起，一键全升对普通用户风险过高；应分组（系统组件/驱动固件/应用）并默认只选安全项。
  - 操作记录入口在页头「记录」，与软件包动作的关联弱；升级后应行内展示结果。

### 3.6 设置

- 分组清晰：系统设置·路由器（身份/远程/已配对/添加）→ 路由器系统（系统/管理权/启动项/挂载/计划任务/LED/进程）→ 设备（屏幕/风扇/CPU）→ 维护（重启/重启服务/固件/移除）→ 应用设置·本机（更新/外观/语言/关于）。
- 身份卡展示 hostname + 已配对 · 局域网 + 指纹短串 `10fca1d8 … 985d ✓`，可信感强。
- 远程管理页信息完整：Tailscale 状态/Tailnet 地址/MagicDNS/Tailnet/版本/在线节点/自检 6 项，且明确「app_pin · TOFU by App; router cannot verify」——边界诚实。
- 设备状态：屏幕（启用/亮度/主题/旋转/间隔/页面/夜间）、风扇（启用/温度/PWM/曲线/范围/回差/间隔）、CPU（governor/当前/最低/最高/可用），与 NL68K 真实硬件一致；每块「编辑」进入写面。
- 固件页：描述/发行版/版本/修订/target/OTA 源 + 更新检查；**GitHub API 速率限制导致检查失败**时错误文案清楚（「请稍后重试或配置镜像」），但用户无镜像配置入口。
- 外观：模式（跟随系统/深/浅）、不透明度 50–100、模糊 0–40、本机壁纸/默认噪点、恢复默认；预览卡实时反映。深色模式质感明显优于浅色（浅色偏「白卡 + 大蓝按钮」）。
- 语言：中文/English 即时切换；英文覆盖率高，但存在 `online` 小写、`Qmodem` 等命名不统一。

### 3.7 写面：审阅 → 应用 → 90 秒回滚（重点实测）

**流程**

1. DHCP 页把缓存 8000 改为 8100 → 页头出现「未保存」。
2. 保存 → 「审阅变更」sheet：只列变更字段与新值（8100）。
3. 继续 → 路由器 `uci get` = 8100，dnsmasq 已重启；App 顶部出现「确认应用更改 / 88 秒后自动回滚 / 进度线 / 立即回滚 / 保留更改」。
4. 不操作，倒计时归零 → 路由器回到 8000，App 刷新为 8000。
5. 重新保存时若会话过期 → toast「配置会话不可用，请重新登录路由器以启用配置功能」，路由器无任何变更。

**结论**：**回滚安全网真实有效，是本 App 最值得保留的交互之一**。但会话模型是单点故障：用户不会理解「12 小时」这件事，且失败后没有恢复入口。

**改进**

- 审阅 sheet 显示「旧值 → 新值」而非只有新值；对敏感字段显示「已修改」。
- 会话过期时提供「重新验证」按钮（输入 root 密码，仅刷新 config sid，不删除配对）。
- 应用成功后保留一条「最近一次配置」记录（时间/字段/结果），方便回溯。

---

## 4. UI / UX 评估

### 4.1 视觉

- **深色模式（Obsidian 风格）完成度高**：近黑底、1px 发丝线、等宽数字、衬线主机名、蓝色 accent 克制；卡片层级靠 surface 而非阴影，专业仪表感强。
- **浅色模式偏弱**：白卡 + 大蓝按钮 + 浅灰底，与深色气质不连续；网页端的 MiSans/玻璃/壁纸身份没有延续。
- 字号存在 12.5/13.5/10.5 等半像素值；正文最小 10.5，长文可读性一般。
- 对比度：accent `#007AFF` 在深色面板上约 3.5:1，作为 12–13px 链接色不达标（REFACTOR-DRAFT 已指出，尚未全量替换）。
- 图标为线稿 SVG，风格统一；但应用列表的盾牌/路由图标与网页端 QuartzModem 图标体系未完全同源。

### 4.2 信息架构

- **四个常驻 + 条件蜂窝**的方向正确，比「永久 5 个 tab」更适配 SKU 差异；蜂窝未装时整 tab 隐藏，深链空态有解释。
- **「路由器」tab 仍是配置目录**：网络 5 项 + 安全 1 项 + 工具 1 项，用户需要先理解「接口/无线/DHCP/静态路由」才能找到目标；高频的「谁在上网/限速/踢设备」反而在概览或应用详情里。
- **诊断/信道/进程/固件**分散在「路由器·工具」「无线」「设置·路由器系统」「设置·维护」，同一类「排障」心智被切成四块。
- **概览与各 tab 有重复**：网络卡 vs 路由器拓扑、蜂窝卡 vs 蜂窝页、客户端卡 vs 上网设备页。重复本身可接受（摘要 vs 详情），但**同一指标在不同页的单位/标签必须一致**（当前 eth2/WAN/主上行 三种叫法）。

### 4.3 交互

- Tab 切换保留状态、详情页 push、危险动作底部确认层、Toast 反馈，节奏舒服。
- 表单页「未保存」徽标 + 底部保存 + 审阅 sheet + 90s 条，是一条完整的「安全写面」链路。
- **表单控件仍是 Material 默认件**（开关、下拉、文本框圆角/描边/聚焦态与 Quartz token 不完全一致），与自绘卡片混搭。
- 长页面（接口/无线/DHCP）**没有分组锚点/吸顶标题**，滚动到中段会失去上下文。
- 缺少全局搜索/命令面板；高级用户找「某个配置项」只能逐页翻。

### 4.4 状态与容错

- 空态/降级/错误文案整体到位：蜂窝不可用三步排查、旧固件降级说明、配置错误码映射、固件检查失败原因。
- **但存在「假状态」**：0.0 °C、离线误报、AT 空响应显示「已完成」、带宽 20/20 与 100/100 并存。这类问题比缺功能更伤信任。
- 快照过期没有显式横幅（只有 `Collected 8 min ago` 这种弱提示）；建议 stale > 3×interval 时在 Hero 加黄色状态条。

### 4.5 可访问性与 i18n

- 触控目标基本 ≥48dp；状态不只靠颜色（点 + 文案），做得好。
- 英文文案覆盖完整，但 `online` 小写、`Qmodem/Openclash` 命名、部分单位空格不统一。
- 未验证 TalkBack 语义标签与动态字号（本次未做无障碍专项）。

---

## 5. 问题清单（按优先级）

> **修复状态（2026-12-14 下午优化轮）**：P0-1、P1-1、P1-2、P1-4、P2-1、P2-2、P2-8 已落地代码并真机回归，详见 §10；P1-3（带宽口径）仍在 daemon 侧、P2-3（包分组）/P2-4（重复设备）/P2-5（语言切换）/P2-6（GitHub 限流）/P2-7（关联终端）待排期。下表保留发现时原貌。

### P0（阻断核心功能，必须修）

| ID | 问题 | 证据 | 建议 |
| :-- | :--- | :--- | :--- |
| **P0-1** | 配置会话 12h 过期后无法保存，且无重新登录入口 | `state.json` 旧记录 `config_sid_exp` 过期 77h；toast「配置会话不可用」；重新配对后 12h 内成功 | app-api 增加 `config.reauth`（root 密码换新 sid）或会话保活/续期；App 在 `data_unavailable` 时弹「重新验证」而不是只 toast |

### P1（严重影响判断/信任）

| ID | 问题 | 证据 | 建议 |
| :-- | :--- | :--- | :--- |
| **P1-1** | 蜂窝主上行显示为 WAN | `cards.dart:49`、`cellular_page.dart:167`；daemon `wan.cellular=true`、`modem.network=eth2` | 模型解析 `wan.cellular` 与 `cellular.modems[].network`，统一 `uplinkKind`；Hero/拓扑/状态条同源 |
| **P1-2** | 设备选择页误报离线 | `57/58` 截图；点击后 `Collected: just now` | 在线探测与进入使用同一 `info`/快照 ts；失败降级为「未知」而不是「离线」 |
| **P1-3** | 带宽口径冲突 | 连接页 `20/20 MHz`；服务小区 `100/100 MHz` | daemon 统一 `cell_info` 与 `serving_cells`（优先 serving_cells）；App 只显示一个来源并标注 |
| **P1-4** | 模组温度 0.0 °C | 系统页/网络配置页 | 0/哨兵值归 null，显示「—」或隐藏行 |

### P2（体验/一致性）

| ID | 问题 | 建议 |
| :-- | :--- | :--- |
| P2-1 | 服务命名不一致（Qmodem/Openclash vs QuartzModem/OpenClash） | 统一 displayName 单点（i18n key），所有页面消费同一映射 |
| P2-2 | AT 响应为空却显示「已完成」 | 区分「已发送/无返回/失败」；空响应显示「模组未返回内容（可能被占用）」 |
| P2-3 | 全量升级 62 个包风险 | 分组 + 默认只选安全项 + 系统包二次确认 |
| P2-4 | 重复设备记录 | 配对时吊销同机旧令牌；列表标「旧记录」 |
| P2-5 | 语言切换后快照停滞（一次观察） | 复现并修 provider 生命周期；locale 变化后触发 refresh |
| P2-6 | GitHub API 速率限制 | 固件检查改走 `sources.quartzwrt.org` 清单或可配置镜像；失败不影响本地状态 |
| P2-7 | 无线页缺关联终端/信道占用 | 增加 assoclist 与信道分析结果页（数据已有 `iwinfo`/`wifi.scan`） |
| P2-8 | 审阅只显示新值 | 旧值 → 新值 diff；敏感字段显示「已修改」 |

### P3（打磨）

- 半像素字号、accent 对比度、浅色模式身份、英文大小写、表单控件 token 化。
- 长页面分组锚点/吸顶标题；全局搜索。
- 「全部指标」sheet 与概览折叠规则。

---

## 6. 与优秀项目的对比

> 竞品信息来自公开资料与桌面调研（2026-12-14 抓取 Google Play / App Store 页面、官方文档与公开评测；每个 App 样本 45–150 条评论）。「实测」仅指本报告第 2–3 节对 QuartzWrt App 的验证。完整调研记录见 §6.4。

### 6.1 横向对比矩阵

| 产品 | 底部导航 / 骨架 | 首屏结论优先 | 客户端管理 | 配置深度 | 蜂窝/5G | 远程方案 | 告警 | 账号/本地性 | Play / iOS |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **QuartzWrt App（实测）** | 概览/路由器/应用/(蜂窝)/设置 | ◐ 系统卡在前 | ◐ 列表+流量，缺暂停/限速 | ● 接近 LuCI | ● qmodem 全量 | ● Tailscale 内嵌 | ◐ Attention 横幅 | ● 纯本地 TOFU | 内测 |
| GL.iNet | Home/Network/Plugins/System | ◐ 状态卡无结论句 | ◐ 列表+封禁 | ◐ WAN/Wi-Fi/VPN 强，LAN 回 LuCI | ● 5G 机型 | GoodCloud/DDNS/VPN | ◐ 邮件 | 本地+可选云 | 3.2 / 3.3 |
| UniFi | 总览/客户端/Protect/Insights/设置 | ● 仪表盘 | ● DPI/历史/锁 AP | ● 接近 Web | ◐ LTE 备份 | UI 账号/Teleport | ● Alarms | 本地+云/MFA | 4.8 / 4.7 |
| ASUS Router | Home/Device/Notification/Family | ◐ 拓扑优先 | ● 限速/封禁/家长 | ● 非常全 | ● 4G/5G 共享 | ASUS DDNS/VPN | ● 通知 tab | 本地+可选账号 | 4.2 / 4.6 |
| TP-Link Deco | Overview/Clients/HomeShield/More | ●「Everything looks good.」 | ◐ 暂停/档案/优先级 | ◐ 简化 | ◐ 4G/5G 型号 | TP-Link ID | ◐ 安全报告 | 云账号 | 4.6 / 4.9 |
| Google Home | Home/Activity/Automations | ○ Wi-Fi 被埋没 | ◐ 暂停/家庭 Wi-Fi | ◐ 基础 | ○ | Google 云 | ◐ 事件 | 强云依赖 | 4.0 / 4.6 |
| eero | Home/Devices/Activity/Settings | ● 在线+设备数 | ◐ Profiles/暂停 | ○ 很浅 | ◐ 蜂窝备份 | eero 云（远程属 Plus） | ◐ 推送 | 云-only | 4.8 / 4.8 |
| 小米 WiFi | 路由/设备/工具箱 | ● 大环+实时速率 | ◐ 权限/限速/防蹭网 | ◐ 基础 | ◐ 4G 型号 | 小米云 | ◐ 防蹭网 | 云账号 | 2.9 / 4.6 CN |
| Nighthawk | 单页+抽屉+铃铛 | ● Online+四宫格 | ◐ 设备/Circle | ◐ 中等 | ◐ MR 热点 | NETGEAR 账号 | ◐ 铃铛 | 云账号 | 4.3 / 4.7 |
| Linksys | 单页+抽屉 | ● Online+设备/节点 | ◐ 优先级/暂停 | ○ 基础 | 未确认 | Linksys 云 | ◐ 基础 | 云账号 | 3.2 / 4.7 |
| **YALA（OpenWrt）** | Material 3 任务分组 | ◐ 视实现 | ● 按 MAC 限速/家长/静态 IP | ● 全量 UCI | ◐ Modem 包 | DDNS/WireGuard/Tailscale | ○ 无推送 | ● 纯本地 | 1K+ 下载 |
| **Doorman（OpenWrt）** | 设备/网络/工具箱 | ◐ | ● 审批/暂停/每设备 VPN | ● 全量 | ◐ | ● Tailscale 内置 | ● ISP 丢包/缓冲膨胀 | ● 本地优先 | 开源 |

### 6.2 关键借鉴点（带来源）

1. **首屏「一句话结论 + 4 个数字 + 1 条告警」**：Deco 的「Everything looks good.」+ 双速数字，eero 的在线圆点 + 设备数，Nighthawk 的 2×2 宫格，小米的巨大状态环。QuartzWrt 应把 Attention 前置并扩面（WAN/蜂窝/高温/包/证书），首屏回答「现在有没有问题」。
2. **客户端是主战场**：UniFi 客户端详情（信号/信道/速率 + 1H/1D/1W/1M 流量 + DPI 应用占比 + 锁 AP/封禁）、YALA 按 MAC 限速、eero Profile 暂停/就寝、Doorman「新设备默认隔离 + Approve/Block」。QuartzWrt 已有 Bandix 数据与限速 API，缺的是「列表 → 详情 → 操作条」的产品化。
3. **安装引导「结果先行」**：Deco 的「What you'll need」清单、GL.iNet 的端口插画 + «Searching Network…»、eero 的 «Success!» 成功态。QuartzWrt 的「未验证指纹」应降级为次要信息，先说「将连接到哪台设备、能做什么」。
4. **通知必须可执行**：Home Assistant 的可执行推送（通知上直接允许/拒绝/执行）、Doorman 的新设备审批、UniFi Flows 风险分级（Concerning/Suspicious/Low）。QuartzWrt v1 可先做本地通知 + 事件中心，不依赖云。
5. **远程访问产品化但不绑架本地**：GL.iNet 顶部「Local / Remote」标识、UniFi Teleport、Doorman 内置 Tailscale；反例是 eero 把远程访问放进 Plus、Linksys/Google 云登录故障导致 App 不可用。QuartzWrt 的「本地优先 + Tailscale 可选」是正确方向，应把「远程可达性」做成状态项与诊断。
6. **升级分组**：GL.iNet/ASUS 把固件升级与应用/包升级分开。QuartzWrt 的「全部升级（62）」应分组（系统组件/驱动固件/应用）并默认只选安全项。
7. **安全护栏**：YALA 的 Self-Device Guard（改防火墙/MAC 前检查手机会不会被锁死）+ 多步 UCI 失败自动 `uci revert`；Doorman 的新设备审批。QuartzWrt 已有 90s 回滚，下一步是「配置前自检 + 原子回滚 + 新设备默认隔离」。
8. **数据口径单一来源**：UniFi 同一指标只有一个 owner 与单位；QuartzWrt 的 eth2/WAN/主上行、20/100 MHz 是反例。
9. **工具箱与 LuCI 兜底**：YALA/Doorman 把包管理、日志、终端、备份/固件放进 App，但用风险标签与确认包住。QuartzWrt 的「高级」分组方向正确，需补齐「诊断中心」入口。
10. **设计密度两极分化**：UniFi 证明高密度可以好看，但需要强层级；eero/Deco 证明低密度更大众；中间态（ASUS/Nighthawk）最容易被低分。QuartzWrt 应选「低密度首屏 + 高密度详情」的分层，而不是全页等高密度卡片。

### 6.3 QuartzWrt 的差异化优势（应保留并放大）

- **真正的本地优先**：无云账号、TOFU+pin、令牌可吊销，适合隐私敏感与内网用户；对比 Linksys/Google 的云单点故障是结构性优势。
- **OpenWrt 级配置深度**：防火墙/卸载/DHCP/静态路由/启动项/挂载/计划任务/LED，手机端少见；YALA/Doorman 证明这类能力有真实受众。
- **蜂窝深度**：qmodem 的 SIM/短信/AT/邻区/锁频段/模组维护，家用路由 App 基本没有；GL.iNet 有 5G 机型但 App 深度未确认。
- **安全写面**：审阅 + 90 秒自动回滚，比多数家用 App 更严谨；YALA 也采用类似 `uci revert` 思路。
- **设备控制**：屏幕/风扇/CPU（NL68K/FNet3399 等硬件），形成「硬件+固件+App」一体化体验，竞品没有同类。

### 6.4 调研来源（节选）

- GL.iNet：[Play](https://play.google.com/store/apps/details?id=xyz.goodcloud.glinet) · [App Store](https://apps.apple.com/us/app/glinet/id1523245996) · [GoodCloud 文档](https://docs.gl-inet.com/router/en/4/interface_guide/cloud/)
- UniFi：[Play](https://play.google.com/store/apps/details?id=com.ubnt.easyunifi) · [Teleport VPN](https://help.ui.com/hc/en-us/articles/5246403561495-UniFi-Gateway-Teleport-VPN) · [MFA](https://help.ui.com/hc/en-us/articles/115012986607-Multi-Factor-Authentication-MFA)
- ASUS：[Play](https://play.google.com/store/apps/details?id=com.asus.aihome) · [App Store](https://apps.apple.com/us/app/asus-router/id1033794044)
- Deco：[Play](https://play.google.com/store/apps/details?id=com.tplink.tpm5) · [HomeShield](https://www.tp-link.com/us/homeshield/)
- Google Home：[Play](https://play.google.com/store/apps/details?id=com.google.android.apps.chromecast.app) · [Nest Wifi 帮助](https://support.google.com/googlenest/topic/9831836)
- eero：[Play](https://play.google.com/store/apps/details?id=com.eero.android) · [eero Plus](https://eero.com/eero-plus)
- 小米 WiFi：[Play](https://play.google.com/store/apps/details?id=com.xiaomi.router) · [App Store CN](https://apps.apple.com/cn/app/id859962702)
- Nighthawk：[Play](https://play.google.com/store/apps/details?id=com.netgear.netgearup)
- Linksys：[Play](https://play.google.com/store/apps/details?id=com.cisco.connect.cloud)
- OpenWrt / YALA / Doorman：[LuCI](https://github.com/openwrt/luci) · [YALA](https://github.com/nightcodex7/yala) · [Doorman](https://github.com/darsaliq00/doorman)
- Home Assistant：[Companion App](https://companion.home-assistant.io/docs/getting_started/) · [Nabu Casa](https://www.nabucasa.com/cloud/)

---

## 7. 优化建议（按投入产出排序）

### 7.1 立即（1–2 天，修信任）

1. 修 P0-1 会话续期/重新验证；在设置·身份卡增加「配置会话：有效/已过期」状态与「重新验证」按钮。
2. 修 P1-1 主上行语义（模型 + Hero + 拓扑 + 状态条同源）。
3. 修 P1-2 离线误报（统一探测）。
4. 修 P1-3/P1-4 数据口径（daemon 优先 serving_cells；温度 0 → null）。
5. 统一服务命名映射；AT 空响应文案。

### 7.2 短期（1–2 周，提结构）

1. **概览重排**：Attention → Hero（主上行）→ 快捷动作 → 网络/客户端 → 蜂窝 → 系统 → 服务；系统指标折叠进「全部指标」。
2. **网络域重构**：拓扑节点用「主上行 · 5G SA」；客户端行增加暂停/限速/详情；无线页加关联终端与信道占用。
3. **应用域**：软件包分组（系统/驱动/应用）；升级结果行内反馈；操作记录与动作关联。
4. **设置域**：会话状态、固件镜像配置、通知开关；设备控制增加写面审计记录。
5. **浅色模式**：Quartz Glass（MiSans/玻璃/壁纸）与网页端同源；accent 换 `#1F6FEB`。

### 7.3 中期（1–2 月，拉差距）

1. **告警中心**：本地通知 + 事件列表（WAN/蜂窝/温度/包/证书/登录）。
2. **客户端 360**：设备详情（历史流量、在线时段、厂商识别、限速/暂停/白名单）。
3. **配置中心**：全局搜索、变更历史、批量应用、与网页端 apply 互斥提示。
4. **远程可达性**：Tailscale 状态机 + 一键诊断 + 断线重连。
5. **可访问性与 i18n 门禁**：动态字号、TalkBack、英文文案 lint。

---

## 8. 验收清单（建议纳入下一版回归）

| # | 用例 | 期望 |
| :-- | :--- | :--- |
| A1 | 配对后闲置 12h+ 再保存配置 | 自动续期或一键重新验证，保存成功 |
| A2 | FM350/RNDIS 设备 | Hero/拓扑/状态条均显示「主上行 · 5G SA」 |
| A3 | 设备选择页 | 在线状态与进入后一致；失败显示「未知」 |
| A4 | 蜂窝连接页 | 带宽与服务小区一致；温度缺失显示「—」 |
| A5 | 应用列表/概览 | 服务名称一致（QuartzModem/OpenClash） |
| A6 | AT 发送空响应 | 显示「模组未返回内容」而非「已完成」 |
| A7 | 全量升级 | 默认不含系统包；系统包二次确认 |
| A8 | 90 秒回滚 | 不确认自动回滚；确认后落盘；均有记录 |
| A9 | 语言切换 | 快照继续刷新；英文无大小写/命名问题 |
| A10 | 浅色模式 | 与网页端同源（MiSans/玻璃/壁纸） |

---

## 9. 附录

### 9.1 证据索引

> 原始截图在 `/home/nrxboat/quartzwrt-app-eval-2026-12-14/shots/`（仓库外；含 SSID/MAC/IP/尾网地址等原始信息，**不入库**）。下列文件名对应该目录。

- 概览：`shots/03_overview_top.png`、`04b_overview_cellular.png`、`05_overview_bottom.png`
- 路由器：`06_router_top.png`、`07_router_bottom.png`、`08_router_clients.png`、`09_router_interfaces.png`、`10_router_wireless.png`、`11_router_firewall.png`、`59_wireless_iface.png`
- 诊断：`12_router_diagnostics.png`、`13_diagnostics_ping_result.png`
- 蜂窝：`14_cellular_overview.png`、`15_cellular_connection.png`、`16_cellular_sim.png`、`17_cellular_system.png`、`44_network_config.png`、`45_neighbor.png`、`46–48_at_*.png`
- 应用：`18_apps.png`、`19_packages.png`、`20_bandix_detail.png`、`49_bandix_page.png`
- 设置：`21/22_settings_*.png`、`23_settings_device.png`、`24_device_status.png`、`25_firmware.png`、`52–55_appearance/dark.png`
- 写面：`26_dhcp_page.png`、`29_review_sheet.png`、`30/32`（会话不可用）、`39_applied_bar.png`、`41_after_rollback.png`
- 设备选择：`57_picker_offline.png`、`58_devices_page.png`

### 9.2 关键命令

```sh
# 路由器快照
curl -s http://127.0.0.1:8899/api/v1/status
# 配置会话
cat /etc/quartz-app-api/state.json
# 配置回滚验证
uci get dhcp.@dnsmasq[0].cachesize
# 审计
logread | grep quartz-app-api
```

### 9.3 说明

- 截图为 debug 构建（右上角 DEBUG 条），正式版无此条。
- 部分个人标识（SSID、主机名、IPv4/IPv6）已在正文脱敏；截图保留原始信息仅用于本地评测，不建议入库。
- 竞品部分为公开资料整理；未对竞品 App 做同环境实测。

---

## 10. 优化落地轮（2026-12-14 下午）

在上午评测基础上直接修改 App 与 `quartz-app-api`，并在同一台 NL68K 上回归。

### 10.1 已落地并真机验证

| # | 优化 | 代码/改动 | 真机证据 |
| :-- | :--- | :--- | :--- |
| 1 | **主上行语义统一** | `Snapshot.uplinkKind` + `wanCellular`（`net.wan.cellular` / `wwan` / `modem.network` 三判据）；`CellularModem.network`；Hero、拓扑、网络卡、蜂窝页共用 | 概览 `Uplink · 5G SA`、网络卡 `Network · Primary uplink`、拓扑 `Primary uplink · 5G SA / eth2`；单测 5 例 |
| 2 | **温度 0 视为未上报** | `_validTemp` 增加 `v == 0` 过滤 | 蜂窝系统页 `Modem temperature —`；单测 3 例 |
| 3 | **服务命名单点** | 新增 `features/service_names.dart`；应用列表/详情/概览统一 | 应用列表 `QuartzModem` / `OpenClash`（原 `Qmodem/Openclash`）；单测 |
| 4 | **设备在线三态** | `_ProbeState.unknown` 默认 + 探测失败不再判离线；扫描中显示 Unknown | 冷启动扫描中 `Unknown` → 探测完成 `Online`，不再误报 `Offline` |
| 5 | **AT 空响应说明** | 新增 `cellularAtNoResponse` 文案 | `ATI` 返回空时显示「模组未返回内容（可能被占用，或该命令无回显）」 |
| 6 | **审阅显示旧→新** | `ConfigEdit.oldValue` + `configReviewRows` | `Cache size: 8000 → 8101` |
| 7 | **服务详情状态标签** | 新增 `appDetailStateLabel`（运行状态/State） | OpenClash 详情由「Running: Stopped」变为「State: Stopped」 |
| 8 | **配置会话自愈（P0）** | app-api r33 新增 `config.status` / `config.reauth`；App 设置页「配置会话」入口 + 写面前置检查；过期时输入 root 密码换新 sid，不删配对/不换令牌 | 手工把 `config_sid_exp` 置过期 → 设置页提示 → 重新验证成功；写面在 **写入前** 弹重新验证（此时 `uci get` 仍为 8000）→ 验证后应用 8101 → 手动回滚 8000 |

### 10.2 验证

- `flutter analyze --fatal-infos` **0 issues**；`flutter test` **183 项全过**（新增 10 项模型/命名测试）。
- `quartz-app-api` Go 全仓 `go test ./...` 通过；method surface 35。
- 路由器热部署 `quartz-app-api 0.1.0-33`（ACL 同步新增两方法）；备份 `/root/qz-app-api-r32-backup-20261214/`，状态备份 `/root/qz-app-api-state-backup-20261214.json`。
- 真机回归：主上行/温度/命名/三态/AT/审阅/会话自愈/90s 回滚全部通过。
- 首次 `config.reauth` 失败一次（原因未复现，重试即成功）；已把 `err=%v` 写入审计日志便于后续定位。
- 未提交 git、未发版；APK 为 debug 构建。

### 10.3 本轮新发现、仍未做

| 项 | 说明 | 建议 |
| :--- | :--- | :--- |
| **WAN 接口页与实际上行不一致（P2）** | 「接口」页 WAN 显示 `eth1 · DHCP`，而实际主上行是 `eth2 · static`（蜂窝 RNDIS） | 页头加「当前主上行：eth2 · 5G SA」只读提示；或将 `wan` 配置与活动上行分开展示 |
| 软件包分组 | 「全部升级（62）」仍混入 base-files/dnsmasq 等系统包 | 按 design-draft §4.5 分组；本轮未改 |
| 应用更新缓存 | 页面显示 latest v0.10.1（本地 0.11.0 更新），GitHub 缓存未刷新 | 失败/缓存态给「强制刷新」；或改走 OTA 清单 |
| mDNS 发现 | 模拟器仍无 `_quartz-app._tcp` 响应 | 真机手机复测；必要时检查 umdns/MulticastLock |
| 浅色 Quartz Glass / 通知中心 / 设备详情动作 | 设计与原型已覆盖 | 按 M2–M4 排期 |

---

## 11. WiFi 配置页专项评测（2026-12-16）

> 触发：用户反馈「多个 radio 放同一个页面太长、界面不够简洁美观、配置复杂」。
> 证据：2026-12-16 模拟器复现截图（仓库外 `shots/wifi_20261216_top.png` / `wifi_20261216_bottom.png`）+ 真机 `uci show wireless` / `iwinfo` + App 源码（`lib/features/router/wireless_page.dart`、`config_common.dart`、app-api `uciconf/registry.go`）。配套设计见 `QuartzWrt-App-优化设计草稿-2026-12-14.md` §12，原型见 `原型/…可交互原型.html` 的「网络 → 无线」流程。

### 11.1 现状

**真机拓扑（NL68K，3 radio / 3 SSID）**

| radio | 硬件 / phy | 频段 | 配置信道 / 频宽 | 绑定 iface | SSID 数 | 备注 |
| :-- | :--- | :--- | :--- | :--- | :--- | :--- |
| `radio0` | Qualcomm QCNFA765（phy2） | 5 GHz | 36 / HE80 | `default_radio0` | 1 | 5 GHz 扩展 |
| `radio1` | MediaTek MT7916（phy0） | 2.4 GHz | 1 / HE40 | `default_radio1` | 1 | 2.4 GHz |
| `radio2` | MediaTek MT7916（phy1） | 5 GHz | 36 / HE160 | `default_radio2` | 1 | 5 GHz 主 |

- 3 个 SSID 均为 `sae-mixed`、绑定 `lan`、各自 1 个；两个 5 GHz radio **同用信道 36**（HE160 覆盖 36–64，HE80 覆盖 36–48，互相重叠）。
- 页面现状：1 个长 `ListView`：顶部整张「信道分析」卡 + **6 个完整表单卡**（先 3 个 radio、后 3 个 iface，均按 section id 字母序）+ **6 个「保存」按钮**；radio 卡 8 项字段、iface 卡 9 项字段，全部平铺；没有任何运行时状态（硬件、实际信道/频宽、发射功率、关联终端数）。
- 源码事实：`wireless_page.dart` 用 `_ordered` 先把设备/接口排序后逐个渲染 `ConfigGroupEditor`；每个 `ConfigGroupEditor` 自带一个保存按钮；`_isIface()` 靠 `ssid/encryption/mode/network` 键名猜测类型，未读取 iface 的 `device` 字段，因此无法把 SSID 挂到对应 radio 下。

### 11.2 问题清单

| ID | 级别 | 问题 | 证据 | 建议 |
| :--- | :--- | :--- | :--- | :--- |
| **W-P1-1** | P1 | **6 张表单同页、6 个保存按钮**：一屏只能看 1 张卡，找「某个 SSID / 某个频段」要滚很长；每张卡各自保存，容易只改一半 | 截图 top/bottom；`wireless_page.dart:83-108`、`config_common.dart:615-650` | 一级页只列 3 个频段摘要；频段详情再拆 SSID 列表与基本/高级；全局单一保存条 |
| **W-P1-2** | P1 | **radio 与 SSID 的归属关系不可见**：页面先列 `radio0/1/2`，再列 `default_radio0/1/2`，用户看不出哪个 SSID 在哪个频段；技术 id 直接当标题 | 截图；`_ordered` 排序 | 以 `iface.device` 归组；一级标题用「2.4 GHz / 5 GHz 主 / 5 GHz 扩展」，`radio0`/`default_radio0` 收进技术信息 |
| **W-P1-3** | P1 | **把会配坏或硬件不支持的选项暴露出来**：加密列表含 `wpa/wpa2/wpa-mixed`（企业级，需 RADIUS 字段，App 未提供）；`mode` 含 STA/Mesh/Ad-Hoc/Monitor（缺必需字段）；`band` 可随意改（固定频段 radio 改了会失效）；信道是自由文本、频宽 11 个 htmode 跨频段不筛选 | `registry.go:80-81,134-156`；`wireless_page.dart:180-290` | 移动端只提供 AP 模式；加密只保留个人版/开放；频段只读；信道/频宽用按频段与地区约束的选择器；其余收进「网页端高级」 |
| **W-P1-4** | P1 | **中文 SSID 写入会被后端拒绝**：页面能显示中文 SSID，但 app-api `reSSID = ^[\x20-\x7e]{1,32}$` 仅允许 ASCII；用户改成中文 SSID 保存时报 `bad_request` | `registry.go:68`；真机现网 SSID 即含中文 | 后端改为「UTF-8 且字节数 ≤32」；App 输入框同步提示字节数与实时校验 |
| **W-P2-1** | P2 | **术语是 UCI 原值**：`sae-mixed`、`5g`、`HE80`、`CN`、`0`、`lan`、`WMM`、`cell_density` 直接展示；用户不知道哪个更安全、哪个更快、WMM/小区密度要不要动 | 截图；`wireless_page.dart:163-290` | 见 §12.4 术语映射：WPA2/WPA3 混合、20/40/80/160 MHz、中国（CN）、默认/低/中/高 等，并配一句解释 |
| **W-P2-2** | P2 | **高级字段与基础字段同权重**：radio 的 `txpower/country/cell_density/distance`、iface 的 `hidden/isolate/wmm/network` 全部平铺，没有「高级」折叠，普通用户被吓到，高手也难扫读 | 截图；字段定义 `wireless_page.dart:170-290` | 基础只留：启用、信道、频宽（radio）；SSID、加密、密码、启用（iface）；其余折叠进「高级设置」并给出适用场景 |
| **W-P2-3** | P2 | **没有运行时状态**：页面只有 UCI 配置，不显示硬件型号、实际运行信道/频宽、当前发射功率、关联终端数；`radio0` 与 `radio2` 同信道也不提示 | 真机 `iwinfo` 有 phy/hardware/channel/txpower；页面无；`wireless_page.dart:73-109` | 新增 `wifi.status`（或 daemon 快照 `wireless` 节），列表/详情展示运行状态 + 关联终端数；信道选择器标注冲突 |
| **W-P2-4** | P2 | **信道冲突无提示**：真机两个 5 GHz radio 均为信道 36；页面不告知、不推荐可错开的信道 | `uci show wireless`（radio0/radio2 均 36） | 一级页黄色横幅「5 GHz 信道冲突」；信道选择器标「与 5 GHz 扩展冲突」并移除该信道「推荐」标记 |
| **W-P2-5** | P2 | **没有多 SSID / 访客网络能力**：每 radio 只能看到已有 1 个 SSID，无「添加访客/IoT 网络」、无删除；不能同一 SSID 跨 2.4/5G 同步 | `wireless_page.dart` 仅渲染现有 section；app-api 无 `config.add wifi-iface` 的 UI | 设计预留「添加网络」入口；需 app-api `config.add` 支持 `wifi-iface` 与 `key` 脱敏回传；跨频段同步作为快捷动作 |
| **W-P2-6** | P2 | **危险影响文案不具体**：改 SSID / 密码 / 信道 / 关闭频段都会断开无线，页面只有通用危险确认；没有提醒「手机若走 Wi-Fi 管理会暂时失联，等待自动回滚」 | `config_common.dart:591-612`、`applyConfigEdits` 通用文案 | 保存前审阅层逐项影响说明 + 专用提示；90 秒回滚保留，文案改为「未确认自动恢复原无线设置」 |
| **W-P3-1** | P3 | **视觉层级弱**：6 张同质卡片、无频段徽标/图标区分、保存按钮重复且禁用态仍显眼；「信道分析」整张卡占顶部，和配置混在一起 | 截图 | 频段徽标（2.4G 绿 / 5G 蓝）、摘要行、单一主操作条；信道分析移到页头文字动作或工具区 |

### 11.3 竞品调研（2026-12-16）

> 方式：官方帮助文档、App Store / Google Play 页面与截图、公开源码。未覆盖的 App 细节标「未确认」；以 Web 管理页为依据处另行注明。竞品未在本环境逐一实测。

**关键结论**

1. **消费级产品把「安全 + 极简」放在首屏**：eero、Google Home、Deco、Nighthawk 的 WiFi 首屏都不铺信道、频宽、功率、国家码；基础只保留 SSID / 密码 / 安全模式 / 访客 / 分享。只有 LuCI、YALA 这类极客工具保留完整的 UCI/射频级控制。
2. **首页不承担配置表单**：eero/Google 首页是网络状态与设备；GL.iNet App 用 `5GHz Wi-Fi` / `2.4GHz Wi-Fi` 卡片直达；Nighthawk 首页磁贴直接显示当前 SSID；YALA 用 `2 Radios · 5 SSIDs` 概览 + radio 卡片。
3. **防失联体验分层**：LuCI 提供完整的 `Save & Apply` 90 秒倒计时 + 超时自动回滚 + 连通性变更警告；YALA 有「修改当前连接 SSID 会断开」二次确认、安全降级警告、禁用活跃 radio 确认，以及 staged changes banner（`Revert Changes Now` / `Confirm & Keep`）；Doorman 把后果写成行内副文案（「Devices must reconnect with the new password」）。消费级产品多为改密前警告（eero/Google Home），回滚机制少见。
4. **多 radio OpenWrt 的机会点**：把「逻辑 SSID」与「射频 Radio」分开建模；用 SSID × 频段矩阵避免重复 5G SSID；检测两个 5G radio 的同频/邻频/频宽重叠；把应用变更做成可回滚事务。

**与 WiFi 页直接相关的产品细节**

| 产品 | 无线信息架构 | 基础 / 高级 | 术语与控件 | 多频段 / 访客 | 防失联 / 回滚 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **GL.iNet** | Web `Wireless` 按网络类型 `MLO / Main / Guest / IoT` 组织，每网络再按 6/5/2.4 GHz 设置；App 首页按 radio 卡片（`5GHz Wi-Fi` / `2.4GHz Wi-Fi`，副标题当前 SSID） | 每频段字段含 SSID / 安全 / 密码 / randomized BSSID / TX power / bandwidth / channel；官方文档未描述基础/高级折叠（推断 Web 是较多字段表单）；访客/IoT 只有 SSID/安全/密码/BSSID | 官方教程建议发射功率保持默认/自动；MLO 要求至少两个频段，6 GHz 只能 WPA3-SAE | Main/Guest/IoT/MLO 独立；访客与 IoT 默认关闭所有频段，按需 Add 并选择频段 | 文档只描述 `Apply`，未见倒计时回滚（未确认） |
| **UniFi Network** | Settings > WiFi，以 SSID 列表为主；射频/信道优化另放；客户端详情展示实际信道/频宽/信号 | 基础：`Network Name (SSID)`、`Password`、`Broadcasting APs (All/Specific/Groups)`；`Advanced WiFi Settings` 按连接/频段/可见性/漫游/性能/安全/调度分组 | 默认 `WPA2/3 Personal`；默认开启 Band Steering / BSS Transition；支持 WPA3 only、OWE、PMF、802.11r 等专家项 | 一条 SSID 可广播到多个 AP/频段；`Channel AI` 自动推荐信道（改信道不动频宽/功率）；DFS 1–10 分钟雷达检测 | 官方文章未描述 SSID 修改回滚（未确认） |
| **ASUS Router** | `Settings` 长列表 > `WiFi`；访客网络、QR 分享为独立功能 | 子页逐字段未确认 | 未确认 | 已确认：`Wireless settings`、`Guest network`、`Share WiFi with QR code` | 未确认 |
| **TP-Link Deco** | `More > Wi-Fi Settings`；Wi-Fi 7 机型在 `2.4G & 5G Wireless Network > Advanced` 中按频段改信道/频宽 | 基础：名称、密码、安全、隐藏网络、`Share Wi-Fi` 二维码、保存；高级才有 Band 与每频段信道/频宽；功率/国家码未暴露 | `Security` 提供 WPA2/WPA/WPA2/WPA3/None；访客可选 2.4/5/6 GHz、时长（1h/4h/24h/一直）、带宽限制、本地访问、无设备 10 分钟自动关闭 | 主网络可合并名称；访客网络独立 | FAQ 未见回滚说明；隐藏 SSID 提示 WPS 不可用 |
| **eero** | 首页 `Online` + 节点/设备数；WiFi 配置在 `Settings > Wifi name & password` | 极简：单 SSID 强制 2.4/5/6 GHz 共用；高级项不暴露信道/频宽/功率；`Advanced networking` 是 DHCP/DNS 等 | 无安全模式选择；访客网络独立，可清空密码但二次确认 | 唯一频段控制是临时兼容模式（暂停 5/6 GHz，倒计时自动恢复，可提前取消；官方两处说明 10 分钟/30 分钟不一致） | 改密前明确提示需手动重连；未见回滚 |
| **Google Home / Nest** | `Home > Wifi > Network settings`；改名称/密码/访客各自独立入口 | 基础：名称、密码、访客、WPA3 开关；高级网络与 `Advanced networking` 分开 | 安全只暴露 `WPA3 transition mode`（说明兼容 WPA2 + 开机/断连警告）；名称 1–31 字符、密码 8–63 位字母数字不能有空格 | 访客网络独立，可分享/隐藏；不开放信道/频宽/功率；仅美国区有 160 MHz UNII-4 高级开关 | 改密前提示所有设备断开；无回滚 |
| **小米 WiFi / Xiaomi Home** | 旧 App：状态页 → 工具箱 → WiFi 设置；Xiaomi Home：路由器页下 Wi-Fi settings | MLO 开关、双频/多频组合模式；IoT 专用网络、访客网；信道/频宽布局未确认 | 支持 WPA-PSK/WPA2-PSK/WPA3-SAE；混合模式文案未确认 | 访客网独立 SSID、隔离、时长与带宽限制；IoT 专用网络可广播 2.4+5 GHz 并可同步 Mesh | 未确认 |
| **NETGEAR Nighthawk** | 首页磁贴 `WiFi Settings` 显示当前 SSID；下钻先列网络再选一个改名称/密码 | App 只覆盖名称/密码/保存；信道/功率等留在 Web UI（多型号） | App 文档未暴露安全协议/信道控件 | 访客 WiFi 独立磁贴：选 2.4/5 GHz、开启、SSID、密码、可选时段与 QR | 文档无警告/回滚 |
| **OpenWrt LuCI** | `Wireless Overview` 是 **radio → 该 radio 下所有 SSID** 树；radio 与 SSID 编辑分开 | SSID 编辑 Tab：General Setup / Wireless Security / MAC-Filter / Advanced Settings / WLAN Roaming；radio：General（信道/频宽/最大发射功率/国家码/Exclude DFS）、Advanced（cell density/distance/frag/rts/beacon/DTIM/isolate） | 原始枚举/单位：`WPA2-PSK/WPA3-SAE Mixed Mode`、`20 dBm (100 mW)`、`driver default`、国家码 `CN/US`；信道列表随国家/频段/频宽变化并提示 Indoor Only；DFS 需 1–10 分钟 | 原生多 SSID/多 radio/多 AP；无业务化引导 | **完整参照**：`Save & Apply` 90 秒确认倒计时，期间不可达自动回滚并提示；`Apply unchecked`；改 IP 等前弹 Connectivity change 警告 |
| **YALA** | `Wireless Overview`（`2 Radios · 5 SSIDs`）+ `Guest Networks` / `Access Control` 快捷入口；radio 卡片显示 `ACTIVE`、频段/信道/SSID 数 | 单 SSID 编辑仍是长表单（PMF/DTIM/GTK Rekey/802.11r 等大量 UCI 字段）；有安全降级警告、改当前 SSID 断开警告、禁用活跃 radio 确认 | 原始标签（`WPA3-SAE`、`MASTER`、`TX Power 29 dBm`、`Country PA`）直接展示——技术真实但认知负担高 | 多 radio、多 SSID、主/访客分组、客户端计数；访问控制独立 | 有 staged changes banner：`Confirm & Keep` / `Revert Changes Now`；WiFi 修改的完整自动回滚范围未逐条确认 |
| **Doorman** | 首屏 `WiFi doctor`（信号/最安静信道），然后当前 SSID 卡片（On 开关、Change name、Change password、Hidden、Share with QR），再访客网络，最后 `Radios` | 基础卡只有名称/密码/隐藏/QR；射频在页面下方：channel（auto、2.4G 1–13、5G 36/40/44/48/149/153/157/161/165）与 width（20/40/80/160）、Radio on、Restart WiFi；无功率/国家码 | 行内副文案：「Devices must reconnect with the new password」「Doesn't show up in WiFi lists」「internet only, no access to your devices」 | `One WiFi name for 2.4 and 5 GHz` 显式开关，带漫游解释与旧客户端迁移警告；访客网络独立 | 行内后果说明 + 确认弹窗；未见 90 秒全局自动回滚（未确认） |

**对 QuartzWrt 的直接启示**

- 一级页只做「无线概览 + 频段卡片」（参考 GL.iNet App、YALA `2 Radios · 5 SSIDs`）；配置在频段/SSID 详情，不在首屏铺表单。
- **把逻辑 SSID 与 radio 拆成两个模型**：SSID 记录名称/密码/安全/频段成员关系；信道/频宽/功率/国家归 radio。当前 1:1 场景可先在 radio 详情里列 SSID，多 SSID/访客网络阶段改用 SSID × 频段矩阵（主/访客/IoT 分组）。
- 基础/高级分层：基础 3–5 项（SSID、密码、安全、启用、频段）；高级区按主题折叠（射频：信道/频宽/功率/国家/DFS；网络：隔离/WMM/绑定；安全：WPA 模式/PMF；专家：raw id）；参考 UniFi `Advanced WiFi Settings` 与 Doorman 的克制暴露。
- 术语面向结果：像 Google 的 `WPA3 transition mode` 一样解释「兼容新旧设备」并标出「会重启/断连」；不要给 UCI 原值。密码规则与影响前置（eero/Google/Doorman）。
- 信道/频宽控件带约束：自动优先；2.4G 推荐 1/6/11；5G 区分非 DFS/DFS 并标注雷达检测 1–10 分钟；显示「当前生效值」；检测两个 5G radio 同频/邻频/频宽重叠（LuCI 的 Exclude DFS / UniFi Channel AI 思路）。
- 安全与事务：沿用并产品化 90 秒 apply/confirm/rollback（LuCI 机制），补无线专用断开警告与 YALA 式「改当前连接/禁用活跃 radio」确认；有未保存改动用 staged banner，不每卡保存。
- 访客/IoT 作为独立网络类型（GL.iNet Main/Guest/IoT、Deco 时长/带宽/自动关闭、小米 IoT 专用网络）；下一阶段加 `config.add/delete wifi-iface` 与 SSID × 频段矩阵。
- 文本/分享：密码显示/隐藏、生成、复制、二维码（Deco/eero/Google/Doorman），主网络与访客分开分享。

> 对比矩阵与完整来源见 §11.6；UI/API 方案见设计草稿 §12。

### 11.4 优化方向（详见设计草稿 §12）

1. **无线一级页**：健康摘要（N 个频段 / N 个网络 / N 台设备）+ 冲突横幅 + 3 张频段卡（2.4 GHz、5 GHz 主、5 GHz 扩展）；点卡进详情。
2. **频段详情**：频段头（硬件/运行状态/当前信道/频宽/连接设备）+ 该频段下的 SSID 列表 + 基础设置（启用、信道、频宽）+ 折叠高级（发射功率、国家、小区密度、距离、技术信息）。
3. **SSID 编辑**：名称、安全性、密码、启用 + 折叠高级（隐藏 SSID、客户端隔离、WMM、绑定网络/模式只读）；保存走统一审阅。
4. **控件**：信道选择器按频段列出自动/推荐/DFS/冲突；频宽选择器按频段列出 20/40/80/160 并带推荐与代价说明；安全性与功率等用文字化选项；密码显示规则与生成入口（后续）。
5. **写面**：整页单一底部操作条，审阅层列「旧 → 新」+ 无线断开提示，沿用 90 秒回滚。
6. **接口**：`wifi.status`（或快照 `wireless` 节）；`config.read` 增加 `device` 归属；放宽 SSID 至 UTF-8 ≤32 字节；收紧 band/channel/htmode 校验；后续支持「添加/删除 SSID」与跨频段同步。
7. **长期模型（W-M3）**：逻辑 SSID（主/访客/IoT）与 radio 分离，SSID × 频段矩阵；W-M1 先按 radio 详情列出现有 SSID（真机 1:1 场景足够）。

### 11.5 验收清单（WiFi 专项）

| # | 用例 | 期望 |
| :-- | :--- | :--- |
| W1 | 打开无线页 | 首屏仅 3 个频段摘要 + 状态/冲突；不再出现 6 张全表单 |
| W2 | 频段卡 | 显示频段、角色/硬件、SSID 数、信道/频宽、状态、连接设备数 |
| W3 | 进入 5 GHz 主频段 | 显示 SSID 列表与基础 3 项；高级默认折叠 |
| W4 | 修改信道/频宽 | 选择器含推荐/DFS/冲突提示；已冲突信道不标推荐 |
| W5 | 修改 SSID/加密/密码 | 术语为用户语言；中文 SSID 可保存；密码 <8 位被拦 |
| W6 | 保存流程 | 单一底部保存；审阅显示旧→新；应用后 90 秒倒计时；不确认自动回滚 |
| W7 | 不改任何字段 | 保存不可点；点频段不出现多余保存按钮 |
| W8 | 老固件无 `wifi.status` | 页面仍可用（配置值回退），不白屏/不报错 |
| W9 | 关闭频段/网络 | 明确影响说明；回滚后状态恢复 |
| W10 | 双 5 GHz 同信道 | 一级页显示冲突横幅，可一键跳到冲突频段 |

### 11.6 竞品对比矩阵与来源

| 产品 | 一级组织 | 高级 / 射频字段 | 多 SSID / 多频段 | 防失联 / 回滚 | 最值得借鉴 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **GL.iNet** | Web：网络类型 Main/Guest/IoT/MLO → 频段；App 首页：5GHz/2.4GHz radio 卡片（副标题当前 SSID） | 每频段可设 SSID/安全/密码/BSSID 随机/TX power/bandwidth/channel；无明确基础/高级折叠（Web 依据） | 主/访客/IoT/MLO 独立；访客/IoT 默认关闭全部频段，按需 Add 后选频段；MLO 需至少两个频段 | 文档只写 `Apply`，无倒计时回滚说明（未确认） | radio 卡片入口；网络类型分主/访客/IoT |
| **UniFi** | Settings > WiFi 的 SSID 列表；射频/客户端另域 | 基础：SSID、密码、广播 AP（All/Specific/Groups）；Advanced 按连接/频段/可见性/漫游/性能/安全/调度分组 | 单 SSID 广播到多 AP/频段；Band Steering/MLO；`Channel AI` 只改信道不改频宽/功率；DFS 1–10 分钟 | 未描述 SSID 修改回滚（未确认） | 基础极简 + 高级分组；默认值成熟；客户端页显示实际信道/频宽 |
| **ASUS Router** | Settings 长列表 > WiFi（带搜索）；访客网络/二维码独立 | 子页逐字段未确认 | 已确认访客网络 + QR；多频细节未确认 | 未确认 | 高频入口不要深埋在长设置列表；访客 QR 分享 |
| **TP-Link Deco** | `More > Wi-Fi Settings`；Wi-Fi 7 机型在 2.4G/5G Advanced 里分频段改信道/频宽 | 基础：名称/密码/安全/隐藏/分享/保存；功率、国家码未暴露 | 主网络可合并名称；访客网独立：频段/时长/带宽限制/本地访问/无设备 10 分钟自动关 | FAQ 未见回滚；隐藏 SSID 提示 WPS 不可用 | 主 WiFi 极简；访客时长/自动关闭；信道下钻到频段页 |
| **eero** | 首页状态+节点/设备；WiFi 在 `Settings > Wifi name & password` | 只暴露 SSID/密码/访客；无信道/频宽/功率/国家码；单 SSID 强制 2.4/5/6 共用 | 访客网络独立；临时 2.4G-only 兼容模式（暂停 5/6G，倒计时恢复） | 改密前说明需手动重连；无回滚 | 临时的单频兼容模式；后果前置文案 |
| **Google Home / Nest** | `Home > Wifi > Network settings`，名称/密码/访客分入口 | 只暴露 `WPA3 transition mode`（带重启/断连警告）；美国区 160MHz 高级开关；不开放信道/功率 | 访客网络独立；单 SSID | 改密提示所有设备断开；无回滚 | 安全选项用结果解释 + 明确断连警告；名称/密码规则前置 |
| **小米 WiFi / Xiaomi Home** | 旧 App：状态页 → 工具箱 → WiFi 设置；Xiaomi Home 路由器页 | MLO 开关、双频/多频组合；IoT 专用网络；具体信道/频宽布局未确认 | 访客网时长/带宽限制；IoT 专用网独立 2.4+5G SSID | 未确认 | IoT 专用网络作为一级类型；访客时长/限速 |
| **NETGEAR Nighthawk** | 首页磁贴 `WiFi Settings` 显示当前 SSID；先网络列表再详情 | App 仅名称/密码/保存；信道/功率留 Web UI | 访客 WiFi 独立磁贴：选频段、时段、QR | 文档无警告/回滚 | 磁贴显示当前 SSID；多个 SSID 先列表再详情 |
| **OpenWrt LuCI** | `Wireless Overview`：radio → SSID 树；radio 与 SSID 编辑分开 | 全量 UCI 字段按 Tab：General / Wireless Security / MAC-Filter / Advanced / WLAN Roaming；原始 `dBm (mW)`、国家码、DFS、cell density、distance、frag/rts、DTIM | 原生多 SSID/多 radio/多 AP；无业务化引导 | **90 秒 `Save & Apply` 倒计时 + 不可达自动回滚 + `Apply unchecked` + Connectivity change 警告** | 90s 事务可完全复用；radio→SSID 从属关系；当前生效值 vs 待应用值 |
| **YALA** | `Wireless Overview` 计数（`2 Radios · 5 SSIDs`）+ radio 卡片（ACTIVE、信道、SSID 数）+ 主/访客分组 | 单 SSID 长表单含 PMF/DTIM/802.11r 等；原始 `WPA3-SAE`/`MASTER`/TX Power 标签 | 多 radio/多 SSID/主访客分组/客户端计数 | 改当前 SSID 断开警告、安全降级警告、禁用活跃 radio 确认、staged changes（`Confirm & Keep` / `Revert Changes Now`） | 概览计数与 radio 卡片；staged changes banner；自断连确认 |
| **Doorman** | WiFi doctor + SSID 卡片 + 访客 + Radios | SSID 卡仅名称/密码/隐藏/QR；Radios 下 channel（auto/1–13/36…165）与 width（20–160）、Radio on、Restart | 「One WiFi name for 2.4 and 5 GHz」开关 + 迁移说明；访客独立 | 行内后果文案 + 确认弹窗；未见全局回滚（未确认） | 行内后果文案；射频字段下移到页面底部；只保留信道/频宽 |
| **QuartzWrt（现状）** | 单个长页：3 radio + 3 iface 共 6 张表单 | 全部字段平铺；无基础/高级；6 个保存按钮；无运行时状态 | 仅现有 SSID，无访客/IoT/添加 | 90 秒回滚已有（通用危险确认文案） | 要改成：频段列表 → 详情 → SSID 编辑；基础 + 折叠高级；状态同屏 |
| **QuartzWrt（目标）** | 3 频段摘要 + 冲突横幅 → 频段详情 → SSID 编辑；后续 SSID × 频段矩阵 | 基础 3 项 + 折叠高级 + 技术信息；选项按频段约束；术语语言化 | 现有 1:1 先落地；W-M3 加访客/IoT/跨频段同步 | 单一保存条 + 审阅旧→新 + 无线专用影响说明 + 90 秒回滚 | 目标：消费级首屏 + OpenWrt 高级可玩性 + 可回滚事务 |

**来源（2026-12-16 查阅）**

- GL.iNet：[Wireless 文档](https://docs.gl-inet.com/router/en/4/interface_guide/wireless/) · [App Store](https://apps.apple.com/us/app/glinet/id1523245996) · [GoodCloud](https://docs.gl-inet.com/router/en/4/interface_guide/cloud/)
- Ubiquiti UniFi：[WiFi SSID & AP Settings Overview](https://help.ui.com/hc/en-us/articles/32065480092951-UniFi-WiFi-SSID-and-AP-Settings-Overview) · [Creating UniFi WiFi SSIDs](https://help.ui.com/hc/en-us/articles/26136823938583-Creating-UniFi-WiFi-SSIDs) · [Channel AI](https://help.ui.com/hc/en-us/articles/37367741854743-UniFi-Channel-AI-and-Automated-WiFi-Optimization) · [DFS Channels](https://help.ui.com/hc/en-us/articles/15510834696599-DFS-Channels) · [App Store](https://apps.apple.com/us/app/unifi/id1057750338)
- ASUS Router：[App Store](https://apps.apple.com/us/app/asus-router/id1033794044)
- TP-Link Deco：[Wi-Fi Settings FAQ](https://www.tp-link.com/us/support/faq/1591/) · [Change Channel and Width](https://www.tp-link.com/us/support/faq/4407/) · [Guest Network FAQ](https://www.tp-link.com/us/support/faq/1460/)
- eero：[2.4/5/6 GHz 说明](https://eero.com/support/articles/can-i-set-my-eeros-to-use-the-2-4-5-or-6-ghz-frequency) · [临时隐藏 5/6GHz](https://eero.com/support/articles/how-do-i-temporarily-hide-the-5-and-6-ghz-bands) · [View or change password](https://eero.com/support/articles/how-do-i-view-or-change-my-network-password) · [Guest network](https://eero.com/support/articles/how-do-i-share-my-eero-network-with-guests)
- Google Home / Nest：[Change Wi-Fi name](https://support.google.com/googlehome/answer/6263617?hl=en) · [Security features](https://support.google.com/googlehome/answer/6309220?hl=en) · [Change Wi-Fi password](https://support.google.com/googlehome/answer/6273434?hl=en) · [160 MHz UNII-4](https://support.google.com/googlehome/answer/12495633?hl=en) · [Guest Network](https://support.google.com/googlehome/answer/6327302?hl=en)
- 小米 WiFi：[App Store CN](https://apps.apple.com/cn/app/id859962702) · [MLO FAQ](https://www.mi.com/global/support/faq/details/KA-548537/) · [Dedicated network FAQ](https://www.mi.com/global/support/faq/details/KA-515644/) · [Guest Wi-Fi FAQ](https://www.mi.com/global/support/faq/details/KA-501972/) · [Encryption FAQ](https://www.mi.com/global/support/faq/details/KA-501946/)
- NETGEAR Nighthawk：[App Store](https://apps.apple.com/us/app/netgear-nighthawk-wifi-app/id1124666597) · [KB 000060891](https://kb.netgear.com/000060891/How-do-I-change-my-WiFi-network-name-and-password-using-the-Nighthawk-app) · [KB 000061418（访客 WiFi）](https://kb.netgear.com/000061418/How-do-I-set-up-guest-WiFi-using-the-Nighthawk-app)
- OpenWrt LuCI：[wireless.js](https://github.com/openwrt/luci/blob/master/modules/luci-mod-network/htdocs/luci-static/resources/view/network/wireless.js) · [ui.js（90s apply/rollback）](https://github.com/openwrt/luci/blob/master/modules/luci-base/htdocs/luci-static/resources/ui.js)
- YALA：[GitHub](https://github.com/nightcodex7/yala) · [edit_ssid_dialog.dart](https://github.com/nightcodex7/yala/blob/main/lib/modules/wireless_management/widgets/edit_ssid_dialog.dart) · [wireless_rollback_banner.dart](https://github.com/nightcodex7/yala/blob/main/lib/modules/wireless_management/widgets/wireless_rollback_banner.dart)
- Doorman：[GitHub](https://github.com/darsaliq00/doorman) · [WifiPage.kt](https://github.com/darsaliq00/doorman/blob/main/android/app/src/main/java/com/msinfotech/doorman/WifiPage.kt)

**证据边界**：ASUS WiFi 子页逐字段、Xiaomi 信道/频宽控件、eero 临时 2.4G 模式时长官方口径不一致（10 分钟/30 分钟），均标「未确认」；GL.iNet/Deco 的部分文档描述的是 Web 管理页或特定型号，不作为 App 同等事实；YALA 的自动回滚覆盖范围未逐条确认，仅将确认弹窗与 staged banner 作为已核实事实。

**反模式（来自调研，供设计对照）**

- 一次展开全部 UCI 字段（LuCI 的 distance/frag/rts/cell density/DTIM/802.11r）；原始键名/驱动名外露（YALA 的 `wifi2g_titanic (phy0-ap0)`、`MASTER`、`PA`）；把安全模式做成协议缩写考试；每张卡独立保存与全局 Apply 并存；没有当前生效值/客户端数；不保护「改自己正在用的连接」；两个 5G radio 同频/邻频无提示；无文字小图标堆叠（编辑/QR/删除相邻）。当前 QuartzWrt 页面命中其中第 1、2、4、5、7 条。

---

## 12. 其余功能专项调研（2026-12-16）

> 范围：蜂窝 / 5G、应用与软件包、诊断 / 信道分析、设备控制 / 固件 / 远程、首次连接 / 配对。
> 证据：2026-12-16 模拟器复现（仓库外 `shots/deep2_*.png`）、App 源码、app-api / daemon 源码、真机 `uci` / `iwinfo` / `ubus`。竞品调研摘要见 §12.5，完整来源见 §12.6；对应设计草稿见 `…优化设计草稿-2026-12-14.md` §13。
> 原型：`原型/…-可交互原型.html` 已新增蜂窝概览/锁定、软件包安全更新中心/队列/目录、诊断中心、设备控制、固件三态、首次连接与设置维护入口等演示屏；无限画布扩充至 17 页（映射见设计草稿 §13.7）。

### 12.1 蜂窝 / 5G

**现状**：四个页签（概览 / 连接 / SIM 与短信 / 系统）+ 二级页（网络配置 / 邻区 / 短信 / SIM 管理 / AT 调试 / 模组维护 / 拨号日志）。真机 FM350-GL、5G SA、中国联通；概览有信号分级/RSRP 曲线、速率、模组累计流量、服务小区；连接页 RF/小区信息完整；SIM 槽位可切；AT 预置命令与路由器同源；邻区只读。

**问题清单**

| ID | 级别 | 问题 | 证据 | 建议 |
| :--- | :--- | :--- | :--- | :--- |
| **C-P1-1** | P1 | **没有套餐 / 账单周期 / 流量上限与提醒**：只有「模组累计 110 GB（↓/↑）」「未设置重置计划」；无本月/周期、套餐总量、剩余、预测、超额告警；无 USSD/SMS 查余额入口 | `deep2_cellular_overview.png`；`cellular_page.dart:130-133,533` | 概览增加用量卡：周期/上限/已用/剩余（用户可设，App 本地或路由器配置）；80%/100% 阈值提醒；明确「模组统计 ≠ 运营商账单」；USSD/余额入口后续 |
| **C-P1-2** | P1 | **频段锁定 / 小区锁定不完整**：网络配置页明写「v1 仅提供解除锁定，完整锁定请用网页端」；邻区只读、不能锁小区；App 无法选 LTE/NR 频段或 PCI | `deep2_cellular_networkconfig.png`；`cellular_network_page.dart:156-210`；真机 `ubus -v list qmodem`：已有 `set_lockband`、`set_neighborcell`（小区锁定）、`get_current_band_capabilities`；app-api 已有 `qmodem.set_lockband` 但未注册 `set_neighborcell` | 完整频段锁定（按 RAT 列出频段、多选、确认+失联警告+自动回退/倒计时）；小区锁定入口（邻区行一键锁 PCI/ARFCN，二次确认）；验证 `set_lockband` 返回码/方言；app-api 增加 `set_neighborcell` 白名单与校验 |
| **C-P2-1** | P2 | **无 APN 管理**：APN 仅在拨号区域展示，无新增/编辑/多 APN/鉴权方式；真机 qmodem ubus 方法表只有 `get_dns`/`network_info`，**没有 get/set APN 方法**，app-api `ubusfwd` 也无 APN 条目 | 代码 `cellular_page.dart`；`ubus -v list qmodem` 输出；`ubusfwd.go` qmodem 条目清单 | 增加 APN 配置页（当前/预设/自定义：APN、用户名、密码、PAP/CHAP、IP 类型）；需 qmodem 补 get/set APN（或走 network UCI 配置）+ app-api 转发；与 qmodem 网页同源；危险确认；流量卡/物联网卡必需 |
| **C-P2-2** | P2 | **短信/验证码体验弱**：短信仅内存（隐私好）但无搜索、无验证码识别/一键复制、无未读角标/通知、无会话视图；空态只有「暂无短信」；SIM 存储管理简略 | `deep2_sms.png`；`cellular_sms_page.dart` | 验证码自动提取并一键复制；未读/会话分组；本地搜索；新短信通知（可选）；空态给「刷新/同步」说明；保持「不落盘、不上传」隐私声明与可见性 |
| **C-P2-3** | P2 | **信号/断线告警缺失**：RSRP/RSRQ/SINR 直接展示无中文解释；弱信号、断线、流量超限、SIM 异常均无通知/事件；无「最近掉线记录」摘要 | 概览/拨号日志；App 无通知代码 | 通知中心（本地轮询）或路由器事件：断线/恢复、弱信号（可设阈值）、流量阈值、SIM 切换；概览用「良好 / 一般 / 弱」+ 解释；保留专业值 |
| **C-P2-4** | P2 | **入口层级与命名混乱**：概览下分组标题「拨号」+ 行「拨号日志」；「高级 →」与系统页「高级模组设置」重复；USB 模式/IMEI/温度等高级项与日常信号/流量同域 | 概览/系统页截图；`cellular_page.dart:540-580,719-810` | 概览 = 信号 + 用量 + 拨号状态 + 快捷动作；连接/网络/SIM/短信各归其页；「高级」只保留 AT、IMEI、USB 模式、温度、维护、日志；统一入口 |
| **C-P3-1** | P3 | 概览右上「模组累计 110 GB」与卡片内重复；「模组维护」页标题在 App 中显示为「高级」，与入口名不一致（可见时） | 截图；`cellular_advanced_page.dart` | 去掉 appbar 重复累计；页面标题用「模组维护」 |
| **C-P3-2** | P3 | 信号历史仅 RSRP 一条折线，无 SINR/速率/拨号时长趋势；拨号卡只有 IPv4/按钮，缺 APN/MTU/DNS/租期 | 概览；`cellular_page.dart:494-570` | 概览显示 APN/MTU/DNS 摘要；曲线可切换 RSRP/SINR（或至少 SINR 数值）；拨号时长显示 |

**正向**：信号质量分级与 RSRP 曲线、服务小区 PCC、SIM 切换危险确认、AT 预置同源、审计日志、会话自愈均保留；`模组温度` 0 值已修（显示「—」）；`cell_info` 带宽在本次真机已与 serving cell 一致（100/100 MHz）。

### 12.2 应用与软件包

**现状**：应用 tab = 服务控制（Bandix / QuartzModem / Tailscale / OpenClash，详情可启停/重启、看包信息）+ 软件包（可升级 62 / 已安装 / 全部搜索，单包升级/卸载、全部升级、刷新源、记录 30 条）。后端 `packages` 已返回 `description / arch / license / origin / installed_size / file_size / installed_version / target_version`。

**问题清单**

| ID | 级别 | 问题 | 证据 | 建议 |
| :--- | :--- | :--- | :--- | :--- |
| **A-P1-1** | P1 | **「全部升级（62）」把系统组件、驱动固件、普通应用混在一起**：含 base-files、dnsmasq-full、hostapd-common、ath11k/iwlwifi 固件等；一键升级无重启提示、无回滚/快照；普通用户风险高 | `19_packages.png`；`packages_section.dart:175-186`；真机 `apk list -u` | 按 `kind`（系统组件 / 驱动与固件 / 应用）分组；默认只选应用/安全更新；系统包组二次确认 + 重启提示；支持逐包勾选与单组升级 |
| **A-P1-2** | P1 | **后端已返回的字段 UI 没用**：`description / arch / license / origin / file_size` 全部丢弃；包详情只有名称/版本/大小，无法判断包是什么、来自哪个源、许可证、依赖 | `pkgs.go:73-88`；`packages_section.dart` 行渲染 | 新增包详情页/sheet：用途说明、来源仓库、许可证、大小/安装大小、已安装/目标版本、依赖（若 API 可补）；长版本串折叠/等宽展示 |
| **A-P1-3** | P1 | **无安装新包能力**：「全部」只能看不能装；`packages` 动作只有 refresh/upgrade/remove，没有 `packages.install`；无法通过 App 浏览可用源并安装 | `ubusfwd` / actions 白名单；`packages_section.dart` All 视图 | 增加安装动作（`packages.install` + 校验/风险提示/审计）；「全部」行显示「安装」；依赖/大小/重启用前确认；安装后与刷新源联动 |
| **A-P2-1** | P2 | **列表无分组/排序/筛选**：可升级 62 个按字母排序，长列表；无「系统/驱动/应用」筛选、无「最近更新/大小」排序；搜索仅在「全部」 | `19_packages.png`；`packages_section.dart` | 顶部分段筛选/分组折叠；可升级列表按风险分组；搜索覆盖已安装/可升级；显示每包大小与风险徽标 |
| **A-P2-2** | P2 | **更新进度/结果不可见**：批量升级只显示全局 toast + 记录页；无逐包进度、成功/失败清单、失败重试、取消；无「需要重启」提示 | `packages_section.dart:100-160`；记录页 | 更新任务队列 + 逐包状态（等待/下载/安装/完成/失败）；失败原因行内展示 + 重试；完成后提示重启/服务重载；更新前清单预览 |
| **A-P2-3** | P2 | **信任/来源/安全信息缺失**：无签名/仓库可信标识、无更新日志、无 CVE/安全更新提示、无自动检查更新/自动更新策略；用户只看版本号 | 包详情；代码无相关字段 | 包详情显示仓库来源/签名状态/许可证；按 `origin` 标注「官方/第三方」；安全更新优先展示；后续可选自动检查更新 |
| **A-P2-4** | P2 | **应用 tab 命名/归属混淆**：应用=服务控制、软件包=包管理，但「应用」标题下又分软件包；服务详情与包详情是两套语义；未知服务泛化行 OK，但已安装包与运行服务无交叉链接 | `apps_page.dart`；`app_detail_page.dart` | 一级命名区分「服务」与「软件包」；包详情显示依赖它的服务/启用状态；服务详情链到包信息；保留记录入口 |
| **A-P3-1** | P3 | 版本串长（`1954~3682a14dd5e → 1954~b1088b5661`）换行不美观；包行动作无二次排序 | 截图 | 截短版本（等宽 + tooltip/详情展开）；保持行内「升级」主次分明 |
| **A-P3-2** | P3 | 服务详情包版本/大小只读；无「详情/更新日志」；操作记录只尾部输出，无过滤 | `app_detail_page.dart`；`package_log_page.dart` | 包详情补简介/来源；记录页按成功/失败筛选并可复制输出 |

**正向**：操作记录环形 30 条、软件源刷新、动作白名单/审计、服务探针泛化兜底、包搜索与分页、包元数据后端已富；**应用详情已修复**「Running: Stopped」标签（现 State: Stopped）。

### 12.3 诊断 / 信道分析 / 设备控制 / 固件 / 远程

**问题清单**

| ID | 级别 | 问题 | 证据 | 建议 |
| :--- | :--- | :--- | :--- | :--- |
| **D-P1-1** | P1 | **网络诊断只有原始命令行输出**：Ping/路由追踪/域名解析三页签，输出等宽文本 + 退出码/耗时；无结构化摘要（平均/最小/最大延迟、丢包率、DNS A/AAAA/耗时、traceroute 跳数统计）、无一键体检、无历史/分享/复制、无快捷目标 | `diagnostics_page.dart`；`deep2_diagnostics.png`；`diagnostics.go` 只返回 output/exit/elapsed | 结构化结果卡 + 原始输出折叠；一键体检（网关/DNS/外网/双栈）；快捷目标；最近结果历史；复制/分享；保留原始输出折叠给高级用户 |
| **D-P1-2** | P1 | **信道分析只是扫描列表**：只有手动扫描按钮 + 列表（SSID/信道/频宽/信号/加密）；无 2.4/5/6 GHz 信道占用图、无「当前路由器信道 vs 周边」对比、无推荐最佳信道、无排序/筛选 | `wifi_scan_page.dart`；`deep2_wifi_scan.png` | 增加信道占用/重叠可视化（2.4G 只占 1/6/11 推荐位）；标注当前 radio 信道；给出「推荐信道」与「应用到某 radio」流程（复用 WiFi 页的审阅/回滚）；按信号/信道排序与频段筛选 |
| **D-P1-3** | P1 | **设备控制写面无审阅/回滚**：屏幕/风扇/CPU 保存即写（`setScreen`/`setFan`/`setCpufreq`），无旧值→新值审阅、无 90 秒回滚、无读回校验；风扇只校验「全速温度 > 起始温度」与「起始转速 ≤ 最大转速」，**允许起始/最大转速都为 0**，无最低转速联锁；失败只弹 Toast；4 个滑块无曲线预览/当前 PWM 对照/恢复默认 | `device_page.dart:425-566`；`deep2_device_status.png`；API 无 rollback | 统一「审阅 → 应用 → 读回校验 → 90 秒自动回退」；风扇强制最低转速（如 ≥30%/≥64）、曲线可视化、当前温度/PWM 标记、保护模式/恢复默认；温度升但 RPM≈0 告警；参考 YALA atomic rollback / Doorman 90 秒自动撤销 |
| **D-P2-1** | P2 | **设备状态信息密度与解释不足**：屏幕/风扇/CPU 三卡字段齐全但 raw（`start_temp 25 → 55`、`回差 3°C`、`performance`）；无温度曲线/风扇转速历史；CPU governor 无「省电/性能/均衡」解释；无「当前生效 vs 配置」标识 | `deep2_device_status.png`；`device_page.dart:70-160` | 卡片顶部给结论（风扇运行中 103/255 · 32.5°C）、曲线小图；高级参数折叠；governor 用中文解释 + 当前频率；修改前显示「新值影响」 |
| **D-P2-2** | P2 | **固件更新依赖 GitHub API，易受限流**：实测「GitHub API 已达速率限制，检查失败」，失败横幅还遮住缓存版本信息；页面无镜像设置/强制刷新入口（App 更新页才有镜像）；无发布通道/包大小/目标匹配/最低 API 版本/签名校验/保留配置说明；不能 App 内 OTA，只跳 LuCI；无升级后回归与证书变化引导 | `firmware_page.dart`；`25_firmware.png`；`update_service.dart` 6h 缓存 | 固件检查走 `sources.quartzwrt.org` 签名 OTA 清单；三态必须真实（新版本/已最新/检查失败+上次成功+缓存版本）；结构化发布卡；升级前检查 + LuCI 1-2-3 步骤/二维码；升级后等待/版本对比/指纹变化引导；统一缓存/镜像/ETag |
| **D-P2-3** | P2 | **进程列表可用性弱**：只读 145 行原始表（PID/user/state/mem/command），无搜索、无排序、无进程详情、无「为什么只读」说明 | `processes_page.dart`；`41_settings_processes.png` | 搜索/按内存 CPU 排序；点行看命令/父进程/启动时间；标注只读边界；作为诊断中心子页 |
| **D-P2-4** | P2 | **远程 Tailscale 入口/文案偏技术**：状态/自检项英文原文（`daemon · tailscaled running`、`app_pin · TOFU by App; router cannot verify`）；启用/登录/内嵌直连分散在「远程管理」与设备选择页；首次用户不知道先开哪边；无端到端远程测试 | `23_settings_device.png`（远程管理）；`remote_page.dart`；`devices_page.dart` | 4 步就绪清单（已安装/已启用/已登录/手机同 tailnet 可达）+ 每步主操作；自检中文化；「测试远程连接」走 tsnet 实际访问 app-api 显示路线/延迟；保留高级折叠 |
| **D-P3-1** | P3 | 诊断/信道/进程/固件状态分散：网络·工具（诊断）、无线（信道分析）、设置（进程/固件） | 导航 | 增加「诊断中心」聚合入口（首页健康卡可跳转），工具保留在各域快捷入口 |
| **D-P3-2** | P3 | 固件页与 App 更新页两套更新体验/缓存/镜像逻辑不一致 | `firmware_page.dart` vs `settings/update` | 抽共享「更新检查/缓存/镜像/错误」组件，统一错误与缓存展示 |

**正向**：诊断命令 argv 注入防护/超时/输出上限、设备能力门控（无硬件整组隐藏）、90s 配置回滚（配置面）/设备写面缺失、Tailscale 自检 6 项、OTA 只引导不越权（符合 WP-9 安全边界）。

### 12.4 首次连接 / 配对 / 远程接入

**问题清单**

| ID | 级别 | 问题 | 证据 | 建议 |
| :--- | :--- | :--- | :--- | :--- |
| **O-P1-1** | P1 | **首次引导弱**：冷启动直接进设备选择页；空态只有「未发现其他设备——确认手机与路由器在同一网络」；无「需要什么/三步开始/扫码/怎么找 IP」帮助；mDNS 在模拟器 4s 无结果（环境限制，但需兜底） | `57_picker_offline.png` / `01_launch.png`；`devices_page.dart`；logcat `mDNS: no ...` | 欢迎/首步引导（同一 Wi-Fi、路由器已开机、找不到时看指示灯/后台）；二维码扫描（相机/粘贴 URL）；「按地址添加」附 IP 查找帮助；空态给 3 条排查 + 刷新 |
| **O-P1-2** | P1 | **证书指纹表达吓人**：手动地址配对 sheet 顶部橙色「未验证指纹」；普通用户不知道是否安全/能否继续；无指纹核对/扫码验证说明；证书变化后阻断文案技术化 | `36_pair_sheet.png` / `37_after_pair.png`；`pair_sheet.dart:80-110`；`pairing.dart` | 主文案「首次连接，将信任此路由器」+ 可展开指纹；同网 mDNS 已带 fp 时自动通过；手动地址给「如何核对指纹」说明；证书变化时「设备身份已变化，可能重刷固件→重新配对」+ 指纹对比 |
| **O-P2-1** | P2 | **已配对设备记录管理弱**：每次重配对新增同名 `Quartz App`（历史未吊销/已吊销混合）；无重命名、无批量清理、无「本机」以外用途说明；吊销无后果说明 | `33_paired_devices.png`；`settings/devices_page.dart` | 配对时同机旧令牌自动吊销/标记；列表支持重命名/删除；显示最近使用时间/IP/用途；吊销前说明「该设备需重新配对」 |
| **O-P2-2** | P2 | **远程接入引导分散**：设备选择页「远程」+ 设置「远程管理」+ 内嵌 tsnet 开关；首次用户不知道要先在路由器启用 Tailscale 还是先在手机登录 tsnet；自检项英文 | `01_launch.png`（远程 tab）；`23_settings_device.png`；`remote_page.dart` | 合并为「远程访问」引导：① 路由器开启 Tailscale（App 内可操作）② 选择：登录内嵌 tsnet（推荐）或已有 Tailscale 客户端 ③ 选择同 tailnet 的 QuartzWrt 设备；状态三步进度 + 失败原因 + 文档链接 |
| **O-P2-3** | P2 | **配对后/重连错误可读性**：证书变化需重配对（逻辑正确）但文案技术；配置会话过期现在有重验（已修）；服务器/超时错误映射英文 detail 混合 | `error_text.dart`；`pair_sheet.dart` | 统一错误标题 + 人话原因 + 下一步（重试/重新配对/检查 Wi-Fi/检查路由器 Tailscale）；保留 detail 折叠 |
| **O-P3-1** | P3 | 设备发现状态只有「扫描中/未发现」；无「局域网发现不可用可手动地址」并列 CTA；「当前/远程」标签在 LAN 列表出现困惑（历史 `preferRemote`） | `01_launch.png`；`devices_page.dart` | 手动地址与发现并列主按钮；标签按当前实际连接显示（LAN/远程/未知）；扫描结果按在线/离线/未知分组 |

**正向**：TOFU+证书 pin、独立令牌、证书变化阻断、远程/局域网自动 failover、内嵌 tsnet、设备选择页「局域网/远程」分段、会话重验（r33）均是正确底座。

### 12.5 竞品调研摘要（蜂窝 / 应用与包 / 诊断与设备控制 / 首次配对）

> 调研基于各产品公开页面、Play/App Store 描述、官方帮助/文档与公开评测（含本报告 §6 同批资料，2026-12-14/16 查阅）。产品未在本环境逐一实测；细项标注「未确认」。详细 UI/API 方案见设计草稿 §13。

#### 12.5.1 蜂窝 / 5G

- **IA 定位**：GL.iNet 为 `Network > Internet > Cellular`；Deco 为 `More > Internet`；ASUS 为 Home/Internet/WAN（App 的 4G/5G 主要是 Auto Mobile Tethering）；UniFi 为 Devices + 备份 WAN；只有热点 App（Nighthawk M）把蜂窝放首页中心。**QuartzWrt 的蜂窝是核心 WAN，建议保留一级入口**，内部按「概览（状态+信号+用量）/ 连接 / SIM 与短信 / 系统」分层。
- **首屏公式**：连接状态 + 运营商/SIM + 信号 + 用量；**首屏不放 AT/IMEI/PCI/温度/电压**。GL.iNet 在 `Internet > Cellular` 显示 SIM 状态/运营商/信号/数据统计；只有热点类 App 偏重首页。
- **信号呈现**：Deco 的 Internet Status 显示 Connected bands + RSRP/RSRQ/SINR，并给 `Excellent / Good / Fair / Poor` 分级；第三方 HINT Control（T-Mobile 网关）用 LTE/5G 双卡显示 Band/RSRP/RSRQ/RSSI/SINR/CID/eNBID/gNBID，说明官方 App 过简、专业用户有刚需。避免 5 秒级实时刷新刷屏与 Wi-Fi/蜂窝 band 术语混用；QuartzWrt 现有「良好/一般/弱」+ RSRP 曲线方向正确。
- **流量三本账**：必须区分「路由器统计（模组累计）」「套餐估算（用户设置周期/上限）」「运营商账单（USSD/SMS/官方 App）」；GL.iNet 同时有 SIM Limit 与 Data Statistics；Deco Traffic Usage 无套餐上限；Nighthawk 标注「Amounts shown are approximate and may vary」；UniFi 无 cap 可能自动续购（需明确提示）。QuartzWrt 应显式标注来源/周期，不把模组统计当账单。
- **SIM/eSIM/PIN**：GL.iNet 支持双 SIM 故障/计划切换、eSIM profile 管理；eSIM 安装/启用需防呆。ASUS 文档：PIN 连续错 3 次 → PUK，PUK 连续错 10 次 → 永久锁 SIM——**PIN/PUK 必须强提示并禁止自动尝试**。
- **锁定/换卡风险**：Deco Cell Lock 直接暴露 EARFCN/NRARFCN/PCI/SCS，官方无扫描确认/回滚文档；GL.iNet 锁塔重启后仍生效。QuartzWrt 应统一「预检（读取当前值/保存快照）→ 确认 → 执行 → 健康检查（注册/数据）→ 失联/超时自动回滚」，覆盖锁频段、锁小区、SIM 切换。
- **短信**：GL.iNet 支持收发 + 转发（最多 10 邮箱/10 手机号），QModem 有 SMS/PDU，Nighthawk 有 Messages；建议本地存储、OTP 本地识别/复制、通知不显示正文、转发默认关闭（隐私优先）。
- **OpenWrt qmodem / QuartzModem（网页端）**：AT、频段锁定、邻区、小区锁定（`set_neighborcell`）、SIM 切换、模组维护齐全；移动端价值在于分层而不牺牲深度，且**不能出现 App 与网页端功能长期不一致**（反模式）。
- **Doorman（OpenWrt 参照）**：ISP 丢包检测、延迟/缓冲膨胀 A+–F 评级 + SQM 建议 + 可执行告警；其 ISP 质量体检可用于蜂窝/宽带质量卡。
- **反模式**：AT/IMEI 堆首屏、实时信号刷屏、流量口径不透明、无上限自动续购、SIM/锁频无防呆、App/Web 功能不一致。

**结论**：**没有竞品同时做到「简单首屏 + 完整高级 + 自动回滚 + 诚实用量」**——这是 QuartzWrt 蜂窝页的差异化窗口：概览只给连接/运营商/信号/用量与拨号状态；频段/小区锁定/APN/短信/AT/模组维护分层并带安全联锁；用量三本账与通知补齐。

#### 12.5.2 应用与软件包

- **GL.iNet**：移动端底部主导航为 Home / Network / Plugins / System，Web `APPLICATIONS` 按功能分组（Plug-ins、DDNS、Network Storage、AdGuard Home、Parental Control、Bark、Tailscale、ZeroTier、Tor、eSIM Management）；通用 Plug-ins 仍是原始包名 + A-Z 索引 + 搜索（官方截图可达 1190 页），无分类/推荐/系统组件概念；官方明确警告不要升级固件预装的插件（nginx、adguard home、tailscale 等）。
- **OpenWrt LuCI Software**：Available / Installed / Updates 三 Tab + 搜索/刷新/上传/手填 URL；详情弹窗有依赖树、预计安装占用与包数、冲突文件覆盖选项；**当前 master 没有 Upgrade All，只有逐包升级**；顶部醒目警告「Package operations can break your system.」；失败显示 stdout/stderr + 退出码，但无队列/历史/重启提示/签名/CVE/回滚。
- **YALA（OpenWrt Flutter）**：Packages 三 Tab + `non-core/core` 拆分；主按钮 `Upgrade Except Core (N)`，次按钮 `Upgrade All` 会弹 `Core Package Warning`、列出受影响核心包并建议走固件升级；详情含 Arch/Section/License/Deps/Size 与 `CORE` 徽章；批量进度弹窗 + 日志复制，但仍以原始包名为主，无安装商店/回滚/重启提示。
- **Doorman（OpenWrt）**：主导航直接放 Store，Discover/Installed/Updates + 分类双列宫格/Top picks/搜索；核心包（kernel/firmware/base files）不进入 Update all；第三方包明示「来自作者 GitHub Releases、非 OpenWrt 签名，仅在信任作者时安装」；安装估算空间、卸载提示配置残留与依赖影响；队列卡 + 逐行进度 + `Cancel the rest`（当前包完成、跳过等待项）+ 失败展开原始输出；无回滚/更新日志/重启确认。
- **UniFi / ASUS / Deco / eero**：把「更新」做成更新中心而非包商店。UniFi `Update Manager` 按 Console 系统 / Application / 设备固件分域，Official / Early Access 发布通道，可设定时与自动更新；ASUS 设备节点行直接显示 `New Firmware Available`，升级约 3 分钟、AiMesh 节点自动重启；Deco `Update Deco` 整网固件（下载→安装→自动重启）；eero 可设 `Preferred update time`，明示更新面向整网、约 15–20 分钟、约 90 秒断网、所有节点需在线。消费级产品不向普通用户暴露底层软件包。
- **Home Assistant Apps（原 Add-ons）**：信息架构最产品化：按仓库分组（官方/社区/自定义 URL）、图标/简介/状态卡片，详情统一 Info / Documentation / Configuration / Log；展示 `signed` 能力/评分/保护模式，`System managed` 防误操作；卸载可选保留配置目录；单 App 自动更新与更新日志，未见批量全升与回滚。
- **Portainer / Docker（参照）**：`Images up to date` 三态（绿勾最新 / 橙叉远端有更新 / 灰横无法判断）+ 重查；Stack 更新是重拉镜像并重部署，官方明确警告可能中断服务，且 API 成功只代表请求被接受、不代表部署完成；旧 stack 文件版本不等于镜像回滚。

**横向结论与反模式**
- **分层是共识**：成熟产品是「应用/插件目录（人话）→ 安全更新中心（默认排除核心/系统组件）→ 高级软件包（极客）」三层；只有 LuCI 把原始包表当主界面，YALA/Doorman 也仍把 raw 包名泄露到主界面，属于半产品化。
- **批量更新必须有安全边界**：YALA/Doorman 明确把 core 排除在「全部更新」之外，LuCI 干脆不提供批量升级，厂商系用整包固件消灭包级批量。QuartzWrt 当前「一键全升」混入 base-files/dnsmasq/hostapd/固件包且无分流/风险警告，属于反模式。
- **可信不是加锁图标**：Doorman 的来源/签名直白警示、Home Assistant 的仓库分层 + signed 能力 + 保护模式、GL.iNet 的第三方免责声明都值得借鉴；无数据时显示「未验证/暂无安全公告」，不能伪绿色。第三方/本地上传须在安装/更新确认中固定提示。
- **移动端长任务需要基础设施**：持久队列、并发锁（任务中禁用其他升级/安装/卸载）、取消剩余（不中断当前写入）、失败分类/重试、可选原始日志；「命令返回成功」不能直接显示「升级成功」，需读回版本与服务状态确认。
- **回滚不要假装存在**：OpenWrt 在线升级通常无法可靠一键回滚；核心组件应引导固件升级，非核心只在确有旧包缓存/重装能力时提供回滚，否则如实说明并给「升级前备份配置」入口。
- **文案证据**：Doorman 的队列卡与来源警示、YALA 的 `Core Package Warning`、eero 的「15–20 分钟 / 90 秒断网」、Portainer 的「API 成功 ≠ 部署完成」，可直接转化为 QuartzWrt 的更新前提示与更新后验证状态。

**QuartzWrt 当前对照**：62 条 raw 包名平铺 + 一键全升（无系统组件分流/风险提示/重启影响说明）；无安装新包入口；无来源/签名/许可证/主页/安全公告；版本串 `1954~3682a14dd5e → 1954~b1088b5661` 原样展示且变更不可读；更新前无空间/依赖/重启预检，更新后无版本/服务读回确认；无队列/并发锁/取消剩余；操作记录 30 条缺 from→to、重启需求、筛选与重试；服务运行状态与软件包状态割裂。

**结论**：当前「应用」把服务控制与包管理混在一起，应拆成「服务（运行状态/启停）」与「软件包（更新/安装/卸载）」两条路径，软件包升级为「安全更新中心 + 应用目录 + 高级软件包」；后端补 `kind/reboot_suggested`、`packages.install`、批量结果明细后，App 默认只对非核心安全子集批量升级，核心组件引导固件升级，并补齐预检、进度、读回确认、失败重试与审计记录。

#### 12.5.3 诊断 / 信道分析 / 设备控制 / 固件 / 远程

- **诊断入口与体检**：
  - **UniFi**：`WiFi Agent` 作首页排障入口（按角色/AP 数/远程访问等条件显示）；`AirView` 看实时信号/利用率/空口占比/干扰/重传，`WiFi Troubleshooting` 给信号阈值（>-60 优秀、-60~-70 可接受、-70~-75 考虑漫游、<-80 不稳定）；`ISP Viewer` 汇总站点延迟/丢包/在线率。
  - **Firewalla**：`Network Health` 用 **24 小时颜色条**（红断网/黄高延迟·高丢包/绿良好/灰断电）+ 事件列表；WAN Connectivity Test 逐 WAN 测网关/公网/DNS；诊断页可 Share 给支持；测速保留 7 天历史。
  - **GL.iNet**：`Security Scan` 打开即自动扫描，输出 `Score / Risks / Suggestions / Safe`，每条可直达设置页、可重跑；`Network Quality` 用 Response 60% + Reliability 40% 综合分，显示延迟/抖动/丢包，可自定义探测目标；内置 Speedtest 显示 bufferbloat。
  - **eero / Deco / Google**：eero 健康检查只问四个问题（断线/变慢/离线/红灯）后运行并给下一步；Deco 异常时出现 Health Check；Google 把测速结果翻译成分级与「结果不符预期怎么办」。
  - **YALA / Doorman**：YALA 可复制「格式化诊断报告」并导出；Doorman 每分钟检测 ISP 网关/公网丢包，告警可一键生成 ISP 报告；bufferbloat 测试给出 A+–F 并建议/应用 SQM。
- **信道分析 / 一键优化**：
  - **UniFi Channel AI**：只改信道，**不改频宽与功率**；可排除信道；DFS 需显式开启，文档写明开机/切换等待 1–10 分钟、检测雷达后 30 分钟禁用该信道、功率通常较低；`AirView` 提供信道占用可视化。
  - **eero**：信道/DFS 全自动，短/中/长期分层（15 秒–1 分钟 / 1 小时 / 2 天–1 周），强调改信道会短暂断连、不要频繁重启；DFS 自动避开雷达。
  - **Firewalla**：AP7 设备详情提供 `Optimize Wi-Fi Experience`（按设备或全网优化信道）；排障指南要求先用 WAN 测速区分宽带问题与 Wi-Fi 问题。
  - **Google / Deco**：Google 不暴露手动信道，建议自动；Deco 可手动改 2.4G/5G 信道与宽度并科普 DFS。
- **设备控制**：
  - **GL.iNet**：带屏机型有 `Display Management`（亮度、自动锁屏、常亮、屏幕密码、页面排序），带风扇机型在 System Overview 进入 Fan Settings；按型号显示/隐藏；具体 App 端字段未确认。
  - **YALA / Doorman**：YALA 读取 `/sys/class/hwmon` 与 thermal、传感器离线报 `Sensors Offline`，有 Self-Device Guard / 原子 UCI 回滚；Doorman 支持 LED/网口灯、重启 Wi-Fi，明确不在 App 提供恢复出厂；两者不暴露屏幕/风扇控制（未确认）。
  - **Firewalla / Nighthawk / YALA 的能力说明**：Firewalla 版本总览按型号列版本/EOL；Nighthawk 对不支持的 tile 直接隐藏并解释「型号/硬件或固件限制」；YALA 有 RPC/权限/传感器检查与一键安装器。
- **固件更新**：
  - **eero / Google**：自动更新；eero 可设 `Preferred update time`，显示简短更新说明与 Install now，需全部在线 15–20 分钟并自动重启；Google 按机型公布 release notes、分批推送。
  - **Firewalla**：App 与盒子版本分列，发布轨道 Early Access / Beta / Production，版本总览按型号/EOL；自动更新多数 24 小时内完成。
  - **UniFi**：Site Manager / App 的 `Update Manager` 集中查看与发起更新，控制面可设自动更新/发布通道，支持离线 Update Cache。
  - **YALA / Doorman**：YALA 按板级 target 查官方 sysupgrade 元数据、展示保留文件/存储影响、SHA256 校验后执行，可导出/恢复配置；Doorman 用 owut 保留软件包与设置，先做 router check。
  - **ASUS / Deco / Nighthawk / GL.iNet**：App 内检查并确认升级（ASUS 约 3 分钟并自动重启、Deco 约 5 分钟后 LED 常亮、Nighthawk 警告不要断电；GL.iNet 分 Online/Local Upgrade，支持 Keep Settings 与预览计划）；失败时多有「重启/断开 modem/靠近节点重试」指引。
- **QuartzWrt 现状对照**：诊断只有原始 Ping/Traceroute/Nslookup；信道仅列表；设备控制写面无审阅/回读/回退，风扇允许起始/最大转速为 0 且无最低转速保护（产品文档称失败回退最大 PWM）；固件检查依赖 GitHub API（失败横幅会遮住缓存信息），无能力说明页；远程自检为英文原始项。

**结论**：建立独立诊断中心（一键体检 + 分级结论 + 动作 + 原始输出折叠 + 历史/导出）；把 WAN/5G 质量监测与 bufferbloat/SQM 作为 5G 路由差异化；信道分析输出占用图 + 推荐信道（只改信道、可回滚）；设备控制加风扇最低转速联锁/曲线/回读/自动回退，并增加「能力矩阵」解释隐藏原因；固件更新设计结构化发布卡（通道/大小/目标匹配/校验/保留配置）+ 升级后回归 + 设备身份变化引导；失败三态（新版本/已最新/检查失败）必须真实可见；远程做就绪清单 + 端到端测试。

#### 12.5.4 首次连接 / 配对 / 远程

- **发现与配网**：UniFi 用 Wi-Fi/蓝牙靠近控制台并自动列出设备供 adopt，找不到可手动输入；eero 通过蓝牙/条码 + 云激活；Google Home 扫描机身 QR / setup code；Deco 自动连接默认 Wi-Fi（蓝牙作备选）；Nighthawk 依赖机身贴纸默认 Wi-Fi/密码；小米新机型逐步收敛到 Xiaomi Home；Firewalla 用蓝牙 + 机身底部 QR/授权贴纸 + 自动配置向导；YALA `Find Routers` 扫描网段自动填地址；Doorman 用 App 内 SSH 安装 + 配对 QR（含地址/token）+ 可选 Tailscale。**共性：能用物理接近/二维码/账号解决的不先让用户手输 IP**。
- **身份验证表达**：消费级产品不在主流程展示证书指纹——UniFi/eero/Google/Deco/小米/ASUS/Nighthawk 用账号或密码 + 物理设备（机身码/蓝牙）；极客产品 YALA 可选自签证书、Doorman 记住 SSH host key；Firewalla/Doorman 支持一次性 QR/过期 token 与「已配对手机」列表/撤销。**结论：把设备身份翻译成「确认这是你的路由器」，完整指纹放进安全详情，分「首次连接/已验证/身份变化」三态**。
- **准备与引导组件**：Deco 的 What you'll need（设备/电源/网线）+ 放置建议；eero/Google 建议沿用旧 SSID/密码；Firewalla 给出灯色状态表与 Auto-Configuration Wizard；Deco/Google/eero 明确检查省电模式、蓝牙、本地网络权限；GL.iNet 机身标签 QR 仅用于默认 Wi-Fi 信息（非配对凭证）。
- **失败与恢复**：eero/Google/Deco/小米/Nighthawk 都有按问题分类的排查页（找不到设备/LED 状态/重开 App/重启设备/换网络/最后恢复出厂）；Firewalla 的配对生命周期最完整（Allow Additional Pairing → 限时 QR → 新手机事件 → Paired Phones 移除、上电 6–8 分钟蓝牙重配、无效 QR 处理）。
- **多路由 / 远程**：UniFi 默认开启远程管理（Site Manager/直连/本地兜底）；eero/ASUS/GL.iNet/小米/Nighthawk/Firewalla 走云账号或 Anywhere Access；YALA/Doorman 本地优先，远程靠用户自己的 VPN/Tailscale，Doorman 可在「内嵌 Tailscale / Direct」切换；提醒云依赖的反例（Linksys 登录故障、Google Home 弱本地）。
- **QuartzWrt 现状对照**：冷启动直接设备列表，空态无准备/排查；手动地址配对上「未验证指纹」为橙色主状态；重复配对累积旧 `Quartz App` 记录；远程管理/设备选择页分离；自检英文原文。

**结论**：首次连接做成「欢迎/准备 → 发现/扫码/按地址（一张列表，LAN/远程自动选路）→ 配对（「首次连接，将信任此路由器」+ 可展开指纹/短校验码）→ 成功检查（WAN/固件/远程）」；失败按阶段给原因/下一步并保留密码；配对设备管理 + 限时分享/角色；远程三步就绪清单 + 端到端测试；不强迫账号、本地优先。

**主要来源（节选，2026-12-14/16 查阅）**

- GL.iNet：[App 页](https://www.gl-inet.com/app/) · [Play](https://play.google.com/store/apps/details?id=xyz.goodcloud.glinet) · [App Store](https://apps.apple.com/us/app/glinet/id1523245996) · [SMS 文档](https://docs.gl-inet.com/router/en/4/tutorials/sms/) · [GoodCloud](https://docs.gl-inet.com/router/en/4/interface_guide/cloud/)
- Ubiquiti UniFi：[Play](https://play.google.com/store/apps/details?id=com.ubnt.easyunifi) · [App Store](https://apps.apple.com/us/app/unifi/id1057750338) · [WiFi/SSID 文档](https://help.ui.com/hc/en-us/articles/32065480092951-UniFi-WiFi-SSID-and-AP-Settings-Overview) · [Teleport VPN](https://help.ui.com/hc/en-us/articles/5246403561495-UniFi-Gateway-Teleport-VPN)
- ASUS Router：[Play](https://play.google.com/store/apps/details?id=com.asus.aihome) · [App Store](https://apps.apple.com/us/app/asus-router/id1033794044)
- TP-Link Deco：[Play](https://play.google.com/store/apps/details?id=com.tplink.tpm5) · [App Store](https://apps.apple.com/us/app/tp-link-deco/id1186159417) · [HomeShield](https://www.tp-link.com/us/homeshield/) · [Guest Network](https://www.tp-link.com/us/support/faq/1460/)
- eero：[Play](https://play.google.com/store/apps/details?id=com.eero.android) · [App Store](https://apps.apple.com/us/app/eero-wifi-system/id1023499075) · [eero Plus](https://eero.com/eero-plus) · [Remote access / Plus](https://eero.com/eero-plus)
- Google Home / Nest Wifi：[Play](https://play.google.com/store/apps/details?id=com.google.android.apps.chromecast.app) · [Nest Wifi 帮助](https://support.google.com/googlenest/topic/9831836) · [Guest Network](https://support.google.com/googlehome/answer/6327302?hl=en)
- 小米 WiFi：[Play](https://play.google.com/store/apps/details?id=com.xiaomi.router) · [App Store CN](https://apps.apple.com/cn/app/id859962702) · [MLO FAQ](https://www.mi.com/global/support/faq/details/KA-548537/) · [IoT 专用网络](https://www.mi.com/global/support/faq/details/KA-515644/)
- NETGEAR Nighthawk：[Play](https://play.google.com/store/apps/details?id=com.netgear.netgearup) · [App Store](https://apps.apple.com/us/app/netgear-nighthawk-wifi-app/id1124666597)
- OpenWrt / YALA / Doorman / Home Assistant：[LuCI](https://github.com/openwrt/luci) · [YALA](https://github.com/nightcodex7/yala) · [Doorman](https://github.com/darsaliq00/doorman) · [Home Assistant Companion](https://companion.home-assistant.io/docs/getting_started/) · [Nabu Casa](https://www.nabucasa.com/cloud/)
- qmodem（蜂窝接口事实核对，真机 `ubus -v list qmodem`）：真机已装 `qmodem 3.4.0_rc3-r3`、`quartz-modem-api 0.2.2`；上游 [QModem](https://github.com/FUjr/QModem)（本机使用 QuartzWrt 受控 Fork）· [user-guide](https://github.com/FUjr/QModem/blob/main/docs/user-guide.md)
- 蜂窝补充来源：GL.iNet [Internet/Cellular](https://docs.gl-inet.com/router/en/4/interface_guide/internet_cellular_v4.10/) · [SMS](https://docs.gl-inet.com/router/en/4/tutorials/sms/) · [eSIM](https://docs.gl-inet.com/router/en/4/interface_guide/esim_management/) · [Data Statistics](https://docs.gl-inet.com/router/en/4/interface_guide/data_statistics/) · ASUS [SIM PIN/PUK FAQ](https://www.asus.com/us/support/faq/1055126/) · UniFi [5G/LTE Backup](https://help.ui.com/hc/en-us/articles/29887153953559-UniFi-5G-and-LTE-Backup-Best-Practices) · Deco [Signal/RSRP 说明](https://www.tp-link.com/us/support/faq/5412/) · [Cell Lock](https://www.tp-link.com/us/support/faq/4419/) · [Traffic Usage](https://www.tp-link.com/us/support/faq/5235/) · Nighthawk Mobile [App Store](https://apps.apple.com/us/app/netgear-mobile/id457698895) · HINT Control [App Store](https://apps.apple.com/us/app/hint-control/id6449951339)
- 应用/软件包补充来源：GL.iNet [Web 总览](https://docs.gl-inet.com/router/en/4/interface_guide/) · [Plug-ins](https://docs.gl-inet.com/router/en/4/interface_guide/plugins/) · [Plug-ins 截图](https://static.gl-inet.com/docs/router/en/4/interface_guide/plug-ins/plug-ins.png) · [App Store](https://apps.apple.com/us/app/glinet/id1523245996) · [Google Play](https://play.google.com/store/apps/details?id=xyz.goodcloud.glinet) · LuCI [package-manager.js](https://github.com/openwrt/luci/blob/master/applications/luci-app-package-manager/htdocs/luci-static/resources/view/package-manager.js) · YALA [仓库](https://github.com/nightcodex7/yala) · [package_manager_screen.dart](https://github.com/nightcodex7/yala/blob/main/lib/modules/package_manager/screens/package_manager_screen.dart) · [package_controller.dart](https://github.com/nightcodex7/yala/blob/main/lib/state/controllers/package_controller.dart) · Doorman [仓库](https://github.com/darsaliq00/doorman) · [StorePage.kt](https://github.com/darsaliq00/doorman/blob/main/android/app/src/main/java/com/msinfotech/doorman/StorePage.kt) · UniFi [Updates](https://help.ui.com/hc/en-us/articles/7605005245975-UniFi-Updates) · ASUS [固件升级](https://www.asus.com/us/support/faq/1045788/) · [USB Application](https://www.asus.com/us/support/faq/114001/) · TP-Link Deco [固件 FAQ](https://www.tp-link.com/us/support/faq/1599/) · eero [eeroOS 更新](https://eero.com/support/articles/how-do-eeroos-updates-work) · [安全更新承诺](https://eero.com/support/articles/eero-software-security-updates) · Home Assistant [Apps](https://www.home-assistant.io/apps/) · [管理 Apps](https://www.home-assistant.io/common-tasks/os/apps/) · [前端源码](https://github.com/home-assistant/frontend/tree/dev/src/panels/config/apps) · Portainer [Containers](https://docs.portainer.io/user/docker/containers) · [Images](https://docs.portainer.io/user/docker/images) · [Stacks 更新](https://docs.portainer.io/user/docker/stacks/edit) · [Services](https://docs.portainer.io/user/docker/services/configure)
- 诊断/配对/设备控制补充来源：UniFi [WiFi Agent](https://help.ui.com/hc/en-us/articles/31628490448151-UniFi-WiFi-Agent-Easily-Diagnose-and-Fix-Common-WiFi-Issues) · [Channel AI](https://help.ui.com/hc/en-us/articles/37367741854743-UniFi-Channel-AI-and-Automated-WiFi-Optimization) · [Updates](https://help.ui.com/hc/en-us/articles/7605005245975-UniFi-Updates) · [How to Set Up UniFi](https://help.ui.com/hc/en-us/articles/4416276882327-How-to-Set-Up-UniFi) · Firewalla [Network Health](https://help.firewalla.com/hc/en-us/articles/4413511352083-Network-Health-and-Quality-Monitoring) · [Pairing a new phone](https://help.firewalla.com/hc/en-us/articles/115004369774-Pairing-a-new-phone-with-your-Firewalla-box) · [Orange install](https://help.firewalla.com/hc/en-us/articles/46820153546643-Firewalla-Orange-Installation-Guide) · GL.iNet [Security Scan](https://docs.gl-inet.com/router/en/4/interface_guide/security_scan/) · [Network Quality](https://docs.gl-inet.com/router/en/4/interface_guide/network_quality/) · [Display Management](https://docs.gl-inet.com/router/en/4/interface_guide/display_management/) · [Upgrade](https://docs.gl-inet.com/router/en/4/interface_guide/upgrade/) · eero [Setup](https://eero.com/support/articles/how-do-i-set-up-eero) · [Health check](https://eero.com/support/articles/what-is-the-network-health-check-feature) · [Software updates](https://eero.com/support/articles/how-do-eeroos-updates-work) · Google [Nest Wifi setup](https://support.google.com/googlehome/answer/9548301?hl=en) · [Wi-Fi speed test](https://support.google.com/googlehome/answer/6246634?hl=en) · Deco [Setup FAQ](https://www.tp-link.com/us/support/faq/1592/) · [Update FAQ](https://www.tp-link.com/us/support/faq/1599/) · Nighthawk [Router Not Found](https://kb.netgear.com/000061864/) · [Firmware update](https://kb.netgear.com/000058238/) · YALA [GitHub](https://github.com/nightcodex7/yala) · Doorman [GitHub](https://github.com/darsaliq00/doorman)

### 12.6 数据与 API 改动汇总（其余功能）

| 领域 | 改动 | 位置 | 优先级 |
| :--- | :--- | :--- | :--- |
| 蜂窝 | 完整频段锁定/小区锁定（校验/能力协商/恢复）；APN get/set 转发条目 | `quartz-app-api ubusfwd` / qmodem（必要时 fork） | P1 |
| 蜂窝 | 用量周期/上限/提醒（一期 App 本地；可选 daemon `cellular.traffic.cycle`） | App `SharedPreferences` / daemon 可选 | P1/P2 |
| 蜂窝 | 短信验证码识别/搜索/未读；通知（断线/弱信号/流量） | App 本地 | P2 |
| 软件包 | `packages` 返回 `kind`（system/driver/app）、`reboot_suggested`、来源/签名状态（可选）；`packages.upgrade` 支持 `names` 数组并返回逐包 ok/错误/需重启明细 | `quartz-app-api internal/pkgs`、actions 白名单 | P1 |
| 软件包 | 新增 `packages.install` 动作（包名白名单校验、来源/大小预检、审计）；包详情使用已有 `description/arch/license/origin/size`，补依赖信息（可选） | `quartz-app-api` / App `packages_section.dart` | P1 |
| 软件包 | 版本/服务读回确认与操作历史字段（`from→to`、耗时、重启需求、触发方式）；批量任务队列/并发锁/取消剩余（一期 App 侧串行 + 锁，二期后端任务状态） | App / `quartz-app-api`（可选） | P1/P2 |
| 诊断 | 结构化 ping/traceroute/nslookup 结果（App 解析或 app-api summary）；可选 `wifi.scan` 增加 utilization/noise（iwinfo survey） | `diagnostics.go` / `wifi.go` / App | P1/P2 |
| 设备 | 设备写面审阅/回读/自动回退（App 用 `device.*.get/set` 实现旧值保存与恢复）；可选 app-api `device.apply` | App + `device_page.dart` | P1 |
| 固件 | 检查更新改走 `sources.quartzwrt.org` 签名 OTA 清单（与升级器同源）；统一缓存/镜像/强制刷新 | `firmware`/`update_service.dart` | P1 |
| 首次连接 | 二维码载荷/扫码解析（固件生成或 LuCI 标签）；配对管理旧记录清理/自动吊销 | app-api/App/LuCI | P2 |

### 12.7 验收清单（其余功能）

| # | 用例 | 期望 |
| :-- | :--- | :--- |
| C1 | 蜂窝概览未设套餐 | 显示「未设置套餐上限」，不显示假剩余/百分比 |
| C2 | 设置 100 GB 套餐并触发 80% | 进度条 + 本地提醒（黄）+ 概览 Attention |
| C3 | 频段锁定 n78 并失联/不确认 | 90s 自动恢复原 lockband；读回校验；错误有人话 |
| C4 | APN 修改并重拨 | 新 APN 生效且读回一致 |
| C5 | 短信含验证码 | 验证码一键复制；页面退出清空；无持久化 |
| A1 | 可升级分组 | 系统组件/驱动固件/应用数量与后端一致；「安全更新」默认批不含系统组件；核心区默认收起并解释随固件升级 |
| A2 | 包详情 | 显示简介/来源/许可证/架构/大小/可读版本 diff；raw 版本完整可复制；无来源/签名数据时显示「未验证/暂无公告」 |
| A3 | 安装新包 | 需 `packages.install`；分类/别名搜索到应用，确认来源/大小/依赖/影响后安装成功并进已安装；核心包不可卸载并说明原因 |
| A4 | 批量升级 | 串行队列 + 逐包进度/成功失败可重试/取消剩余；并发锁阻止新任务；重启服务/路由器影响提前说明 |
| A5 | 含核心包批量升级 | 默认不勾选系统组件；坚持选择时给风险页与「前往固件升级」主按钮，不静默混升 |
| A6 | 升级后读回确认 | 版本已变+服务异常/需重启时不显示「成功」；分状态给重启服务/重启路由器/失联恢复指引；失败输出可展开复制 |
| A7 | 操作审计 | 记录含友好名+raw 包名、`旧 → 新`、结果、耗时、重启需求，可按结果筛选；卸载确认说明依赖与配置残留 |
| D1 | 一键体检 | 网关/DNS/外网/Wi-Fi/系统五项均有结论，单项失败不拖垮全部 |
| D2 | Ping 结果 | 平均/最小/最大/丢包/Jitter 摘要与原始输出一致；可复制/历史 |
| D3 | 信道扫描 | 占用图/当前 radio 标记/推荐；应用推荐回 WiFi 审阅并可回滚 |
| D4 | 风扇曲线修改 | 预览与提交一致；保存后读回；失败/超时恢复旧值 |
| D5 | 固件检查在 GitHub 限流时 | 仍能通过签名 OTA 清单得到结果或清晰降级+强制刷新 |
| O1 | 首次启动空发现 | 有「准备」说明 + 扫码/按地址并列入口 + 排查步骤 |
| O2 | 手动地址配对 | 主文案「首次连接将信任此路由器」+ 可展开指纹；不出现吓人的「未验证」主状态 |
| O3 | 证书变化 | 阻断 + 指纹对比 + 重新配对；不静默信任 |
| O4 | 配对记录管理 | 可重命名/吊销/清理旧记录；配对时自动处理同机旧令牌 |
| O5 | 远程首次启用 | 三步状态（路由器 Tailscale → 登录方式 → 设备列表）清晰；自检项中文/原因/重试 |

---

## 13. 优化落地记录（2026-12-16 实施轮）

按报告 §10–§12 与设计草稿 §11–§13 已落地首批 App 优化（工作树未提交，设计与验证细节见设计草稿 §14）：

- **WiFi**：三层 IA（频段列表/详情/SSID 编辑）、基础/高级折叠、选择器、信道冲突、中文 SSID 校验、统一保存条 + 审阅旧→新 + 90s 回滚；app-api 同步修复 SSID UTF-8 校验。
- **蜂窝**：用量三本账卡 + 本机套餐/提醒、已连接频段 chips、PIN/PUK 与短信隐私警示。
- **应用/软件包**：安全更新中心（应用/驱动/系统组件分层计数与体积）、安全批串行队列与失败重试、系统组件只读引导固件、包详情元数据、未安装包安装（新增 `packages.install`）。
- **诊断**：诊断中心一键体检（网关/DNS/IPv4/IPv6/WiFi 信道/系统）+ 原始输出 + 复制报告。
- **设备**：风扇最低转速联锁 ≥30 + 审阅旧→新 + 写后读回不一致自动恢复。
- **首次连接**：准备清单、中性「首次连接」文案、信任说明与可展开完整指纹。
- **app-api r34**：热部署 NL68K（备份 `/root/qz-app-api-r33-backup-20261216/`），包含 `config.status/reauth`（r33 已有）、SSID UTF-8 与 `packages.install`。

**验证**：`flutter analyze --fatal-infos` 0；`flutter test` 201 全过；`go test ./...` 全过；debug APK 安装 AVD 并与真机 NL68K 核验（WiFi 3 频段/冲突横幅、软件包 35/13/14 计数、蜂窝套餐 200GB 65%、诊断 6 项结果、风扇联锁提示）。未落地项（wifi.status 运行时摘要、频段/小区锁定安全流、APN/eSIM、来源签名徽章、签名 OTA 清单、设备屏幕/CPU 回退等）见设计草稿 §14.3。

---

## 14. 第二批优化落地记录（2026-12-17）

继续按设计草稿 §14.3 落地：

- **固件签名 OTA 清单检查**：app-api 新增 `firmware.ota_check`（调用设备 `/usr/sbin/quartz-ota-update --check`，与升级器同源，usign 验签 + per-device 清单 + 版本比较），App 固件页改为三态发布卡（已是最新/有新版本/检查失败），展示签名验证、版本/修订/目标/设备/镜像大小/清单地址，6h 缓存 + 强制刷新 + 原始输出 + 升级后回归提示；不再以 GitHub API 作为固件检查来源。
- **WiFi `wifi.status`**：app-api 读取 `ubus iwinfo` 返回每接口实际信道/频宽/发射功率/信号/硬件/客户端数；App 无线列表显示运行摘要（3 个接口 · 1 台设备在线）与每频段实际信道/客户端数，频段详情新增运行状态卡，SSID 行显示客户端数。
- **蜂窝锁定安全流**：app-api 新增 `qmodem.set_neighborcell`、`qmodem.current_band_capabilities`，`set_lockband` 支持空串解锁；App 实现频段锁定选择/预检/快照/执行/读回/失败回滚与 90 秒确认条（含蜂窝健康检查自动回滚），邻区页支持小区锁定/解锁与 FM350 需重启模组提示及重启入口；Fibocom 全部频段归一为未锁定。
- **其他**：设备屏幕/CPU 写入补齐审阅旧→新 + 读回 + 失败恢复；短信详情支持本地验证码识别与复制（不落盘）。
- **app-api r37** 已热部署 NL68K（备份 r33–r36）；真机核验：固件页显示「已是最新 / 签名已验证 / v0.2.7 / nlnet_xiguapi-v3 / 清单地址」；无线显示 3 接口 1 设备在线与各频段实时信道/客户端；频段锁定 NR 78 保留与解锁均读回一致且自动回滚生效；小区锁定预检（FM350 重启提示）可正常打开并取消。
- **验证**：`flutter analyze --fatal-infos` 0；`flutter test` **211 全过**；`go test ./...` 全过；debug APK 已重装 AVD。仍未落地项见设计草稿 §15.3（APN 需上游扩展、软件包来源/签名徽章与目录、升级后自动回归、WAN/5G 质量监测等）。

---

## 15. 第三批优化落地记录（2026-12-17）

- **软件包来源/可信徽章 + curated 应用目录**：按 origin 归类官方/Quartz/第三方/本地/未知来源，详情页展示来源与可信徽章（官方/Quartz 由签名索引校验，第三方明示未验证）；软件包页新增「应用目录」（10 个精选应用、分类 chips、名称/用途/别名搜索、已安装/可安装状态、进入详情安装/升级/卸载）。
- **WAN / 5G 质量监测**：新增页面（路由器 → 工具 → WAN / 5G 质量），展示当前上行（5G SA/运营商/RSRP），一键检测延迟/抖动/丢包/网关延迟，本地保存采样并绘制 24 小时质量颜色条与异常事件列表；真机实测延迟 24 ms、抖动 4.4 ms、丢包 0%。
- **升级后回归检查**：OTA 发现新版本自动记录基线（固件版本、启用 SSID 数）；固件页一键运行 5 项回归（固件版本、WAN/蜂窝联网、SSID 数量、配置可读、证书身份），真机显示全部检查通过。
- **APN 范围**：qmodem 无 APN ubus 方法且 UCI 无 apn 字段，需上游扩展，确认不在本次范围。
- **验证**：`flutter analyze --fatal-infos` 0；`flutter test` **216 全过**；`go test ./...` 全过；debug APK 重装 AVD 并完成真机核验。仍未包含项（Bufferbloat/SQM 实际加载测速、远程就绪清单细化等）见设计草稿 §16.3。

---

## 16. 第四批优化落地记录（2026-12-17）

按设计草稿 §16.3 继续落地并真机核验：

- **Bufferbloat / SQM 实际加载测速**：app-api r38 新增 `diagnostics.bufferbloat`（路由器本地空闲 ping + 下载 10MB / 上传 2MB 并发负载 ping，Δ 延迟按 A+–F 评级，给出 Mbps 与 SQM 建议，45s 预算）；WAN / 5G 质量页新增 Bufferbloat/SQM 卡与「打开 SQM 设置」入口。真机实测综合 A+（空闲 30 ms，下载负载 26 ms/增量 0/15.8 Mbps，上传负载 24 ms/增量 0/3.5 Mbps，无需 SQM）。过程中定位并修复 app-api 返回字段 `ok` 与响应信封 `ok` 冲突（改为 `completed`）及 App 默认 10s 接收超时（改用 48s 长超时）。
- **设备风扇曲线预设**：新增静音/均衡/性能/自定义预设、温度-PWM 曲线预览（含当前温度标记）、策略展示与联锁校验；保留审阅旧→新、写后读回不一致自动回滚。真机设备页与编辑 sheet 已核验（未提交写入）。
- **远程就绪清单与端到端测试**：远程管理页新增 4 步就绪检查（路由器已安装 / 已启用 / 已登录 / 手机接入同一 tailnet）与每步主操作；配置远程地址后「测试远程连接」经内嵌 tsnet 实际请求 app-api，显示延迟与路线；设备选择页检查清单补第 4 项。
- **配对生命周期扩展**：设置新增「当前连接与信任」sheet；已配对设备页新增本机已配对路由器管理（路线/端点/配对时间/设备 ID/完整指纹、重命名、忘记并清理令牌）与路由器端登录记录（短 ID、当前/已吊销、吊销）。
- **验证**：`flutter analyze --fatal-infos` 0；`flutter test` **225 全过**；`go test ./...` 全过；app-api r38 已热部署 NL68K（备份 `/root/qz-app-api-r37-backup-20261217/`）；debug APK 重装 AVD 并完成上述真机核验（截图见 `shots/*-20261217.png` 原始证据目录）。仍待后续项见设计草稿 §17.3（APN 上游扩展等）。

### 16.1 UI 与设计稿截图核对（2026-12-17 补充）

回归核对原型/设计稿与真机截图（对照原图见 `/home/nrxboat/quartzwrt-app-eval-2026-12-14/shots/ui-audit-20261217/compare-*.png`）：设计系统、蜂窝概览、软件包安全中心、固件三态、无线列表、诊断体检与新落地页视觉一致；主要偏差为生产 App 保留「概览/路由器/应用/蜂窝/设置」IA（未套用 §3 IA v4 首页/网络）、概览未做结论优先布局、路由器页设备列表未置顶/无搜索筛选、软件包安全批混入库包且未显示人话产品名、设备页为 KV 卡+编辑 sheet 而非内联控制面板、设置配置会话未行内显示状态、诊断结论条与 CTA 简化、远程未细分直连/中继、配对生命周期缺分享邀请等。本次已即时补 Bufferbloat 人话摘要/CPU 提示/SQM 推荐限速与风扇恢复默认/审阅影响/PWM 百分比（226 测试通过）。完整对照见设计草稿 §17.4。
- **补充（2026-12-17）**：将应用/软件包、软件包三视图、蜂窝四页签、诊断四页签等 `QzTabs` 下划线页签统一改为网页原型的圆角轨道+选中胶囊分段控件（同步统一 `QzSegmented`），新增 tabs 测试，Flutter 测试 **227 全过**，真机截图复核通过。

