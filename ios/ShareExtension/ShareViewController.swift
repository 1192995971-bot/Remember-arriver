import UIKit
import MobileCoreServices

/// iOS 分享扩展：用户在短信里点「分享 → 别忘拿」，这里拿到文本并交给主 App 解析。
/// 自动场景请使用「快捷指令」的「信息」自动化 + ImportParcelSmsIntent；这里作为兜底入口。
class ShareViewController: UIViewController {

    private let appGroup = "group.com.biewangna.app"
    private let queueKey = "sms_queue"
    private var finished = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.clear
        extractText { [weak self] text in
            guard let self = self else { return }
            if text.isEmpty {
                self.finish()
                return
            }
            let defaults = UserDefaults(suiteName: self.appGroup)
            var queue = defaults?.stringArray(forKey: self.queueKey) ?? []
            queue.append(text.trimmingCharacters(in: .whitespacesAndNewlines))
            defaults?.set(queue, forKey: self.queueKey)
            self.openHostApp()
        }
    }

    private func extractText(completion: @escaping (String) -> Void) {
        guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachments = extensionItem.attachments else {
            completion("")
            return
        }

        for provider in attachments {
            if provider.hasItemConformingToTypeIdentifier(kUTTypeText as String) {
                provider.loadItem(forTypeIdentifier: kUTTypeText as String, options: nil) { item, _ in
                    if let text = item as? String {
                        completion(text)
                    } else {
                        completion("")
                    }
                }
                return
            }
        }
        completion("")
    }

    private func openHostApp() {
        let url = URL(string: "biewangna://import")!
        extensionContext?.open(url, completionHandler: { [weak self] _ in
            self?.finish()
        })
        // 兜底：某些系统版本不会回调 completionHandler
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.finish()
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
}
