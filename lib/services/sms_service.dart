import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

/// 与原生层通信：
/// - Android：BroadcastReceiver 通过 EventChannel 推送新短信；MethodChannel 读取历史短信。
/// - iOS：Share Extension 与「快捷指令」自动化把短信文本写入 App Group 队列，
///   宿主 App 通过 MethodChannel 取走。
class SmsService {
  SmsService._();
  static final instance = SmsService._();

  static const MethodChannel _method = MethodChannel('biewangna/sms');
  static const EventChannel _event = EventChannel('biewangna/sms_stream');

  final StreamController<String> _controller = StreamController<String>.broadcast();
  Stream<String> get onSms => _controller.stream;

  Future<void> start() async {
    // 个人免费版 iOS：原生端通过 URL Scheme 收到短信后主动回调；
    // 完整签名版走 App Group 队列，两者都汇入同一个 Stream。
    try {
      _method.setMethodCallHandler((call) async {
        if (call.method == 'onSms') {
          final text = call.arguments;
          if (text is String && text.isNotEmpty) _controller.add(text);
        }
      });
    } catch (e) {
      debugPrint('SMS method channel init failed: $e');
    }

    try {
      _event.receiveBroadcastStream().listen(
        (data) {
          if (data is String && data.isNotEmpty) _controller.add(data);
          if (data is Map) {
            final body = data['body'];
            if (body is String && body.isNotEmpty) _controller.add(body);
          }
        },
        onError: (Object error) => debugPrint('SMS stream error: $error'),
      );
    } on MissingPluginException {
      debugPrint('SMS EventChannel 尚未在原生端注册（开发预览模式）');
    } catch (e) {
      debugPrint('SMS stream init failed: $e');
    }

    // iOS 从后台被分享或快捷指令唤起时，App 不会重新走 init，
    // 因此在每次回到前台时都尝试取走暂存的短信队列。
    WidgetsBinding.instance.addObserver(_ResumeObserver(() async {
      final shared = await consumeSharedTexts();
      for (final text in shared) {
        _controller.add(text);
      }
    }));
  }

  Future<bool> hasPermission() async {
    try {
      final status = await Permission.sms.status;
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final status = await Permission.sms.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// 读取最近收件箱短信，用于首次安装后批量补录。
  Future<List<String>> queryRecent({int limit = 100}) async {
    if (defaultTargetPlatform != TargetPlatform.android) return const [];
    try {
      final result = await _method.invokeListMethod<String>('queryRecentSms', {'limit': limit});
      return result ?? const [];
    } on MissingPluginException {
      return const [];
    } catch (e) {
      debugPrint('queryRecentSms failed: $e');
      return const [];
    }
  }

  /// iOS：取出 Share Extension / 快捷指令暂存的全部短信（取出后原生端清空）。
  Future<List<String>> consumeSharedTexts() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return const [];
    try {
      final result = await _method.invokeListMethod<String>('consumeSharedTexts');
      return result ?? const [];
    } on MissingPluginException {
      return const [];
    } catch (e) {
      debugPrint('consumeSharedTexts failed: $e');
      return const [];
    }
  }

  Future<String?> consumeSharedText() async {
    final texts = await consumeSharedTexts();
    return texts.isEmpty ? null : texts.first;
  }

  void dispose() => _controller.close();
}

class _ResumeObserver extends WidgetsBindingObserver {
  final Future<void> Function() onResume;

  _ResumeObserver(this.onResume);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResume();
  }
}
