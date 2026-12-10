# iStore 源码来源

- 上游仓库：<https://github.com/linkease/istore>
- 上游分支：`main`
- 附件中的提交：`a97ace34f2da358a015b094d326bba2697697f2e`
- 附件：`istore-main.zip`
- 附件 SHA-256：`cf822856e6fd9a442c997ad76c6c8cb83459a89e1e8d9b2a7f8c755389d683c2`
- 纳入日期：2026-12-10
- 包版本：`luci-app-store 0.2.1-r1`
- 许可证：见同目录 `LICENSE`

本目录保留上游 `luci/` 下的四个包：`luci-app-store`、`luci-lib-taskd`、
`luci-lib-xterm`、`taskd`。编译时由 `scripts/install-istore.sh` 复制到
OpenWrt 源码的 `feeds/luci/`，避免编译流程额外依赖一次 Git feed 拉取。

iStore 上游声明仅官方支持 `x86_64` 与 `arm64`。本仓库当前仅为 x86-64
Kwrt 编译线启用；K3（32 位 ARM）与 AC2100（MIPS）不启用。

UI 资源 `istore-ui` 仍由包 Makefile 中的 `PKG_SOURCE_URL` 从上游下载，
并由 `PKG_HASH` 校验，不把构建产物或第三方预编译二进制纳入仓库。
