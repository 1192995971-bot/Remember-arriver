# 别忘拿 · Remember Arriver

一款把手机快递短信自动整理成私人包裹库的应用，兼容 Android / iOS。设计参考喜茶点单类应用：米白背景、墨绿点缀、大圆角卡片与克制留白。

> 2026-12-07：Flutter 各主页面已统一使用 `SafeArea` 避让系统状态栏，并把 PWA 的视觉精修（字阶、品牌标识、Hero、快捷入口、空状态与底部 Dock）同步到 Android 端。

## iPhone 个人使用：最简单方案（网页版 App）

**不用 Apple Developer 账号、不用签名、不用电脑、不用每 7 天刷新。**

<https://1192995971-bot.github.io/Remember-arriver/>

用 Safari 打开 →「分享」→「添加到主屏幕」，桌面出现墨绿快递盒图标，点开全屏使用，和原生 App 几乎一样。首次打开点「微信一键登录」（本地演示授权）即可。首页「导入短信」支持粘贴短信全文自动识别；也可按 `pwa/IPHONE_PWA_GUIDE.md` 配一次快捷指令自动化。资源离线缓存、数据只存本机，支持导出备份 / 恢复。

> 2026-12-08：修复 iPhone 快捷指令自动化「打开网址但不导入」的问题。URL 导入现在兼容二次编码与多种参数名，新增常驻结果横幅和「我的 → 快捷指令自动化诊断」面板；快捷指令配置要点是把「URL 编码」的内容选为「信息内容」（不是「快捷指令输入」）。PWA 缓存升级到 v3。

`pwa/`：独立可部署的 PWA 源码（index.html / manifest / sw.js / icons），部署在 `gh-pages` 分支，由 GitHub Pages 提供 HTTPS。

## 本次交付内容

- `biewangna-prototype.html`：可直接打开的高保真交互原型（首页、包裹列表、详情时间轴、统计、设置、登录）。
- `lib/`：Flutter 业务源码，包括短信解析、SQLite 数据库、本地账号、页面与主题。
- `android/`、`ios/`：原生短信读取 / 快捷指令导入 / Share Extension 支持。
- `test/sms_parser_test.dart`：18 个短信解析单元测试。
- `.github/workflows/build.yml`：Android / iOS 云端编译验证。
- `.github/workflows/publish.yml`：把轻量 Release APK（按 ABI 拆分）发布到 GitHub Releases。
- `.github/workflows/ios-ipa.yml`：在 macOS runner 上导出可安装的签名 IPA（需付费开发者账号）。
- `.github/workflows/ios-personal.yml`：无需任何 Secret，产出个人免费版**未签名 IPA**（免费 Apple ID 自签安装）。
- `.github/workflows/ios-simulator.yml`：产出 iOS Simulator 版 `Runner.app.zip`，可上传 Appetize.io 在浏览器试玩。
- `ci/scaffold.sh`：CI 中生成干净 Flutter 工程骨架并补齐本项目文件。
- `ci/ios_targets.rb`：注册 App Intents、Share Extension 与 App Groups 授权。
- `ci/ios_personal.rb`：精简 Xcode 工程，去掉 App Groups / 扩展 / entitlements。
- `ios/Runner/AppDelegate.personal.swift`：个人版 URL Scheme 短信导入。
- `IOS_SIGNING.md`：iOS 真机签名、Secrets 配置与安装指南。
- `IOS_PERSONAL_INSTALL.md`：没有 Apple Developer 账号时的免费侧载安装指南。

## 核心能力

- **Android**：申请短信接收 / 读取权限，自动监听新短信并入库。
- **iOS**：系统不允许读取短信收件箱。完整签名版用「快捷指令 + App Intent 自动导入」并以 Share Extension 兜底；个人免费版改用 URL Scheme `biewangna://import?text=` 与剪贴板粘贴导入，不依赖任何 entitlement，免费 Apple ID 重签后功能可用。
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

- Android：静态分析、单元测试、`flutter build apk --release --split-per-abi --obfuscate`、上传各架构 APK 与符号表 artifact。
- iOS：静态分析、单元测试、配置 App Intents / Share Extension / App Groups、`flutter build ios --no-codesign`。

> 最新云端记录：编译验证 Run `#47799942860`（提交 `fd317093`）双端通过；发布 Run `#47802041451` 已产出 `v0.2.0-release` 的全部 6 个资产。

### APK 瘦身说明

早期 `v0.1.0/0.1.1-debug` 是 Debug 包（约 156 MB）：包含全部 4 种 CPU 架构、JIT 运行时与完整调试符号。现改为 **Release 构建 + 按 ABI 拆分 + 代码混淆（obfuscate）**：

- 每个 APK 只含单一 CPU 架构，体积大幅下降（现代手机选 `arm64-v8a` 即可）。
- 混淆后的符号表单独存为 artifact，便于日后崩溃还原，不塞进安装包。
- 依赖层移除了未使用的 `intl`。

## 安装包发布

`publish.yml` 可手动触发，将已编译的**轻量 Release APK**（arm64-v8a / armeabi-v7a / x86_64 三个架构）及 SHA256 校验文件发布到 GitHub Releases。推荐下载 `app-arm64-v8a-release.apk`。历史 `v0.1.0-debug` / `v0.1.1-debug` 保留用于回溯。

Android 安装包仅通过 GitHub Releases 分发。GitHub Packages 面向 npm、Maven、Docker/OCI 等开发依赖或容器镜像，不用于分发 APK。

## 没有 Apple Developer 账号：个人免费安装

只想自己用、不打算上架或分发时，**不需要付费账号**：普通免费 Apple ID 就能给 App 签名，代价是每 7 天要刷新一次。

- 手动触发 `ios-personal.yml`（无需任何 Secret），产出 `biewangna-personal-unsigned.ipa` 与 SHA256，可发布到独立的 `v0.1.0-personal` Release。
- 用 **Sideloadly / AltStore / SideStore** 在 Windows 上用免费 Apple ID 重签名并安装到自己的 iPhone；步骤见 [IOS_PERSONAL_INSTALL.md](IOS_PERSONAL_INSTALL.md)。
- 个人版已去掉 App Groups / Share Extension / App Intents，改用 URL Scheme `biewangna://import?text=`（快捷指令「信息」自动化）与 App 内「导入短信 → 粘贴导入」，避免免费账号重签名后共享容器失效。
- 免费账号硬限制：7 天签名、最多 3 个侧载 App、10 个 App ID / 7 天；刷新不丢数据，卸载才会丢。本地通知不受影响。
- 只想先在浏览器里试玩、不装真机：运行 `ios-simulator.yml` 得到 `Runner.app.zip`，上传 Appetize.io 即可；免费额度每月 30 分钟、单次 3 分钟，详见 [IOS_PERSONAL_INSTALL.md](IOS_PERSONAL_INSTALL.md)。

## iOS 真机安装（付费开发者账号）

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
ios/          App Intents、快捷指令、Share Extension、个人版 URL Scheme 导入
ci/           CI 脚手架补齐与 iOS target 配置脚本
test/         单元测试
```

## 当前边界

- 微信登录是本地演示授权，未接入微信开放平台或服务端。
- iOS 编译验证为无签名构建；付费签名 IPA 按 [IOS_SIGNING.md](IOS_SIGNING.md) 配置，免费个人自签按 [IOS_PERSONAL_INSTALL.md](IOS_PERSONAL_INSTALL.md)。
- 个人免费版 IPA 是未签名包，必须由本人免费 Apple ID 重签名后才能安装，且 7 天需刷新一次；仅限本人设备使用。
- 最新 APK 为 Release 轻量包，沿用 debug 签名以便个人直接安装，并非上架用的正式发布签名。
