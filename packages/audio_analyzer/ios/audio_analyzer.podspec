Pod::Spec.new do |s|
  s.name             = 'audio_analyzer'
  s.version          = '0.0.1'
  s.summary          = 'Rozbor zvuku pro vizualizer Nightwave.'
  s.description      = 'Spocita hlasitost L/R a spektrum zvukoveho souboru.'
  s.homepage         = 'https://github.com/Berwiin'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Martin' => 'martin@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.frameworks       = 'AVFoundation', 'Accelerate'
  s.weak_frameworks  = 'ActivityKit'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
