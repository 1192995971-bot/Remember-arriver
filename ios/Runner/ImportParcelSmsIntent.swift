import AppIntents
import Foundation

/// 暴露给「快捷指令」的动作。用户在「信息」自动化里把短信正文传给本动作，
/// 动作把文本写入 App Group 队列，主 App 启动或回到前台时统一解析入库。
///
/// iOS 不提供短信读取权限，但「信息」触发的自动化是苹果官方支持的通道：
/// 用户设置一次「立即运行」后，后续匹配短信会自动进入这里。
struct ImportParcelSmsIntent: AppIntent {
    static var title: LocalizedStringResource = "导入快递短信"
    static var description: IntentDescription = IntentDescription(
        "把短信正文导入别忘拿，自动识别取件码或运单号"
    )

    /// 不跳到前台，避免自动化运行时打断用户。
    static var openAppWhenRun: Bool = false

    @Parameter(title: "短信内容")
    var message: String

    static var parameterSummary: some ParameterSummary {
        Summary("将 \(\.$message) 导入别忘拿")
    }

    func perform() async throws -> some IntentResult {
        let cleaned = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return .result() }

        let defaults = UserDefaults(suiteName: "group.com.biewangna.app")
        var queue = defaults?.stringArray(forKey: "sms_queue") ?? []
        queue.append(cleaned)
        // 只保留最近 200 条，防止队列无限膨胀。
        if queue.count > 200 { queue = Array(queue.suffix(200)) }
        defaults?.set(queue, forKey: "sms_queue")
        return .result()
    }
}
