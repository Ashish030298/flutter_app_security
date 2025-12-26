Pod::Spec.new do |s|
  s.name             = 'flutter_app_security'
  s.version          = '1.0.0'
  s.summary          = 'Flutter App Security plugin for macOS'
  s.description      = <<-DESC
A comprehensive Flutter security module providing multiple layers of protection.
                       DESC
  s.homepage         = 'https://github.com/example/flutter_app_security'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'

  s.platform = :osx, '10.14'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
