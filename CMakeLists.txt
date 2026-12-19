# pulp-embed-juce-template — a minimal JUCE plugin whose editor is a Pulp native
# view (one knob) embedded via pulp-embed-juce's PulpEmbedComponent.
#
# clone → build → a bound knob, without reading any other repo. See README.md.
#
#   cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
#         -DCMAKE_PREFIX_PATH=/path/to/pulp-sdk
#   cmake --build build -j
#
# Requires a Pulp SDK on CMAKE_PREFIX_PATH; pulp-view-embed + pulp-embed-juce are
# resolved automatically (sibling checkout or pinned git tags). See
# cmake/ResolvePulpEmbed.cmake.
cmake_minimum_required(VERSION 3.24)
project(pulp_embed_juce_template VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "" FORCE)
endif()

option(PULP_TEMPLATE_BUILD_AU
    "Build the AU format in addition to VST3 and Standalone." ON)

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

# Resolve the Pulp SDK + pulp-view-embed + pulp-embed-juce (brings in JUCE).
include(ResolvePulpEmbed)

# JUCE 8.0.x + recent Apple libc++ (Xcode 16.3+): juce_AudioSampleBuffer.h uses
# std::alignment_of_v while relying on a now-removed transitive <type_traits>.
# Force-include it for targets defined in THIS directory (the subdir workaround
# in pulp-embed-juce is directory-scoped and does not reach our plugin target).
if(APPLE AND CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    add_compile_options($<$<COMPILE_LANGUAGE:CXX>:-include$<SEMICOLON>type_traits>)
endif()

# ── the plugin ───────────────────────────────────────────────────────────────
set(_formats VST3 Standalone)
if(PULP_TEMPLATE_BUILD_AU AND APPLE)
    list(APPEND _formats AU)
endif()

juce_add_plugin(PulpEmbedTemplate
    PRODUCT_NAME "Pulp Embed Template"
    COMPANY_NAME "PulpTemplate"
    BUNDLE_ID dev.pulp.embed.template
    PLUGIN_MANUFACTURER_CODE Pulp
    PLUGIN_CODE Pet1                # unique 4-char code
    FORMATS ${_formats}
    VST3_CATEGORIES Fx
    AU_MAIN_TYPE kAudioUnitType_Effect
    IS_SYNTH FALSE
    NEEDS_MIDI_INPUT FALSE
    NEEDS_MIDI_OUTPUT FALSE
    EDITOR_WANTS_KEYBOARD_FOCUS FALSE
    COPY_PLUGIN_AFTER_BUILD FALSE   # validate before install
    VERSION 0.1.0)

juce_generate_juce_header(PulpEmbedTemplate)

target_sources(PulpEmbedTemplate PRIVATE
    src/PluginProcessor.cpp
    src/PluginEditor.cpp)
target_include_directories(PulpEmbedTemplate PRIVATE src)

target_compile_definitions(PulpEmbedTemplate PUBLIC
    JUCE_WEB_BROWSER=0
    JUCE_USE_CURL=0
    JUCE_VST3_CAN_REPLACE_VST2=0)
# Absolute path to the panel SVG behind the knob.
target_compile_definitions(PulpEmbedTemplate PRIVATE
    PULP_TEMPLATE_PANEL_SVG="${CMAKE_CURRENT_SOURCE_DIR}/fixtures/gain-knob/panel.svg")

# Non-GUI check: the knob's param_key must equal the APVTS parameter ID.
enable_testing()
add_test(NAME param-key-matches
    COMMAND ${CMAKE_COMMAND} -P ${CMAKE_CURRENT_SOURCE_DIR}/test/param_key_check.cmake)

target_link_libraries(PulpEmbedTemplate PRIVATE
    pulp_embed_juce                 # PulpEmbedComponent + the pulp_view_embed shim
    juce::juce_audio_utils
    juce::juce_recommended_config_flags
    juce::juce_recommended_warning_flags)

# GNU ld single-pass ordering for Skia-linking exes (Linux SDK export).
if(COMMAND pulp_link_fontconfig_after_skia)
    pulp_link_fontconfig_after_skia(PulpEmbedTemplate)
endif()

message(STATUS "pulp-embed-template: formats = ${_formats}")
