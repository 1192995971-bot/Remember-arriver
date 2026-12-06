# iOS 真机安装：签名 IPA 配置指南

`build.yml` 做的是 `flutter build ios --no-codesign`，产物是未签名的 `Runner.app`，**不能直接装到 iPhone**。iOS 要求所有真机安装的包都带 Apple 签名，因此需要 `ios-ipa.yml` 在 macOS runner 上产出签名 IPA。

## 一、前提

- **Apple Developer Program** 付费账号（个人 ¥688/年，需 Apple ID 开启双重认证）。
- 一台能登录 Apple Developer 后台的电脑（用于下载证书和描述文件）；**不需要本地 Mac**，编译在 GitHub Actions 的 macOS runner 完成。
- 目标 iPhone 的 **UDID**（`ad-hoc` / `development` 方式需要）。可用 iTunes/Finder、或手机访问 https://udid.tech 之类的页面获取。

## 二、Apple Developer 后台配置

登录 https://developer.apple.com/account → Certificates, Identifiers & Profiles。

### 1. 注册 App Group

- Identifiers → 右侧下拉选 **App Groups** → `+`
- Description：`别忘拿共享容器`
- Identifier：`group.com.biewangna.app`（**必须是这个值**，代码里写死了）
- 注册完成。

### 2. 注册两个 App ID

Identifiers → App IDs → `+`，分别创建：

| 序号 | Bundle ID | Capabilities |
|---|---|---|
| 1 | `com.biewangna.app`（主 App） | 勾选 **App Groups** |
| 2 | `com.biewangna.app.ShareExtension`（分享扩展） | 勾选 **App Groups** |

两个 App ID 都要在 App Groups 配置里关联上一步创建的 `group.com.biewangna.app`，否则主 App 读不到快捷指令 / 分享面板暂存的短信。

### 3. 注册设备（仅 ad-hoc / development）

Devices → `+` → 填入 iPhone 的 UDID 与名称。

### 4. 创建证书

Certificates → `+`，按导出方式选择：

| 导出方式 | 证书类型 |
|---|---|
| `app-store`（TestFlight） | Apple Distribution |
| `ad-hoc`（指定设备侧载） | Apple Distribution |
| `development`（开发调试） | Apple Development |

创建后下载 `.cer`，双击导入「钥匙串访问」，再右键该证书 → **导出为 `.p12`**，设置一个导出密码（记下来，后面要用）。

### 5. 创建两个描述文件

Profiles → `+`，**分别**为两个 App ID 各建一个，类型与上表保持一致（App Store / Ad Hoc / Development），并选中对应证书；Ad Hoc / Development 还要选中已注册的设备。下载得到两个 `.mobileprovision` 文件，建议命名为 `app.mobileprovision`、`ext.mobileprovision`。

> Ad Hoc 与 Development 描述文件必须绑定设备 UDID；App Store 描述文件不绑定设备。

### 6. 转成 base64

**Windows（PowerShell）**

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.p12")) | Set-Content cert.p12.b64 -NoNewline
[Convert]::ToBase64String([IO.File]::ReadAllBytes("app.mobileprovision")) | Set-Content app.profile.b64 -NoNewline
[Convert]::ToBase64String([IO.File]::ReadAllBytes("ext.mobileprovision")) | Set-Content ext.profile.b64 -NoNewline
```

**macOS / Linux**

```bash
base64 < cert.p12              | tr -d '\n' > cert.p12.b64
base64 < app.mobileprovision   | tr -d '\n' > app.profile.b64
base64 < ext.mobileprovision   | tr -d '\n' > ext.profile.b64
```

## 三、配置 GitHub Secrets

仓库 → Settings → Secrets and variables → Actions → **New repository secret**，添加：

| Secret 名称 | 值 |
|---|---|
| `APPLE_CERT_P12_BASE64` | `cert.p12.b64` 的全部内容 |
| `APPLE_CERT_PASSWORD` | 导出 `.p12` 时设置的密码 |
| `APP_PROVISION_PROFILE_BASE64` | `app.profile.b64` 的全部内容 |
| `EXT_PROVISION_PROFILE_BASE64` | `ext.profile.b64` 的全部内容 |
| `APPLE_TEAM_ID` | Developer 后台 Membership 页的 Team ID（10 位字母数字） |
| `CODE_SIGN_IDENTITY` | 可选。默认按导出方式推断；证书类型特殊时可填 `iPhone Distribution` 或 `iPhone Developer` |

> 这些值只存在 GitHub Secrets 里，**不要写进代码或提交**。工作流在临时钥匙串中导入证书，运行结束后 runner 销毁。

## 四、触发构建

Actions → 「别忘拿 · 导出签名 IPA」→ Run workflow：

- `export_method`：`app-store` / `ad-hoc` / `development`，**必须与第二、四、五步的证书和描述文件类型一致**
- `version`：产物标记，如 `v0.1.0-debug`

成功后在本轮 Run 的 **Artifacts** 里下载 `biewangna-ios-<version>`，里面是 `.ipa`。

## 五、安装到 iPhone

| 导出方式 | 安装方法 |
|---|---|
| `app-store` | 用 Apple **Transporter** 或 `xcrun altool` 把 IPA 上传到 App Store Connect，在 **TestFlight** 里添加测试员安装（90 天有效，最多 10000 人） |
| `ad-hoc` | 用 **Sideloadly** / **Apple Configurator 2** / iTunes 把 IPA 装到已注册 UDID 的设备 |
| `development` | 同上，或 Xcode → Devices and Simulators 安装 |

中国大陆不适用 iOS 17.4+ 的欧盟侧载规则，因此必须走签名 / TestFlight / App Store。

## 六、装好之后要做的事

App 在 iOS 上**不能读取短信收件箱**，短信靠快捷指令导入。首次打开后请配置：

1. 打开「快捷指令」App → 自动化 → 新建个人自动化 → **信息** → 选「收到新信息」（可按需限定发件人）
2. 添加操作 → 搜索「别忘拿」→ 选择 **导入短信到别忘拿**，把短信内容作为参数传入
3. 关闭「运行前询问」
4. 兜底方案：在短信里长按文本 → 分享 → 选择「别忘拿」（Share Extension），会把文本经 App Group 队列交给主 App

两部分都依赖 App Group `group.com.biewangna.app`，签名时若没给两个 target 都挂上授权，导入会静默失效。

## 七、常见问题

- **描述文件过期**：一般一年有效，过期后在 Developer 后台重新生成并更新对应 Secret。
- **Bundle ID 被占用**：`com.biewangna.app` 若与已有 App ID 冲突，需同步改 `ci/ios_targets.rb` 里的 Bundle ID、`Info.plist`、entitlements 与 `ExportOptions.plist`。
- **`No provisioning profile matches`**：检查两个描述文件的 App ID、证书、设备 UDID 是否都与导出方式匹配。
- **只想要免费方案**：可用 Mac + Xcode 以免费 Apple ID 自动签名真机运行，但签名 7 天过期，且需要本地 Mac；本工作流面向付费账号的正式分发。
- **App Store 上架**：本项目的微信登录仍是本地演示授权，未接入微信开放平台；上架前还需补齐隐私清单与审核说明。
