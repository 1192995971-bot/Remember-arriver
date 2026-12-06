import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/theme.dart';
import 'data/database.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/parcel_repository.dart';
import 'services/sms_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.bg,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  try {
    await DatabaseHelper.instance.initForPreload();
  } catch (_) {
    // 数据库会在首次访问时自行创建。
  }
  try {
    await AuthService.instance.init();
  } catch (e) {
    debugPrint('账号初始化失败: $e');
  }
  try {
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('通知初始化失败: $e');
  }
  try {
    await ParcelRepository.instance.init();
  } catch (e) {
    debugPrint('仓库初始化失败: $e');
  }
  try {
    await SmsService.instance.start();
  } catch (e) {
    debugPrint('短信通道初始化失败: $e');
  }

  runApp(const BiewangnaApp());
}
