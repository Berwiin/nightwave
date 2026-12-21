Pod::Spec.new do |s|
  s.name             = 'call_observer'
  s.version          = '0.0.1'
  s.summary          = 'Detekce prichoziho hovoru pro Nightwave.'
  s.description      = 'Sleduje hovory pres CallKit CXCallObserver.'
  s.homepage         = 'https://github.com/Berwiin'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Martin' => 'martin@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.frameworks       = 'CallKit'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
