# iOS 个人免费安装指南（没有 Apple Developer 账号）

> 适用：只想装在自己的 iPhone 上、不上架、不发给别人、不想付 ¥688/年的 Apple Developer Program。

## 先说结论

**能装。** iOS 不认「APK 直接点开安装」这条路，所有安装最终都要一个 Apple 签发的签名；但签名不一定要付费账号——**普通的免费 Apple ID 就能签**，Xcode 里叫 Personal Team。

代价是三条硬限制（Apple 的规则，任何工具都绕不过）：

| 限制 | 免费 Apple ID | 付费开发者账号 |
| --- | --- | --- |
| 签名有效期 | **7 天**，到期 App 打不开，需刷新重签 | 最长 1 年 |
| 同时安装的侧载 App | 最多 **3 个**（侧载工具自己会占 1 个） | 不限 |
| App ID 配额 | 每 7 天最多 10 个，不能手动删除，只能等过期 | 不限 |
| TestFlight / App Store / Ad-hoc | 不可用 | 可用 |
| 远程推送、iCloud、Sign in with Apple | 不可用 | 可用 |

**刷新不会删除 App 数据**：重签只是换签名，包裹记录仍在。只有「卸载 App」才会丢数据。

## 为什么要用「个人免费版」IPA

仓库里原有的 iOS 工程用了三样东西：**App Groups**、**Share Extension**、**App Intents**，用来让快捷指令/分享菜单把短信送进 App。它们在付费签名下正常，但免费账号侧载时会出问题：

- 侧载工具重签名时会把 App Group 名改写成 `原名字 + 你的 Team ID`，而代码里写死的是 `group.com.biewangna.app` → 共享目录读不到，分享导入失效；
- App Extension 会额外占掉一个 App ID 和一个侧载名额，且多数工具默认建议移除扩展。

所以个人版做了减法，并且**不依赖任何 entitlement**：

- 去掉 Share Extension、App Intents、App Groups、entitlements 文件；
- 改用 URL Scheme `biewangna://import?text=<URL编码后的短信>` 接收短信；
- 保留 App 内「导入短信 → 粘贴导入」（读剪贴板）作为手动兜底；
- 提醒用的是**本地通知**（`flutter_local_notifications`），免费账号下照样能弹，不受「无远程推送」影响。

构建由 `.github/workflows/ios-personal.yml` 完成，**不需要任何 Secret、不需要证书、不需要付费账号**，产出 `biewangna-personal-unsigned.ipa`（未签名）。

## 准备工作（三样）

1. **一个免费 Apple ID**：建议单独注册一个小号专门侧载，别用开了双重认证一堆设备的主账号。密码只在本机输入，不经过第三方服务器。
2. **一台 Windows 电脑 + 数据线**：本机就是 Windows 也没问题。
3. **独立安装版 iTunes 和 iCloud**：必须从 Apple 官网下载安装包，**不要用 Microsoft Store 版**（商店版缺驱动组件，AltServer / Sideloadly 找不到设备）。
4. **iPhone 开启开发者模式**（iOS 16+）：`设置 → 隐私与安全性 → 开发者模式`，打开后按提示重启。

## 三条路线，选一条

| 工具 | 电脑依赖 | 适合谁 |
| --- | --- | --- |
| **Sideloadly**（推荐先试） | 每次安装和刷新都要连电脑 | 只想尽快装上、家里电脑常开 |
| **AltStore** | 首次装 + 每 7 天刷新时电脑要在同一 Wi-Fi 且 AltServer 开着 | 想要手机上有界面、能装 App 源 |
| **SideStore** | **仅首次配置要电脑**，之后手机开本地 VPN 自己刷新 | 不想每周插电脑 |

> 中国大陆区 Apple ID 不适用欧盟 DMA 的 AltStore PAL / 替代应用市场，那条路不用考虑。
> SideStore 是社区项目，版本迭代较快（0.6.4 曾被官方标注 DO NOT USE，0.7.0-alpha 出现过登录错误），安装前先看其 GitHub Releases 的当前稳定版说明。

### 路线 A：Sideloadly（最简单）

1. 从 GitHub Releases 的 `v0.1.0-personal` 下载 `biewangna-personal-unsigned.ipa`（或在 Actions 里下载 `biewangna-personal-unsigned-ipa` artifact）。用 `.sha256` 校验一下更好。
2. 电脑安装 Sideloadly（sideloadly.io），用数据线连上 iPhone，手机上点「信任此电脑」。
3. 把 IPA 拖进 Sideloadly，填免费 Apple ID 与密码；双重认证会弹验证码，照填。
4. 点 Start，等待提示安装完成。**高级选项里不要勾选「移除 App 扩展」**（个人版本来就没有扩展，勾了也无害，但保持默认更干净）。
5. 手机上第一次打开会提示「不受信任的开发者」：`设置 → 通用 → VPN 与设备管理 → 你的 Apple ID 邮箱 → 信任`。这个信任对每个 Apple ID / 每台设备只需做一次。
6. 打开「别忘拿」，用微信入口（本地演示授权）进入，即可使用。

### 路线 B：AltStore

1. 电脑装 AltServer（altstore.io），Windows 版常驻系统托盘；iPhone 用数据线连接并信任。
2. 托盘图标按住 **Shift** 点击 → `Install AltStore` → 选你的 iPhone → 输入 Apple ID。
3. 手机装好 AltStore 后，把 `biewangna-personal-unsigned.ipa` 传到手机（AirDrop / 文件 App），在 AltStore 的 `My Apps → +` 里选中它安装。
4. 之后电脑与手机在同一 Wi-Fi、AltServer 开着时，AltStore 会自动或手动 `Refresh All` 续签。

### 路线 C：SideStore

1. 电脑装 AltServer + 独立版 iTunes/iCloud；手机装 **StosVPN**（或 LocalDevVPN），打开一次让系统写入 VPN 配置后关掉。
2. 用 AltServer 侧载 SideStore 本体 IPA（`Shift` + 托盘 → `Sideload .ipa`）。
3. 用 JitterbugPair（Windows）生成**配对文件**并导入 SideStore；按提示刷新一次 SideStore 自身，第一次失败就再点一次。
4. 之后拔线关电脑：打开 VPN → SideStore → `My Apps → +` 选 IPA 安装 → 每 7 天 `Refresh All`；也可以用快捷指令自动化定时刷新。
5. 注意 VPN 要在位、后台别被系统杀掉，偶尔手动看一眼更保险。

## 每 7 天怎么续命

- **Sideloadly**：连电脑，同一个 IPA 再 Start 一次（覆盖安装，数据保留）。
- **AltStore**：同 Wi-Fi 下 `Refresh All`。
- **SideStore**：开 VPN → `Refresh All`。

**千万不要先删旧 App 再装**——删了数据就没了。升级版本时也请用**同一个 Apple ID + 同一个 Bundle ID** 覆盖安装；改 Bundle ID 会被 iOS 当成另一个 App，看起来像「数据丢了」。默认 Bundle ID 是 `com.biewangna.personal`，工作流里可改，但装上去之后就别再改。

## 让短信自动进 App（可选，但推荐）

iOS 不允许读短信收件箱，官方支持的通道是「快捷指令 → 信息自动化」。个人免费版用 URL Scheme：

1. 打开「快捷指令」→「自动化」→ 新建个人自动化 → 选「信息」→ 条件填 `信息包含：快递`（可再建一条包含 `取件` 的）。
2. 运行方式选 **立即运行**，关闭「运行前询问」。
3. 依次添加动作：
   - **URL 编码**：输入设为「快捷指令输入」（即短信正文）；
   - **文本**：内容写 `biewangna://import?text=`，然后把上一步的编码结果作为魔法变量接在后面；
   - **打开 URL**：输入为这段文本。
4. 关闭自动化保存。之后匹配短信到达时会自动唤起 App 并入库；重复到达会按运单号 / 取件码 / 正文指纹去重，不会重复建包裹。

不想自动跳转，也可以纯手动：在「信息」里长按短信全文复制 → 打开「别忘拿」→ 首页「导入短信」→「粘贴导入」。

示例：短信 `【中通快递】包裹已到小董新南四街五羊本田路口弯进来，请凭1-4-30047领取。` 经 URL 编码后拼成 `biewangna://import?text=%E3%80%90%E4%B8%AD%E9%80%9A...`，App 会解析出取件码 `1-4-30047`。

## 不推荐 / 走不通的路

- **企业证书、共享证书签名商店**：掉签是常态，且 IPA 来源不明有安全风险，别把自己的 Apple ID 交给它们。
- **TrollStore**：只在 iOS 14.0–16.6.1 / 17.0 等特定版本有效，当前系统基本不可用。
- **越狱**：为了一个自用 App 不值得，且会破坏系统安全模型。
- **TestFlight / Ad-hoc / App Store**：三者都必须付费开发者账号，见 [IOS_SIGNING.md](IOS_SIGNING.md)。
- **把未签名 IPA 直接发到手机上点开**：装不上，必须先由 Sideloadly / AltStore / SideStore 用你的 Apple ID 重签名。

## 数据在哪、怎么备份

所有包裹存于 App 沙盒内的 SQLite（`sqflite`），按本地账号 `userId` 隔离，不上传服务器。刷新签名不动数据；卸载 App、换 Bundle ID、抹掉手机才会丢。需要迁移时，用同一 Apple ID + 同一 Bundle ID 覆盖安装即可。App 内「我的 → 清空已归档记录」只清理数据库，不会删除手机短信。

## 在浏览器里试 iOS 模拟器（不需要 Mac）

如果只是想在电脑上先看看 iOS 版长什么样，可以用云端模拟器 **Appetize.io**：

- 手动触发 `.github/workflows/ios-simulator.yml`，产出 `biewangna-simulator.zip`（内含 `Runner.app`，是**模拟器构建**，不是 IPA，不能装到真机）。
- 注册 [Appetize.io](https://appetize.io/)（可用 GitHub 登录）→ `Apps → Upload App` → 选中这个 zip → `Tap to Start`，浏览器里就会出现一台虚拟 iPhone。
- 免费额度：每月 30 分钟、**单次会话 3 分钟**；适合看界面和交互，不适合长期当手机用。
- 功能边界：模拟器里没有真实短信和 Apple 服务；打开 App 后点「我的 → 载入演示数据」即可看到完整界面效果，也可用「导入短信 → 粘贴导入」手动录入一条短信。
- Appetize 只收模拟器版 `.app`，直接上传真机 IPA 会被拒绝；想长期真机体验还是走上面的免费 Apple ID 侧载方案。
- 若嫌 3 分钟太短，可考虑 MacinCloud / macbox / Limrun 等按小时租用云 Mac 跑 Xcode 模拟器，但对个人试用通常不划算。

## 合规提示

本方案仅限**本人设备、个人使用**。免费 Apple ID 的签名不可分发给他人，也不要用侧载工具安装来路不明的 IPA。
