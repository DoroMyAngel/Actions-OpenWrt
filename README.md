# OpenWrt main x86_64 云编译

## 项目简介

> **⚠️ 开发版提醒：本分支跟踪 OpenWrt main 开发分支，更新频繁，可能存在不稳定或兼容性问题。**
>
> **如果需要使用稳定版，请切换到 [openwrt-25.12 分支](https://github.com/DoroMyAngel/Actions-OpenWrt/tree/openwrt-25.12)。**

本分支用于构建基于 OpenWrt 官方开发版的 x86_64 固件，跟踪官方 `main` 分支。防火墙以 OpenWrt 官方 firewall4 和 LuCI 实现为基础，额外集成 [SONiC Fullcone](https://github.com/mufeng05/openwrt-sonic-fullcone) 补丁；不使用 TurboACC，也不移植 LEDE 的第三方防火墙界面或运行状态补丁。

## 源码版本与更新策略

- 上游仓库：[openwrt/openwrt](https://github.com/openwrt/openwrt)。
- 源码版本：官方 `main` 开发分支，编译时获取最新源码。
- 更新检测：每天检查一次 x86 目标实际使用的 Linux 内核版本。
- 自动编译：检测到内核版本变化后，通过 `source-code-update` 事件触发 **OpenWrt Builder**。
- 固件版本：根据本次源码实际选用的内核版本生成 `snapshot-版本号`。

## 当前构建配置

- 目标平台：x86/64，ext4，Legacy BIOS 与 UEFI combined 磁盘镜像。
- LuCI：使用官方 `luci-nginx` 集合，由 `nginx-full` 提供 Web 服务，通过 uWSGI 连接 LuCI；不启用 uHTTPd。包含 Argon 主题及简体中文支持。
- 防火墙：OpenWrt 官方 firewall4 和官方 LuCI 防火墙页面，额外应用 SONiC Fullcone 补丁。
- NAT 与流量卸载：SONiC Fullcone、OpenWrt 原生软件流量卸载；硬件流量卸载默认关闭。
- 内核网络功能：BBR 内核模块、CAKE；启用内核 BTF 和 XDP sockets，并编译 BPF 调度、Netlink 诊断及 NFQUEUE 相关内核模块。
- 虚拟化驱动：virtio-net、virtio-blk、virtio-scsi、e1000/e1000e、AHCI、ATA。
- 代理：PassWall2、sing-box、Xray、Hysteria、geoview、TCPing、V2Ray GeoIP/GeoSite。
- 容器：Docker、Docker Compose、Dockerman。
- 远程接入与证书：Cloudflared、DDNS（Cloudflare）、ACME、FRP、ZeroTier。
- 监控：Netdata、nlbwmon。
- 网络工具：iperf3、tcpdump、nmap、bind-host、smartmontools、ethtool、curl、wget、ip-full、tc-full。
- LuCI 与其他工具：Argon 主题、微信推送、ttyd（含简体中文包）、WOL、QEMU Guest Agent；另包含 procps-ng、procps-ng-watch 和 rclone。
- 微信推送：启用本机硬盘信息检测和远程宿主机信息检测，不启用流量统计。
- KMS：仅编译 vlmcsd 主程序，不编译 LuCI 管理界面或其中文包。
- 存储与虚拟网络支持：block-mount（块设备挂载管理）、FUSE 和 MACVLAN 内核模块。
- UPnP：miniupnpd-nftables，提供 UPnP IGD / NAT-PMP 服务。

## 防火墙与 SONiC Fullcone

- 防火墙规则生成、LuCI 防火墙页面和流量卸载选项使用 OpenWrt 官方实现。
- SONiC Fullcone 补丁在 feeds 安装后应用，涉及内核、iptables、libnftnl、nftables、firewall4/firewall3 和 LuCI。
- Fullcone 需要同时启用全局 `firewall.@defaults[0].fullcone='1'` 和对应 masquerading zone 的 `fullcone='1'`。首次启动脚本会为所有 `masq='1'` 的 zone 设置该选项。
- 默认启用 OpenWrt 原生软件流量卸载，硬件流量卸载默认关闭，可在官方 LuCI 防火墙页面调整。
- BBR 内核模块已编译，但不提供自定义 TCP CCA 防火墙选项或服务。系统默认拥塞控制由内核决定；需要临时切换时可使用 sysctl。

临时切换到 BBR：

```sh
modprobe tcp_bbr
sysctl -w net.ipv4.tcp_congestion_control=bbr
```

该设置仅在当前运行期间生效；如需持久化，请使用系统的 sysctl 配置。

## LuCI 与 Web 管理

- 使用 `luci-nginx`、`nginx-full`、Nginx LuCI 模块及 `uwsgi-luci-support`。
- 不启用 `uhttpd`、`luci` 默认 Web 服务集合或 `luci-ssl`。
- 不使用 `nginx-ssl`，Web 服务由当前选定的 Nginx 配置提供。
- 编译前会检查关键 Nginx 配置，并确认没有显式启用 uHTTPd。

## 第三方软件包与 feeds

- OpenWrt 官方 feeds 使用本次克隆的官方 `main` 源码树自带配置。
- PassWall2 及其依赖 feeds 使用仓库配置的独立 feed 来源。
- [PassWall2（openwrt-passwall2）](https://github.com/xiaorouji/openwrt-passwall2)：PassWall2 LuCI 应用及相关组件。
- [PassWall packages（openwrt-passwall-packages）](https://github.com/xiaorouji/openwrt-passwall-packages)：PassWall2 所需的配套软件包。
- [Argon 主题（luci-theme-argon）](https://github.com/jerrykuku/luci-theme-argon)：每次编译时克隆上游默认分支最新代码。
- [微信推送（luci-app-wechatpush）](https://github.com/tty228/luci-app-wechatpush)：每次编译时克隆上游默认分支最新代码。
- [SONiC Fullcone](https://github.com/mufeng05/openwrt-sonic-fullcone) 补丁通过上游安装脚本集成。
- vlmcsd 软件包定义及配置保存在本仓库 `package/vlmcsd`，上游源码固定在 `Wind4/vlmcsd` 提交 `e599080486478e219cd065e141d6de050a450c27`。

Argon 和微信推送不再固定到某个历史 Commit；构建日志会记录本次实际使用的上游 Commit SHA。PassWall2 feeds 按工作流配置的来源和分支检出。第三方 feeds、软件包与 OpenWrt main 的兼容性会随上游变化。工作流会在下载前检查关键软件包是否仍被选中；若包名或 feed 不兼容则提前失败。内核模块必须与本次固件使用同一套内核构建结果，不要从其他版本单独复制安装。

## Telegram Bot 通知配置

本仓库的 **OpenWrt Builder** 和 **Update Checker** 工作流支持通过 Telegram Bot 发送编译结果及上游更新通知。配置一次仓库级 Actions Secrets 后，两个分支的工作流均可共用，无需分别设置。

### 1. 创建 Telegram Bot 并获取 Token

1. 在 Telegram 中搜索并打开官方机器人 [@BotFather](https://t.me/BotFather)。
2. 发送 `/newbot`，按照提示设置 Bot 名称和用户名。
3. 创建完成后，BotFather 会返回一串 HTTP API Token。请妥善保管，不要将 Token 写入仓库文件、公开 Issue 或提交到 Git。

### 2. 获取 Chat ID

1. 打开刚创建的 Bot，点击 **Start**，或向它发送一条消息（例如 `/start`）。
2. 在浏览器中访问以下地址，将 `<YOUR_BOT_TOKEN>` 替换为 BotFather 提供的 Token：

   `https://api.telegram.org/bot<YOUR_BOT_TOKEN>/getUpdates`

3. 在返回的 JSON 中找到 `message` → `chat` → `id`，其数值就是个人聊天的 Chat ID。

如果要发送到群组，请先将 Bot 添加到群组，并在群组中发送一条消息；再通过上述 `getUpdates` 响应找到对应群组的 `chat.id`。群组 Chat ID 通常是负数。请勿公开包含 Bot Token 的 API 地址或响应内容。

### 3. 在 GitHub 中添加 Secrets

1. 打开本仓库 GitHub 页面，进入 **Settings → Secrets and variables → Actions**。
2. 在 **Repository secrets** 中点击 **New repository secret**。
3. 分别创建以下两个 Secret（名称必须完全一致）：

   | Name | Secret | 
   |---|---|
   | `TELEGRAM_BOT_TOKEN` | BotFather 提供的 Bot API Token |
   | `TELEGRAM_CHAT_ID` | 接收通知的个人或群组 Chat ID |

4. 保存后即可。两个分支的工作流会自动读取这两个仓库级 Secrets。

如果没有配置其中任意一个 Secret，工作流会跳过 Telegram 通知，不影响固件编译或上游更新检查。修改或重新生成 Token 后，请在 GitHub 对应 Secret 中更新其值。

## 手动编译与自动编译

1. 打开仓库的 **Actions** 页面。
2. 选择 **OpenWrt Builder**。
3. 点击 **Run workflow**，确认选择 `main` 分支。
4. 工作流会从官方 OpenWrt `main` 获取源码，并按仓库中的 feeds、`.config` 和自定义脚本进行构建。

自动更新检测工作流按每日计划运行；检测到上游内核版本变化时会自动触发编译。也可以在 Actions 页面手动运行 **Update Checker** 或 **OpenWrt Builder**。

## 固件下载与刷写说明

- 编译成功后，可从对应 Actions 运行记录的 **Artifacts** 下载固件。
- 工作流同时会创建 GitHub Release，版本号使用本次构建生成的 `snapshot-内核版本`。
- 本分支面向 x86_64；刷写前请确认目标设备启动模式（Legacy BIOS/UEFI）、磁盘布局及固件格式，并备份现有配置。

## 注意事项与已知问题

- 本分支跟随 OpenWrt main 和第三方 feeds 滚动更新，不保证每次上游提交都能成功编译。
- 上游内核、firewall4、nftables、LuCI 或第三方补丁接口变化时，可能需要调整配置或补丁。
- Argon 和微信推送跟随上游最新代码，最新提交可能引入兼容性变化；编译成功也不代表运行时功能一定正常。
- 软件包能通过编译前检查不代表运行时功能一定正常；升级后应检查 Web 管理、防火墙、代理和网络连通性。
- 内核模块必须与固件所用内核版本及配置匹配。

## 上游项目与致谢

- [OpenWrt](https://github.com/openwrt/openwrt)
- [PassWall2](https://github.com/xiaorouji/openwrt-passwall2)
- [PassWall packages](https://github.com/xiaorouji/openwrt-passwall-packages)
- [Argon](https://github.com/jerrykuku/luci-theme-argon)
- [WeChat Push](https://github.com/tty228/luci-app-wechatpush)
- [SONiC Fullcone](https://github.com/mufeng05/openwrt-sonic-fullcone)
- [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)
