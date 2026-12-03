# QuartzWrt App 重构草案 v0.1

**状态**：讨论稿（2026-12-02），未改生产代码；等待拍板后进入实施。
**审计基线**：本地 `main` **v0.7.3（构建 19）**，`flutter analyze` 0 告警、`flutter test` **107 项全绿**、`ui_lint` 0 banned。
**配套原型**：[QuartzWrt-App-可交互原型.html](../design/重构草稿/QuartzWrt-App-可交互原型.html)（390×844，深/浅色，**NL68K 真机基线**，未接 API）。
**评审截图**：[design/shots/refactor/](../design/shots/refactor/)（首页/网络/蜂窝/应用/设置/配置/配对/弹层/确认条）。
**复跑**：`python3 design/重构草稿/shot_refactor.py`（Playwright，与 `design/shot.py` 同源）。

---

## 0. 结论先行

1. **不推倒重来**。Riverpod + go_router + 契约容忍 + 自绘 UI kit + TOFU/pin + 单飞刷新这些底座是对的，保留；重构集中在 **IA、视觉层级、信息密度、三个 god file 和测试缺口**。
2. **IA v3：4 常驻 + 1 条件**。**首页 / 网络 / 应用 / 设置** 永远在；**蜂窝是条件第 5 位**——只有路由器实际提供 qmodem + 模组（或曾经提供过，sticky）才显示。**可选硬件/可选包不应该有死 tab**；条件 tab 必须固定 branch、只隐藏按钮，并提供「曾经见过但当前不可用」的空态。系统类配置从「路由器」tab 移到「设置」，原「路由器」tab 改为以网络为中心的「网络」。
3. **视觉方向：双模**。浅色 **Quartz Glass**（与网页端一致：MiSans、壁纸、玻璃面板、蓝色 accent），深色 **Obsidian Instrument**（近黑石墨底、1px 发丝线、等宽数字、衬线主机名）。两套共用同一组 token；Web 端的透明度/模糊/壁纸设置保留，默认 100% / 0px。
4. **工程路线：strangler（绞杀者）**，不 big-bang。先设计系统 v2 + golden + 质量门禁，再按 feature 迁移；`cards.dart` / `quartz_controls.dart` / `config_common.dart` 三个大文件拆到 ≤500 行。
5. **本轮交付的是草稿**：一份方案 + 一个可交互视觉原型；生产代码零改动。拍板后再排期。

---

## 1. 现状审计

### 1.1 基线事实

| 项 | 数值 | 说明 |
| :--- | :--- | :--- |
| 版本 | v0.7.3 (19) | 2026-11-24，已含电池卡与局域网扫描修复 |
| Dart 总行数 | **31,787** | 其中生成 l10n **10,322**，手写约 **21.5k** |
| 测试 | **107**（88 unit + 19 widget） | 无 golden、无 `integration_test` |
| CI | analyze + `ui_lint` + test + Go build | 无 format/fatal、无 golden、无集成 |
| l10n | **817 key**（zh/en 一致） | 单 ARB；生成文件 5,034 行 |
| 最大文件 | `overview/cards.dart` **1,351**；`quartz_controls.dart` **1,185**；`router/config_common.dart` **1,014** | 另 `cellular_page.dart` 650、`firewall_page.dart` 616、`packages_section.dart` 615 |
| 设计系统 | `QuartzTokens` + `lib/widgets/quartz/*` | 语义色/圆角/尺寸/动效已有；非颜色 token 未收口 |
| 组件使用 | `QuartzCard` 86、`QzAppBar` 33、`KvRow` 55、`QzPanel` 4、`QzListGroup` 10 | 新旧组件并存 |
| ui_lint | **0 banned / 330 warnings** | 26 `QzLegacyButton` + 32 `QzLegacyIconButton` + 67 alpha + 128 `fontSize:` + 2 `Color(0x` + 75 `Icons.` |

### 1.2 六个结构性问题

**① 实现术语直接暴露给用户（最刺眼）**

`lib/features/router/router_page.dart:190-195` 把 `routerChipNative` / `routerChipGeneric` 渲染成每行的「原生 / 通用表单」chip。这是内部能力档位，不是用户需要的信息；截图见 `docs/shots/refactor` 对应的旧版 `docs/shots/w6.11/router-zh.png`。同类问题还有：概览/设置里出现 `quartz-app-api v1`、`__masked__`、内部键名等。

**② 仍是「网页 Dashboard 的手机版」**

- 概览注册表有 **9 张卡**（system/battery/network/cellular/clients/bandix/apps/docker + 兜底），纵向堆叠；首屏只能看到 hero + 系统卡。
- 蜂窝首页 650 行，单屏 20+ 条 KV（射频/小区/SIM/连接/硬件五栏），用户要滚很久才能到操作入口；违反「一屏一件事」。
- 全 App `KvRow` 55 处、`TextStyle(` 132 处、`fontSize:` 128 处、`withValues(alpha:)` 82 处、`fontFamily: 'monospace'` 35 处 —— 设计 token 没有真正收口。

**③ IA 重叠：同一份数据有三个入口**

- 概览有网络卡，网络 tab 有 WAN 卡，路由器入口又有「接口」；概览有蜂窝卡，蜂窝 tab 又从头展示同样的信号/流量。
- 「路由器」tab 是 12 项配置目录，其中系统/管理权/启动项/挂载/计划任务/LED 与「设置」的心智模型重叠；「设置」里又有设备控制与配对管理。
- 结论：**每个指标只应有一个 owner**；概览只做结论与摘要，详情归对应域。

**④ 条件 tab 的方向对，但实现要加固**

`lib/features/shell/shell.dart:23-32` 在 `cellularSeen` 为 false 时把「蜂窝」从 tab 列表移除，并用 `branches.indexWhere` 重算索引。**方向是对的**：可选硬件（没有模组/没有 qmodem 的固件）不应该出现一个永远空着的死 tab。问题是**实现**：
- 动态 `branches` 列表 + `indexWhere` 重算索引容易漂移，应该固定 5 个 branch、只隐藏按钮；
- 缺少「曾经见过蜂窝、但现在模组被拔掉/qmodem 被卸载」的空态与原因；
- 深链 `/cellular` 在隐藏时应落到能力说明页，而不是无入口分支。

> 这一条修正了本稿 v0.1 的判断：**条件 tab 本身不是缺陷，死 tab 和索引漂移才是。** 设计调研里「不要隐藏 tab」针对的是内容暂不可用，不适用于「固件根本没装这个能力」。

**⑤ 设计语言有多处不一致**

- accent 仍是 iOS 蓝 `#007AFF`：在 `#2C2C2E` 面板上对比度约 **3.47:1**，白底约 **4.02:1**，作为 12–13px 链接色不达标；`faint`（30% 白）约 **2.62:1**。
- 字号存在 13.5 / 12.5 / 11.5 / 10.5 等半像素值；正文最小到 10.5，和「移动端可读」冲突。
- 卡片同圆角、同描边、同标题字号，层级靠「再加一个盒子」；浅色模式仍是白卡 + 大蓝按钮，和深色气质不连续。
- 全局 opacity/blur 可调（`panelOpacity`、`blurSigma`）本意是贴合网页端，但在手机上增加 GPU 开销，且模糊不参与信息层级。

**⑥ 工程债：三个 god file + 测试金字塔偏科**

- `cards.dart` 1,351 行、`quartz_controls.dart` 1,185 行、`config_common.dart` 1,014 行，单文件职责过多；`app_state.dart` 同时承载 registry/token/endpoint/client/snapshot/lifecycle。
- 107 项里 widget 仅 19，无 golden；设计系统、条件 tab、redirect、配置 diff 这些高风险点没有回归网。
- CI 没有 `dart format --set-exit-if-changed`、`--fatal-infos`、golden job；`ui_lint` 的硬编码字号/颜色只是 warning，不阻塞合并。

### 1.3 真机核对（2026-12-02，192.168.1.1 / NL68K）

在 **NLnet XiGuaPi V3（NL68K）** 上以 `root/quartz` 登录 LuCI，按「Dashboard → 5G 模组 → 网络/无线/DHCP → 系统/设备 → 服务/软件」逐页核对。真机固件 **`QuartzWrt test-wp18-20261201 (ImmortalWrt 25.12)`**，Linux 6.12.112；主上行是 **`wwan0` / 5G SA 中国联通**；蜂窝模组 **FM150-AE**。

| 维度 | 真机实际 | 草稿原假设 | 已调整 |
| :--- | :--- | :--- | :--- |
| 设备身份 | NLnet XiGuaPi V3 · test-wp18-20261201 · Linux 6.12.112 | Hiveton H5000M · QuartzWrt 0.2.2 | 原型/文档改用真机基线 |
| 主上行 | `wwan0` DHCP · 10.9.x/30 · IPv6 `2408:8459:…` · 19/15 Kbps · 2 分钟峰值 25.0/28.8 Mbps | 泛化「WAN · DHCP」+ 独立蜂窝卡 | 新增 **Uplink/主上行** 概念：`wan.ifname` 以 `wwan` 开头时，hero 显示「Uplink · 5G SA」，蜂窝卡标「主上行」 |
| 客户端 | **1 在线 / 2 活跃**；`quartzboat` 走 **eth0**；`Xiaomi-13` 有租约；`quartzwrt` 是路由器自身 | 12 台设备、2.4G/5G 分摊 | 首页/网络摘要改「1 在线 · 2 活跃」；拓扑节点按实际接口生成，不再假设 2.4G/5G 各有若干台 |
| Wi-Fi | **单 radio 5 GHz**（信道 36，5.180 GHz）· SSID **ImmortalWrt** · **WPA3 OWE** · 关联终端 **0** | 2.4G + 5G、2 个 SSID、12 台无线 | 无线页/拓扑按实际 radio 渲染；单个 5 GHz 节点；OWE 无密码 |
| 蜂窝 | FM150-AE · -91 dBm（Fair，3/5）· RSRQ -11 / SINR 13 / RSSI — · n78 **100 MHz** · PCI **160** · ARFCN 627264 · SCS — · TAC 7914240 · Cell ID — · CQI/AMBR 未上报 · SIM **1/2** · 37.6 °C · 3.81 V · USB 3.20 5000 Mbps · QMI · 偏好 3G+4G+5G | RG520N-EU · -84 dBm · 400/400 MHz · PCI 159 · SINR 25 · 80.3 GB | 蜂窝概览/连接与信号/系统三页全部改用实测字段；无上报字段显示「—/未上报」，不编造 |
| 流量口径 | Dashboard「This month **23.87 GB**」；5G 页「模组累计 **26 GB**（↓23.5 / ↑2.4）」；无重置计划 | 同一数字标「本月用量」 | 首页用「本月 23.87 GB」；蜂窝页用「模组累计 26 GB」并注明「来自模组统计，非运营商账单」 |
| 系统 | CPU 4.4% · 内存 275 MB / 3.84 GB · 存储 200.4 MB / 7.95 GB · 31.3 °C · 负载 0.16/0.10/0.06 · 169 进程 · 运行 16:47 | 27% / 187 MB / 51 °C / 0.53 / 158 / 0:37 | 首页与「全部指标」sheet 全部替换 |
| 服务与 Attention | 2/3 running：OpenClash **已停止**（v0.48.002，无配置）、Bandix 0.12.11（0.12.12-r1 可升级）、QuartzModem running；quartz-daemon 2s 采集 | 3 条服务全绿、无 Attention | 首页新增 **Attention 横幅**「1 项需要处理 · OpenClash 已停止」；服务卡改 4 条实际服务；软件包更新 banner 改 Bandix |
| 设备类页面 | **Screen Display**（320×172、当前页 Cellular、亮度 80%、Overview/Network/Cellular/System 四页）、**Fan Control**（运行中、30.6 °C、PWM 135/255 53%）、**CPU Freq**（ondemand、408 MHz–1.99 GHz） | 未覆盖 | 设置新增「设备」组；这三项需要 app-api 加法，列入 **Phase 2**，原型先展示只读状态 |
| 网络/系统工具 | **Diagnostics**（IPv4 Ping / Traceroute / Nslookup）、**Channel Analysis**（2.4/5 GHz 扫描）、**Processes**、**System Log**、**Backup / Flash Firmware**、**Terminal** | 仅 Logs；未覆盖诊断/信道/刷机 | 诊断/信道/刷机列 **Phase 2**；进程列表进 System 详情；**不做 root shell/Terminal** |
| 主题与字体 | MiSans VF · 浅色玻璃 + 壁纸 · opacity 20–100 / blur 0–80 · 默认跟随系统 | 深色 Obsidian、浅色 Field Notes、移除全局 opacity/blur | 浅色改 **Quartz Glass**（网页同源），深色保留 Obsidian；保留外观滑杆但默认 100% / 0px；字体推荐 MiSans 子集 |
| 单位 | 链接速率 **Kbps/Mbps**；Bandix 设备流量 **KB/s**；用量 **GB** | 统一 KB/s | 规则：**链路速率用 bit/s，用量用 bytes，Bandix 设备流量保持 bytes/s**；首页/蜂窝的 19/15、9.0/2.5 均为 Kbps |

**核对后确认的草稿缺陷（已修）**：

1. 把 WAN 当成以太网、把蜂窝当成并列卡，漏了「蜂窝就是主上行」这个事实；首页/网络/蜂窝现在都显式标注主上行。
2. 假设「2.4G + 5G、2 个 SSID、12 台无线终端」；实际是单 5 GHz radio、SSID ImmortalWrt、0 个关联终端、客户端走 LAN。拓扑与无线摘要已改为按实际 radio/接口渲染。
3. 蜂窝字段多处错误（型号、带宽、PCI、SINR、月流量）；已按 5G 模组页实测值修正。
4. 首页没有 Attention；实际 OpenClash 停止是用户需要立即看到的结论。已加 Attention 横幅并接入 App 详情。
5. 设置缺少设备类控制（屏幕/风扇/CPU）与固件/备份入口；已在 IA 与原型中补位，并明确 Phase 2 的 API 缺口。
6. 流量口径混淆（本月 vs 模组累计）；已分开标注并加「非运营商账单」说明。
7. 视觉方向与网页端脱节（网页是 MiSans + 浅色玻璃 + 壁纸）；已改为浅色 Quartz Glass / 深色 Obsidian 双模。
8. 单位不统一（App KB/s vs 网页 Kbps/Mbps）；已定 bit/s 与 bytes 的分工。

**对生产 App 的直接影响（本轮未改，已列入重构）**：

| # | 生产缺陷 | 证据 | 修复 |
| :--- | :--- | :--- | :--- |
| 1 | **速率单位是 bytes/s**：`formatRate` 把入参当字节/秒，WAN/蜂窝都显示 KB/s；网页端是 Kbps/Mbps | `lib/format.dart:19`；`cards.dart:648/656`；`cellular_page.dart:328/337` | 统一 `fmtLinkRate()` 出 bit/s；Bandix 单独 `fmtDeviceRate()` 出 bytes/s |
| 2 | **把模组累计流量标成「本月用量」**：`cellularMonthUsage` 直接用 `traffic.rxBytes`（累计） | `cellular_page.dart:58-59`；`cards.dart:674`；真机 5G 页写「模组累计 26 GB」，Dashboard 写「This month 23.87 GB」 | 模型分 `month`/`cumulative`；文案分「本月」「模组累计」；注明来源 |
| 3 | **客户端只有总数**：`clientsTotal` 只读 `clients.total`，没有 online/active | `lib/api/models.dart:249`；真机 Dashboard「1 device online / 2 active」 | 读 `clients.online/active`（契约已有则直接用，缺则补 daemon 字段）；首页/网络摘要展示 |
| 4 | **没有 Attention**：OpenClash 停止只体现在应用列表红点 | 真机 Dashboard「1 item needs attention」 | 加 `AttentionSpec`（服务停止/WAN 断/可升级/高温/快照过期）+ 首页横幅 |
| 5 | **没有主上行概念**：蜂窝卡只写「已注册」 | 真机 `Uplink` + `Primary uplink` | `wan.ifname` 以 `wwan` 开头 → hero「Uplink · 5G SA」，蜂窝卡「主上行」 |
| 6 | **条件 tab 实现需加固**：动态 branch 列表 + `indexWhere` 重算索引，易漂移；缺「曾见过但不可用」空态 | `shell.dart:23-32` | 固定 5 branch、只隐藏按钮；sticky `cellularSeen`；空态给原因；深链进能力说明页 |
| 7 | **没有设备类控制**：屏幕/风扇/CPU 频率仅在网页端 | LuCI Screen Display / Fan Control / CPU Freq | 设置 · 设备组；Phase 2 接 app-api |
| 8 | **没有诊断/信道分析/OTA** | LuCI Diagnostics / Channel Analysis / Backup-Flash | 分别列 Phase 2；不做 Terminal |

> 补充观察：网页 5G 模组页首屏约 5 秒才出数据（qmodem 上游 10 秒缓存），App 侧继续用 daemon `cellular` 慢车道快照，不直连整页 qmodem。真机截图含个人壁纸，**未入库**；本文只保留脱敏后的字段与数值。
>
> **生产热修进度（2026-12-03，v0.8.0 / build 22）**：上表 **1/2/3/6 已落地**（速率 bit/s、模组累计口径、在线/活跃、固定 5 branch + sticky 蜂窝）；模拟器连 NL68K 复验又发现并修复：
>
> 7. **空闲链路红屏（P0）**：`formatBitRate` 单位下标从 -1 起算，速率 <1000 bit/s 时 `units[-1]` 抛 `RangeError 0..2: -1`（概览/蜂窝页随机整页红屏，真机复现两次）。改为从 bps 起算，<1 Kbps 显示 `400 bps`。
> 8. **SIM 槽位空白/错切（P0）**：`get_sim_slot` 返回 `"\n0"` 的 0 基值，旧页按字符串读 → 槽位空白、SIM1/2 都不选中；且固定发 1/2 会把 Fibocom SIM1 切到 SIM2。现按能力表 `simSlots` 判进制、显示 1/2（Quectel 1 基原样）、原样回传；app-api 白名单补 `0`（需随固件重建）。
> 9. **概览 Uptime 截断**：`1 days 2...` → `1d 2:06` / `1天 2:06`。
> 10. **页面级读的类型崩溃**：高级页把 `{disabled_features:[...]}` 当裸数组强转，真机抛 `_Map is not a subtype of List`；已做两形态解析。另修 USB 模式回退、邻区空值「—」、短信单复数。
> 11. **IA v3 第一步**：路由器 tab 收敛为网络+安全域，上网设备提到网络组首位；系统/管理权/启动项/挂载点/计划任务/LED 迁入「设置 · 路由器系统」；去掉「原生/通用表单」能力 chip（对应 §7.8 P2/P3）。
> 12. **P2 网络域**：路由器 tab 顶部实时拓扑（Internet → WAN·wwan0 → 路由器 → LAN，按快照渲染，不编造 Wi-Fi 信道）+ 运营商/制式/主上行 + 2 分钟峰值；概览补 WAN 断开 / 服务停止 Attention 横幅。Wi-Fi radio 节点等快照有数据再加。
> 13. **P1 门禁**：CI 加 `dart format --set-exit-if-changed lib test` + `flutter analyze --fatal-infos`；4 张组件级 golden（卡片浅/深、列表组、tab bar），固定 390 宽/Linux 环境，不做整页 golden。
> 14. **P5 性能小步**：壁纸按屏宽 × DPR 解码（`cacheWidth`，上限 1920），避免全分辨率图片常驻内存。
> 15. **P3 蜂窝页签**：蜂窝首页拆为概览/连接/SIM 与短信/系统四页签；概览 KPI + 拨号，连接 Radio/Cell/Connection，SIM 槽位 + 短信/SIM 入口，系统硬件 + AT/维护。另修 qmodem `-300 °C` 温度哨兵显示。
> 16. **P4 配置审阅**：`applyConfigEdits` 统一在写入前弹「审阅变更」（字段标签 + 新值，敏感值 `•••`），所有页面（含 System 自管保存）共用；取消不写。
> 17. **设置维护组**：重启/重启服务/移除迁入独立「维护」组；连接组只保留设备与远程入口（对齐 §4.2 页面移动表）。
> 18. **P5 发布基线**：release arm64 split APK **42.2 MB**（universal 65.7 MB，-36%）；修复 `abiFilters` 与 `--split-per-abi` 冲突，CI 改为只出 arm64 split。
> 19. **Hero 主上行**：概览 Hero 在 `wan.ifname=wwan*` 时显示 `Uplink · 5G SA`，以太网 WAN 仍显示 `WAN`；补 2 例 widget 测试。
> 20. **v0.8.0 文档收口**：README 重写为 0.8.0 IA（拓扑/蜂窝页签/设置归位/审阅），截图更新为脱敏 v0.8.0 深色实机；Apps 计数 `3 apps`。
>
> 生产 Flutter 代码已改（0.8.0）；app-api 白名单改动在 `QuartzWrt-Packages`，本轮未构建/部署。真机只读访问，未保存任何配置。

---

## 2. 调研结论

### 2.1 设计语言

**Material 3 Expressive（Google I/O 2025）**：不是 M4，而是 M3 的表达力扩展；新增 flexible nav bar、button group、split button、shape morph 与 spring 动效，官方研究称部分 UI 识别速度最高提升 4×（其研究口径）。可直接采用的部分：

- **Standard spring** 作为默认（spatial damping 0.9 / stiffness 700），Expressive 的 0.6 阻尼只用于配对成功等 hero moment；
- **emphasized weight** 只给 KPI、选中 tab、主按钮，正文不加粗；
- **flexible nav bar / segmented** 用于底部导航与蜂窝内部页签；
- 圆角收敛到 8/12/16/28，不做卡片 shape morph。

**Apple HIG / iOS 26 Liquid Glass**：核心不是毛玻璃，而是「内容在底层滚动，控件与导航抬成独立功能层」；`regular` 模糊保证可读，`clear` 只用于媒体背景。**不要把 Liquid Glass 用在内容卡**；只借导航/浮层的材质、同心圆角、滚动边缘渐隐。

**同类路由器 App（UniFi / eero / Deco / Google Home / ASUS / GL.iNet）** 的共性：

1. 首页先给结论（是否正常），再给实时吞吐/拓扑/客户端，配置入口不在第一层。
2. **Clients 是高频任务**，应在一级或首页可见。
3. **Cellular 是 WAN/Link 的一种类型**，不是与「网络」平行的顶级域；GL.iNet 在 Internet 内分 Ethernet/Cellular 是最近似的心智。
4. 危险动作统一「说明影响 → 二次确认」，很少整块红色实心按钮。
5. 配网「发现 → 验证 → 连接」单任务流，先给结果再讲安全。

### 2.2 数据密集移动 UI 的硬指标

- 每屏 **1 个 hero + 2 个 secondary**；一张卡默认 **≤7 行**；三层「结论 → 摘要 → 诊断」。
- KPI 固定结构：label 12 → value 32/600 tabular → unit 12 → 可选 sparkline（40–64dp）。
- 类型 scale 用**整数 sp**：32 / 24 / 16 / 14 / 12；正文不小于 12，主正文 14；标识符 mono + tabular。
- 间距 4/8/12/16/24/32；屏幕 gutter 16–20；列表行 48–56；触控目标 ≥48dp。
- 正文对比度 ≥4.5:1，大字/图标 ≥3:1；状态色只做语义，永远「点 + 文案 + 图标」。
- Sparkline 优先于 gauge；每屏最多 1 个主图；实时数据不做逐轮动画；尊重 Reduce Motion。
- 状态五件套：loading / empty / error / populated / edge；错误必须回答「发生了什么 / 为什么 / 能做什么」。

### 2.3 Flutter 工程

**官方架构指南**（[docs.flutter.dev/app-architecture](https://docs.flutter.dev/app-architecture/guide)）建议 UI / Data 分层、Repository、MVVM、依赖注入、不可变模型；use-case/domain 层是 *Conditional*，逻辑简单时不强制。映射到本项目：

| 官方层 | 本项目实现 |
| :--- | :--- |
| View | `ConsumerWidget` / `ConsumerStatefulWidget`（现有页面） |
| ViewModel | Riverpod `Notifier` / `AsyncNotifier`（`SnapshotController` 等） |
| Repository | 新增抽象 + Provider；按 feature 就近放置 |
| Service | `ApiTransport`、mDNS、secure storage（已有） |

依赖规则：View → ViewModel → Repository → Service；禁止跨 feature import 另一个 feature 的 ViewModel/widget；跨域共享只走 Repository/Provider。

**Riverpod 3**：继续手写 provider（不引入 codegen）；`AsyncNotifier` 管异步 CRUD，`Notifier` 管同步 UI 状态；`family` 必须 autoDispose；页面用 `select` 缩小重建；表单草稿用页面局部状态，不放全局 provider；**默认 retry 10 次对 LAN 断网/401/404 不友好，需要白名单关闭**；`ProviderContainer.test()` + `overrideWithBuild` 做测试。

**go_router 18**：`StatefulShellRoute.indexedStack` 继续用；**branch 表固定 5 个**（首页/网络/蜂窝/应用/设置），蜂窝只**隐藏 tab 按钮**、不删 branch；`cellularSeen` sticky（曾经见过就保留入口，模组拔掉时进空态）；redirect 抽纯函数并单测；旧 `/network`、`/router/*` 保 redirect；升级 18.1.5；typed routes 暂不引入。

**性能**：Impeller 已是 Android 默认（API 29+，Flutter 3.50 文档口径）；重点不是 shader warmup，而是：页面顶层 watch 整个 snapshot、`BackdropFilter` 叠层、全分辨率壁纸未设 `cacheWidth`、运行时 SVG 解析、`Column`+`map` 长列表。用 profile release + DevTools 测，不靠肉眼。

**测试**：务实金字塔 70% unit / 20% widget+golden / 10% integration；golden 只做组件级（不做整页）；在 `ApiTransport`/Repository 边界用 fake，不 mock Dio 内部；CI 固定 Flutter 版本、字体、surface size。

### 2.4 对本项目的取舍

| 采用 | 调整 | 不采用 |
| :--- | :--- | :--- |
| 官方 UI/Data 分层、Repository、依赖注入 | 不引入完整 use-case 层；只在配置 diff/apply、配对、快照降级三处用 | Freezed 全量 codegen、双份 API/domain model |
| M3 Standard spring、emphasized weight、flexible nav | 不用 Expressive 回弹做数据界面 | M3 dynamic color（品牌蓝固定） |
| Liquid Glass 只用于 nav/sheet | 数据卡保持实色 + 发丝线 | 全屏/全卡玻璃、全局 opacity 滑杆 |
| **4 常驻 + 蜂窝条件（第 5 位，sticky）** | 4-tab（蜂窝并入 Network segmented）作为备选 | 永久 5 tab（无蜂窝设备出现死 tab） |
| 整数 sp、tabular、≥48dp、4.5:1 | CJK 走系统字体；拉丁可用品牌字 | CJK 全量 subsetting、内嵌 4MB 字体 |
| 组件级 golden + 3 条 integration | 不追整页 golden | 为 31k LOC 引入 deferred components |

---

## 3. 重构目标与原则

**目标**：把 App 从「网页 Dashboard 的手机版」变成「随身路由器仪表 + 移动优先控制台」；3 秒看懂，30 秒完成常用操作，危险操作可回滚。

1. **3 秒给结论**：首屏先回答「网络通不通、谁在用、有没有事」，再给证据。
2. **一个指标只有一个 owner**：概览只做摘要，详情页拥有完整数据；禁止跨 tab 复制。
3. **三层渐进披露**：结论 → 摘要（≤7 行）→ 诊断/全部指标。
4. **数字就是品牌**：tabular figures、等宽标识符、右对齐、固定精度。
5. **颜色只表达语义**：品牌色给行动/导航；绿橙红只给状态；永不颜色单独承载信息。
6. **chrome 后退，内容前进**：用 surface 层次和 1px 细线，不靠阴影和玻璃。
7. **动效解释变化**：Standard spring；实时数据不动画；尊重 Reduce Motion。
8. **危险动作安静但明确**：影响说明 + 二次确认 + 红字弱底；不可逆操作要求输入名称。
9. **一种组件语法**：Quartz kit 唯一；禁止 Material 默认件与自定义件混搭。
10. **为失败/空/过期设计**：每个页面都有 loading、empty、error、stale 四态。
11. **密度靠节奏，不靠缩小**：4/8 网格、16–20 gutter、48dp 命中区。
12. **UI 不出现实现细节**：不展示「原生/通用表单」、API 版本、内部键名、`__masked__`。

---

## 4. IA v3（推荐）

### 4.1 四个常驻 + 一个条件 tab

| tab | 显隐 | 内容 | 数据/动作 | 本轮变化 |
| :--- | :--- | :--- | :--- | :--- |
| **首页** | 常驻 | hero（主机名/在线/运行时间）+ 主上行吞吐与曲线 + 快捷动作 + 网络摘要 + 蜂窝摘要 + 系统 + 服务 | 快照 `host/net/system/clients/cellular/services`；快捷动作跳转 | 从 9 卡纵向堆叠改为「结论优先」；全部指标进 sheet |
| **网络** | 常驻 | 拓扑（**Internet → WAN/wwan0 → 路由器 → 5 GHz/LAN**，按实际 radio/接口渲染）+ 实时吞吐/2 分钟峰值 + 主上行 + 接口/无线/DHCP·DNS/静态路由/防火墙/上网设备 | 快照 `net/clients` + `config.*` | 原「路由器」tab 改名；**系统类配置移出**；新增拓扑、峰值与主上行；客户端区分「在线/活跃」 |
| **蜂窝** | **条件（第 5 位）**：`cellular.shown || cellularSeen` | 内部页签：**概览 / 连接与信号 / SIM 与短信 / 系统**（对应网页端 6 页签：概览/连接/信号/SIM/短信/系统） | 快照 `cellular` + `qmodem.*` | **不是永久 tab**；单页 20+ KV 拆成 4 页签；曾见过但当前不可用 → 空态；实测 FM150-AE 字段 |
| **应用** | 常驻 | 应用（服务控制）/ 软件包（可升级/已安装/搜索/记录） | 快照 `services` + `packages` | 实际服务 3 + daemon；OpenClash 停止进 Attention；Bandix 0.12.11 可升级 |
| **设置** | 常驻 | 路由器系统（系统/管理权/启动项/挂载/计划任务/LED）+ **设备（屏幕显示/风扇控制/CPU 频率，条件显示）** + 连接（远程/已配对/添加）+ 本机（外观/语言/关于）+ 维护（重启/重启服务/**固件与备份**/移除） | `config.*`/`luci.*` + 本机偏好 | 吸收原路由器 tab 的系统类页面；补真机存在的设备类入口；去掉能力 chip |

**为什么是 4+1 而不是永久 5 tab**：蜂窝在本项目是包含 SIM/短信/AT/邻区/锁频/模组维护的**深域**（现有 8 个页面），值得独立一位；但**不是每台固件都预装 qmodem/模组**（用户指出的关键场景），永久显示会在非蜂窝 SKU 上产生死 tab。所以：**4 个常驻 + 蜂窝条件第 5 位**，branch 永远固定 5 个，只隐藏按钮。

**蜂窝空态与深链**：
- **从未见过** qmodem/模组 → **不显示 tab**（没有能力就没有入口）。
- **曾见过（sticky `cellularSeen`），当前模组被拔/qmodem 被卸载/读取失败** → tab 保留，页面显示「蜂窝管理不可用」+ 原因（qmodem 未预装 / 未检测到模组 / 读取失败）+ 三步排查 + 刷新。**注意：qmodem 未装但模组仍可能提供 5G SA 主上行**，空态文案要区分「管理不可用」和「没有蜂窝硬件」。
- **深链 `/cellular` 在隐藏时** → 能力说明页（说明该固件未预装蜂窝管理），不落到不存在的 branch，也不静默 404。

### 4.1.1 能力矩阵：可选包/固件差异

App 的核心原则是**按能力显隐，不假设预装**。所有可选能力走同一张表：

| 能力 | 来源/包 | 检测 | 缺失时 App 行为 |
| :--- | :--- | :--- | :--- |
| **蜂窝数据/动作** | `qmodem` + 模组 + daemon `cellular` 采集器 | 快照 `cellular.shown/available` + **`reason`（qmodem_missing / no_modem / read_failed）** | 从未见过 → 不显示 tab；曾见过 → tab + 空态（按 reason 给文案）；深链 → 能力说明页。**不要求 `luci-app-quartzmodem` 存在**；qmodem 未装但模组提供 WAN 时，主上行仍显示 5G SA，只是没有蜂窝管理 |
| **蜂窝 UI（QuartzModem）** | `luci-app-quartzmodem` | 快照 `services` 条目 | 应用页不显示该行；蜂窝 tab 仍可用（qmodem+daemon 足够） |
| **Docker** | docker + daemon | 快照 `docker.available` | 概览不显示 Docker 卡；应用页只在 services 有条目时显示 |
| **Bandix** | quartz-bandix-bridge + daemon | 快照 `bandix.available` | 不显示流量卡/限速入口；应用页只在 services 有条目时显示 |
| **电池** | pcat-mgr | 快照 `battery.available` | 不显示电池卡（无电池设备） |
| **Tailscale** | tailscale 服务 | 快照 `services.tailscale` | 远程访问页给「未安装/未启用」引导；应用页不显示行 |
| **OpenClash / HomeBox / lucky / ttl / easytier** | 各自包 | 快照 `services` | 只显示已安装服务；未知服务走泛化行；停止状态进 Attention（如 OpenClash） |
| **屏幕/风扇/CPU** | 设备硬件 + 包 | Phase 2 `device.*` 能力 | 设置 · 设备组按行条件显示；全都没有 → 整组隐藏 |
| **网络诊断/信道分析** | Phase 2 API | `diagnostics.*` / `wifi.scan` | 没有 API 就不放入口，不做假按钮/WebView |
| **固件/备份** | Phase 2 / WP-9 OTA | `firmware.*` | 没有 API 就不放入口 |
| **未知 daemon 节** | 任意新节 | 快照顶层节 | 未被消费 → 通用 KV 卡；`available=false` → 不渲染（防假电池卡） |
| **未知服务** | 任意新探针 | `services` 条目 | 泛化行（名称 + 状态点）；不解析插件私有数据 |
| **app-api / daemon** | QuartzWrt 基线 | mDNS TXT + `info` / `status` | 缺失 → 发现页/手动地址显示「该固件未启用 App API（需 quartz-app-api + quartz-daemon）」，不静默失败 |
| **旧固件缺方法** | app-api 版本/方法面 | `-32601` / `data_unavailable` | 对应页面显示「该固件不支持此功能」降级说明；不崩、不假装成功 |

**结论**：可选包缺失不是异常，是正常 SKU 差异；App 必须**零死入口、零假按钮、零崩溃**，并在「曾经有、现在没有」时给原因。

### 4.1.2 Phase 2：真机存在、App 尚未覆盖

> 详细立项（2026-12-03）：[`docs/PHASE2-PLAN.md`](PHASE2-PLAN.md)，含 NL68K 真机接口证据、API 设计、能力矩阵与里程碑。

真机 LuCI 菜单里有、草稿原 IA 没有的页面，按「是否值得上手机」分类：

| 页面 | 真机实际 | App 方案 | API 缺口 |
| :--- | :--- | :--- | :--- |
| **屏幕显示** | 320×172、fb_gc9307、四页（Overview/Network/Cellular/System）、亮度 80%、夜间模式 | 设置 · 设备（仅带屏设备显示） | `device.screen.*`（读状态/切页/亮度/夜间） |
| **风扇控制** | 运行中、30.6 °C、PWM 135/255（53%）、温度曲线 | 设置 · 设备（仅带风扇设备显示） | `device.fan.*`（读状态/曲线/启停） |
| **CPU 频率** | ondemand、408 MHz–1.99 GHz、min/max 可调 | 设置 · 设备 · 高级 | `device.cpufreq.*` |
| **网络诊断** | IPv4 Ping / Traceroute / Nslookup | 网络 · 工具（Phase 2） | `diagnostics.ping/traceroute/nslookup` |
| **信道分析** | 2.4/5 GHz 扫描、信号/SSID/信道/宽度/模式/BSSID | 网络 · 无线 · 信道分析（Phase 2） | `wifi.scan` |
| **固件/备份** | 备份、恢复、恢复出厂、刷 sysupgrade 镜像 | 设置 · 维护 · 固件与备份（Phase 2，接 WP-9 OTA） | `firmware.*` / OTA 清单 |
| **进程** | Processes 列表（169 个） | 设置 · 系统详情（只读，Phase 2） | `system.processes` |
| **Terminal** | ttyd root shell | **不做**（安全边界） | — |
| **Quartz Theme** | 网页端 opacity/blur/壁纸/默认模式 | App 本机外观（本地，不写路由器） | 不新增；App 壁纸不上传 |

原则：**设备类控制必须按硬件能力协商**（`screen`/`fan`/`cpufreq` 不存在就隐藏）；**诊断/信道/OTA 需要新 API 才能做，不用 WebView 兜底**；**root shell 永不进 App**。

### 4.2 页面移动表

| 原位置 | 新位置 | 说明 |
| :--- | :--- | :--- |
| 路由器 · 接口/无线/DHCP·DNS/静态路由/防火墙 | **网络** | 网络域的配置 |
| 路由器 · 上网设备 | **网络** | 与拓扑/客户端同域 |
| 路由器 · 系统/管理权/启动项/挂载/计划任务/LED | **设置 · 路由器系统** | 系统域，和「路由器是谁」放一起 |
| 设置 · 远程访问/已配对设备/添加路由器 | **设置 · 连接** | 不变 |
| 设置 · 外观/语言/关于 | **设置 · 本机** | 不变 |
| 设置 · 重启路由器/重启服务/移除 | **设置 · 维护** | 不变，危险项分组；补「固件与备份」 |
| 真机 · Screen Display / Fan Control / CPU Freq | **设置 · 设备** | 条件显示；Phase 2 API |
| 真机 · Diagnostics / Channel Analysis | **网络 · 工具 / 无线** | Phase 2 API |
| 真机 · Backup / Flash Firmware | **设置 · 维护 · 固件与备份** | Phase 2，接 WP-9 OTA |
| 真机 · Processes | **设置 · 系统详情** | 只读；Phase 2 |
| 真机 · Terminal | **不做** | root shell 不进 App |
| 蜂窝首页 6 宫格 | **蜂窝页签** | 概览/连接与信号/SIM 与短信/系统 |
| 应用 · 应用/软件包 | **应用** | 不变，保留记录入口 |

### 4.3 路由

```text
/network
/network/interfaces   /network/wireless   /network/dhcp
/network/routes       /network/firewall   /network/clients
/cellular             /cellular/network   /cellular/sim
/cellular/sms         /cellular/at        /cellular/advanced
/apps                 /apps/detail/:id    /apps/log      /apps/bandix
/settings             /settings/system    /settings/admin
/settings/init        /settings/mounts    /settings/cron
/settings/led         /settings/remote    /settings/devices
/settings/appearance  /settings/firmware

# Phase 2（需 app-api 加法）
/network/diagnostics  /network/channel-analysis
/settings/device/screen  /settings/device/fan  /settings/device/cpufreq
```

- 旧 `/network` → `/network`（保留）；旧 `/router/*` → 对应新路径 301/redirect；旧 `/network/clients` → `/network/clients`。
- branch 表固定 5 个；蜂窝按钮按 `cellular.shown || cellularSeen` 显隐。深链 `/cellular`：曾见过但当前不可用 → 空态；从未见过 → 能力说明页（不 redirect 到别的 tab，也不 404）。
- redirect 抽纯函数 `resolveRedirect(path, hasRouter)`，配单测：未配对→`/discover`、旧路径→新路径、隐藏 tab→fallback（本轮不再有隐藏 tab）。

---

## 5. 视觉方向：Quartz Glass / Obsidian Instrument（双模）

### 5.1 概念

路由器是一台**仪器**：有信号、有吞吐、有温度、有链路。视觉上像专业网络分析仪/示波器，而不是网页卡片：

- **近黑石墨底**，不用纯黑；面板用 surface 层次 + 1px 发丝线，不用卡片阴影。
- **等宽数字**：吞吐/百分比/速率全部 tabular，右对齐；IP/MAC/AT 用 mono。
- **衬线主机名**：`quartzwrt` 这类拉丁主机名用编辑感衬线，形成「设备身份」焦点；中文仍用无衬线。
- **一个行动色 + 三个数据色**：行动蓝只给导航/主按钮；网络数据青、蜂窝数据琥珀、状态绿/橙/红只表状态。
- **玻璃跟随浏览器/网页端**：底部导航、sheet、确认条默认玻璃；**浅色数据卡也允许低透明度 + blur（Quartz Glass，网页同源）**，默认 100% / 0px；深色数据卡默认实色，保证可读性与性能。
- **浅色 = Quartz Glass**：MiSans + 壁纸 + 玻璃面板 + 蓝色 accent，和网页端同一身份；深色 = Obsidian Instrument（同一组 token 的石墨派生），不是另做一套皮肤。

### 5.2 Token（草案）

**颜色**（实测对比度按 WCAG 2.2；括号为深色下的近似值）：

| 角色 | Dark | Light | 用途 |
| :--- | :--- | :--- | :--- |
| bg | `#0A0C0F` | `#F4F5F7` | 页面底 |
| surface | `#12161B` | `rgba(255,255,255,.80)` + blur 18 | 卡片/列表；浅色为玻璃（网页同源） |
| surface-strong | `#12161B` | `rgba(255,255,255,.92)` | hero/大数字面板 |
| surface-2 | `#171C23` | `#F3F4F6` | well/次级块 |
| surface-3 | `#1D242D` | `#E9EBEF` | 分段选中/raised |
| line | `rgba(255,255,255,.07)` | `rgba(15,23,42,.08)` | 1px 发丝线 |
| text | `#EDF1F6` | `#101318` | 主文本（≈15:1） |
| text-2 | `#A4AEBA` | `#59636F` | 次级（≈7:1 / 6:1） |
| text-3 | `#808B98` | `#6B7583` | 三级/标签（≈5:1 / 4.6:1） |
| accent | `#5B9DFF` | `#1F6FEB` | 行动/导航（≈6.5:1 / 4.8:1） |
| data | `#5AD0E6` | `#0A8FB0` | 网络曲线/数据条 |
| ok / warn / err | `#35D07A` / `#FFB02E` / `#FF5D5D` | `#0A7D45` / `#A35C00` / `#C02121` | 状态语义 |

> 现状 `#007AFF` 在 `#2C2C2E` 上约 3.47:1、白底约 4.02:1，作为正文链接色不达标；本轮换掉。数据色与行动色分离：曲线不用 accent，避免一屏两种语义抢焦点。

**字体**：

| Token | 规格 | 用途 |
| :--- | :--- | :--- |
| display | 30/34/600（衬线） | 主机名、设备身份 |
| title | 24/30/600 | 页面标题 |
| heading | 16/22/600 | 卡片/分组标题 |
| body | 14/20/400 | 正文、表单值 |
| secondary | 12/17/400 | 辅助说明、时间 |
| label | 12/14/600 + 0.10em | 分组标签、tab label |
| metric | 32/38/600 mono | hero KPI |
| metric-s | 20/26/600 mono | 卡片 KPI |

字体栈：UI `MiSans / Noto Sans CJK SC / SF Pro Text / Roboto / system-ui`；显示 `Iowan Old Style / Charter / Noto Serif CJK SC / Georgia`；数字 `SF Mono / Roboto Mono / Noto Sans Mono`。**实施时全部落到整数 sp**。真机网页端已用 **MiSans VF**；App 建议打包与固件同源的 **MiSans GB2312 子集（约 4 MB）**，系统 CJK 作为回退；体积敏感时只保留系统字体（见 §9）。

**单位/格式**：

- **链路速率用 bit/s**：Kbps / Mbps / Gbps（Dashboard、hero、蜂窝拨号、实时吞吐）。
- **用量用 bytes**：MB / GB（内存、存储、本月/累计流量）。
- **Bandix 设备流量保持 bytes/s**（网页端同款）；不要把 WAN 速率和 Bandix 速率混在同一单位列。
- **本月 vs 模组累计**分开标：`本月 23.87 GB` 与 `模组累计 26 GB（↓23.5 / ↑2.4）`，并注明「来自模组统计，非运营商账单」。

**间距 / 圆角 / 尺寸**：

- 间距：4 / 8 / 12 / 16 / 20 / 24 / 32；页面 gutter 20，卡片 padding 16，卡片间距 12，区块间距 24。
- 圆角：控件 8、按钮/segment 10–12、卡片 16、hero 20、sheet 22；同心规则：外 16 + padding 8 → 内 8。
- 行高：主列表 56、密集列表 48、触控 48；图标 21（tab）/18（行内）/16（chevron）。

**动效**：

| 场景 | 时长/曲线 |
| :--- | :--- |
| 按压 | 90ms，scale 0.98 / opacity 0.92 |
| 颜色/选中 | 150ms `cubic-bezier(.2,0,0,1)` |
| 页面 push | 220ms，上滑 4px + fade |
| sheet | 240ms，spring（Standard） |
| 确认条 | 180ms，fade + 4px |
| 数据刷新 | **不做动画**；数值变化 >2% 才做 200ms 过渡 |
| 配对成功 | 400ms，Expressive 一次 |

触感：tab/segment `selectionClick`；开关/下拉 `lightImpact`；危险确认出现 `mediumImpact`；配对成功 `confirm`；滚动/轮询不震。

### 5.3 组件清单

`QzScreen`（页面壳）· `QzSection`（分组标签）· `QzPanel`（实色卡）· `QzHero`（大面板）· `QzStat`（KPI）· `QzListRow`（56/48 行）· `QzStatusChip`（点+文案）· `QzSignalBars` · `QzSparkline` · `QzTabs` / `QzSegmented` · `QzSheet` · `QzFormRow` · `QzStickyBar`（应用/审阅）· `QzConfirmBar`（90s）· `QzIcon`（1.7px 线稿）。

规则：**一个强调色**（行动）、**数据色只表数据**、**状态色只表状态**；不用 Material 默认件；不做「每张卡都同质」；不加装饰性渐变/发光/噪点。

### 5.4 浅色模式：Quartz Glass（网页同源）

真机网页端是 **MiSans + 壁纸 + 玻璃面板 + 蓝色 accent**，默认「跟随系统」。App 浅色模式按同一身份派生：

- 底：中性石英渐变/用户壁纸（App 本地，不上传）；默认不是纯白。
- 面板：`rgba(255,255,255,.80)` + `blur 18 / saturate 1.15`；hero 用 `.92`；发丝线 8% 黑。
- 文字近黑；数据色加深（青→`#0A8FB0`、琥珀→`#A35C00`）保证对比；卡片 1px 线 + 极轻阴影。
- 外观设置保留 opacity（20–100）/ blur（0–80）/ 默认模式 / 壁纸，和网页端对齐；**默认 100% / 0px**，低于 70% 给可读性提示；App 不写路由器 `/www/quartz-wallpaper/`。
- 深色模式同一组 token 派生为 Obsidian Instrument（石墨实色、发丝线、等宽数字）；用户调 opacity 时按同一玻璃规则叠加，最多 1 层 blur。

浅色不是「白底 + 大蓝按钮」，按钮仍是 40/48 高、圆角 10、文字 14。

### 5.5 明确不做

- 不做全屏/全卡玻璃；不做动态取色；不做渐变 hero；不做 2×2 等权 KPI 墙。
- 不做「原生/通用表单」这类实现档位 chip；不展示 API 版本/内部键名。
- **不用永久 tab 展示未安装能力**；条件 tab 固定 branch、只隐藏按钮；不出现死入口/假按钮。
- 不做 root shell / Terminal；不做 WebView 插件页。
- 不把「模组累计」标成「本月用量」；不把 WAN 速率和 Bandix 速率混用单位。
- 不做整页 golden；不做 deferred components。

---

## 6. 关键界面改版

### 6.1 首页

**旧**：hero + 9 卡纵向堆叠；系统 7 行、网络 6 行、蜂窝 20+ 行；首屏只有 hero + 系统卡。
**新**（原型 01/02，按 NL68K 实测）：

- **顺序 = 结论优先**：Attention（有则显示）→ hero（Uplink/主上行）→ 快捷动作 → 网络（客户端/Wi-Fi）→ 蜂窝 → 系统 → 服务。首屏先看到「通不通 / 谁在用 / 有没有事」，系统指标后置。
- **Attention**：真机有 1 项（OpenClash 已停止）；有则显示黄色横幅「1 项需要处理 · OpenClash 已停止」+ 去处理；无则整条隐藏。
- **hero**：`quartzwrt`（衬线）+ 在线/局域网；`Uplink · 5G SA` + `wwan0 · dhcp` + 19/15 Kbps + 曲线 + IPv4 10.9.*.*（点按展开）+ 运行 16:47。
- **快捷动作** 4 格：无线 / 客户端 / 更新 / 重启（不高亮、不抢 accent）。
- **网络摘要**：ImmortalWrt · 5 GHz · 信道 36 · 0 终端；`1 在线 · 2 活跃`；WAN 5G SA / LAN 192.168.1.1 / 无线 0 终端。
- **蜂窝摘要**：5G 模组 · FM150-AE；`主上行 · 已注册`；5G SA · n78 · 中国联通；-91 dBm（3/5）+ 9.0/2.5 Kbps + 本月 23.87 GB。
- **系统**：CPU 4.4% / 内存 275 MB / 温度 31.3 °C；负载 0.16/0.10、169 进程、存储 200 MB；「全部指标」进 sheet。
- **服务**：4 条实际服务（OpenClash 已停止红点、Bandix 0.12.11、QuartzModem、quartz-daemon）+「全部 4」。
- 每卡 ≤7 行；折叠规则：超过 6 行的未知节进通用详情，不在首页铺开。

### 6.2 网络

**旧**：12 项分组列表，带「原生/通用表单」chip；没有实时拓扑。
**新**（原型 03，按 NL68K 实测）：

- **拓扑按实际链路生成**：`Internet（IPv4 · IPv6 可达）→ WAN · wwan0（5G SA · 10.9.*.*）→ quartzwrt（在线 · 16:47）→ 5 GHz（0 终端 · 信道 36）/ LAN · br-lan（2 活跃 · eth0）`。**只有一个 5 GHz radio 就只画一个 Wi-Fi 节点**，不写死 2.4G/5G 两个。
- **实时吞吐**：19/15 Kbps + 小曲线；`2 分钟峰值 ↓ 25.0 Mbps · ↑ 28.8 Mbps`；`中国联通 · 5G SA · 主上行`；IPv4/IPv6 打码（点按展开）。
- **配置**：接口（`wwan0 5G SA · LAN 192.168.1.1/24`）/ 无线（`ImmortalWrt · 5 GHz · 0 终端`）/ DHCP 与 DNS（`2 个活动租约 · 租期 12 小时`）/ 静态路由；安全：防火墙；局域网：上网设备（`1 在线 · 2 活跃 · quartzboat`）。
- **不再出现**系统/管理权/启动项等系统项（移到设置），也不再出现能力 chip。
- **Phase 2 工具**：网络诊断（Ping/Traceroute/Nslookup）、信道分析（2.4/5 GHz 扫描）需要新 API；v0.8 不放入口，避免假按钮。

### 6.3 蜂窝

**旧**：单页 650 行，信号块 + 拨号 + 5 栏 KV + 6 宫格；一屏 20+ 行。
**新**（原型 04/09，按 FM150-AE 实测）：

- **条件显示（sticky）**：从未见过 qmodem/模组 → 不显示 tab；曾见过但当前不可用 → tab + 空态；深链 → 能力说明页。
- 内部页签：**概览 / 连接与信号 / SIM 与短信 / 系统**；对应网页端 6 页签（概览/连接/信号/SIM/短信/系统）的移动端归并；页面标题保留，页签吸顶。
- **概览**：`5G 模组 · FM150-AE`（QuartzModem 是**可选 UI 包**，不是蜂窝数据的前提）；`主上行 · 已注册`；5G SA · n78 · 中国联通；**-91 dBm（Fair，3/5）**；RSRQ -11 dB · SINR 13 dB · RSSI —；曲线；主小区 n78 · PCI **160** · ARFCN 627264。
- KPI：本月 23.87 GB / 拨号时长 16:47 / 信号质量 一般。
- **拨号卡**：9.0 / 2.5 Kbps；IPv4 10.9.*.*；APN 3gnet、MTU 1500；`QMI · 网络偏好 3G+4G+5G`；重拨/断开/日志。
- **连接与信号**：服务小区（NR n78、ARFCN 627264、PCI 160、上下行 100/100 MHz、SCS —、TDD、MCC/MNC 460/01、TAC **7914240**、Cell ID —、CQI/AMBR **未上报**）；邻区（只读）；频段锁定（危险确认）。
- **SIM 与短信**：SIM 就绪、槽位 **1/2**、可切换、运营商中国联通、ICCID 打码；短信列表 + 写信/同步。
- **系统**：USB 拨号模式 QMI、IMEI（掩码）、模组重启、AT `/dev/ttyUSB1`、流量统计「**模组累计 26 GB**（↓23.5 / ↑2.4）· 未设置重置计划」；硬件区：FM150-AE / fibocom / 固件 `89602.1000.00.03.07.17` / USB 3.20 5000 Mbps / 37.6 °C / 3.81 V。IMEI/IMSI/ICCID 留在「5G 模组」页，不进快照。
- **口径**：首页「本月 23.87 GB」与蜂窝页「模组累计 26 GB」分开；后者注明「来自模组统计，非运营商账单」。
- 空态：标题「蜂窝管理不可用」+ 按 reason（qmodem 未预装 / 未检测到模组 / 读取失败）给说明 + 三步排查 + 刷新；**从未见过不显示 tab，曾见过才显示空态**。qmodem 未装但模组提供 WAN 时，主上行仍显示 5G SA，空态只说明「管理不可用」。

### 6.4 应用

**旧**：应用/软件包双子段，行内信息不错，但缺少更新摘要；软件包版本 diff 过长截断。
**新**（原型 05/10，按真机服务）：

- 子段仍是应用/软件包；应用行 = 图标 + 名称 + 状态/版本/设备数 + 状态点；点进详情 sheet/页。
- **实际服务**：Bandix（运行中 · 0.12.11 · 3 台设备）、OpenClash（已停止 · v0.48.002 · 无配置，红点）、QuartzModem（运行中 · FM150-AE · 5G SA）、quartz-daemon（运行中 · 采集 2s）。未安装的 Docker/Tailscale 不显示。
- 软件包：顶部更新 banner「1 个软件包可升级 · Bandix 0.12.11 → 0.12.12-r1」+「全部更新」；已安装行给版本/占用；记录入口保留。
- 空态：无服务/无软件包/索引不可用分别给说明与动作，不白屏。

### 6.5 设置

**旧**：系统设置·路由器 + 设备控制 + 应用设置；路由器 tab 另有系统/管理权/启动项/挂载/计划任务/LED。
**新**（原型 06，按真机菜单）：

- 身份卡：gem + 主机名 `quartzwrt` + `NLnet XiGuaPi V3 · 已配对` + 在线；指纹短串放页脚。
- 路由器系统：系统 / 管理权 / 启动项 / 挂载点 / 计划任务 / LED 配置（从原路由器 tab 迁入）。
- **设备**（真机新增）：屏幕显示（320×172 · 当前页 蜂窝 · 亮度 80%）、风扇控制（运行中 · 30.6 °C · PWM 53%）、CPU 频率（ondemand · 408 MHz–1.99 GHz）。**按硬件能力条件显示；Phase 2 接 API**。
- 连接：远程访问 / 已配对设备 / 添加路由器。
- 本机：外观（跟随系统 · 100% · 模糊 20px，对齐网页端）/ 语言 / 关于。
- 维护：重启路由器 / 重启服务（红字弱底）/ **固件与备份**（当前 test-wp18-20261201，Phase 2 接 WP-9 OTA）/ 移除路由器独立一组。
- 所有危险动作底部确认层；复杂表单全屏页，不用 sheet 套 sheet。**不做 Terminal/root shell**。

### 6.6 配置表单与 90 秒确认

**旧**：字段页 + 底部保存 + 90s 确认条；确认条与内容重叠，页面级 modal，易与网页端 apply 抢锁。
**新**（原型 07/13/14，按真机无线）：

- 全屏配置页：页头（返回 / 标题 / 审阅）+ 说明条 + 字段分组 + 底部 sticky「N 项更改 / 审阅并应用」。
- 字段行：label + 当前值 + 说明；点击进底部编辑层（SSID/加密/信道）；敏感字段只显示掩码，留空=保持。
- 真机无线：SSID **ImmortalWrt**、加密 **WPA3 OWE**、**无密码**、信道 **36 · 80 MHz**、隐藏 SSID 关、**0 个关联终端**；密码行显示「— / OWE 无需密码」，不再伪造 `••••`。
- 审阅层：逐项 diff（旧 → 新），确认应用；**没有更改时不给应用按钮**。
- 应用后：顶部 sticky 确认条（90s 倒计时 + 进度线 + 保留/立即回滚）；内容整体下移，不遮挡标题；保留=落盘，回滚=`config.rollback`。
- 全局只允许一个 apply：App 侧 apply 协调器串行化；不要并行打开两个配置页；与网页端 apply 互斥的提示保留。
- 危险字段（LAN IP/无线加密/隐藏 SSID）先说明影响，再进审阅。

### 6.7 配对 / 发现

**旧**：发现列表 + 配对 sheet（指纹分组 + 密码）；文案直接出现 TOFU/指纹。
**新**（原型 08/12，按真机）：

- 发现：品牌 gem + 「发现 1 台路由器」+ 设备行（`quartzwrt` / NLnet XiGuaPi V3 / 192.168.1.1 / 可验证）+ 配对/按地址添加；空态给排查建议。
- 配对：底部 sheet 展示指纹分组 + 固件 `test-wp18-20261201` + 管理员密码 + 取消/配对；主文案说「核对路由器身份」，指纹细节收进「这是什么？」。
- 30 秒完成；错误 inline（密码错误/超时/指纹变化），不弹窗叠弹窗；重刷固件指纹变化 → 阻断 + 重新配对。
- v1.1 可评估 6 位配对码/3 个词（SAS），需要固件侧配合；本轮保持 TOFU + 指纹，只改表达。

### 6.8 状态矩阵（必须实现）

| 页面 | Loading | Empty | Error | Edge |
| :--- | :--- | :--- | :--- | :--- |
| 首页 | 骨架/上次快照 + 灰字 | 无数据节 → 「—」 | 连接丢失横幅 + 保留旧数据 | 超长主机名/无 WAN/无蜂窝/Attention 0 项 |
| 网络 | 拓扑占位 | 无无线/无客户端 | 采集器未运行 | **单 radio / 0 关联终端 / 仅 5 GHz** / 多 WAN / IPv6 超长 |
| 蜂窝 | 页签骨架 | **从未见过 → tab 不显示**；曾见过但不可用 → 按 reason（qmodem 未装/无模组/读取失败）三步排查 | 模组读取失败 | 多模组/SIM 不可切换/无 RSRP 时隐藏曲线/本月 vs 模组累计/qmodem 未装但 WAN 仍 5G SA |
| 应用 | 行骨架 | 无服务/无软件包 | 索引不可用/旧固件 | 长包名/版本 diff 超长/OpenClash 停止/未安装服务不显示 |
| 设置 | 静态 | — | 配置读取失败 | 指纹变化/未配对/**无 screen/fan 硬件 → 隐藏设备组** |
| 配置 | 字段骨架 | 无更改（禁用应用） | 写入/apply 失败 | 掩码字段/**OWE 无密码**/90s 超时/0 终端 |
| 配对 | 扫描中 | 0 台设备 + 手动地址 | 密码错误/超时/指纹不符 | 多路由器/远程地址/固件版本串超长 |

---

## 7. 工程重构

### 7.1 目标目录

```text
lib/
  main.dart
  app/
    app.dart
    bootstrap.dart
    router/            # router.dart, routes_*.dart, guards.dart
  core/
    design/            # tokens/, theme/, components/, icons/, design.dart
    l10n/              # ARB + generated
    platform/          # lifecycle, permissions, storage
    utils/
  data/
    api/               # transport, envelope, DTOs
    repositories/      # cross-feature repositories
    services/          # mDNS, tailnet, prefs
  features/
    overview/          # presentation/, data/
    network/           # presentation/, config/, data/
    cellular/
    apps/
    settings/
    shell/
test/
  unit/  widget/  golden/
integration_test/
tool/                  # ui_lint, l10n_unused, size_check
```

设计系统先留在 app 内；出现第二个消费者（平板/桌面）再抽 local package，避免过早 monorepo 化。

### 7.2 状态与数据层

- **拆 `app_state.dart`**：`core/session`（registry/token/active router）、`data/api`（transport/envelope）、`features/network/endpoint`（端点/failover）、`features/overview/snapshot`（轮询/降级）、`features/tailnet`。保留旧 provider 名为 facade，UI 零改动迁移。
- **Repository**：每域一个抽象 + fake；`SnapshotRepository`（轮询/缓存/降级）、`ConfigRepository`（read/write/apply/rollback）、`PackagesRepository`、`CellularRepository`。
- **ViewModel**：`AsyncNotifier` 管异步读取/刷新；`Notifier` 管同步 UI；页面用 `select` 订阅字段；`family` + autoDispose；`ref.onDispose` 取消 timer/subscription。
- **表单状态**：配置草稿留在页面局部（`StatefulWidget`/局部 Notifier），不进全局 provider；apply 由一个 `ConfigApplyCoordinator` 串行化。
- **Riverpod 3**：`ProviderScope(retry:)` 关闭 401/404/认证/传输错误重试；不上 mutations/offline（experimental）；测试用 `ProviderContainer.test()`。
- **go_router**：branch 表常量 + widget test；redirect 纯函数；旧路径 redirect；升级 18.1.5。
- **Uplink 派生**：`wan.ifname` 以 `wwan` 开头 → `UplinkKind.cellular`，首页 hero 显示「Uplink · 5G SA」，蜂窝卡标「主上行」；以太网 WAN → 「Uplink · DHCP」；不要把蜂窝当并列卡。
- **单位单一来源**：`fmtLinkRate()` 只出 bit/s（Kbps/Mbps/Gbps），`fmtBytes()`/`fmtUsage()` 只出 bytes（MB/GB）；Bandix 设备流量单独 `fmtDeviceRate()`（bytes/s）；禁止页面自行格式化。
- **流量口径**：`cellular.traffic.cumulative` 与 `cellular.traffic.month` 分开建模；UI 文案分别用「模组累计」「本月」；后者注明「非运营商账单」。

### 7.3 拆 god file

| 文件 | 现状 | 拆法 |
| :--- | :--- | :--- |
| `overview/cards.dart` | 1,351 | `overview/cards/system_card.dart` / `network_card.dart` / `cellular_card.dart` / `clients_card.dart` / `bandix_card.dart` / `docker_card.dart` / `generic_card.dart` |
| `widgets/quartz/quartz_controls.dart` | 1,185 | 每控件一个文件：`qz_button.dart`、`qz_field.dart`、`qz_toggle.dart`、`qz_segment.dart`、`qz_spinner.dart`… |
| `router/config_common.dart` | 1,014 | `config/schema.dart`（字段模型）、`config/draft.dart`（diff/dirty）、`config/apply.dart`（90s 协调）、`config/widgets/`（表单/审阅/确认条） |
| `cellular_page.dart` | 650 | `cellular/overview_tab.dart`、`network_tab.dart`、`sim_tab.dart`、`advanced_tab.dart`、`signal_panel.dart` |

目标：单文件 ≤500 行，单 widget ≤200 行；每拆一个补 widget/golden 测试，视觉零 diff。

### 7.4 设计系统 v2

- `QuartzTokens` 补 typography/spacing/radius/motion/icon size/text scale；全部 `ThemeExtension` + `lerp` 单测。
- `Qz*` 组件一个文件一个；debug-only `/dev/ui` 组件画廊；组件级 golden（亮/暗、默认/pressed/disabled）。
- `ui_lint` 升级：禁止 `fontSize:`、`Color(0x`、`Icons.`、`Colors.white/black`、非 token 圆角/间距；新代码零豁免，旧代码 ratchet。
- 可访问性：`MediaQuery.textScalerOf`（Android 14 非线性缩放），固定高度改 minHeight；触控 ≥48dp；Semantics 标签；对比度门禁。
- 图标：保留 SVG 线稿；列表内用预编译 vector 或 icon font；release 确保 const IconData 以便 tree shaking。
- 模糊：浅色玻璃面板 + nav/sheet 允许 `BackdropFilter`，同时最多 1 层；深色默认只 nav/sheet；滚动时降级为半透明纯色；低端机/`blurSigma=0` 关闭。
- 字体：MiSans GB2312 子集（与固件同源）+ 系统 CJK fallback；用 `FontVariation`/weight 映射；golden 固定字体。

### 7.5 l10n

817 key 不需要拆 ARB。规则：feature 前缀（`settingsRemoteTitle`）；未使用 key 检查脚本；CI 校验生成文件 diff；禁止手改 `app_localizations*.dart`；新增文案必须 zh/en 同时进。

### 7.6 性能

- 页面顶层 `ref.watch(snapshotProvider)` 改为 `select`；快照轮询只重建消费字段。
- 壁纸 `Image.file` 设 `cacheWidth`（按屏宽）；启动 `precacheImage`；noise tile 保持小图 repeat。
- 列表用 `ListView.builder`/`SliverList`；固定高度用 `itemExtent`；不用 `shrinkWrap`。
- `BackdropFilter` 限 1–2 层；`RepaintBoundary` 只包 sparkline/blur/chrome，不包整页。
- 发布：`flutter build apk --release --split-per-abi --target-platform android-arm64`（单 arm64 APK，~42 MB；不再用 universal 65.7 MB）；`--analyze-size` 看 native tailnet 库占比；`--split-debug-info` 留存符号。

### 7.7 测试与 CI

- 金字塔：70% unit（Repository/Notifier/纯函数）、20% widget+golden、10% integration。
- 必补：Repository/Notifier 测试；redirect 纯函数；Shell 固定 5 branch + 蜂窝按钮显隐/空态；`Qz*` 组件 golden；3 条 Android 冒烟（配对、快照降级、深链）。
- CI：`dart format --set-exit-if-changed`、`flutter analyze --fatal-infos`、`riverpod_lint`、`ui_lint` 0、golden job、nightly integration；固定 Flutter 3.47.7 与字体。
- 发布前：VM 配置面 17/17 + 路由器后端 15/15；App e2e 32+；NL68K（192.168.1.1）与 H5000M 真机走查。

### 7.8 迁移路线（strangler）

| 阶段 | 时间 | 内容 | 验收 |
| :--- | :--- | :--- | :--- |
| **P0 基线与门禁** | 1 周 | 记录启动/frame/APK size；CI 加 format/fatal/riverpod_lint/golden；ui_lint ratchet | 绿色门禁 + 基线报告；业务零改动 |
| **P1 设计系统 v2** | 2 周 | tokens/typography/motion/组件/golden/画廊；Qz 组件替换旧 bridge | analyze 0、golden 通过、视觉零 diff |
| **P2 外壳 + IA v3** | 2–3 周 | **4 常驻 + 蜂窝条件 tab**、固定 5 branch、路由迁移/redirect、首页、网络、设置归位 | 旧深链全 redirect；e2e 通过；无蜂窝/有蜂窝两种 AVD 走查 |
| **P3 蜂窝/应用/设置** | 3 周 | 蜂窝 4 页签 + 空态；应用双子段；设置分组 + 设备组只读 | 真机 NL68K / H5000M 蜂窝全流程；无模组空态 |
| **P4 配置/配对** | 2 周 | 配置表单/审阅/90s 确认；配对文案/错误态；OWE 无密码 | VM 17/17 + 15/15；90s 回滚实测 |
| **P5 性能与收口** | 1–2 周 | profile、blur/壁纸、列表、包体；删旧代码/文档 | 真机无 jank；size 报告；v1.0 |
| **Phase 2（另立项）** | — | 屏幕显示 / 风扇控制 / CPU 频率 / 网络诊断 / 信道分析 / 固件与备份 / 进程 | app-api 加法 + 设备专项验收；不在 v0.8 阻塞 |

每阶段一个可回滚 PR；主干始终可发版。Phase 2 需要 app-api 新方法（§4.1.1），不放进本轮 UI 重构。

---

## 8. 版本与发布建议

- **v0.8.0**：IA v3 + 设计系统 v2 + 首页/网络/蜂窝/设置（UI/IA，不改 API）；设备组只读/条件显示。
- **v0.9.0**：架构收口（拆 state/god file、golden、CI），视觉零 diff。
- **v1.0.0**：真机验收 + 性能 + 文档完成后发布；APK 仍 arm64。
- **v1.1+ / Phase 2**：屏幕显示/风扇/CPU、网络诊断/信道分析、固件与备份；需要 app-api 加法，单独立项。
- 若用户希望一次性完成，可合并为 v1.0，但回归定位成本高；建议两段。

---

## 9. 待拍板

| # | 事项 | 推荐 | 备选 |
| :--- | :--- | :--- | :--- |
| 1 | IA：**4 常驻 + 蜂窝条件第 5 位（sticky）** + 系统配置移设置 + 设置「设备」组 | **采纳**（原型已按此画） | 永久 5 tab；或 4 tab + Network 内 segmented LAN/Cellular |
| 2 | 视觉：浅色 Quartz Glass + 深色 Obsidian Instrument | **采纳**（网页同源 + 夜间仪表） | 单一深色；或完全照搬网页玻璃 |
| 3 | 浅色：MiSans + 壁纸 + 玻璃面板 + 蓝 accent | **采纳**（默认 100% / 0px） | 白卡 + 大蓝按钮 |
| 4 | 蜂窝条件 tab + sticky + 空态 | **采纳**（4 常驻 + 条件第 5） | 永久 5 tab（非蜂窝 SKU 出现死 tab） |
| 5 | 字体：MiSans GB2312 子集 vs 系统 CJK | **MiSans 子集**（与固件同源，+约 4MB） | 仅系统 CJK（体积小，但和网页端不一致） |
| 6 | golden/截图 CI | **采纳**组件级 golden + 发版截图 | 只保留人工 AVD 走查 |
| 7 | 版本节奏 | **v0.8 UI → v0.9 架构 → v1.0** | 一次性 v1.0 |
| 8 | 配对码（SAS） | v1 保持 TOFU+指纹，只改表达 | 与固件一起做 6 位码（v1.1） |
| 9 | 外观 opacity/blur/壁纸 | **保留**（对齐网页 20–100 / 0–80；默认 100/0；最多 1 层 blur） | 移除全局滑杆 |
| 10 | 设备类控制/网络工具/OTA | **Phase 2 另立项**（screen/fan/cpufreq、诊断/信道、固件备份） | 本轮一起做（需先加 app-api） |
| 11 | Terminal / root shell | **不做**（安全边界） | — |

---

## 10. 风险

| 风险 | 影响 | 缓解 |
| :--- | :--- | :--- |
| IA/路由变更破坏肌肉记忆/深链 | 中 | 旧路径全 redirect；发版说明；e2e 深链用例 |
| **可选能力误显/死 tab/索引漂移** | 高 | 固定 5 branch、只隐藏按钮；`cellular.shown || cellularSeen`；空态给原因；快照/服务驱动所有可选入口；测试「无蜂窝/有蜂窝」两套 shell |
| **把单 radio/0 终端当成异常** | 高 | 拓扑/无线页按实际 radio/assoclist 渲染；空态明确「0 终端」不是错误 |
| **设备类页面没有 API** | 高 | Phase 2 先加 app-api；v0.8 只读/条件显示，不做假按钮 |
| 视觉重构期功能冻结 | 中 | strangler + feature flag；每阶段可回滚 |
| 配置 apply 全局单例/网页端互斥 | 高 | 单一 `ConfigApplyCoordinator`；串行；明确提示 |
| 浅色玻璃/壁纸性能 | 中 | 最多 1 层 blur；cacheWidth；低端机降级；默认 100/0 |
| **单位/口径不一致（Kbps vs KB/s、本月 vs 累计）** | 高 | 统一 `fmtLinkRate`/`fmtUsage`；蜂窝流量双字段；单测/快照断言 |
| golden 假失败 | 低 | 组件级、固定字体/尺寸、Linux 单环境 |
| CJK 字体/缩放溢出 | 中 | MiSans 子集 + 系统 fallback + minHeight + 1.3–2.0 缩放测试 |
| 同期改 API | 高 | 本轮 App-only；契约加法（设备/诊断/OTA）另立项 |

---

## 11. 参考

**设计**

- Material 3 Expressive：<https://m3.material.io/blog/building-with-m3-expressive>
- M3 Motion / Typography / Shape：<https://m3.material.io/styles/motion/overview>
- Apple HIG Materials / Tab Bars：<https://developer.apple.com/design/human-interface-guidelines/materials>
- Apple Liquid Glass 发布：<https://www.apple.com/newsroom/2025/06/apple-introduces-a-delightful-and-elegant-new-software-design/>
- WCAG 2.2 Contrast / Target Size：<https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html>
- Vercel Geist Colors / Typography：<https://vercel.com/geist/colors>

**竞品**：UniFi、eero、TP-Link Deco、Google Home、ASUS Router、GL.iNet（App Store 页面，见调研记录）。

**工程**

- Flutter 官方架构指南：<https://docs.flutter.dev/app-architecture/guide>
- Flutter 架构建议：<https://docs.flutter.dev/app-architecture/recommendations>
- Riverpod 3：<https://riverpod.dev/docs/whats_new>；retry：<https://riverpod.dev/docs/concepts2/retry>；testing：<https://riverpod.dev/docs/how_to/testing>
- go_router：<https://pub.dev/packages/go_router>
- Flutter 性能：<https://docs.flutter.dev/perf/best-practices>；Impeller：<https://docs.flutter.dev/perf/impeller>
- Flutter 测试：<https://docs.flutter.dev/testing/overview>
- Android 14 非线性文字缩放：<https://docs.flutter.dev/release/breaking-changes/android-14-nonlinear-text-scaling-migration>

---

## 附录 A · 原型怎么用

1. 浏览器打开 `design/重构草稿/QuartzWrt-App-可交互原型.html`。
2. 顶部可切换 7 个屏：首页 / 网络 / 蜂窝 / 应用 / 设置 / 配置表单 / 配对；右上「浅色」切深浅。
3. 可交互：
   - 底部 tab、蜂窝四页签、应用双子段；
   - IP 点按展开/收起；
   - 配置页改 SSID/隐藏 SSID → 底部「N 项更改」→ 审阅 → 确认应用 → 90s 确认条；
   - 配对页点设备 → 指纹/密码 sheet → 配对成功回首页。
4. 数据以 **NL68K 真机（192.168.1.1，2026-12-02）** 为演示基线；个人壁纸未入库，浅色用中性石英渐变代替。未接 `quartz-app-api`，不代表实时固件状态。
5. 截图复跑：`python3 design/重构草稿/shot_refactor.py`（输出 `design/shots/refactor/`）。
6. 浅色 = Quartz Glass（网页同源）；深色 = Obsidian Instrument；两套共用 token。
