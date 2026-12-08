#
# Bundles the prebuilt core as a dynamic framework
# (Frameworks/VitalTrackCore.xcframework, built on a Mac with
# tools/build_macos.sh). Nothing is compiled from source here.
#
Pod::Spec.new do |s|
  s.name             = 'vitaltrack_eeg'
  s.version          = '2.1.0'
  s.summary          = 'VitalTrack EEG SDK'
  s.description      = 'Connect to VitalTrack EEG boards and receive raw EEG.'
  s.homepage         = 'https://newert.co.kr'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Newert' => 'joseph@newert.co.kr' }
  s.source           = { :path => '.' }
  s.dependency 'FlutterMacOS'
  s.platform = :osx, '12.0'
  s.vendored_frameworks = 'Frameworks/VitalTrackCore.xcframework'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
