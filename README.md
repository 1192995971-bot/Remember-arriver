# 别忘拿 · Remember Arriver

一款把手机快递短信自动整理成私人包裹库的 Flutter App，兼容 Android / iOS。设计参考喜茶点单类应用：米白背景、墨绿点缀、大圆角卡片与克制留白。

## 本次交付内容

- `../biewangna-prototype.html`：可直接打开的高保真交互原型（首页、包裹列表、详情时间轴、统计、设置、登录）。
- `lib/`：Flutter 业务源码，包括短信解析、SQLite 数据库、本地账号、页面与主题。
- `android/`、`ios/`：原生短信读取 / 快捷指令导入 / Share Extension 支持。
- `test/sms_parser_test.dart`：18 个短信解析单元测试。
- `.github/workflows/build.yml`：Android / iOS 云端编译验证。
- `.github/workflows/publish.yml`：把 Debug APK 发布到 GitHub Releases。
- `.github/workflows/ios-ipa.yml`：在 macOS runner 上导出可安装的签名 IPA。
- `ci/scaffold.sh`：CI 中生成干净 Flutter 工程骨架并补齐本项目文件。
- `ci/ios_targets.rb`：注册 App Intents、Share Extension 与 App Groups 授权。
- `IOS_SIGNING.md`：iOS 真机签名、Secrets 配置与安装指南。

## 核心能力

- **Android**：申请短信接收 / 读取权限，自动监听新短信并入库。
- **iOS**：系统不允许读取短信收件箱；使用「快捷指令 + App Intent 自动导入」，并以 Share Extension 作为兜底。
- **短信解析**：支持有运单号、无运单号、取件码、丰巢柜、菜鸟驿站、一条短信多件、代签收、营销短信过滤等真实格式。
- **去重**：运单号优先，其次取件码，最后使用正文指纹；多取件码短信会拆成多个包裹。
- **账号**：仅微信授权入口，本地演示登录；数据按 `userId` 隔离，不接服务端。
- **隐私**：签收后只清理本地库，不删除手机短信。

## 本地运行

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

本机没有 Flutter SDK 时，可以直接使用 GitHub Actions 的云端编译结果；无需在本机安装 Android SDK 或 Xcode。

## 云端验证

`build.yml` 在 `main` 分支推送时自动执行：

- Android：静态分析、单元测试、`flutter build apk --debug`、上传 APK artifact。
- iOS：静态分析、单元测试、配置 App Intents / Share Extension / App Groups、`flutter build ios --no-codesign`。

最终通过的构建记录：Run `#47642307919`，Android 与 iOS 双端成功。

## 安装包发布

`publish.yml` 可手动触发，将已编译的 Debug APK 及 SHA256 校验文件发布到 GitHub Releases，供用户直接下载安装。

Android 安装包仅通过 GitHub Releases 分发。GitHub Packages 面向 npm、Maven、Docker/OCI 等开发依赖或容器镜像，不用于分发 APK。

## iOS 真机安装

`build.yml` 的 iOS 产物是**无签名** `Runner.app`，不能直接安装。需要在 Apple Developer 后台配置证书、描述文件与 App Group，再用 `ios-ipa.yml` 在 macOS runner 上导出签名 IPA。

- 完整步骤见 [IOS_SIGNING.md](IOS_SIGNING.md)。
- 需要 5 个 Repository Secrets（证书 `.p12`、两份描述文件、证书密码、Team ID）。
- 导出方式支持 `app-store`（TestFlight）、`ad-hoc`、`development`；产物在 Actions 的 Artifacts 中。
- 工程侧已补齐 `Runner` 与 `ShareExtension` 两个 target 的 App Groups 授权（`group.com.biewangna.app`），否则快捷指令 / 分享导入的短信主 App 读不到。

## 目录说明

```text
lib/
  core/       主题与颜色
  data/       短信解析、模型、SQLite
  services/   账号、通知、短信、数据仓库
  ui/         登录、首页、列表、详情、统计、设置
android/      Android 短信广播与权限
ios/          App Intents、快捷指令、Share Extension
ci/           CI 脚手架补齐脚本
test/         单元测试
```

## 当前边界

- 微信登录是本地演示授权，未接入微信开放平台或服务端。
- iOS 编译验证为无签名构建；真机安装需按 [IOS_SIGNING.md](IOS_SIGNING.md) 配置 Apple 开发者签名后导出 IPA。
- APK 为 Debug 包，用于实机功能验证，不是正式签名发布包。
