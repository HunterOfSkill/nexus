Pod::Spec.new do |s|
  s.name             = 'nx_icon'
  s.version          = '0.0.1'
  s.summary          = 'App-Symbol der Nexus-App wechseln.'
  s.description      = 'Wechselt zwischen alternativen App-Symbolen.'
  s.homepage         = 'https://hunterofskill.github.io/nexus/'
  s.license          = { :type => 'MIT' }
  s.author           = { 'HunterOfSkill' => 'noreply@hunterofskill.de' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
