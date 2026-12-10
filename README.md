# OpenWrt 固件编译工作台（ImmortalWrt + Kwrt 合并版）

本仓库合并了三个固件编译项目，共用一套 GitHub Actions 云编译环境：

1. **ImmortalWrt x86-64 云编译**（源自 Actions-OpenWrt 模板，Modernized 2026-11，ImmortalWrt 24.10）
2. **Kwrt 多机型云编译**（kiddin9/Kwrt 25.12 复刻 + 本地踩坑修复，支持 mt7621 / bcm53xx / x86-64）
3. **ImmortalWrt K2P 云编译**（P3TERX 模板，ImmortalWrt 25.12 / Linux 6.12，斐讯 K2P 16MB/128MB 精简固件）

三条工作流互相独立、互不干扰，可在 Actions 页面分别手动触发（workflow_dispatch）。固件统一由 `publish-release.yml` 收进 Release。

## 目录结构

```
.github/workflows/
  x86-64.yml            → Build ImmortalWrt-x86-64（ImmortalWrt 24.10 x86/64 软路由固件）
  update-checker.yml    → ImmortalWrt 上游更新检查
  build-kwrt.yml        → Build Kwrt（Kwrt 25.12 多机型：mt7621-AC2100 / bcm53xx-K3 / x86-64）
  build-k2p.yml         → Build ImmortalWrt-K2P（ImmortalWrt 25.12，斐讯 K2P）
  update-checker-k2p.yml→ ImmortalWrt 25.12 上游更新检查（每 18h，触发 K2P 构建）
  publish-release.yml   → 所有编译产物统一发布 Release
config/                 → ImmortalWrt 工作流的 .config 及配套数据
  x86/64.config
  k2p/k2p.config        → K2P 设备/软件包配置
  k2p/diy-part2-k2p.sh  → K2P 专用自定义脚本（LAN 192.168.2.1 / 主机名 K2P）
  general-packages.config
  extra-drivers.config
configs/                → Kwrt 工作流的金标准内核配置（.119 实机编译通过）
  generic/config-6.12
  x86/config-6.12
  ramips_mt7621/config-6.12
  bcm53xx/config-6.12
data/                   → ImmortalWrt 固件预置数据（opkg 源、zsh 配置、支持目标列表）
diy-part1.sh / diy-part2.sh → ImmortalWrt 构建前的自定义脚本
scripts/                → 固件预置/热插拔脚本（clash 核心、终端工具、Transmission 自动配置等）
  transmission-hotplug → USB 硬盘挂载后自动配置并启停 Transmission（Kwrt K3/x86-64）
  install-istore.sh     → 将 vendor 中的 iStore 固定快照安装到 OpenWrt LuCI feed
vendor/istore/          → iStore 及其依赖包源码、上游许可证与来源哈希
project-openwrt.sh      → 辅助脚本
support-targets / data/support-targets.txt → 支持的目标机型列表
docs/                   → 实机重编踩坑与修复实录（Markdown + Word 原件）
LICENSE                 → MIT（源自 P3TERX/Actions-OpenWrt）
```

## 实机重编踩坑与修复实录（2026-12-07 ~ 12-08）

AC2100 / K3 / x86-64 三台设备重编固件的完整复盘，已归档在 [`docs/`](docs/)：

- [AC2100-K3-x86-64-固件重编踩坑与修复实录（Markdown）](docs/AC2100-K3-x86-64-%E5%9B%BA%E4%BB%B6%E9%87%8D%E7%BC%96%E8%B8%A9%E5%9D%91%E4%B8%8E%E4%BF%AE%E5%A4%8D%E5%AE%9E%E5%BD%95.md)
- [Word 原件](docs/AC2100-K3-x86-64-%E5%9B%BA%E4%BB%B6%E9%87%8D%E7%BC%96%E8%B8%A9%E5%9D%91%E4%B8%8E%E4%BF%AE%E5%A4%8D%E5%AE%9E%E5%BD%95.docx)

核心结论：`CONFIG_PACKAGE_luci` 元包必须显式启用（否则 dashboard / system / flash 全部 404），`luci-mod-dashboard` 不被元包依赖需单独开启；K3 的 USB / 文件系统 kmod 必须 `=y` 才进 rootfs；natflow 源码包丢失与 `-j5` 并行竞态改 `make -j1`；x86-64 需做 `.config` / manifest / rootfs / 镜像 SHA256 四层核验，并注意校验输出别加 `head` 截断、路径按实际产物写、分清内核 built-in 与独立模块。这些结论已同步进 `build-kwrt.yml` 与 `build-kwrt-selfhosted.yml`（commit `938624c`）。

## 使用方法

### ① Build ImmortalWrt-x86-64

Actions → `Build ImmortalWrt-x86-64` → Run workflow。
- 源码：immortalwrt/immortalwrt `v24.10.6`
- 配置：`config/x86/64.config`（可用 `config/general-packages.config`、`config/extra-drivers.config` 组合）
- 可选 SSH 调试输入。
- 详细说明见下方「ImmortalWrt 项目说明」。

### ② Build Kwrt

Actions → `Build Kwrt` → Run workflow，下拉选机型：
- `mt7621-AC2100` 小米/红米 AC2100（ramips_mt7621）
- `bcm53xx-K3` 斐讯 K3（含 RT-AC88U / DIR-885L 顺带产物）
- `x86-64` 软路由（img.gz / vdi / vmdk）

可选参数：`only_device`（设备 ID，只出一台省一半时间）、`enable_openclash`（默认勾选，内置 OpenClash + kmod-tun）。
所有机型都内置完整 LuCI（`luci` 元包 + `luci-mod-dashboard` + `uhttpd`/`uhttpd-mod-ubus`），Web 管理页一次到位，不靠刷机后 opkg 补装；K3 / x86-64 额外编入 NAS（samba4 / minidlna / transmission / hd-idle 及 USB/文件系统模块），AC2100 因 16MB 闪存不加 NAS。

#### USB 硬盘 / Transmission（K3 / x86-64 默认集成）

固件内置 `/etc/hotplug.d/block/99-transmission`。USB 硬盘分区挂载到 `/mnt/*` 后会自动：

1. 创建 `<挂载点>/transmission/downloads` 与 `<挂载点>/transmission/incomplete`；
2. 生成随机 RPC 密码并写入 `/etc/transmission/.rpc-password`（权限 600，不在 SMB 共享内）；
3. 启用认证（用户名 `admin`）与内网白名单，启动 Transmission。

- Web UI：`http://<路由器IP>:9091/transmission/web/`
- 查看密码：`cat /etc/transmission/.rpc-password`
- 已有手动 Transmission 配置不会被覆盖；硬盘重新插入后会按原配置恢复服务。
- 未插 USB 硬盘时不会启动 Transmission，避免把下载写进路由器 flash。

#### iStore 软件中心（仅 x86-64）

x86-64 固件内置 iStore（`luci-app-store 0.2.1-r1`）及其 `taskd` 依赖，刷机后在
LuCI 服务中找到 iStore 即可使用。源码以固定快照保存在 `vendor/istore/`，来源、
上游提交和附件 SHA-256 见 [`vendor/istore/SOURCE.md`](vendor/istore/SOURCE.md)。

- 云端与自托管 Kwrt workflow 均会自动注入，仅 `x86-64` 分支启用。
- iStore 上游仅声明官方支持 `x86_64` / `arm64`；K3（32 位 ARM）和 AC2100（MIPS）不启用。
- 能安装软件中心不代表其中所有插件都适配当前系统；插件依赖仍由各插件自身决定。
- 固定的是源码包，UI 资源仍按上游 Makefile 下载并由 `PKG_HASH` 校验。

刷机说明（K3 原厂 CFE 路线 / AC2100 Breed 路线）见下方「Kwrt 项目说明」。

**K3 屏幕（k3screenctrl）**：`files/` 目录预置了修复版 `k3screenctrl`（软浮点静态二进制 + DSA 适配脚本），编译 bcm53xx-K3 时自动覆盖进 rootfs，开机自启。 devices overlay 自带的 2020 老二进制在 K3 的无 VFP Cortex-A9 上会段错误导致屏幕不亮，此 overlay 即针对该问题；只在 K3 构建注入，AC2100 / x86-64 不受影响。

### ③ Build ImmortalWrt-K2P

Actions → `Build ImmortalWrt-K2P` → Run workflow（可选 SSH 调试）。
- 设备：斐讯 K2P / KE 2P（`phicomm_k2p`，ramips/mt7621，16MB Flash / 128MB RAM）
- 源码：immortalwrt/immortalwrt `openwrt-25.12`（Linux 6.12，与其他固件同代）
- 配置：`config/k2p/k2p.config`，自定义脚本 `config/k2p/diy-part2-k2p.sh`
- 功能：LuCI HTTPS 中文、DDNS（阿里云/DNSPod）、SQM QoS、WireGuard、Watchcat、htop、iperf3；**不含** Docker/OpenClash/PassWall（16MB 闪存放不下）
- 默认 LAN `192.168.2.1`，主机名 `K2P`
- 产物：`ImmortalWrt_K2P_*` artifact，取文件名含 `phicomm_k2p` 的 `sysupgrade` 镜像
- 刷机前备份配置；从 swconfig 旧 OpenWrt 升级时不要保留配置（K2P 现用 DSA）
- `update-checker-k2p.yml` 每 18h 检查上游，有新提交自动触发构建

---

# ImmortalWrt 项目说明（原 README）

[![LICENSE](https://img.shields.io/github/license/mashape/apistatus.svg?style=flat-square&label=LICENSE)](https://github.com/P3TERX/Actions-OpenWrt/blob/master/LICENSE)

Build OpenWrt using GitHub Actions

[Read the details in my blog (in Chinese) | 中文教程](https://p3terx.com/archives/build-openwrt-with-github-actions.html)

## Usage

- Click the [Use this template](https://github.com/P3TERX/Actions-OpenWrt/generate) button to create a new repository.
- Generate `.config` files using [Lean's OpenWrt](https://github.com/coolsnowwolf/lede) source code. ( You can change it through environment variables in the workflow file. )
- Push `.config` file to the GitHub repository.
- Select `Build OpenWrt` on the Actions page.
- Click the `Run workflow` button.
- When the build is complete, click the `Artifacts` button in the upper right corner of the Actions page to download the binaries.

## Tips

- It may take a long time to create a `.config` file and build the OpenWrt firmware. Thus, before create repository to build your own firmware, you may check out if others have already built it which meet your needs by simply [search `Actions-Openwrt` in GitHub](https://github.com/search?q=Actions-openwrt).
- Add some meta info of your built firmware (such as firmware architecture and installed packages) to your repository introduction, this will save others' time.

## Acknowledgments

- [Microsoft Azure](https://azure.microsoft.com)
- [GitHub Actions](https://github.com/features/actions)
- [OpenWrt](https://github.com/openwrt/openwrt)
- [Lean's OpenWrt](https://github.com/coolsnowwolf/lede)
- [tmate](https://github.com/tmate-io/tmate)
- [mxschmitt/action-tmate](https://github.com/mxschmitt/action-tmate)
- [csexton/debugger-action](https://github.com/csexton/debugger-action)
- [Cowtransfer](https://cowtransfer.com)
- [WeTransfer](https://wetransfer.com/)
- [Mikubill/transfer](https://github.com/Mikubill/transfer)
- [softprops/action-gh-release](https://github.com/softprops/action-gh-release)
- [ActionsRML/delete-workflow-runs](https://github.com/ActionsRML/delete-workflow-runs)
- [dev-drprasad/delete-older-releases](https://github.com/dev-drprasad/delete-older-releases)
- [peter-evans/repository-dispatch](https://github.com/peter-evans/repository-dispatch)

---

# Kwrt 项目说明（原 README）

============================================================
Kwrt 25.12 自编译路由器固件 - 总说明
整理日期: 2026-11-29
============================================================

【这是什么】
2026-11-28~29 在 .119 (192.168.100.119, i3-8100/4核/7.7G内存) 上
本地编译的路由器固件。源码为 kiddin9/Kwrt 25.12 分支 +
官方 openwrt-25.12 主线，构建流程复刻官网 GitHub Actions。
与官网 openwrt.ai / supes.ai 下载的固件同源同构。
所有固件都内置 OpenClash + kmod-tun (TUN 模式可用), 管理后台默认
10.0.0.1 或 kwrt/, 密码 root。

【为什么自己编】
不想在 openwrt.ai 在线打包站注册账号; 官网构建流程本身就是开源
(kiddin9/Kwrt 仓库 + Actions), 本地完全可复刻, 且无云编译额度限制。

【三锅编译顺序与状态】
1. bcm53xx (PHICOMM K3)       - 2026-11-29 09:19 编译成功, 已归档
2. x86_64  (软路由 VM)        - 2026-11-29 16:24 编译成功, 已归档
3. ramips_mt7621 (小米 AC2100)- 2026-11-29 18:37 编译成功, 已归档

【刷 K3 (bcm53xx) - 原厂固件路线】
1. 电脑网卡设静态 IP: 192.168.2.22 / 255.255.255.0 / 网关 192.168.2.1
2. 网线连电脑和 K3 的 LAN 口, WAN 口空着, 关掉电脑无线
3. K3 断电 -> 按住 Reset 不放 -> 开电源 -> 等 ping 192.168.2.1 通(TTL=100)
   -> 松手, 进 CFE 恢复模式
4. 火狐隐私窗口开 http://192.168.2.1 (其他浏览器可能打不开)
5. 先点 Restore default NVRAM values -> Continue (清 NVRAM, 别跳过)
6. Firmware File 选 kwrt-bcm53xx-generic-phicomm_k3-squashfs.trx -> Upload
7. 等 Upload completed -> 重启
8. 电脑改回 DHCP 或手动 10.0.0.x, 访问 http://10.0.0.1, 密码 root
9. 第一件事: 改 LAN IP 到主网段, 再插 WAN

【刷小米 AC2100 (ramips/mt7621) - 原厂固件路线】
注意: 圆柱形 = 小米 AC2100 (mi-router-ac2100), 扁横条 = 红米 AC2100
两款固件不通用! 编译包出来后确认文件名对应机型。
1. 原厂系统下用 OpenWRTInvasion 拿 SSH (对原厂 2.0.x 通杀)
2. 用 SSH 刷 Breed: breed-mt7621-xiaomi-r3g.bin 进 Bootloader
   (刷了 Breed 后永不成砖: 断电+按 Reset 上电 -> 192.168.1.1)
3. Breed 里闪存布局选 "小米 R3G OpenWrt", 上传官方底包的
   squashfs-kernel1.bin + squashfs-rootfs0.bin (必须对应机型)
4. 进底包后 LuCI -> 系统 -> 备份/升级 -> 上传
   kwrt-ramips-mt7621-...-xiaomi_mi-router-ac2100-squashfs-sysupgrade.bin
   (不勾保留配置) -> 完成
后台地址可能是 10.0.0.1 或 192.168.1.1, 拿不到就两个都试。

【x86_64 固件用途】
编译出来是 img.gz / vmdk 等格式, 用于软路由 VM 镜像。

【build-kwrt.yml 内置修复（来自 .119 实机编译踩坑）】
  1. kconfig NEW 符号杀手：configs/ 目录存放金标准内核配置，云端覆盖
     + 上游符号补齐兜底 + 双跑 kernel_oldconfig
  2. libnftnl fullcone 补丁触发 automake 重生成 → 依赖含 automake(1.17) 等
  3. codeload 不支持断点续传 → git clone 拉源码
  4. kconfig EOF 杀手 → 所有 kconfig 调用喂 `yes ''`
  5. vmlinux-btf 包 MIPS 编译缺 include → 编译前补
  6. kconfig abort 补丁杀手 → 构建前删除该补丁
  7. automake 1.17 从 GNU 源码安装
  8. ramips_mt7621 未指定 only_device 时强制只编小米 AC2100
  9. 配置收敛杀手 → 一律用 "=n / 显式 not set" 写法 + timeout 兜底

【环境备忘】
- 编译机 .119 = 192.168.100.119 (i3-8100, 已三层防休眠)
- 网关 .1 = 192.168.100.1, OpenWrt + OpenClash (fake-ip) 全 LAN 透明代理
- .121 = 192.168.100.121, 8 核, 用于编手机 ROM
