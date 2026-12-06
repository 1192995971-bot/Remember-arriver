# frozen_string_literal: true

# 配置 iOS Xcode 工程：
#   1. 把 App Intents 的 Swift 文件注册进 Runner target
#   2. 为 Runner 与 ShareExtension 挂上 App Groups entitlement
#   3. 创建 ShareExtension target 并嵌入 Runner
#   4. 可选：按环境变量切到手动签名（供 flutter build ipa 使用）
#
# 由 build.yml 与 ios-ipa.yml 在 macOS runner 上执行，依赖 xcodeproj gem。

require 'xcodeproj'

PROJECT = 'ios/Runner.xcodeproj'
APP_BUNDLE_ID = 'com.biewangna.app'
EXT_BUNDLE_ID = 'com.biewangna.app.ShareExtension'
APP_GROUP = 'group.com.biewangna.app'

proj = Xcodeproj::Project.open(PROJECT)
runner = proj.targets.find { |t| t.name == 'Runner' }
abort('Runner target 不存在，请确认 ci/scaffold.sh 已执行') unless runner

# ---------- 部署目标：App Intents 要求 iOS 16+ ----------
proj.targets.each do |t|
  t.build_configurations.each do |c|
    c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
  end
end

# ---------- Runner：注册 App Intents 源文件 ----------
runner_group = proj.main_group.find_subpath('Runner', true)
%w[ImportParcelSmsIntent.swift BiewangnaShortcuts.swift].each do |name|
  registered = runner.source_build_phase.files.any? do |f|
    f.file_ref && File.basename(f.file_ref.path.to_s) == name
  end
  next if registered
  runner.add_file_references([runner_group.new_file(name)])
end

# ---------- Runner：App Groups entitlement ----------
runner.build_configurations.each do |c|
  c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

# ---------- ShareExtension target ----------
ext = proj.targets.find { |t| t.name == 'ShareExtension' }
unless ext
  ext = proj.new_target(:app_extension, 'ShareExtension', :ios, '16.0')

  ext.build_configurations.each do |c|
    s = c.build_settings
    s['PRODUCT_BUNDLE_IDENTIFIER'] = EXT_BUNDLE_ID
    s['PRODUCT_NAME'] = '$(TARGET_NAME)'
    s['INFOPLIST_FILE'] = 'ShareExtension/Info.plist'
    s['CODE_SIGN_ENTITLEMENTS'] = 'ShareExtension/ShareExtension.entitlements'
    s['SWIFT_VERSION'] = '5.0'
    s['TARGETED_DEVICE_FAMILY'] = '1,2'
    s['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
    s['SKIP_INSTALL'] = 'YES'
    s['LD_RUNPATH_SEARCH_PATHS'] =
      '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  end

  ext_group = proj.main_group.groups.find { |g| g.name == 'ShareExtension' }
  ext_group ||= proj.main_group.new_group('ShareExtension', 'ShareExtension')

  %w[ShareViewController.swift Info.plist ShareExtension.entitlements].each do |name|
    ext_group.new_file(name)
  end
  source_ref = ext_group.files.find do |f|
    File.basename(f.path.to_s) == 'ShareViewController.swift'
  end
  ext.add_file_references([source_ref])

  embed = runner.copy_files_build_phases.find { |p| p.name == 'Embed App Extensions' }
  unless embed
    embed = runner.new_copy_files_build_phase('Embed App Extensions')
    begin
      embed.symbol_dst_subfolder_spec = :plug_ins
    rescue NoMethodError
      # 旧版 xcodeproj 没有 symbol_* 包装，直接写 PlugIns 的枚举值 13
      embed.dst_subfolder_spec = '13'
    end
  end
  build_file = embed.add_file_reference(ext.product_reference)
  build_file.settings = { 'ATTRIBUTES' => %w[CodeSignOnCopy RemoveHeadersOnCopy] }
  # 不再显式 add_dependency：Embed App Extensions 本身就会建立隐式依赖，
  # 重复声明反而容易触发 Xcode 的 "Cycle inside Runner"。
end

# Xcode 15+ 已知问题：Thin Binary 的 Input Files 声明了对 Runner.app/Info.plist
# 的依赖，而 Embed App Extensions 又依赖 Thin Binary，于是形成构建环。
# 双保险：清空 input_paths 消除环的根因，并把 Thin Binary 挪到 build phases 末尾。
thin = runner.shell_script_build_phases.find { |p| p.name == 'Thin Binary' }
if thin
  thin.input_paths = [] if thin.respond_to?(:input_paths=)
  begin
    runner.build_phases.delete(thin)
    runner.build_phases << thin
  rescue StandardError => e
    warn "Thin Binary 顺序调整跳过：#{e.message}"
  end
end

# ---------- 手动签名（仅导出 IPA 时启用） ----------
team = ENV.fetch('APPLE_TEAM_ID', '').strip
unless team.empty?
  profile_app = ENV.fetch('APP_PROFILE_NAME', '').strip
  profile_ext = ENV.fetch('EXT_PROFILE_NAME', '').strip
  identity = ENV.fetch('CODE_SIGN_IDENTITY', '').strip
  if identity.empty?
    identity = ENV.fetch('EXPORT_METHOD', '').strip == 'development' ?
      'iPhone Developer' : 'iPhone Distribution'
  end

  [[runner, profile_app], [ext, profile_ext]].each do |target, profile|
    next unless target
    target.build_configurations.each do |c|
      s = c.build_settings
      s['CODE_SIGN_STYLE'] = 'Manual'
      s['DEVELOPMENT_TEAM'] = team
      s['CODE_SIGN_IDENTITY'] = identity
      s['PROVISIONING_PROFILE_SPECIFIER'] = profile
    end
  end
end

proj.save
puts "iOS targets 配置完成（App Group: #{APP_GROUP}, Bundle ID: #{APP_BUNDLE_ID} / #{EXT_BUNDLE_ID}）"
