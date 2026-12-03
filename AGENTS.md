# Orexin 构建与发布

- 本机开发、测试和安装默认使用 Dev 渠道；当前本地版本为 `V1.1.3 Dev#13`，`#13` 是构建号（Info.plist 的 `CFBundleVersion`）。
- 每次修复后在本机重新构建并安装时，构建号递增（如 `#13` → `#14`）。
- 公开发布的版本号取 Dev 前面的部分：GitHub 当前为 1.1.2，下一次发布为 1.1.3。
- 本地执行 `scripts/build-app.sh` 默认生成 Dev 应用，沿用 Release 编译优化。
- GitHub 公开稳定版使用 `OREXIN_BUILD_CHANNEL=stable` 构建，版本不带 Dev 后缀；可通过 `OREXIN_VERSION` 指定公开版本号。
- GitHub 公开发布按用户授权执行；本地更新与公开发布分别处理。
