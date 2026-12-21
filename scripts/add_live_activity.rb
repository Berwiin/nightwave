# Prida do Xcode projektu rozsireni NightwaveLive (zive aktivity: prehravani
# s ovladanim a vizualizerem, prubeh zmenseni hudby). Spousti ho build_ipa.sh
# pri kazdem sestaveni: doplni jen to, co v projektu jeste chybi.
# Pouziva knihovnu xcodeproj, ktera je soucasti CocoaPods.
require 'xcodeproj'

NAME = 'NightwaveLive'
EXT_FILES = %w[
  NightwaveLiveBundle.swift
  NightwaveShrinkAttributes.swift
  NightwavePlayerAttributes.swift
  PlayerLiveActivity.swift
].freeze
INTENT = 'NightwaveIntents.swift'
DEPLOY = '17.0'

root = File.expand_path('..', __dir__)
project = Xcodeproj::Project.open(File.join(root, 'ios', 'Runner.xcodeproj'))
changed = false

runner = project.targets.find { |t| t.name == 'Runner' }
abort 'V projektu chybi cil Runner.' unless runner
app_id = runner.build_configurations.map { |c| c.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] }.compact.first
abort 'Nenasel jsem bundle ID aplikace.' unless app_id

# Cil rozsireni.
ext = project.targets.find { |t| t.name == NAME }
unless ext
  ext = project.new_target(:app_extension, NAME, :ios, DEPLOY, nil, :swift)
  changed = true
end

ext.build_configurations.each do |c|
  wanted = {
    'PRODUCT_BUNDLE_IDENTIFIER' => "#{app_id}.#{NAME}",
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'INFOPLIST_FILE' => "#{NAME}/Info.plist",
    'GENERATE_INFOPLIST_FILE' => 'NO',
    'SWIFT_VERSION' => '5.0',
    'TARGETED_DEVICE_FAMILY' => '1',
    'IPHONEOS_DEPLOYMENT_TARGET' => DEPLOY,
    'SKIP_INSTALL' => 'YES',
    'CODE_SIGN_STYLE' => 'Automatic',
  }
  wanted.each do |k, v|
    next if c.build_settings[k] == v
    c.build_settings[k] = v
    changed = true
  end
  unless c.build_settings['LD_RUNPATH_SEARCH_PATHS']
    c.build_settings['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
    changed = true
  end
end

def in_sources?(target, ref)
  target.source_build_phase.files_references.include?(ref)
end

# Soubory rozsireni.
group = project.main_group.children.find { |g| g.isa == 'PBXGroup' && (g.path == NAME || g.name == NAME) }
group ||= project.main_group.new_group(NAME, NAME)
EXT_FILES.each do |f|
  ref = group.files.find { |r| r.path == f } || group.new_reference(f)
  next if in_sources?(ext, ref)
  ext.add_file_references([ref])
  changed = true
end
group.new_reference('Info.plist') unless group.files.any? { |r| r.path == 'Info.plist' }

# Tlacitka zive aktivity: stejny soubor v aplikaci i v rozsireni.
runner_group = project.main_group.children.find { |g| g.isa == 'PBXGroup' && (g.path == 'Runner' || g.name == 'Runner') }
abort 'V projektu chybi skupina Runner.' unless runner_group
intent = runner_group.files.find { |r| r.path == INTENT } || runner_group.new_reference(INTENT)
[runner, ext].each do |t|
  next if in_sources?(t, intent)
  t.add_file_references([intent])
  changed = true
end

# Aplikace zavisi na rozsireni a vklada ho do sebe.
unless runner.dependencies.any? { |d| d.target == ext }
  runner.add_dependency(ext)
  changed = true
end
embedded = runner.copy_files_build_phases.any? { |ph| ph.files_references.include?(ext.product_reference) }
unless embedded
  embed = runner.new_copy_files_build_phase('Embed Foundation Extensions')
  embed.symbol_dst_subfolder_spec = :plug_ins
  build_file = embed.add_file_reference(ext.product_reference, true)
  build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  # Vlozeni rozsireni musi byt pred skripty Flutteru, jinak Xcode hlasi cyklus.
  phases = runner.build_phases
  phases.delete(embed)
  resources = phases.index { |ph| ph.is_a?(Xcodeproj::Project::Object::PBXResourcesBuildPhase) }
  phases.insert(resources ? resources + 1 : phases.size, embed)
  changed = true
end

if changed
  project.save
  puts 'Zive aktivity: projekt doplnen.'
else
  puts 'Zive aktivity: projekt uz je v poradku.'
end
