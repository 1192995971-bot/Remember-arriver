#!/usr/bin/env bash
# 在 CI 里把「源码集合」补齐为完整 Flutter 工程。
# 思路：先用 flutter create 生成干净的脚手架，再把我们写的 lib/ 与原生文件覆盖回去。
# 这样不用把 gradlew / xcodeproj 等大文件塞进仓库，也不会出现包名对不上的问题。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/.ci-source"
cd "$ROOT"

echo "==> 暂存源码与原生配置"
rm -rf "$SRC"
mkdir -p "$SRC"
cp -R lib test pubspec.yaml "$SRC/"
cp -R android ios "$SRC/"

echo "==> 生成干净脚手架（包名 com.biewangna.app）"
rm -rf lib test android ios pubspec.yaml .metadata analysis_options.yaml
flutter create --org com.biewangna --project-name app --platforms android,ios .

echo "==> 覆盖 Dart 源码与依赖"
cp -R "$SRC/lib" "$SRC/test" "$SRC/pubspec.yaml" .
# flutter create 会生成一个引用不存在包的占位 widget_test.dart，必须删除，
# 否则 flutter test 会因它编译失败。
rm -f test/widget_test.dart

echo "==> 覆盖 Android 原生文件"
# 生成的 build.gradle 是新版 Flutter 写法，保留它；只覆盖我们写的 Kotlin、Manifest 与资源。
cp -R "$SRC/android/app/src/main/kotlin" android/app/src/main/
cp "$SRC/android/app/src/main/AndroidManifest.xml" android/app/src/main/
# AGP 8 不再支持 manifest 的 package 属性，namespace 已在 build.gradle 中声明。
sed -i.bak 's/ package="com\.biewangna\.app"//' android/app/src/main/AndroidManifest.xml
rm -f android/app/src/main/AndroidManifest.xml.bak
cp -R "$SRC/android/app/src/main/res/." android/app/src/main/res/

# flutter_local_notifications 依赖 Java 8 脱糖（core library desugaring），
# flutter create 生成的 build.gradle.kts 默认没开启，这里补上。
GRADLE="android/app/build.gradle.kts"
python3 - "$GRADLE" <<'PY'
import sys

path = sys.argv[1]
text = open(path, encoding='utf-8').read()

if 'compileOptions' in text:
    if 'isCoreLibraryDesugaringEnabled' not in text:
        text = text.replace(
            'compileOptions {',
            'compileOptions {\n        isCoreLibraryDesugaringEnabled = true',
            1,
        )
else:
    text = text.replace(
        'android {',
        'android {\n'
        '    compileOptions {\n'
        '        isCoreLibraryDesugaringEnabled = true\n'
        '        sourceCompatibility = JavaVersion.VERSION_1_8\n'
        '        targetCompatibility = JavaVersion.VERSION_1_8\n'
        '    }',
        1,
    )

if 'coreLibraryDesugaring' not in text:
    text += (
        '\n\ndependencies {\n'
        '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")\n'
        '}\n'
    )

# Release 构建沿用 debug 签名，保证个人分发的 APK 可直接安装。
if 'release {' in text:
    release_section = text.split('release {', 1)[1][:400]
    if 'signingConfig' not in release_section:
        text = text.replace(
            'release {',
            'release {\n            signingConfig = signingConfigs.getByName("debug")',
            1,
        )

open(path, 'w', encoding='utf-8').write(text)
PY
echo "已为 Android 开启 core library desugaring 与 Release 签名"

echo "==> 覆盖 iOS 原生文件"
cp "$SRC/ios/Runner/AppDelegate.swift" ios/Runner/
cp "$SRC/ios/Runner/Info.plist" ios/Runner/
cp "$SRC/ios/Runner/Runner.entitlements" ios/Runner/
# App Intents 文件先复制进去，再由 workflow 用 ruby 注册进 Xcode Target。
cp "$SRC/ios/Runner/ImportParcelSmsIntent.swift" ios/Runner/
cp "$SRC/ios/Runner/BiewangnaShortcuts.swift" ios/Runner/
# 个人免费版（无 App Group / 无扩展）用的 AppDelegate，由 ci/ios_personal.rb 覆盖启用。
if [ -f "$SRC/ios/Runner/AppDelegate.personal.swift" ]; then
  cp "$SRC/ios/Runner/AppDelegate.personal.swift" ios/Runner/
fi

# 分享扩展（兜底导入入口）与它的授权文件；target 本身由 ci/ios_targets.rb 注册。
mkdir -p ios/ShareExtension
cp -R "$SRC/ios/ShareExtension/." ios/ShareExtension/

echo "==> 补齐 iOS Podfile（新版 flutter create 可能不生成）"
if [ ! -f ios/Podfile ]; then
cat > ios/Podfile <<'PODFILE'
platform :ios, '16.0'

# Flutter 官方标准 Podfile 模板：定位 flutter_root 并加载 podhelper，
# flutter_install_all_ios_pods 等助手函数都由 podhelper 提供。
ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  generated_xcode_build_settings_path = File.expand_path(
    File.join('..', 'Flutter', 'Generated.xcconfig'), __FILE__
  )
  unless File.exist?(generated_xcode_build_settings_path)
    raise "#{generated_xcode_build_settings_path} must exist. Run flutter pub get first."
  end
  File.foreach(generated_xcode_build_settings_path) do |line|
    matches = line.match(/FLUTTER_ROOT\=(.*)/)
    return matches[1].strip if matches
  end
  raise "FLUTTER_ROOT not found in #{generated_xcode_build_settings_path}"
end

require File.expand_path(
  File.join('packages', 'flutter_tools', 'bin', 'podhelper'), flutter_root
)

flutter_ios_podfile_setup

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))

  target 'RunnerTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
  end
end
PODFILE
  echo "已生成 ios/Podfile"
else
  # 已存在则确保部署目标为 16.0
  sed -i '' "s/platform :ios, '12.0'/platform :ios, '16.0'/" ios/Podfile || true
fi

echo "==> 脚手架补齐完成"
