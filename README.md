# QuartzWrt App

<p align="center">
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="96" alt="QuartzWrt App">
</p>

<h3 align="center">QuartzWrt 固件的 Android 客户端</h3>

<p align="center">
  局域网自动发现 · 安全配对 · 实时状态 · 路由器配置 · 蜂窝 / 5G · 远程访问
</p>

<p align="center">
  <a href="https://github.com/quartzwrt/QuartzWrt-App/releases/latest"><img src="https://img.shields.io/github/v/release/quartzwrt/QuartzWrt-App?label=APK&color=007AFF" alt="最新版本"></a>
  <img src="https://img.shields.io/badge/platform-Android%20arm64--v8-3DDC84" alt="Android arm64-v8a">
  <img src="https://img.shields.io/badge/language-zh%20%7C%20en-6E6E73" alt="语言">
</p>

QuartzWrt App 是 QuartzWrt 固件的 Android 客户端，通过 quartz-app-api 读取 quartz-daemon 快照；概览、应用状态与蜂窝信息与网页端 Dashboard 使用同一套数据契约。不在局域网时，可经 Tailscale 远程访问。

> 当前版本 **v0.12.0（构建 28）**，仅提供 Android arm64-v8a APK，需搭配 QuartzWrt 固件（app-api r38 或更新版本）。

<p align="center">
  <img src="docs/shots/readme-v2/app-overview-zh-dark.webp" width="230" alt="概览">
  <img src="docs/shots/readme-v2/app-router-zh-dark.webp" width="230" alt="路由器">
  <img src="docs/shots/readme-v2/app-cellular-zh-dark.webp" width="230" alt="蜂窝">
</p>
<p align="center"><sub>概览 · 路由器 · 蜂窝（Android 模拟器截图，数据已脱敏）</sub></p>

<p align="center">
  <img src="docs/shots/readme-v2/app-overview-zh-light.webp" width="230" alt="概览浅色">
  <img src="docs/shots/readme-v2/app-router-zh-light.webp" width="230" alt="路由器浅色">
  <img src="docs/shots/readme-v2/app-cellular-zh-light.webp" width="230" alt="蜂窝浅色">
</p>
<p align="center"><sub>同一组页面 · 浅色模式</sub></p>

## 功能

### 连接与配对

- **局域网自动发现**：通过 mDNS 找到同网段内运行 QuartzWrt 的路由器；也可以手动输入地址。
- **一次配对，长期免密**：首次输入路由器 root 管理密码，之后手机使用独立令牌登录；令牌可随时在路由器上吊销。
- **连接前可验证**：配对页展示证书指纹（SHA-256），采用 TOFU 信任模型；固件重刷导致指纹变化时会要求重新配对。
- **设备选择入口**：冷启动先进入「选择设备」，局域网与远程分页；已配对设备一键进入，未配对设备走密码 + 证书指纹配对。
- **远程访问**：路由器开启 Tailscale 后，可在「远程」页登录内嵌 tsnet，直接选择同一 tailnet 内运行 QuartzWrt 的设备；连接失败会自动在局域网与远程端点之间切换。设置 →「远程管理」可查看/启用/登录/退出路由器端 Tailscale，并运行自检。
- **内嵌直连（实验）**：内置 tsnet 引擎，手机不安装 Tailscale 客户端也能经 tailnet 访问路由器，不创建系统 VPN。
- **App 自更新**：设置 →「应用更新」从 GitHub Release 检查新版本、显示 Markdown 更新说明、下载 APK 并校验签名后拉起系统安装器；未配对路由器时也可从设备选择页进入。
- **固件更新检测**：固件页从 GitHub 检测 QuartzWrt 最新 Release（说明以 Markdown 渲染）；实际升级引导到路由器 LuCI「系统 → QuartzWrt 更新」，走签名 OTA 通道。

### 状态与数据

- 概览与网页端 Dashboard 同源：系统负载、CPU、内存、存储、温度、网络吞吐曲线、WAN IPv4 / IPv6。
- 蜂窝、Docker、Bandix 流量、服务与核心等卡片按设备实际安装情况显示，没有数据时也不会白屏。
- 前台按快照间隔刷新，支持下拉刷新；切到后台停止取数，回到前台自动补取。

### 路由器配置

路由器 tab 收敛为网络与安全域：

- **网络**：上网设备（置顶）、接口、无线（频段列表 → SSID 编辑，含信道/频宽/冲突提示与中文 SSID）、DHCP 与 DNS、静态路由
- **安全**：防火墙区域、规则、端口转发
- **系统类配置**：主机名 / 时区 / 日志、root 密码与 SSH、启动项、挂载点、计划任务、LED 统一在「设置 · 路由器系统」

配置修改统一走「审阅变更 → 应用 → 90 秒确认」流程：保存前列出将写入的字段（敏感值打码），应用后如果无法再连上路由器，等待倒计时结束会自动回滚，也可以立即手动回滚。

### 应用与软件包

- 查看已安装服务状态，启动 / 停止 / 重启；Bandix 支持查看流量与限速。
- 软件包安全更新中心：按应用 / 驱动 / 系统组件分层，安全批串行升级与失败重试，系统组件引导固件升级；支持搜索、安装与卸载，并保留最近的操作记录。

### 蜂窝 / 5G

搭配 qmodem，在手机上查看和操作；蜂窝首页分为四个内部页签：

- **概览**：信号质量、RSRP / RSRQ / SINR、拨号速率、模组累计流量、服务小区
- **连接**：Radio / Cell / Connection 明细，网络偏好与邻区入口
- **SIM 与短信**：SIM 状态与槽位、短信、SIM 切换
- **系统**：硬件信息、AT 调试、模组维护、流量统计

### 设备控制（Phase 2）

- **屏幕显示**：亮度、主题、旋转、显示页面与夜间模式（按机型能力显示）。
- **风扇控制**：曲线预设、起始/全速温度、起始/最大转速与曲线预览；最低转速联锁；审阅旧→新并读回确认；写入失败自动回退最大 PWM。
- **CPU 频率**：governor 选择，显示当前/最低/最高频率与可用策略。
- 无对应硬件的设备整组隐藏。

### 网络诊断与信道分析

- **一键体检**：网关、DNS、IPv4、IPv6、WiFi 信道冲突与系统状态，附结构化结论与复制报告。
- **Ping / Traceroute / Nslookup**：路由器侧执行，带超时与输出上限；WAN/5G 质量页含 Bufferbloat 测量与 SQM 建议。
- **信道分析**：扫描周边 2.4/5/6 GHz 网络，显示信道、宽度、加密与信号强度（需手动触发，扫描会短暂影响无线）。

### 进程与固件状态

- **进程列表**：只读 PID/用户/状态/内存/命令，不提供 kill。
- **固件状态**：发行版、版本、修订、target 与 OTA 源（只读，不含刷机）；固件页可检查签名 OTA 清单（`firmware.ota_check`）。

### 外观与语言

- 深色 / 浅色 / 跟随系统；界面不透明度与模糊强度可调。
- 支持本机壁纸，只保存在手机上，不上传路由器。
- 简体中文 / English 切换。

## 下载与安装

1. 打开 [Releases](https://github.com/quartzwrt/QuartzWrt-App/releases/latest)，下载最新的 `app-arm64-v8a-release.apk`（arm64-v8a，约 **43.3 MB**）。
2. 在 Android 手机上允许「安装未知来源应用」后安装。
3. 固件侧需带 `quartz-app-api`；设备控制/诊断/进程/固件页会按 `device.caps` 与 API 版本自动显示或隐藏。

**路由器侧要求**

- 运行 QuartzWrt 固件，并内置 `quartz-app-api`（当前配套 r38）。
- 局域网自动发现建议使用 **QuartzWrt v0.2.6 或更新版本**。
- 旧固件仍可在 App 中通过「按地址添加」手动连接。

## 范围与兼容性

- 仅提供 Android arm64-v8a APK；不提供其他 ABI 或 iOS 版本。
- 需要 QuartzWrt 固件与 `quartz-app-api`（当前配套 r38）；旧固件可手动输入地址，但部分页面按 API 版本隐藏。
- 设备控制、诊断、进程与固件页按 `device.caps` 与 API 版本显示或隐藏；不同机型能力不同。
- 内嵌 tsnet 为实验功能；常规远程访问依赖路由器上的 Tailscale。

## 快速开始

1. 手机连接到路由器的 Wi-Fi，或与路由器在同一局域网。
2. 打开浏览器访问 `http://192.168.1.1`，在 LuCI 中设置 root 管理密码（首次使用必须设置）。
3. 打开 App，在「选择设备」页等待局域网发现；如果列表为空，点「按地址添加」输入 `192.168.1.1`。
4. 点设备行 → 输入刚才设置的 root 密码，配对成功后进入概览。
5. 需要远程管理时：在路由器上启用并登录 Tailscale（也可在 App 设置 →「远程管理」中操作），切到「远程」页开启内嵌直连并登录；同一 tailnet 内的 QuartzWrt 设备会出现在列表中。

> 配对后手机使用独立令牌，不依赖路由器密码长期登录；可在路由器或 App 的已配对设备列表中吊销令牌。

## 架构

```text
Flutter UI (Riverpod + go_router)
        │
        ▼
  lib/api  ── HTTPS + 证书 pin ──►  quartz-app-api（路由器）
        │                              │
        └── mDNS 发现 / TOFU 配对 ─────┘
                                       ▼
                              quartz-daemon 快照 + 受控写面
```

- 读面：概览与详情消费 daemon 快照，口径与网页端一致。
- 写面：配置与动作走 app-api 白名单，危险操作有确认与 90 秒回滚。
- 令牌：独立 refresh token，单飞刷新；配对失败或证书变化时要求重新配对。

## 开发

技术栈：Flutter + Riverpod + go_router + dio；凭据存储在 `flutter_secure_storage`，mDNS 使用 `multicast_dns`。

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64
```

内嵌 tsnet 引擎需要 Go 与 Android NDK：

```sh
ANDROID_NDK_HOME=<ndk> scripts/build-native.sh
```

更多文档：

- [设计规范](docs/DESIGN.md)
- [IA v3 重构草稿](docs/REFACTOR-DRAFT.md)
- [Phase 2 立项（设备/诊断/固件）](docs/PHASE2-PLAN.md)
- [开发交接](docs/HANDOFF.md)
- [变更记录](CHANGELOG.md)

## 相关仓库

| 仓库 | 说明 |
| :--- | :--- |
| [QuartzWrt-Builder](https://github.com/quartzwrt/QuartzWrt-Builder) | 固件构建、设备适配与发布 |
| [QuartzWrt-Packages](https://github.com/quartzwrt/QuartzWrt-Packages) | 主题、Dashboard、daemon 与 app-api |
| [QuartzWrt-ThirdParty](https://github.com/quartzwrt/QuartzWrt-ThirdParty) | 第三方插件收集与适配 |
| [QuartzWrt-Themes](https://github.com/quartzwrt/QuartzWrt-Themes) | 第三方 LuCI 主题源 |
| [QuartzWrt-App](https://github.com/quartzwrt/QuartzWrt-App) | 本仓库：Flutter 移动端 |

## 许可证

本仓库未单独声明根许可证；第三方组件与许可证见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
