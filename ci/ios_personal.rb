# frozen_string_literal: true

# 把 Xcode 工程改造成「个人免费版」：
#   - 使用 URL Scheme 版 AppDelegate（不依赖 App Groups）
#   - 删除 App Intents / Share Extension / entitlements 文件
#   - 清空所有签名相关的 entitlement 设置
#   - 允许自定义 Bundle ID（免费 Apple ID 下避免与他人冲突）
#
# 由 .github/workflows/ios-personal.yml 在 macOS runner 上执行，依赖 xcodeproj gem。

require 'xcodeproj'
require 'fileutils'

project_path = 'ios/Runner.xcodeproj'
bundle_id = ENV.fetch('PERSONAL_BUNDLE_ID', '').strip
bundle_id = 'com.biewangna.personal' if bundle_id.empty?

proj = Xcodeproj::Project.open(project_path)
runner = proj.targets.find { |t| t.name == 'Runner' }
abort('Runner target 不存在，请先执行 ci/scaffold.sh') unless runner

# ---------- 个人版原生层 ----------
personal_delegate = 'ios/Runner/AppDelegate.personal.swift'
abort('缺少 ios/Runner/AppDelegate.personal.swift') unless File.exist?(personal_delegate)
FileUtils.cp(personal_delegate, 'ios/Runner/AppDelegate.swift')

# ---------- 移除只在付费签名链路里使用的文件 ----------
%w[
  ios/Runner/ImportParcelSmsIntent.swift
  ios/Runner/BiewangnaShortcuts.swift
  ios/Runner/Runner.entitlements
].each { |path| FileUtils.rm_f(path) }
FileUtils.rm_rf('ios/ShareExtension')

# ---------- 工程设置 ----------
all_configs = proj.build_configurations +
              proj.targets.flat_map { |t| t.build_configurations }
all_configs.each do |config|
  settings = config.build_settings
  settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
  settings.delete('CODE_SIGN_ENTITLEMENTS')
  settings.delete('DEVELOPMENT_TEAM')
  settings.delete('PROVISIONING_PROFILE_SPECIFIER')
  settings['CODE_SIGNING_ALLOWED'] = 'NO'
  settings['CODE_SIGNING_REQUIRED'] = 'NO'
end

runner.build_configurations.each do |config|
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
  config.build_settings['CODE_SIGN_STYLE'] = 'Automatic'
end

# 若工程里残留指向已删除文件的引用，一并清掉。
dead_names = %w[
  Runner.entitlements
  ImportParcelSmsIntent.swift
  BiewangnaShortcuts.swift
  ShareViewController.swift
  ShareExtension.entitlements
]
begin
  proj.files
      .select { |ref| dead_names.include?(File.basename(ref.path.to_s)) }
      .each(&:remove_from_project)
rescue StandardError => e
  warn "清理残留文件引用时跳过：#{e.message}"
end

proj.save
puts "个人免费版工程配置完成（Bundle ID: #{bundle_id}，无 App Group / 无扩展 / 无签名）"
