# OpenWrt x86_64 Unified Builder

本仓库用于通过 GitHub Actions 构建 OpenWrt x86_64 固件。默认分支 `main` 将 **OpenWrt SNAPSHOT（官方 `main` 开发分支）** 与 **OpenWrt 25.12.x 稳定版** 整合到同一套仓库结构和公共构建流程中，同时保留两套独立的配置入口、feeds、DIY 脚本、更新检查器及 Builder 工作流。

> **开发版提醒：** SNAPSHOT 跟踪 OpenWrt 持续开发的 `main` 分支，上游变化频繁，可能出现编译失败或运行时兼容性问题。需要稳定版本时，建议使用 25.12.x 稳定版构建。

## 项目简介

- 上游源码：[OpenWrt](https://github.com/openwrt/openwrt)。
- 构建目标：x86_64，EXT4 根文件系统，同时生成 Legacy BIOS 和 UEFI combined 磁盘镜像。
- Web 管理：官方 LuCI Nginx 构建方案，使用 `nginx-full` 和 uWSGI，不启用 uHTTPd。
- 防火墙：保留 OpenWrt 官方 firewall4 与 LuCI 防火墙界面，集成 SONiC Fullcone 补丁；不使用 TurboACC 或 LEDE 衍生防火墙界面。
- 两个版本使用相同的 `.config`、公共 overlay、自定义软件包和公共构建 Action；上游 feeds、版本专属 DIY 脚本和更新策略分别管理。

## 源码版本与更新策略

| 项目 | SNAPSHOT | 25.12.x |
|---|---|---|
| 上游来源 | OpenWrt 官方 `main` | OpenWrt 官方 `v25.12.x` 稳定 Tag |
| 更新检查 | 每日北京时间 14:00 | 每 6 小时 |
| 更新依据 | 上游完整 Commit SHA 与自定义 PR 清单 SHA256 | 最新正式稳定 Tag 及其 Commit |
| 自动触发 | `Update Checker SNAPSHOT` dispatch `Build SNAPSHOT` | `Update Checker 25.12.x` dispatch `Build 25.12.x` |
| Release 命名 | `snapshot-<版本标识>` | `openwrt-<稳定版本号>` |

两个 Checker 独立运行、分别使用缓存并触发对应 Builder。两个 Builder 使用独立并发组和 Release Tag 命名空间，避免不同版本构建互相覆盖。

### SNAPSHOT 自动构建机制

SNAPSHOT 不再仅依赖内核版本变化判断是否需要编译，而是以源码和补丁清单的精确内容作为构建标识：

1. **定时检查上游：** `Update Checker SNAPSHOT` 每天北京时间 14:00（06:00 UTC）获取 OpenWrt 官方 `main` 最新 Commit，并解析 x86 目标实际使用的 Linux 内核版本。内核版本用于通知参考，不作为唯一更新判断条件。
2. **计算补丁清单摘要：** Checker 对 `.github/snapshot-patches.txt` 计算 SHA256。该文件按顺序记录需要应用的第三方 PR 仓库地址、固定的 40 位 Commit SHA 和说明。
3. **判断是否已经成功构建：** 使用上游 Commit SHA 与补丁清单 SHA256 组成缓存键：
   `snapshot-success-<upstream-commit>-<patch-manifest-sha256>`。
4. **自动触发 Builder：** 如果该组合没有成功构建记录，Checker 通过 `workflow_dispatch` 触发 `Build SNAPSHOT`，并传入精确的上游 Commit SHA 和补丁清单摘要。
5. **检出并应用固定补丁：** Builder 检出指定的上游 Commit，校验补丁清单摘要，逐项获取固定 PR Commit 并按清单顺序 cherry-pick。不会跟随 PR 分支名称或浮动分支自动变化。
6. **成功后才保存记录：** 只有编译成功、固件整理完成并成功走完 Release 上传步骤后，Builder 才保存成功构建 marker 和 Actions Cache。编译或 Release 流程失败时不会写入成功 marker，后续定时检查可再次触发构建。
7. **Telegram 通知：** Checker 在发现尚未成功构建的组合并触发 Builder 后发送上游更新通知；Builder 在结束时发送编译结果，并包含上游 Commit、自定义 PR Commit 和运行链接。

当前固定 PR 清单位于 `.github/snapshot-patches.txt`。其中包含 OpenWrt [PR #27078](https://github.com/openwrt/openwrt/pull/27078) 的固定 Commit，用于修复 APK / libuclient 后端相关问题。新增或调整补丁时，应先确认补丁基于当前上游的适用性，再将完整 Commit SHA 按依赖顺序写入清单；不要使用会移动的分支名。

手动运行 Checker 可用于立即检查上游是否有尚未成功构建的组合。也可以直接运行 Builder，并在 `source_ref` 中指定上游分支、Tag 或 Commit；通过 Checker 自动触发时会传入精确 Commit SHA 和对应的补丁摘要。

### 25.12.x 自动构建机制

- Checker 每 6 小时查询 OpenWrt 官方仓库中符合 `v25.12.数字` 格式的正式稳定 Tag，并选择版本号最高的 Tag。
- 发现尚未记录的稳定 Tag 时，Checker 将对应 Tag 和 Commit 传给 `Build 25.12.x`。
- 手动运行 Builder 时，`source_ref` 留空会自动解析最新正式稳定 Tag；也可以填写指定的 `v25.12.x` Tag。
- 固件 Release 使用 `openwrt-<稳定版本号>` 命名。

## 当前构建配置

### 固件与系统基础

- **目标平台：** x86/64（x86_64）。
- **文件系统：** EXT4，根文件系统分区大小配置为 2048 MiB。
- **启动镜像：** Legacy BIOS 与 UEFI combined 磁盘镜像，压缩输出。
- **LuCI：** 官方 `luci-nginx`、`nginx-full`、Nginx LuCI 模块及 `uwsgi-luci-support)，包含 Argon 主题和简体中文支持。
- **包管理：** 使用 OpenSSL 后端的 APK（`apk-openssl`），不选择 mbedTLS 后端。
- **防火墙：** OpenWrt 官方 firewall4 和官方 LuCI 防火墙页面，额外集成 SONiC Fullcone。
- **流量卸载：** 启用 OpenWrt 原生软件流量卸载，硬件流量卸载默认关闭。

### 网络、内核与虚拟化

- **拥塞控制与队列：** BBR 内核模块、CAKE。
- **eBPF / XDP：** 启用内核 BTF、XDP sockets 和 BPF 调度相关模块；Honk 使用 `vmlinux-btf-builtin` 提供内核内置 BTF 依赖。
- **网络诊断内核模块：** Netlink 诊断、NFQUEUE 相关模块。
- **虚拟化驱动：** virtio-net、virtio-blk、virtio-scsi、e1000/e1000e、AHCI、ATA。
- **其他内核功能：** FUSE、MACVLAN。
- **存储管理：** block-mount。

### 集成应用与服务

| 分类 | 集成组件 |
|---|---|
| 代理与规则 | PassWall2、sing-box、Xray、Hysteria、geoview、TCPing、V2Ray GeoIP / GeoSite |
| UPnP | miniupnpd-nftables（UPnP IGD / NAT-PMP）、luci-app-upnp 及简体中文翻译 |
| 容器 | Docker、Docker Compose、Dockerman |
| 远程接入与内网穿透 | Cloudflared、FRP、ZeroTier |
| DDNS | DDNS（Cloudflare） |
| 监控 | Netdata、nlbwmon |
| 网络工具 | iperf3、tcpdump、nmap、bind-host、smartmontools、ethtool、curl、wget、ip-full、tc-full |
| LuCI 与系统工具 | Argon、微信推送、ttyd、WOL、QEMU Guest Agent、procps-ng、procps-ng-watch、rclone |
| 动态端口映射 | [Lucky](https://github.com/gdy666/luci-app-lucky)（核心程序、LuCI 管理界面及简体中文翻译） |
| eBPF 代理 | [Honk](https://github.com/daeuniverse/honk)（核心程序、LuCI 管理界面、共享 LuCI 库及内置 BTF 依赖提供包） |
| KMS | vlmcsd 主程序 |

微信推送启用本机硬盘信息检测和远程宿主机信息检测，不启用流量统计。vlmcsd 仅编译主程序，不编译 LuCI 管理界面或其中文包。选定的 LuCI 应用包含相应简体中文翻译包。

## 防火墙与 SONiC Fullcone

- 防火墙规则生成、LuCI 防火墙页面和流量卸载选项均以 OpenWrt 官方实现为基础。
- SONiC Fullcone 补丁在 feeds 安装后通过上游安装脚本应用，涉及内核、libnftnl、nftables、firewall4 和 LuCI。
- 首次启动脚本会为全局 firewall defaults 和所有启用 masquerading 的 zone 设置 Fullcone。
- 默认启用 OpenWrt 原生软件流量卸载，硬件流量卸载保持关闭，可在官方 LuCI 防火墙页面调整。
- 不安装 TurboACC，也不使用其 Fullcone 模块或相关配置项。

临时切换到 BBR：

```sh
modprobe tcp_bbr
sysctl -w net.ipv4.tcp_congestion_control=bbr
```

该设置仅在当前运行期间生效；如需持久化，请使用系统的 sysctl 配置。

## LuCI 与 Web 管理

- 使用 `luci-nginx`、`nginx-full`、Nginx LuCI 模块及 `uwsgi-luci-support`。
- 不启用 `uhttpd`、默认 `luci` Web 服务集合或 `luci-ssl`。
- 不使用 `nginx-ssl`。
- 公共构建 Action 会检查关键 Nginx 配置，并确认没有显式启用 uHTTPd。

## 第三方 feeds、软件包与补丁

### SNAPSHOT

- OpenWrt 官方 feeds 使用本次检出的官方 `main` 源码树自带配置。
- [PassWall2](https://github.com/Openwrt-Passwall/openwrt-passwall2)、[PassWall packages](https://github.com/Openwrt-Passwall/openwrt-passwall-packages)、[Lucky](https://github.com/gdy666/luci-app-lucky) 和 [daeuniverse/openwrt-packages](https://github.com/daeuniverse/openwrt-packages) 使用本仓库配置的独立 feeds。
- Honk 核心源码在构建时检出上游 `v0.1.0-beta.7` 标签；`vmlinux-btf-builtin` 仅提供 `vmlinux-btf` 虚拟依赖，适用于已内置 `/sys/kernel/btf/vmlinux` 的内核。
- SNAPSHOT 专属 DIY 脚本在 feeds 安装后应用 SONiC Fullcone 补丁。
- 固定 PR 补丁由 `.github/snapshot-patches.txt` 管理，具体 Commit 及摘要以该文件和每次构建日志为准。

### 25.12.x

- 官方 packages、luci、routing、telephony feeds 跟随 OpenWrt `openwrt-25.12` 分支；video feed 使用其默认分支。
- PassWall2、PassWall packages、Lucky 和 daeuniverse feeds 跟随各自上游配置的分支。
- 25.12.x 专属 DIY 脚本负责应用该版本所需的 SONiC Fullcone 补丁。

### 公共软件包与构建准备

- [Argon 主题](https://github.com/jerrykuku/luci-theme-argon) 和 [微信推送](https://github.com/tty228/luci-app-wechatpush) 每次编译时克隆上游默认分支最新代码，构建日志会记录实际使用的 Commit SHA。
- [Loyalsoldier/v2ray-rules-dat](https://github.com/Loyalsoldier/v2ray-rules-dat) 的 geoip.dat 和 geosite.dat 在构建时下载，并校验 SHA256。
- vlmcsd 软件包定义保存在本仓库 `package/common/vlmcsd`。
- PassWall APK 仓库列表和签名公钥保存在公共固件 overlay 中。
- 公共 Action 会执行配置检查、`make defconfig`、依赖下载和固件编译；关键包或补丁缺失时会提前失败。
- 公共构建流程还包含对 iproute2 可选 libbpf configure 参数的兼容性修正，以及排除未使用的 `luci-app-weechat`。

第三方 feeds、软件包及补丁独立于 OpenWrt 上游维护，不能仅凭编译前检查判断运行时功能完全正常。上游变化可能导致包依赖或补丁不兼容；内核模块必须与固件使用同一套内核构建结果，不要从其他版本单独复制安装。

## GitHub Actions 工作流

| 工作流 | 用途 | 上游来源 |
|---|---|---|
| **Build SNAPSHOT** | 手动或由 Checker 触发开发版编译 | OpenWrt `main`，支持指定分支、Tag 或 Commit |
| **Build 25.12.x** | 手动或由 Checker 触发稳定版编译 | 最新官方 `v25.12.x` Tag，或指定 Tag |
| **Update Checker SNAPSHOT** | 检查上游 Commit 与固定 PR 清单组合是否已有成功构建 | OpenWrt `main` |
| **Update Checker 25.12.x** | 检查最新正式稳定 Tag | OpenWrt `v25.12.x` |

### 手动编译

1. 打开仓库的 **Actions** 页面。
2. 选择 **Build SNAPSHOT** 或 **Build 25.12.x**。
3. 点击 **Run workflow**，确认使用 `main` 分支中的工作流。
4. SNAPSHOT：`source_ref` 默认是 `main`，也可填写上游分支、Tag 或 Commit。自动 Checker 触发时会传入精确 Commit SHA。
5. 25.12.x：`source_ref` 留空时自动选择最新正式稳定 Tag，也可填写指定的 `v25.12.x` Tag。

也可以手动运行相应的 **Update Checker**，让其按自动检查逻辑判断是否需要触发构建。

## 固件下载与刷写说明

- 编译成功后，可从对应 Actions 运行记录的 **Artifacts** 下载固件。
- Builder 同时会创建 GitHub Release，并上传固件文件。
- SNAPSHOT Release Tag 使用 `snapshot-<版本标识>`；25.12.x Release Tag 使用 `openwrt-<稳定版本号>`。
- Release 说明包含 OpenWrt 版本、内核版本和 LuCI 版本；SNAPSHOT 还会记录上游 Commit、自定义 PR Commits、补丁清单 SHA256 和配置分支。
- BIOS 虚拟机使用对应的 Legacy BIOS combined 镜像；UEFI 虚拟机使用 UEFI combined 镜像。请根据目标设备的启动模式选择文件。
- 刷写前请确认目标设备启动模式、磁盘布局及固件格式，并备份现有配置。

## Telegram Bot 通知配置

四个工作流均支持使用 Telegram Bot 发送上游更新或编译结果通知。只需配置一次仓库级 Actions Secrets，两个构建版本共用。

### 1. 创建 Telegram Bot 并获取 Token

1. 在 Telegram 中搜索并打开官方机器人 [@BotFather](https://t.me/BotFather)。
2. 发送 `/newbot`，按照提示设置 Bot 名称和用户名。
3. 创建完成后，BotFather 会返回 HTTP API Token。请妥善保管，不要将 Token 写入仓库文件、公开 Issue 或提交到 Git。

### 2. 获取 Chat ID

1. 打开刚创建的 Bot，点击 **Start**，或向它发送一条消息（例如 `/start`）。
2. 在浏览器中访问以下地址，将 `<YOUR_BOT_TOKEN>` 替换为 BotFather 提供的 Token：

   `https://api.telegram.org/bot<YOUR_BOT_TOKEN>/getUpdates`

3. 在返回的 JSON 中找到 `message` → `chat` → `id`，其数值就是个人聊天的 Chat ID。

如果要发送到群组，请先将 Bot 添加到群组，并在群组中发送一条消息；再通过上述 `getUpdates` 响应找到对应群组的 `chat.id`。群组 Chat ID 通常是负数。请勿公开包含 Bot Token 的 API 地址或响应内容。

### 3. 在 GitHub 中添加 Secrets

1. 打开仓库 GitHub 页面，进入 **Settings → Secrets and variables → Actions**。
2. 在 **Repository secrets** 中点击 **New repository secret**。
3. 创建以下两个 Secret（名称必须完全一致）：

   | Name | Secret |
   |---|---|
   | `TELEGRAM_BOT_TOKEN` | BotFather 提供的 Bot API Token |
   | `TELEGRAM_CHAT_ID` | 接收通知的个人或群组 Chat ID |

4. 保存后即可。工作流会自动读取仓库级 Secrets。

如果没有配置其中任意一个 Secret，工作流会跳过 Telegram 通知，不影响固件编译或上游更新检查。修改或重新生成 Token 后，请在 GitHub 对应 Secret 中更新其值。

## 目录结构

```text
config/
├── .config                       # 两版本共用的编译配置
├── snapshot/
│   └── feeds.conf.default
└── 25.12/
    └── feeds.conf.default

files/
└── common/                       # 两版本共用的固件 overlay
    └── etc/
        ├── apk/
        └── uci-defaults/

package/
└── common/
    └── vlmcsd/                   # 两版本共用的自定义软件包

scripts/
├── common/
│   ├── init-build-environment.sh # 公共编译环境初始化
│   └── prepare-build.sh          # 公共 overlay/config/package 装载逻辑
├── snapshot/
│   ├── diy-part1.sh
│   └── diy-part2.sh
└── 25.12/
    ├── diy-part1.sh
    └── diy-part2.sh

.github/
├── actions/
│   └── openwrt-build/
│       └── action.yml            # 公共 feeds、第三方包、DIY、校验、下载和编译核心
├── workflows/
│   ├── build-snapshot.yml
│   ├── build-25.12.yml
│   ├── update-checker-snapshot.yml
│   └── update-checker-25.12.yml
└── snapshot-patches.txt          # SNAPSHOT 固定 PR Commit 清单
```

## 工作流与分支说明

- 当前仓库默认分支为 `main`。GitHub Actions 的定时 `schedule` 和 `workflow_dispatch` 工作流文件需要存在于默认分支，因此四个工作流统一保存在 `main`。
- `main` 是统一构建配置和工作流入口；`openwrt-25.12`、`openwrt-SNAPSHOT` 是此前独立维护的版本分支。
- 两套 Builder 使用不同的并发组、Release Tag 命名空间和版本参数，避免两个版本互相覆盖。
- 两个版本共用 `config/.config`。feeds、DIY 脚本和版本 overlay 仍按版本分别组织；目前公共 overlay 和公共软件包放在 `files/common` 与 `package/common`。

## 注意事项与已知限制

- SNAPSHOT 跟随 OpenWrt `main` 和第三方 feeds 滚动更新，不保证每次上游提交都能成功编译。
- 25.12.x 只跟踪官方 25.12 正式稳定 Tag，但第三方 feeds 仍可能独立变化。
- Argon、微信推送和部分第三方 feeds 跟随上游更新，最新提交可能引入兼容性变化。
- 编译成功不代表所有服务在实际设备上均已验证；升级后应检查 Web 管理、防火墙、代理、容器和网络连通性。
- 内核模块必须与固件所用内核版本及配置匹配。
- 公共构建 Action 已抽取两套 Builder 的主要构建步骤；实际可用性仍以对应 GitHub Actions 编译和固件运行验证为准。

## 上游项目与致谢

- [OpenWrt](https://github.com/openwrt/openwrt)
- [PassWall2](https://github.com/Openwrt-Passwall/openwrt-passwall2)
- [PassWall packages](https://github.com/Openwrt-Passwall/openwrt-passwall-packages)
- [Argon](https://github.com/jerrykuku/luci-theme-argon)
- [WeChat Push](https://github.com/tty228/luci-app-wechatpush)
- [SONiC Fullcone](https://github.com/mufeng05/openwrt-sonic-fullcone)
- [Loyalsoldier/v2ray-rules-dat](https://github.com/Loyalsoldier/v2ray-rules-dat)
- [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)
