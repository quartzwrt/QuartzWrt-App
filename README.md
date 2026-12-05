# QuartzWrt App

<p align="center">
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="96" alt="QuartzWrt App">
</p>

<h3 align="center">QuartzWrt 路由器的 Android 伴侣应用</h3>

<p align="center">
  局域网自动发现 · 安全配对 · 实时状态 · 路由器配置 · 蜂窝 / 5G · 远程访问
</p>

<p align="center">
  <a href="https://github.com/quartzwrt/QuartzWrt-App/releases/latest"><img src="https://img.shields.io/github/v/release/quartzwrt/QuartzWrt-App?label=APK&color=007AFF" alt="最新版本"></a>
  <img src="https://img.shields.io/badge/platform-Android%20arm64--v8-3DDC84" alt="Android arm64-v8a">
  <img src="https://img.shields.io/badge/language-zh%20%7C%20en-6E6E73" alt="语言">
</p>

QuartzWrt App 把路由器管理从浏览器搬到手机上。它与 QuartzWrt 固件使用同一套数据契约，概览卡、应用状态和蜂窝信息都与网页端 Dashboard 保持一致；不在局域网时，也可以通过 Tailscale 远程访问。

> 当前版本 **v0.10.0（构建 25）**，仅提供 Android arm64-v8a APK，适配 QuartzWrt 固件。

<p align="center">
  <img src="docs/shots/readme/overview-dark.png" width="230" alt="概览">
  <img src="docs/shots/readme/router-dark.png" width="230" alt="路由器">
  <img src="docs/shots/readme/cellular-dark.png" width="230" alt="蜂窝">
</p>
<p align="center"><sub>概览 · 路由器 · 蜂窝（界面截图，NLnet XiGuaPi V3；数据已脱敏）</sub></p>

## 功能

### 打开就能连上

- **局域网自动发现**：通过 mDNS 找到同网段内运行 QuartzWrt 的路由器；也可以手动输入地址。
- **一次配对，长期免密**：首次输入路由器 root 管理密码，之后手机使用独立令牌登录；令牌可随时在路由器上吊销。
- **连接前可验证**：配对页展示证书指纹（SHA-256），采用 TOFU 信任模型；固件重刷导致指纹变化时会要求重新配对。
- **远程访问**：路由器开启 Tailscale 后，在 App 里添加 tailnet 地址即可远程管理；连接失败会自动在局域网与远程端点之间切换。
- **内嵌直连（实验）**：内置 tsnet 引擎，手机不安装 Tailscale 客户端也能经 tailnet 访问路由器，不创建系统 VPN。
- **App 自更新**：设置 →「应用更新」从 GitHub Release 检查新版本、显示更新说明、下载 APK 并校验签名后拉起系统安装器；未配对路由器时也可从发现页进入。
- **固件更新检测**：固件页从 GitHub 检测 QuartzWrt 最新 Release；实际升级引导到路由器 LuCI「系统 → QuartzWrt 更新」，走签名 OTA 通道。

### 一眼看清状态

- 概览与网页端 Dashboard 同源：系统负载、CPU、内存、存储、温度、网络吞吐曲线、WAN IPv4 / IPv6。
- 蜂窝、Docker、Bandix 流量、服务与核心等卡片按设备实际安装情况显示，没有数据时也不会白屏。
- 前台每 5 秒刷新，支持下拉刷新；切到后台停止取数，回到前台自动补取。

### 手机上完成常用配置

路由器 tab 收敛为网络与安全域：

- **网络**：上网设备（置顶）、接口、无线、DHCP 与 DNS、静态路由
- **安全**：防火墙区域、规则、端口转发
- **系统类配置**：主机名 / 时区 / 日志、root 密码与 SSH、启动项、挂载点、计划任务、LED 统一在「设置 · 路由器系统」

配置修改统一走「审阅变更 → 应用 → 90 秒确认」流程：保存前列出将写入的字段（敏感值打码），应用后如果无法再连上路由器，等待倒计时结束会自动回滚，也可以立即手动回滚。

### 应用与软件包

- 查看已安装服务状态，启动 / 停止 / 重启；Bandix 支持查看流量与限速。
- 软件包子段支持可升级列表、一键全部升级、已安装列表、搜索与卸载，并保留最近的操作记录。

<p align="center">
  <img src="docs/shots/readme/apps-dark.png" width="300" alt="应用与软件包">
</p>

### 蜂窝 / 5G

搭配 qmodem，在手机上查看和操作；蜂窝首页分为四个内部页签：

- **概览**：信号质量、RSRP / RSRQ / SINR、拨号速率、模组累计流量、服务小区
- **连接**：Radio / Cell / Connection 明细，网络偏好与邻区入口
- **SIM 与短信**：SIM 状态与槽位、短信、SIM 切换
- **系统**：硬件信息、AT 调试、模组维护、流量统计

### 设备控制（Phase 2）

- **屏幕显示**：亮度、主题、旋转、显示页面与夜间模式（按机型能力显示）。
- **风扇控制**：起始/全速温度、起始/最大转速；写入失败自动回退最大 PWM。
- **CPU 频率**：governor 选择，显示当前/最低/最高频率与可用策略。
- 无对应硬件的设备整组隐藏。

### 网络诊断与信道分析

- **Ping / Traceroute / Nslookup**：路由器侧执行，带超时与输出上限。
- **信道分析**：扫描周边 2.4/5/6 GHz 网络，显示信道、宽度、加密与信号强度
  （需手动触发，扫描会短暂影响无线）。

### 进程与固件状态

- **进程列表**：只读 PID/用户/状态/内存/命令，不提供 kill。
- **固件状态**：发行版、版本、修订、target 与 OTA 源（只读，不含刷机）。

### 外观与语言

- 深色 / 浅色 / 跟随系统；界面不透明度与模糊强度可调。
- 支持本机壁纸，只保存在手机上，不上传路由器。
- 简体中文 / English 切换。

<p align="center">
  <img src="docs/shots/readme/settings-dark.png" width="300" alt="设置与路由器系统">
</p>
<p align="center"><sub>设置 · 路由器系统与维护分组</sub></p>

## 下载与安装

1. 打开 [Releases](https://github.com/quartzwrt/QuartzWrt-App/releases/latest)，下载最新的 `app-arm64-v8a-release.apk`（arm64-v8a，约 42 MB）。
2. 在 Android 手机上允许「安装未知来源应用」后安装。
3. 固件侧需带 `quartz-app-api`；设备控制/诊断/进程/固件页会按 `device.caps` 与 API 版本自动显示或隐藏。

**路由器侧要求**

- 运行 QuartzWrt 固件，并内置 `quartz-app-api`。
- 局域网自动发现建议使用 **QuartzWrt v0.2.2 或更新版本**（app-api r16 起修复了 mDNS 宣告）。
- 旧固件仍可在 App 中通过「按地址添加」手动连接。

## 快速开始

1. 手机连接到路由器的 Wi-Fi，或与路由器在同一局域网。
2. 打开浏览器访问 `http://192.168.1.1`，在 LuCI 中设置 root 管理密码（首次使用必须设置）。
3. 打开 App，等待自动发现路由器；如果列表为空，点「按地址添加」输入 `192.168.1.1`。
4. 点「配对」，输入刚才设置的 root 密码。配对成功后即可进入概览。
5. 需要远程管理时：在路由器上启用 Tailscale，再在 App 的「设置 → 远程访问」中添加 tailnet 地址。

> 配对后手机使用独立令牌，不依赖路由器密码长期登录；可在路由器或 App 的已配对设备列表中吊销令牌。

## 常见问题

**扫描不到路由器？**

- 确认手机与路由器在同一网段，且路由器没有开启 AP 隔离 / 客户端隔离。
- 确认固件包含 app-api r16 或更新版本；旧固件请手动添加地址。
- 部分 Android 系统会限制组播。v0.7.2 已处理 Wi-Fi 组播锁；若仍失败，可以尝试关闭再打开 Wi-Fi 后重新扫描。

**配对失败？**

- 确认路由器已设置 root 密码，且 `https://192.168.1.1` 可以打开。
- 如果最近重刷过固件，证书指纹会变化，需要在 App 中删除旧设备后重新配对。

**远程访问连不上？**

- 确认路由器上的 Tailscale 在线，且手机与路由器在同一个 tailnet。
- 在「设置 → 远程访问」中确认地址已保存并通过连通性测试。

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

第三方组件与许可证见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
