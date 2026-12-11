#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint flutter_logs.podspec' to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_logs'
  s.version          = '0.0.1'
  s.summary          = 'An extensive file based logging framework for flutter apps.'
  s.description      = <<-DESC
An extensive file based logging framework for flutter apps.
                       DESC
  s.homepage         = 'https://github.com/umair13adil/flutter_logs'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'flutter_logs/Sources/flutter_logs/**/*.swift'
  s.resource_bundles = {'flutter_logs_privacy' => ['flutter_logs/Sources/flutter_logs/PrivacyInfo.xcprivacy']}
  s.dependency 'Flutter'
  s.dependency 'ZIPFoundation', '>= 0.9.19'
  s.platform = :ios, '13.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
