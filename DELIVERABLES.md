# 别忘拿 · 产物总清单（真机测试前存档）

本文件是开发阶段收尾存档，记录所有重要产物在 GitHub 上的位置与校验值。真机测试期间发现 bug，回到仓库按对应目录修改即可。

- 仓库：<https://github.com/1192995971-bot/Remember-arriver>
- 存档日期：2026-12-07
- 状态：开发阶段告一段落，进入真机测试

---

## 一、代码与文档（仓库 `main` 分支，53 + 7 个文件）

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

## 二、部署站点（仓库 `gh-pages` 分支，由 GitHub Pages 提供服务）

- 在线地址：<https://1192995971-bot.github.io/Remember-arriver/>
- `gh-pages` 分支根目录的 7 个文件与 `main` 分支的 `pwa/` 目录逐一对应、内容完全一致：
  `index.html`、`manifest.webmanifest`、`sw.js`、`IPHONE_PWA_GUIDE.md`、`icons/icon-192.png`、`icons/icon-512.png`、`icons/apple-touch-icon.png`

> 修改 PWA 时：改 `main` 的 `pwa/`，然后把这 7 个文件同步到 `gh-pages` 根目录。GitHub Pages 只从 `gh-pages` 提供线上内容。

## 三、安装包（GitHub Releases，四个独立 Tag）

| Tag | 资产 | 大小 | 用途 |
|---|---|---|---|
| `v0.1.0-debug` | `biewangna-debug.apk` + `.sha256` | 156,238,304 B | 初版 Android Debug 包（历史留存） |
| `v0.1.1-debug` | `biewangna-debug.apk` + `.sha256` | 156,239,296 B | **最新 Android Debug 包**，已同步 PWA 视觉与安全区精修 |
| `v0.1.0-personal` | `biewangna-personal-unsigned.ipa` + `.sha256` | 7,277,897 B | iOS 个人免费版**未签名**包，需自己用免费 Apple ID 重签 |
| `v0.1.0-simulator` | `biewangna-simulator.zip` + `.sha256` | 50,782,818 B | iOS 模拟器包，可上传 Appetize.io 浏览器试玩 |

Releases 列表：<https://github.com/1192995971-bot/Remember-arriver/releases>

### 校验值（SHA-256）

```
biewangna-debug.apk (v0.1.0-debug)
463401d74c2c1bc554237512a2f801807d31766fd7da6cc08cb14a9e3bf071a5

biewangna-debug.apk (v0.1.1-debug)
9aaf4435d32ce851412497e0af50711a404389c2054cb40509d48b14a6c42f01

biewangna-personal-unsigned.ipa
0f997be1175c812a8c3edc2b622ee95b54b58d9e0d064073f11bec11c5ac7123

biewangna-prototype.html
1a04bc767edd9b65d0a7359eacf391f36b4159f770cce3debc33b02c3ad087d0

pwa/index.html
6aab3c8aeca67213272a3bf1ba6758f6e264a0feb5f493e3e075edec753bfc67
```

本地工作区 `flutter_app/artifacts/别忘拿-debug.apk` 与 `flutter_app/biewangna-personal-unsigned.ipa` 是首轮构建的副本（对应 `v0.1.0-debug` / `v0.1.0-personal`）。**最新 Android 包以 `v0.1.1-debug` Release 为准。**

## 四、真机测试建议路径

1. **iPhone 个人自用（推荐）**：直接用上面的 PWA 在线地址，Safari 打开 → 添加到主屏幕。导入短信优先用「拷贝全文 + App 内粘贴」。
2. **Android**：下载 `v0.1.1-debug` 的 APK 安装（视觉与 PWA 同步版），可自动监听短信。
3. **iOS 想试原生体验**：下载 `v0.1.0-personal` 的未签名 IPA，按 `IOS_PERSONAL_INSTALL.md` 用免费 Apple ID 重签，每 7 天刷新。
4. **只想先看看界面**：PWA 在线地址即可，或 `biewangna-prototype.html` 本地打开。

## 五、已知边界（测试时不必当 bug）

- iOS 不允许任何 App 直接读短信收件箱；自动导入依赖快捷指令「信息」自动化。
- 快捷指令打开 URL 可能在 Safari，而主屏幕 PWA 是独立存储；数据不一致时用剪贴板粘贴导入。
- `v0.1.0-personal` 是未签名包，不能直接点开安装，必须自己重签。
- Debug APK 不是正式发布签名包。
- 微信登录是本地演示授权，不调用微信 SDK、不接服务端。
- PWA 数据存在浏览器 localStorage，卸载 App 或清理网站数据会丢失，重要数据请用「导出备份」。
