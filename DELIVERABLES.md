# 别忘拿 · 产物总清单（真机测试前存档）

本文件是开发阶段收尾存档，记录所有重要产物在 GitHub 上的位置与校验值。真机测试期间发现 bug，回到仓库按对应目录修改即可。

- 仓库：<https://github.com/1192995971-bot/Remember-arriver>
- 存档日期：2026-12-07
- 状态：开发阶段告一段落，进入真机测试

---

## 一、代码与文档（仓库 `main` 分支，54 + 7 个文件）

| 路径 | 内容 |
|---|---|
| `lib/` | Flutter 业务源码：短信解析、SQLite、本地账号、页面、主题 |
| `android/`、`ios/` | 原生短信读取 / 快捷指令 / Share Extension / 个人版 URL Scheme |
| `test/sms_parser_test.dart` | 18 个短信解析单元测试 |
| `.github/workflows/build.yml` | Android / iOS 云端编译验证（Android 为 Release + ABI 拆分 + 混淆） |
| `.github/workflows/publish.yml` | 轻量 Release APK 发布到 Releases |
| `.github/workflows/ios-ipa.yml` | 付费账号签名 IPA 导出（需 5 个 Secrets） |
| `.github/workflows/ios-personal.yml` | 免费 Apple ID 个人版未签名 IPA 构建 |
| `.github/workflows/ios-simulator.yml` | iOS 模拟器 `Runner.app.zip` 构建（Appetize 试玩） |
| `ci/scaffold.sh` / `ci/ios_targets.rb` / `ci/ios_personal.rb` | CI 脚手架与 iOS 工程配置 |
| `biewangna-prototype.html` | 高保真交互原型（桌面预览用） |
| `IOS_SIGNING.md` | 付费账号签名与 TestFlight 指南 |
| `IOS_PERSONAL_INSTALL.md` | 免费 Apple ID 侧载指南（Sideloadly / AltStore / SideStore） |
| `README.md` | 项目总说明，顶部为 iPhone 最简方案 |
| **`pwa/`** | **iPhone 最简方案完整源码（本次新增归档）** |
| `pwa/IPHONE_PWA_GUIDE.md` | iPhone 网页版 App 安装与短信导入指南 |

## 一·补、云端构建验证状态（2026-12-07）

- 编译验证 Run `#47799942860`（提交 `fd317093`）：Android 与 iOS 双端全部通过，产出轻量 Release APK（3 个 ABI + 符号表）。
- 发布 Run `#47802041451`：成功将 6 个资产发布到 `v0.2.0-release`。
- 后续提交 `98572ab3` 的编译验证 Run `#47802022373`：Android 已通过；iOS 在 macOS runner 排队，属资源等待，非代码失败。

## 二、部署站点（仓库 `gh-pages` 分支，由 GitHub Pages 提供服务）

- 在线地址：<https://1192995971-bot.github.io/Remember-arriver/>
- `gh-pages` 分支根目录的 7 个文件与 `main` 分支的 `pwa/` 目录逐一对应、内容完全一致：
  `index.html`、`manifest.webmanifest`、`sw.js`、`IPHONE_PWA_GUIDE.md`、`icons/icon-192.png`、`icons/icon-512.png`、`icons/apple-touch-icon.png`

> 修改 PWA 时：改 `main` 的 `pwa/`，然后把这 7 个文件同步到 `gh-pages` 根目录。GitHub Pages 只从 `gh-pages` 提供线上内容。

## 三、安装包（GitHub Releases，五个独立 Tag）

| Tag | 资产 | 大小 | 用途 |
|---|---|---|---|
| `v0.1.0-debug` | `biewangna-debug.apk` + `.sha256` | 156,238,304 B | 初版 Android Debug 包（历史留存） |
| `v0.1.1-debug` | `biewangna-debug.apk` + `.sha256` | 156,239,296 B | Android Debug 包，已同步 PWA 视觉与安全区精修（历史留存） |
| **`v0.2.0-release`** | `app-arm64-v8a-release.apk` + `.sha256` | **17,026,754 B（16.2 MB）** | **最新轻量包（推荐）**，Release + 混淆，较 Debug 缩小 89% |
| `v0.2.0-release` | `app-armeabi-v7a-release.apk` + `.sha256` | 14,466,494 B（13.8 MB） | 32 位老旧设备 |
| `v0.2.0-release` | `app-x86_64-release.apk` + `.sha256` | 18,327,702 B（17.5 MB） | 模拟器 / x86 设备 |
| `v0.1.0-personal` | `biewangna-personal-unsigned.ipa` + `.sha256` | 7,277,897 B | iOS 个人免费版**未签名**包，需自己用免费 Apple ID 重签 |
| `v0.1.0-simulator` | `biewangna-simulator.zip` + `.sha256` | 50,782,818 B | iOS 模拟器包，可上传 Appetize.io 浏览器试玩 |

Releases 列表：<https://github.com/1192995971-bot/Remember-arriver/releases>

### 校验值（SHA-256）

```
biewangna-debug.apk (v0.1.0-debug)
463401d74c2c1bc554237512a2f801807d31766fd7da6cc08cb14a9e3bf071a5

biewangna-debug.apk (v0.1.1-debug)
9aaf4435d32ce851412497e0af50711a404389c2054cb40509d48b14a6c42f01

app-arm64-v8a-release.apk (v0.2.0-release，推荐)
7f8b78190f3a54aeb13f3a1b2f9969fae2a09a5e768cc078306fb9408d61972e

biewangna-personal-unsigned.ipa
0f997be1175c812a8c3edc2b622ee95b54b58d9e0d064073f11bec11c5ac7123

biewangna-prototype.html
1a04bc767edd9b65d0a7359eacf391f36b4159f770cce3debc33b02c3ad087d0

pwa/index.html
d51dbcd684cd44cb8e23e364879c053156a6b9965d049b587c3fa38be93ffcb3
```

> 2026-12-08 快捷指令导入修复：PWA 缓存升级到 `v3`，URL 导入兼容 `sms/text/body/content` 参数与 iOS 二次 URL 编码，新增常驻结果横幅与「我的 → 快捷指令自动化诊断」面板（显示收到的原文、解码结果与解析结果）。快捷指令的关键改动是把「URL 编码」的内容从「快捷指令输入」改成「信息内容」。

本地工作区 `flutter_app/artifacts/app-arm64-v8a-release.apk`（+ `.sha256`）是 `v0.2.0-release` 轻量包的副本，SHA-256 与上表一致；`flutter_app/artifacts/别忘拿-debug.apk` 与 `flutter_app/biewangna-personal-unsigned.ipa` 是首轮构建副本。**最新 Android 包以 `v0.2.0-release` 的 `app-arm64-v8a-release.apk` 为准。**

## 四、真机测试建议路径

1. **iPhone 个人自用（推荐）**：直接用上面的 PWA 在线地址，Safari 打开 → 添加到主屏幕。导入短信优先用「拷贝全文 + App 内粘贴」。
2. **Android**：下载 `v0.2.0-release` 的 `app-arm64-v8a-release.apk`（16.2 MB，推荐）安装，可自动监听短信。老旧 32 位设备选 `app-armeabi-v7a-release.apk`。首次安装或签名冲突时先卸载旧版。
3. **iOS 想试原生体验**：下载 `v0.1.0-personal` 的未签名 IPA，按 `IOS_PERSONAL_INSTALL.md` 用免费 Apple ID 重签，每 7 天刷新。
4. **只想先看看界面**：PWA 在线地址即可，或 `biewangna-prototype.html` 本地打开。

## 五、已知边界（测试时不必当 bug）

- iOS 不允许任何 App 直接读短信收件箱；自动导入依赖快捷指令「信息」自动化。
- 快捷指令打开 URL 可能在 Safari，而主屏幕 PWA 是独立存储；数据不一致时用剪贴板粘贴导入。
- `v0.1.0-personal` 是未签名包，不能直接点开安装，必须自己重签。
- Debug APK 不是正式发布签名包。
- 微信登录是本地演示授权，不调用微信 SDK、不接服务端。
- PWA 数据存在浏览器 localStorage，卸载 App 或清理网站数据会丢失，重要数据请用「导出备份」。
