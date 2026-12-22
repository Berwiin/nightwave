cmake_minimum_required(VERSION 3.14)
project(audio_analyzer LANGUAGES CXX)

# Obycejna DLL, Dart ji vola pres FFI (viz lib/src/windows.dart).
add_library(audio_analyzer SHARED
  "src/nw_audio.cpp"
  "src/nw_media_keys.cpp"
)
target_compile_features(audio_analyzer PRIVATE cxx_std_17)
target_compile_options(audio_analyzer PRIVATE /EHsc /utf-8 /await:strict)
target_compile_definitions(audio_analyzer PRIVATE UNICODE _UNICODE NOMINMAX WIN32_LEAN_AND_MEAN)
target_link_libraries(audio_analyzer PRIVATE
  mfplat mfreadwrite mfuuid ole32 oleaut32 propsys user32 shlwapi windowsapp)

set(audio_analyzer_bundled_libraries
  $<TARGET_FILE:audio_analyzer>
  PARENT_SCOPE
)
