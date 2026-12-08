#
# Bundles the prebuilt core as a dynamic framework
# (Frameworks/VitalTrackPpgCore.xcframework, built on a Mac with
# tools/build_ios.sh). Nothing is compiled from source here.
#
Pod::Spec.new do |s|
  s.name             = 'vitaltrack_ppg'
  s.version          = '2.1.0'
  s.summary          = 'VitalTrack PPG SDK'
  s.description      = 'Connect to VitalTrack PPG bands and receive PPG, motion and battery state.'
  s.homepage         = 'https://newert.co.kr'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Newert' => 'joseph@newert.co.kr' }
  s.source           = { :path => '.' }
  s.dependency 'Flutter'
  s.platform = :ios, '16.0'
  s.vendored_frameworks = 'Frameworks/VitalTrackPpgCore.xcframework'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
