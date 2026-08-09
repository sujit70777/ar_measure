Pod::Spec.new do |s|
  s.name             = 'ar_measure'
  s.version          = '0.1.0'
  s.summary          = 'Cross-platform AR "quick measure" for Flutter.'
  s.description      = <<-DESC
Point-and-measure real-world distances and areas using ARKit, with a
fully customizable Flutter-side overlay UI.
                       DESC
  s.homepage         = 'https://github.com/sujit70777/ar_measure'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'ar_measure' => 'noreply@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version    = '5.0'
  s.frameworks       = 'ARKit', 'SceneKit'
end
