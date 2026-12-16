require 'xcodeproj'

project_path = 'ios/Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)

runner_target = project.targets.find { |t| t.name == 'Runner' }
runner_target.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.follow.clash'
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

# Add VpnChannelHandler.swift to Runner target
runner_group = project.main_group.find_subpath('Runner', true)
unless runner_group.files.any? { |f| f.path == 'VpnChannelHandler.swift' }
  file_ref = runner_group.new_file('VpnChannelHandler.swift')
  runner_target.source_build_phase.add_file_reference(file_ref)
end

# Create PacketTunnel NetworkExtension target if not present
unless project.targets.any? { |t| t.name == 'PacketTunnel' }
  ext_target = project.new_target(:app_extension, 'PacketTunnel', :ios, '15.0')
  ext_group = project.main_group.new_group('PacketTunnel', 'PacketTunnel')
  swift_ref = ext_group.new_file('PacketTunnelProvider.swift')
  ext_target.source_build_phase.add_file_reference(swift_ref)

  ext_target.build_configurations.each do |config|
    config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.follow.clash.PacketTunnel'
    config.build_settings['SWIFT_OBJC_BRIDGING_HEADER'] = 'PacketTunnel/ConcordBridge.h'
    config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'PacketTunnel/PacketTunnel.entitlements'
    config.build_settings['LIBRARY_SEARCH_PATHS'] = ['$(inherited)', '$(SRCROOT)/../concord/target/aarch64-apple-ios/release']
    config.build_settings['OTHER_LDFLAGS'] = ['$(inherited)', '-lconcord']
  end

  embed_phase = runner_target.new_copy_files_build_phase('Embed App Extensions')
  embed_phase.dst_subfolder_spec = '13' # PlugIns
  embed_phase.add_file_reference(ext_target.product_reference)
  runner_target.add_dependency(ext_target)
end

project.save
puts "Xcode project configured successfully for TrollStore iOS build."
