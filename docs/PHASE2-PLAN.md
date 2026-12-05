# Phase 2 立项：设备控制、诊断与固件维护

> 状态：**v0.9.0 已发布（2026-12-05）**；M0–M5 完成，备份/刷机转入 WP-9。
> **WP-19（2026-12-05）**：App 自更新（GitHub Release → 下载 → 签名校验 → 系统安装器）
> + 固件更新检测（只读，引导到 LuCI 签名 OTA）；App 源码版本 0.10.0（构建 25）。
> 前置版本：App v0.8.0（build 22，IA v3 收口）
> 发布版本：App v0.9.0（build 23）+ `quartz-app-api` r30
> 范围：App + `quartz-app-api`（必要时含 LuCI 插件/设备层）
> 原则：**没有 API 不放入口；不做 WebView 兜底；root shell 永不进 App。**

## 0. 进度

- **M0 ✅ 代码完成**：app-api `device.*` 四个只读方法 + 单测（`phase2/device-api`）。
- **M1 ✅ 代码完成 + 真机验收**：App 设置 · 设备只读页 + 能力门控；
  app-api r19 部署 NL68K 后三项读数正确（屏幕/风扇/CPU）。
- **M2a ✅ 真机验收**：屏幕亮度写 10–100（App 滑块 + `device.screen.set`），NL68K 80→89→80。
- **M2b ✅ 真机验收**：主题 light/dark 写入；旋转参数已实现并单测（真机保持 180°）。
- **M2c ✅ 屏幕页面**：pages 多选写入，NL68K 4→3→4 恢复。
- **M2d ✅ 真机验收**：风扇曲线 start_temp 25→30→25（PWM 111→恢复 159）；CPU governor schedutil→ondemand→schedutil（温度 31.9–32.5°C）。
- **M3 ✅ 真机验收**：Ping / Traceroute / Nslookup 均返回；注入/范围校验单测覆盖。
- **M4 ✅ 真机验收**：信道分析页扫描到 10 个邻区；2.4/5/6 GHz 按 mhz 判定。
- **M5a ✅ 真机验收**：进程表 148 条（ps w，只读，无 kill）。
- **M5b ✅ 固件状态只读**：描述/发行版/版本/修订/target/OTA 源；备份与刷机未做（高危，接 WP-9）。
- **Phase 2 只读回归 20/20 PASS**（NL68K，2026-12-04）：`dev/accept-phase2.sh`，覆盖 device.* / diagnostics.* / wifi.scan / system.processes / firmware.status，不调用写方法。
- 包：**r30**（含 device/诊断/扫描/进程/固件状态 + 0 基 SIM 槽位修复），已热装 NL68K 并回归 20/20。
- **发布收口（2026-12-05）**：App v0.9.0（build 23）已 tag/Release（CI 构建 arm64 split APK 42.3 MB）；
  `phase2/device-api` 已合入 Packages `main`（`f4f5146`），Builder feed 锁定同 SHA；
  r30 已补齐 **x86_64 / aarch64_generic / aarch64_cortex-a53** 三架构包并更新本地 feed 快照。
- 剩余：固件备份/刷机（WP-9 高危专项）；r30 公共 feed/镜像发布按固件版本窗口执行。
- **WP-19 已落地（2026-12-05）**：App 自更新 + 固件更新检测；新增 `lib/api/github.dart`、
  `lib/features/update/`、`lib/native/updater.dart`，Android 侧 FileProvider +
  `REQUEST_INSTALL_PACKAGES` + `quartz/updater` MethodChannel；CI 增加 version
  consistency、tag 构建 release keystore 硬门禁、`.apk.sha256` 资产。真机自更新
  安装链路待发布 v0.10.0 后验收；固件刷机仍不在 App 内执行。

## 1. 目标

把真机网页端已经具备、但 App 尚未覆盖的“设备类控制 / 网络工具 / 固件维护”能力补进 App：

1. 设置 · 设备：屏幕显示、风扇控制、CPU 频率（按硬件能力条件显示）。
2. 网络 · 工具：Ping / Traceroute / Nslookup；无线 · 信道分析。
3. 设置 · 维护：固件与备份（接 WP-9 OTA）；系统详情里的进程列表（只读）。

不改变现有 IA：仍是 4 常驻 tab + 条件蜂窝；Phase 2 只加“设置 · 设备/维护”和“网络 · 工具”入口。

## 2. 真机证据（NL68K / XiGuaPi V3，2026-12-03 只读探查）

### 2.1 屏幕（quartz-screen r10）

```text
/etc/init.d/quartz-screen        /usr/sbin/quartz-screen
uci show quartz-screen
  main.enabled=1      main.brightness=80   main.theme=dark
  main.rotate=180     main.interval=8      main.pages=overview network cellular system
  main.operator=auto  main.temp_unit=c     main.clock_24h=1
  main.show_ipv6=1    main.show_peaks=1    main.show_clients=1
  main.status_file=/var/run/quartz/status.json
  night.enabled=1     night.start=23:00    ...
```

- 当前页/运行态可从 `/var/run/quartz/status.json` 或 `quartz-screen` 进程参数获取；本轮先只暴露配置与运行态，不做复杂渲染控制。
- 写 UCI 后需要 `reload`/`restart` 才生效；亮度/页面切换属低风险，旋转/禁用属中风险。

### 2.2 风扇（fancontrol 2.0.0 / luci-app-fancontrol）

```text
uci show fancontrol
  settings.enabled=1          start_temp=25   full_speed_temp=40
  hysteresis=3                start_speed=64  max_speed=255
  kick_speed=255  kick_ms=500 fail_safe_speed=255
  exit_speed=255  temp_div=1000 interval=5
sysfs:
  /sys/devices/platform/pwm-fan/hwmon/hwmon2/pwm1
  /sys/devices/platform/pwm-fan/hwmon/hwmon2/pwm1_enable
thermal:
  /sys/class/thermal/thermal_zone0/temp = 33125 (33.1 °C)
  /sys/class/thermal/thermal_zone1/temp = 29444
```

- 读：UCI 曲线 + `pwm1` 当前值 + thermal 温度。
- 写：UCI 曲线后重启 fancontrol；**必须有 failsafe**（风扇停转/写失败时回退 255）。
- 设备差异：FNet3399 也有 PWM 风扇；无 `pwm-fan` 的设备整组隐藏。

### 2.3 CPU 频率（cpufreq-1 / luci-app-cpufreq）

```text
/etc/config/cpufreq
  governor0=schedutil  minfreq0=816000  maxfreq0=1992000
sysfs:
  scaling_governor=schedutil
  scaling_available_governors=ondemand powersave performance schedutil
  scaling_cur_freq=1800000
```

- 读：governor / min / max / cur / available。
- 写：governor + min/max；低风险但可能影响温度/性能，需确认与审计。
- 不做超频/电压；仅暴露内核已有 governor。

## 3. API 设计（quartz-app-api）

新增独立对象/动作域，避免把设备控制塞进 `config.*`：

| 方法 | 类型 | 参数 | 返回/说明 |
| :--- | :--- | :--- | :--- |
| `device.caps` | 读 | — | `{screen:{supported,...}, fan:{...}, cpufreq:{...}}`；App 据此显示分组 |
| `device.screen.get` | 读 | — | enabled/brightness/theme/rotate/pages/night/status |
| `device.screen.set` | 写 | `{brightness?, theme?, rotate?, pages?, enabled?}` | 写 UCI + reload；亮度 10–100，pages 白名单 |
| `device.fan.get` | 读 | — | enabled/curve/temp/pwm/pwm_max |
| `device.fan.set` | 写 | `{enabled?, start_temp?, full_speed_temp?, start_speed?, max_speed?, ...}` | 写 UCI + restart；范围校验 + failsafe |
| `device.cpufreq.get` | 读 | — | governor/min/max/cur/available |
| `device.cpufreq.set` | 写 | `{governor?, min?, max?}` | 只允许 available governor；min≤max |
| `system.processes` | 读 | `{limit?, sort?}` | 只读进程表（pid/name/cpu/mem） |
| `diagnostics.ping` | 读/动作 | `{host, count?, timeout?}` | 仅 IP/域名；禁止参数注入；输出截断 |
| `diagnostics.traceroute` | 读/动作 | `{host, max_hops?}` | 同上 |
| `diagnostics.nslookup` | 读/动作 | `{host, server?}` | 同上 |
| `wifi.scan` | 读/动作 | `{band?}` | iwinfo/ubus 扫描；超时与结果上限 |
| `firmware.status` | 读 | — | 当前固件/可用 OTA（接 WP-9） |
| `firmware.backup` | 动作 | — | 生成备份（下载/保存由后续定） |
| `firmware.sysupgrade` | 高危动作 | `{url/checksum}` | **最后做**；双重确认 + 审计 + 失败保护 |

安全约束：

- `device.*` 只接受白名单键与数值范围；UCI 写入使用现有 `uciconf` 机制，不拼 shell。
- `diagnostics.*` 的 host 必须过 IP/域名正则；命令用参数数组执行，禁止 `; | $()`。
- `wifi.scan`/`diagnostics` 有超时与输出上限（建议 15s / 64KB），避免拖垮 API。
- 所有写动作进审计日志；危险动作二次确认。
- `system.processes` 只读；不暴露 kill。

## 4. App IA 与页面

| 入口 | 页面 | 内容 |
| :--- | :--- | :--- |
| 设置 · 设备 | `settings/device` | 三个条件卡：屏幕 / 风扇 / CPU；只读状态 + 编辑 sheet；无硬件整组隐藏 |
| 网络 · 工具 | `router/diagnostics` | Ping / Traceroute / Nslookup；主机输入、超时、输出等宽区 |
| 无线 · 信道分析 | `router/wireless/scan` | 2.4/5 GHz 扫描结果列表（SSID/BSSID/信道/宽度/信号） |
| 设置 · 维护 · 固件与备份 | `settings/firmware` | 当前版本、检查更新、备份；刷机 Phase 2D |
| 设置 · 系统详情 | `router/system` 增加只读进程区/入口 | 进程数、Top CPU/内存 |

统一交互：

- 设备写操作：底部确认 sheet（说明影响），成功 toast，失败显示原始错误。
- 风扇/CPU 写操作额外显示“当前温度/频率”与恢复默认。
- 诊断类操作：运行中转圈、可取消、超时提示；输出不自动滚到底部。
- 固件类：单独高危流程，禁止与普通保存混用。

## 5. 设备能力矩阵

| 设备 | 屏幕 | 风扇 | CPU 频率 | 备注 |
| :--- | :--- | :--- | :--- | :--- |
| NL68K / XiGuaPi V3 | ✅ 320×172 | ✅ pwm-fan | ✅ cpufreq | 本轮主验收机 |
| FNet3399 | — | ✅ PWM 风扇 | 待确认 | 只显示风扇 |
| Photonicat | — | 待确认 | 待确认 | 有电池卡；设备组按 caps |
| 通用 x86/VM | — | — | 可能 | 无硬件则整组隐藏 |

## 6. 里程碑

| 里程碑 | 内容 | 验收 |
| :--- | :--- | :--- |
| M0 | app-api `device.caps` + 三个 get + 单测/参数校验 | Go 全绿；无硬件返回 supported=false |
| M1 | App 设置 · 设备只读卡 | NL68K 真机三项读数正确；无硬件隐藏 |
| M2 | 屏幕亮度/页面、风扇曲线、CPU governor 写操作 | 真机写→生效→恢复默认；失败回退 |
| M3 | 网络诊断 Ping/Traceroute/Nslookup | 真机输出与 LuCI 一致；注入用例被拒 |
| M4 | 无线信道扫描 | NL68K 单 5GHz radio 结果正确；超时/空态 |
| M5 | 进程列表 + 固件状态/备份 | 只读准确；备份可下载/校验 |
| M6（可选） | sysupgrade/OTA 刷机 | 与 WP-9 联合验收；断电/失败保护 |

## 7. 非目标

- root shell / Terminal。
- 任意 sysfs 写入、超频、电压、风扇手动直写 PWM（只通过 fancontrol 曲线）。
- 在 App 内做 WebView 兜底。
- 与 v0.8 的 IA/视觉重构混做；Phase 2 单独分支/PR。

## 8. 依赖与风险

- **依赖**：WP-5 app-api 注册表/审计、WP-9 OTA、WP-16 quartz-screen、fancontrol 2.0、cpufreq-1。
- **风险**：
  - 风扇写失败导致过热 → failsafe 255 + 写后读回校验；
  - 屏幕 reload 闪烁/黑屏 → 只允许安全范围，保留恢复默认；
  - cpufreq governor 不可用 → 从 `scaling_available_governors` 取白名单；
  - 诊断命令注入/资源占用 → 参数数组 + 超时 + 输出上限；
  - 固件刷机不可逆 → 最后做，独立高危流程 + 双重确认；
  - 不同设备 sysfs 路径差异 → `device.caps` 探测 + 路径可配置。

## 9. 首个 PR 建议

`phase2/device-api`：
1. app-api 新增 `device.caps` / `device.screen.get` / `device.fan.get` / `device.cpufreq.get` + 单测；
2. App 新增 `docs` 对照的 `DeviceStatus` 模型与设置 · 设备只读卡；
3. 无硬件设备整组隐藏；NL68K 真机截图与读数证据；
4. 不包含任何写操作，先建立能力协商与只读基线。
