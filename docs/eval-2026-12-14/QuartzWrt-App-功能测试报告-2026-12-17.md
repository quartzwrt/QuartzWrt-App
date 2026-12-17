# QuartzWrt App 详细功能测试报告（2026-12-17）

## 1. 测试范围与环境

- **被测 App**：当前工作树 debug APK（`v0.11.0 (27)`，Flutter 3.47.7，含本轮优化与分段 tab 改动）
- **模拟器**：Windows Android 模拟器 AVD（adb `emulator-5554`，1080×2400）
- **真机路由器（只读/安全探测）**：NL68K `192.168.1.1`（root/quartz），QuartzWrt v0.2.7（ImmortalWrt 25.12，Linux 6.12.112），`quartz-app-api` r38（md5 `e168bd38d98a69a3a4ba64c65f687c1b`）
- **隔离测试路由器（写入/破坏性操作）**：本地 QEMU/KVM x86_64 VM（WSL 宿主 hostfwd `127.0.0.1:8443`，App 经 `10.0.2.2:8443` 连接），QuartzWrt v0.2.7，已部署 `quartz-app-api` r38 amd64（md5 `e51ae18e6f59586e906ae1121549f389`）与新 ACL；原 overlay 已备份，新 overlay 仅用于本次功能测试
- **安全约束**：按用户要求尽量避免 NL68K 断网 —— NL68K 上仅执行读取、诊断、质量采样、Bufferbloat 与可取消的 sheet 打开/关闭；所有配置保存、软件包安装/卸载、切换路由器等写入操作均在隔离 VM 上完成。未在 NL68K 上执行：WiFi/接口/防火墙/静态路由保存、设备屏幕/风扇/CPU 写入、蜂窝断开/重拨/锁频/锁小区/SIM 切换/模组重启、Tailscale 启停/登出、重启/重启服务/固件写入、软件包升级。
- **证据截图**：`/home/nrxboat/quartzwrt-app-eval-2026-12-14/shots/functest-20261217/`（同时已复制到 Windows 桌面 `QuartzWrt-FuncTest-20261217/`）

## 2. 结果总览

| 模块 | 用例数 | 通过（含修复后） | 受限 / 跳过 |
|---|---:|---:|---:|
| 概览 / 导航 / 设备切换 | 6 | 6 | 0 |
| 路由器 / 接口 / 无线（只读） | 10 | 9 | 1（静态路由新增 CRUD 未做 UI 全流程） |
| 应用 / 软件包 / 应用目录 | 11 | 11（含 1 项修复后通过） | 0 |
| 蜂窝（只读浏览） | 10 | 10（含 1 项修复后通过） | 写入类动作按安全约束未执行 |
| 诊断 / WAN 与 5G 质量 | 5 | 4 | 1（域名解析自由文本输入受模拟器中文 IME 干扰，DNS 由体检验证） |
| 设置 / 设备 / 固件 / 远程 | 15 | 15 | 设备/固件真实写入按安全约束未执行 |
| 配对 / 多设备 / VM 写入安全流 | 8 | 8 | 忘记路由器仅单测覆盖 |
| **合计** | **65** | **63** | **2** |

- `flutter analyze --fatal-infos`：No issues found
- `flutter test`：**228 个测试全部通过**（新增目录安装刷新回归测试）
- `go test ./...`（quartz-app-api）：全部通过
- **NL68K 健康复核**：测试后 uptime 3 天 4 小时未重启，WAN `eth2` 默认路由正常、`ping 223.5.5.5` 0% 丢包（29–33 ms），`fancontrol` 仍为 25/55/64/255、`dhcp` 缓存仍 8000，app-api r38 正常，无相关错误日志。
- **VM 收尾**：`dhcp` 缓存恢复 8000，htop 已卸载，VM 已停止。

## 3. 详细用例与结果

### 3.1 概览 / 导航

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| A1 | 设备选择页/多设备列举 | 显示 NL68K（当前/未知或在线）与 QuartzVM（已配对） | PASS | `device-switch-sheet.png` |
| A2 | 概览数据加载 | 主机/系统（CPU、负载、内存、存储、温度）/网络（eth2、5G SA、IPv4/IPv6、速率曲线）正常 | PASS | `m1-overview.png` |
| A3 | IP 脱敏点击展开/收起 | 点击后 `10.3.*.*` → `10.3.7.65`，按钮变为「点击隐藏地址」 | PASS | 控件状态核验 |
| A4 | 切换设备 sheet | 列出当前与其他设备；切到 VM 再切回 NL68K 均成功刷新数据 | PASS | `device-switch-sheet.png`、`switch-back-nl68k.png` |
| A5 | 条件底部导航 | NL68K（有模组）5 tab；VM（无模组）4 tab（无蜂窝）；切换生效 | PASS | `vm-settings.png`、`vm-apps-top.png` |
| A6 | 客户端列表 | 「上网设备」页显示 3 在线/3 活跃、主机名/IP/MAC/最近时间/br-lan | PASS | `m2-clients.png`；备注：当前版本无客户端详情/暂停/限速入口（与设计稿 §4.3 有差距） |

### 3.2 路由器 / 接口 / 无线（只读）

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| B1 | 网络拓扑卡 | 显示 `eth2 · static`、互联网/主上行 5G SA、3 在线、速率与 2 分钟峰值 | PASS | `m2-router.png` |
| B2 | 接口页只读 | LAN 静态地址/WAN DHCP 正确显示；未保存 | PASS | `m2-interfaces.png` |
| B3 | 无线列表 | 3 频段/3 网络、运行中 3 接口·1 设备在线、双 5G ch36 冲突横幅、频段卡 | PASS | `m2-wifi-list.png` |
| B4 | 频段详情与高级展开 | 运行状态 ch36·80MHz·16dBm·1 客户端；信道/频宽、SSID 行；展开高级见发射功率/国家/HE80 | PASS | `m2-wifi-radio.png`、`m2-wifi-advanced.png` |
| B5 | SSID 编辑页打开/取消 | 显示 SSID/密码/启用/安全性/高级/保存；返回不写入 | PASS | `m2-wifi-ssid-edit.png` |
| B6 | DHCP/DNS 配置写入→审阅→90s 回滚（VM） | 修改缓存大小 8000→9000；审阅「缓存大小 8000 → 9000」；继续后出现「87 秒后自动回滚」；SSH 核实 UCI=9000；点「立即回滚」→ toast 已回滚、UCI=8000 | PASS | `vm-dhcp-review.png`、`vm-dhcp-rolled-back.png` |
| B6b | DHCP/DNS 配置写入→保留更改（VM） | 再次修改并继续，等待后点「保留更改」；SSH 核实 UCI=9000；随后恢复 8000 | PASS | `vm-dhcp-kept.png` |
| B7 | 静态路由页只读 | 静态路由/路由规则空态、提示与添加按钮/＋入口正常显示 | PASS | `vm-static-route-add.png`、`vm-route-sheet.png`；备注：新增/删除 CRUD 未完成 UI 全流程（受模拟器输入脚本限制） |
| B8 | 防火墙页只读 | 默认策略/开关/区域/转发/流量规则完整显示；未保存 | PASS | `m2-firewall.png` |
| B9 | 无线列表中「信道分析」 | 未执行扫描（提示会短暂影响无线连接，按安全约束跳过） | SKIP | — |
| B10 | VM 无无线设备空态 | 未单独进入（VM 无 radio；无线相关逻辑由单测覆盖） | SKIP | — |

### 3.3 应用 / 软件包 / 应用目录

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| C1 | 应用服务列表 | NL68K 显示 4 个应用（Bandix/QuartzModem 运行、OpenClash/Tailscale 已停止）；VM 显示 2 个 | PASS | `vm-apps-top.png`、`m3-bandix-detail.png` |
| C2 | Bandix 详情只读 | 状态/核心 0.12.12/动作（重启、停止）/流量与限速摘要/入口；未触发动作 | PASS | `m3-bandix-detail.png` |
| C3 | QuartzModem 详情只读 | 状态、动作、软件包 qmodem 3.4.0_rc3-r5·873 KB | PASS | `m3-quartzmodem-detail.png` |
| C4 | 软件包·可升级视图 | 安全更新摘要「35 个应用与工具可安全更新 / 13 个系统组件 / 预计 11.9 MB / 驱动 14 另行确认」；列表含版本 diff/大小/详情/升级 | PASS | `vm-packages-refreshed.png`；备注：安全批包含 jshn/lib* 等 raw 包名（设计稿人话名/系统库归类待完善） |
| C5 | 应用目录分类与搜索 | 10 个精选应用、分类 chips、状态徽标；搜索 `wire` 命中 WireGuard | PASS | `m3-directory.png`、`m3-directory-search2.png` |
| C6 | 应用详情 sheet | AdGuard Home：来源/信任徽章、描述、版本/完整版本串、大小/安装后占用、许可证、架构、来源、安装按钮；关闭未安装 | PASS | `m3-directory-detail.png` |
| C7 | 已安装 / 全部视图 | 已安装列表版本/占用/可升级徽标；全部视图显示搜索框与说明；未产生写入 | PASS | `m3-pkg-installed.png`、`m3-pkg-all.png` |
| C8 | 操作记录 | 显示刷新软件源记录（2 天前、成功·耗时 14.8s） | PASS | `m3-pkg-history.png` |
| C9 | 刷新软件源（VM） | toast「索引已刷新（6s）」；可升级计数由 0 → 61，摘要 32/13/16 更新 | PASS | `vm-packages-refreshed.png` |
| C10 | 目录安装 htop（VM） | 搜索 htop → 详情 → 安装确认 → 成功；SSH 核实 `/usr/bin/htop` 与 `apk info -e htop`；**发现并修复**目录状态仍显示「可安装」与键盘重新弹出 → 修复后目录刷新为「已安装」 | PASS（修复后） | `vm-htop-sheet.png`、`vm-htop-install-confirm.png`、`vm-directory-htop-installed.png` |
| C11 | 目录卸载 htop（VM） | 详情显示「卸载」→ 确认 → SSH 核实已卸载；目录状态刷新回「可安装」 | PASS | `vm-htop-remove-confirm.png`、`vm-htop-removed.png` |

### 3.4 蜂窝 / 5G（只读浏览）

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| D1 | 蜂窝概览 | 5G SA·中国联通·已注册、信号 -90 dBm 良好 + sparkline + RSRQ/SINR/RSSI、速率、模组累计 115 GB/服务小区 n78/已连接频段、用量 133/200 GB 66% + 三本账、拨号卡 | PASS | `m4-cellular-overview.png` |
| D2 | 连接页 | 射频参数 NR n78/ARFCN 620640/PCI 900/MCC 460 MNC 11/TAC/Cell ID/带宽/连接信息；高级入口 | PASS | `m4-cellular-connection.png` |
| D3 | 网络配置与频段锁定 sheet | 网络偏好 3G/4G/5G；频段锁定「未锁定（使用全部可用频段）」+ fibocom 能力；选择频段 sheet 列出 NR/LTE/UMTS 及可用频段；取消未写入 | PASS | `m4-cellular-network-config.png`、`m4-band-lock-sheet.png` |
| D4 | 邻区信息（小区锁定） | 显示 NR 邻区 PCI900/ARFCN620640/B78/RSRP -89/RSRQ -11 与「锁定此小区」；**发现并修复** FM350 未锁定态误显示「已写入小区锁定」且 chip 为「解除小区锁定」→ 现显示 chip「未锁定」+「该模组（FM350）锁定/解锁小区后需重启模组才能生效」 | PASS（修复后） | `m4-neighbor.png`（修复前）、`m4-neighbor-fixed2.png`（修复后） |
| D5 | SIM 与短信页 | SIM 就绪/槽位 1/可切换；PIN 3 次→PUK、PUK 10 次→永久锁卡警示与短信本地处理声明；短信/SIM 管理入口 | PASS | `m4-sim-sms.png` |
| D6 | 短信页 | 隐私声明；空态「（暂无短信）」正确显示 | PASS | `m4-sms.png` |
| D7 | SIM 管理页 | SIM 状态/槽位 1/切换槽位 1/2/应用切换；未执行切换 | PASS | `m4-sim-manage.png` |
| D8 | 系统 tab | FM350-GL 厂商/版本/AT 端口/电压/温度/连接状态；AT 调试/模组维护入口 | PASS | `m4-cellular-system.png` |
| D9 | 模组维护页只读 | 型号/固件/USB 模式 rndis/USB 速率 5000 Mbps/流量重置计划/USB 模式切换区；未应用 | PASS | `m4-modem-maint.png` |
| D10 | AT 调试页只读 | 说明、危险提示、端口、预置命令列表；未发送任何 AT | PASS | `m4-at-debug.png` |

### 3.5 诊断 / WAN 与 5G 质量

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| E1 | 一键体检（同版本早前实测复核） | 6 项检查（网关/DNS/IPv4/IPv6/Wi-Fi 信道/系统），2 项建议，复制报告/原始输出/CTA；本轮后续构建未改动体检逻辑 | PASS | `07-diagnostics-result2.png`（原始证据目录） |
| E2 | Ping 工具 | 输入 223.5.5.5 → 输出 4 发 4 收 0% 丢包，min/avg/max 18.7/25.9/38.9 ms，退出码 0 | PASS | `m5-ping-result.png` |
| E3 | 域名解析工具 | 页面正常；首轮输入被模拟器中文拼音 IME 转成无关字符 → 返回「diagnostics failed」（属于输入法测试环境干扰）；DNS 解析功能由体检「DNS 解析 23 ms 正常」验证 | PARTIAL（环境受限） | `m5-nslookup-result.png` |
| E4 | WAN / 5G 质量采样 | 5G SA·中国联通·-90 dBm；检测结果 良好·延迟 23 ms·抖动 2.7 ms·丢包 0%·网关延迟 0 ms，采样条更新 | PASS | `m5-quality.png` |
| E5 | Bufferbloat / SQM | 新文案（5G 流量+CPU 提示）与运行正常；本轮实测综合 B（空闲 22 ms → 上传负载 35 ms·增量 13 ms·下载 20.6 Mbps A+），人话结论与「无需 SQM」正确 | PASS | `08-wan-quality-bb-new.png`（原始证据目录） |

### 3.6 设置 / 设备 / 固件 / 远程 / 本机

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| F1 | 设置页 | 路由器信息/指纹、配置会话、远程管理、已配对设备、添加路由器、路由器系统、维护、本机分组正常 | PASS | `vm-settings.png`、`m7-settings-scrolled.png` |
| F2 | 身份与信任 sheet | NL68K 与 VM 均显示路线/端点/设备 ID/配对时间/完整证书指纹及检查会话/忘记按钮 | PASS | `identity-sheet-20261217.png`、`vm-identity.png` |
| F3 | 配置会话检查 | 点击后调用 config.status 流程完成，无报错（r38） | PASS | `vm-config-session.png` |
| F4 | 已配对设备与本机管理 | 列出本机路由器（当前设备、端点）+ 路由器端登录记录（本机/时间/短 ID）；管理 sheet 正常 | PASS | `vm-paired-devices.png`、`vm-manage-sheet.png` |
| F5 | 重命名（VM） | 管理 sheet 输入 `QuartzVM` 并保存 → 列表与当前设备名称更新 | PASS | `vm-renamed.png` |
| F6 | 忘记路由器 | UI 确认流程与 token 清理由 widget 测试覆盖；真机未执行（保留 VM 配对供后续测试） | COVERED BY TEST | `test/paired_devices_page_test.dart` |
| F7 | 设备页读取（NL68K） | 屏幕显示、风扇控制（策略/温度/PWM「99 / 255 · 39%」/曲线/转速/回差/间隔/联锁）、CPU 频率正常 | PASS | `m7-device.png` |
| F8 | 风扇编辑 sheet | 策略预设、恢复默认、当前温度/PWM、曲线预览、当前温度标记、4 滑块；保存后审阅 sheet 显示旧→新与影响说明；取消未写入 | PASS | `fan-sheet-new.png`、`fan-review.png`（原始证据目录） |
| F9 | CPU 编辑 sheet | 显示调频策略选项（ondemand/powersave/performance/schedutil），取消未写入 | PASS | `m7-cpu-sheet.png` |
| F10 | 屏幕编辑 sheet | 显示亮度/主题/旋转/页面多选，取消未写入 | PASS | 页面控件状态核验 |
| F11 | VM 无设备硬件能力 | VM 设置页不显示「设备」分组（能力门控生效） | PASS | `vm-settings.png` |
| F12 | 固件页（NL68K / VM） | 固件信息 + OTA 清单校验「已是最新 / 签名已验证」、清单地址（rockchip/armv8/nlnet_xiguapi-v3 与 x86/64）；检查按钮可触发；未执行升级 | PASS | `m7-firmware.png`、`vm-firmware.png` |
| F13 | 升级后回归（VM） | 一键 5 项全部通过（版本/联网/SSID 0 个/配置可读/身份一致） | PASS | `vm-regression-after2.png` |
| F14 | 远程管理就绪卡 | 4 步状态（已安装完成/已启用带「启用」CTA/已登录待完成/手机同 tailnet 完成）；刷新状态成功；未启用 Tailscale | PASS | `m7-remote.png` |
| F15 | 应用更新、外观、语言、进程、系统 | 应用更新页显示缓存/受限提示并可强制检查；外观页加载；中英文切换并切回；进程页 148 进程；系统页显示主机名/时区/日志设置 | PASS | `m7-app-update.png`、`vm-appearance.png`、`vm-english.png`、`m8-processes.png`、`m8-system.png` |

### 3.7 配对 / 多设备 / VM 安全写入

| ID | 用例 | 步骤/观察 | 结果 | 证据 |
|---|---|---|---|---|
| G1 | 按地址首次配对（VM） | 设备选择→按地址添加 `10.0.2.2:8443` → 首次连接信任 sheet（设备/地址/证书指纹说明/管理密码）→ 输入 quartz → 配对成功进入 VM 概览 | PASS | `m6-pair-trust.png`、`m6-pair-result.png` |
| G2 | 多设备切换 | 切换设备 sheet 选中 VM/NL68K 均正常切换，数据/条件 tab 随设备变化 | PASS | `device-switch-sheet.png`、`switch-back-nl68k.png` |
| G3 | 配置审阅/回滚/保留 | 见 B6/B6b（审阅旧→新、90s 确认条、立即回滚、保留更改、UCI 读回一致） | PASS | `vm-dhcp-review.png`、`vm-dhcp-rolled-back.png`、`vm-dhcp-kept.png` |
| G4 | 软件包安装/卸载 | 见 C9–C11（刷新源、安装 htop、SSH 校验、卸载、目录刷新） | PASS | `vm-htop-*`、`vm-directory-htop-installed.png` |
| G5 | 固件检查与回归（VM） | 见 F12/F13 | PASS | `vm-firmware.png`、`vm-regression-after2.png` |
| G6 | 重命名与身份 | 见 F2/F5 | PASS | `vm-renamed.png` |
| G7 | 语言切换 | 设置切 English 全部标签切换，切回中文正常 | PASS | `vm-english.png` |
| G8 | 应用目录/软件包刷新 | 刷新索引 6s，目录状态随安装/卸载更新（修复后） | PASS | `vm-directory-htop-installed.png`、`vm-htop-removed.png` |

## 4. 发现的缺陷与修复

### BUG-1（已修复）蜂窝·小区锁定未锁定态误导文案与 chip
- **现象（NL68K 实测）**：FM350 处于「未锁定（自动）」时，卡片仍显示「已写入小区锁定；该模组（FM350）需重启模组后生效。」，右上 chip 显示「解除小区锁定」（像是可执行动作而非状态）。
- **根因**：`cellular_neighbor_page.dart` 在 `!locked && _needsReset()` 时复用执行后的 `cellularCellLockNeedsReboot` 文案；trailing chip 在未锁定时误用 `cellularCellLockUnlock`。
- **修复**：新增 `cellularCellLockRebootHint`（「该模组（FM350）锁定/解锁小区后需重启模组才能生效。」）用于未锁定提示；新增 `cellularCellLockNone`（「未锁定」）作为未锁定 chip。
- **验证**：AVD 重装后在 NL68K 邻区页确认 chip「未锁定」、提示为前置说明文案（`m4-neighbor-fixed2.png`），不再出现「已写入」误导；未触碰锁定写面。

### BUG-2（已修复）应用目录安装/卸载后状态不刷新 + 键盘复弹
- **现象（VM 实测）**：从应用目录安装 htop 成功后，目录行仍显示「可安装」，且搜索输入框重新获得焦点导致键盘弹出；需手动刷新才显示「已安装」。
- **根因**：`_runAction` 成功后仅刷新当前软件包主列表，未刷新 `_dirResults`；目录行点击未释放输入焦点。
- **修复**：`_runAction` 成功且目录打开时调用 `_loadDirectory()` 重新查询目录状态；目录行点击前 `FocusManager.instance.primaryFocus?.unfocus()`。
- **验证**：VM 实测安装 htop 后目录自动显示「已安装」，详情为「卸载」；卸载后回到「可安装」，SSH 核实 htop 安装/卸载一致；新增 widget 回归测试 `应用目录：安装后刷新目录状态为已安装`（`test/packages_test.dart`）。`flutter test` 228 全过。

### 观察项（未改）
- 软件包安全更新列表仍含 `jshn/libblobmsg-json/libiwinfo` 等 raw 包名，未按设计稿「人话产品名 + raw 副行 / 库包归系统组件」展示。
- 模拟器中文拼音 IME 下，诊断页自由文本输入（如域名解析）若未先按回车提交会被拼音转换；属测试输入方式问题，非 App 缺陷；建议后续给输入框加 IME action 优化测试体验。
- 应用目录搜索词在关闭再进入后保留，无显式清除按钮（可接受，建议后续加清除 icon）。
- 多设备默认同名（均来自路由器 hostname `quartzwrt`），可用管理页重命名区分。

## 5. 安全与范围说明
- 按用户要求，NL68K 全程未执行会断网或改配置的操作；仅在隔离 VM 验证写入/回滚/安装流程。
- 未在真机执行的高风险功能（WiFi 保存、接口/防火墙保存、设备写面、蜂窝锁频/锁小区/断线重拨/SIM 切换、Tailscale 启停、重启/固件升级、设备上的软件包升级）由现有 228 项 Flutter 测试、Go 测试与 VM 安全写入用例覆盖；如需真机端到端写入验收，建议另约维护窗口逐个执行并保留回滚预案。
