import AppIntents

/// 安装 App 后自动出现在「快捷指令」的动作库里，
/// 用户可把它放进「信息」触发的个人自动化。
struct BiewangnaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ImportParcelSmsIntent(),
            phrases: ["导入快递短信到 \(.applicationName)"],
            shortTitle: "导入快递短信",
            systemImageName: "tray.and.arrow.down"
        )
    }
}
