import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {

    private let appGroup = "group.com.biewangna.app"
    private let queueKey = "sms_queue"
    private let legacyKey = "pending_sms"

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            return super.application(application, didFinishLaunchingWithOptions: launchOptions)
        }

        let channel = FlutterMethodChannel(
            name: "biewangna/sms",
            binaryMessenger: controller.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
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

        GeneratedPluginRegistrant.register(with: self)
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    /// 取出分享扩展与快捷指令自动化暂存的所有短信，并清空队列。
    private func drainQueue() -> [String] {
        let defaults = UserDefaults(suiteName: appGroup)
        var texts = defaults?.stringArray(forKey: queueKey) ?? []

        if let legacy = defaults?.string(forKey: legacyKey), !legacy.isEmpty {
            texts.append(legacy)
            defaults?.removeObject(forKey: legacyKey)
        }
        defaults?.removeObject(forKey: queueKey)
        return texts
    }
}
