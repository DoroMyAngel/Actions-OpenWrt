# OpenWrt x86_64 Unified Builder

本分支将 OpenWrt SNAPSHOT（官方 `main`）和 25.12.x 稳定版整合到同一套仓库结构中。两个版本保留独立的配置、feeds、DIY 脚本、overlay、更新检查器和 Builder 工作流；原有 `main` 与 `openwrt-25.12` 分支不属于本次迁移目标，未在本分支之外修改。

## GitHub Actions 工作流

| 工作流 | 用途 | 上游来源 |
|---|---|---|
| **Build SNAPSHOT** | 手动编译开发版 | 默认 `main`，也可指定分支、Tag 或 Commit |
| **Build 25.12.x** | 手动编译稳定版 | 默认自动解析最新官方 `v25.12.x` Tag，也可指定 Tag |
| **Update Checker SNAPSHOT** | 检查 x86 目标 Linux 内核版本变化 | OpenWrt `main` |
| **Update Checker 25.12.x** | 检查最新官方 25.12.x 稳定 Tag | OpenWrt `v25.12.x` |

两个 Checker 分别维护自己的缓存键，并分别 dispatch 对应 Builder。两个 Builder 使用不同的并发组和 Release Tag 命名空间，避免两个版本互相覆盖。

### 手动编译

1. 打开仓库的 **Actions** 页面。
2. 选择 **Build SNAPSHOT** 或 **Build 25.12.x**。
3. 点击 **Run workflow**。
4. SNAPSHOT 的 `source_ref` 默认为 `main`，可填写上游分支、Tag 或 Commit。
5. 25.12.x 的 `source_ref` 留空时自动选择最新官方稳定 Tag；也可填写具体的 `v25.12.x` Tag。

## 目录结构

```text
config/
├── .config                  # 两版本共用的编译配置
├── snapshot/
│   └── feeds.conf.default
└── 25.12/
    └── feeds.conf.default

files/
├── common/                 # 两版本共用的固件 overlay
│   └── etc/
│       ├── apk/
│       └── uci-defaults/
└── snapshot/               # SNAPSHOT 专属 overlay
    └── etc/uci-defaults/

package/
└── common/
    └── vlmcsd/             # 两版本共用的自定义软件包

scripts/
├── common/
│   └── prepare-build.sh    # 两个 Builder 共用的 overlay/config/package 装载逻辑
├── snapshot/
│   ├── diy-part1.sh
│   └── diy-part2.sh
└── 25.12/
    ├── diy-part1.sh
    └── diy-part2.sh

.github/workflows/
├── build-snapshot.yml
├── build-25.12.yml
├── update-checker-snapshot.yml
└── update-checker-25.12.yml
```

## 配置与 overlay 迁移说明

- 两版本的 `.config` 经过逐项比较，所有实际 Kconfig 选项完全一致，因此合并为公共的 `config/.config`；feeds 配置仍按版本独立保存。
- PassWall APK 仓库列表、签名公钥和 SONiC Fullcone 首启配置放在 `files/common`。
- 已移除 SNAPSHOT 专属的 `zz-miniupnpd-ext-allow-private-ipv4` UPnP IPv4 设置；两版本目前没有版本专属的固件 overlay。
- `vlmcsd` 软件包迁移到 `package/common`，两个 Builder 都从这里复制到 OpenWrt 源码树。
- 25.12.x 目前没有额外的版本专属 overlay；如以后需要，可直接放入 `files/25.12`。

## 自动检查的运行条件

GitHub Actions 的 `schedule` 以及 `workflow_dispatch` 都要求工作流文件存在于仓库默认分支。当前仓库默认分支仍是 `main`，而本次四个新工作流只存在于 `unified-build`，因此它们目前尚不能通过 Actions 页面正常手动触发，也不会定时运行。要启用这套新工作流，需要将 `unified-build` 设置为仓库默认分支；这属于仓库设置变更，本次没有擅自执行。设置后，两个 Checker 才能按计划独立运行，并 dispatch 对应 Builder。

## Release 命名空间

- SNAPSHOT 使用 `snapshot-<源码版本标识>`。
- 25.12.x 使用 `openwrt-<稳定版本号>`。

## 当前迁移状态

本分支已完成目录隔离、四个独立工作流入口，以及公共的配置/overlay/自定义软件包装载脚本。两个 Builder 的 feeds、编译、元数据、上传和通知步骤目前仍各自保留；后续可继续抽取公共编译核心，并通过实际 GitHub Actions 运行验证配置加载、feeds、软件包检查、编译和 Release 上传。**在完成首次构建验证前，不建议将本分支作为日常固件编译入口。**

