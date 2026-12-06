import UIKit
import Flutter

/// 个人免费版 AppDelegate。
///
/// 免费 Apple ID 侧载时无法稳定获得 App Groups / App Intents / App Extension
/// 相关 entitlement，因此个人版完全不依赖它们：
///   - 快捷指令通过 URL Scheme 把短信送进来：
///       biewangna://import?text=<URL 编码后的短信正文>
///   - 不带 text 参数时，退化为读取剪贴板。
///   - 短信先写入本机队列，Dart 侧用已有的 MethodChannel 取走；
///     App 已在前台时再通过 invokeMethod("onSms") 立即推送。
@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {

    private let queueKey = "biewangna_personal_sms_queue"
    private var channel: FlutterMethodChannel?
    private var pendingURL: URL?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            return super.application(application, didFinishLaunchingWithOptions: launchOptions)
        }

        let smsChannel = FlutterMethodChannel(
            name: "biewangna/sms",
            binaryMessenger: controller.binaryMessenger
        )
        smsChannel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(FlutterError(code: "UNAVAILABLE", message: nil, details: nil))
                return
            }
            switch call.method {
            case "consumeSharedTexts":
                result(self.drainQueue())
            case "consumeSharedText":
                result(self.drainQueue().first)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        channel = smsChannel

        if let url = launchOptions?[.url] as? URL {
            pendingURL = url
        }

        GeneratedPluginRegistrant.register(with: self)
        let handled = super.application(application, didFinishLaunchingWithOptions: launchOptions)

        // 冷启动由快捷指令唤起：先入队，Dart 初始化时会取走。
        if let url = pendingURL {
            _ = handleImportURL(url)
            pendingURL = nil
        }
        return handled
    }

    override func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        // 只处理自己的 Scheme；其他 URL 不拦截。
        return handleImportURL(url)
    }

    private func handleImportURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "biewangna",
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              comps.host == "import" else {
            return false
        }

        var text = comps.queryItems?.first(where: { $0.name == "text" })?.value
        if text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true {
            text = UIPasteboard.general.string
        }
        guard let sms = text,
              !sms.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return true
        }

        enqueue(sms)
        channel?.invokeMethod("onSms", arguments: sms)
        return true
    }

    private func enqueue(_ text: String) {
        var items = UserDefaults.standard.stringArray(forKey: queueKey) ?? []
        items.append(text)
        UserDefaults.standard.set(items, forKey: queueKey)
    }

    private func drainQueue() -> [String] {
        let defaults = UserDefaults.standard
        let items = defaults.stringArray(forKey: queueKey) ?? []
        defaults.removeObject(forKey: queueKey)
        return items
    }
}
