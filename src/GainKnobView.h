// GainKnobView: builds the hand-authored native Vellum editor that the plugin
// embeds: the `gain-knob` fixture panel (SVG) plus ONE interactive knob whose
// `param_key` binds it to the host's "gain" parameter.
//
// This is the "native view" lane of pulp-embed-juce: a compiled
// vellum::view::DesignFrameView (a Vellum SDK C++ type) mounted through
// PulpEmbedComponent's NativeViewFactory ctor. The factory returns the root
// View; pulp-view-embed walks it, finds the DesignFrameElement whose
// `param_key` is non-empty, and binds it to the matching APVTS ParameterID.
//
// No JUCE type appears here, only Vellum view types. The binding to the JUCE
// AudioProcessor happens entirely inside PulpEmbedComponent by string key.
#pragma once

#include <vellum/view/design_frame_view.hpp>

#include <fstream>
#include <memory>
#include <sstream>
#include <string>
#include <vector>

#ifndef PULP_TEMPLATE_PANEL_SVG
 // Absolute path to fixtures/gain-knob/panel.svg, injected by CMake. Empty in
 // the (unusual) case the define is missing, so we fall back to the inline SVG.
 #define PULP_TEMPLATE_PANEL_SVG ""
#endif

namespace pulp_template {

// The design control key that binds to the host parameter. Keep this in lockstep
// with the APVTS ParameterID declared in PluginProcessor.cpp.
inline constexpr const char* kGainParamKey = "gain";

inline constexpr int kDesignWidth  = 360;
inline constexpr int kDesignHeight = 240;

// Load the fixture panel SVG from disk (the CMake-injected absolute path); fall
// back to a tiny inline panel if the file cannot be read, so the view always
// builds (e.g. relocated bundle, CI sandbox).
inline std::string loadPanelSvg() {
    const std::string path = PULP_TEMPLATE_PANEL_SVG;
    if (!path.empty()) {
        std::ifstream in(path, std::ios::binary);
        if (in) {
            std::ostringstream ss;
            ss << in.rdbuf();
            std::string svg = ss.str();
            if (!svg.empty()) return svg;
        }
    }
    return R"(<svg width="360" height="240" xmlns="http://www.w3.org/2000/svg">)"
           R"(<rect x="0" y="0" width="360" height="240" rx="14" fill="#14141a"/>)"
           R"(<circle cx="180" cy="118" r="46" fill="#2b2b34"/></svg>)";
}

// Build the native editor: the fixture panel + one knob bound to "gain".
inline std::unique_ptr<vellum::view::View> makeGainKnobEditor() {
    using vellum::view::DesignFrameElement;

    DesignFrameElement knob;
    knob.kind = DesignFrameElement::Kind::knob;
    knob.cx = 180.0f;          // matches the knob body in panel.svg
    knob.cy = 118.0f;
    knob.hit_radius = 50.0f;
    // The needle the element draws over the SVG body. A vertical tick from the
    // centre; the view rotates it by the normalized value.
    knob.needle_d = "M0 0L0 -40";
    // THE binding: this key == the APVTS ParameterID the plugin declares.
    knob.param_key = kGainParamKey;

    std::vector<DesignFrameElement> elements{knob};
    return std::make_unique<vellum::view::DesignFrameView>(loadPanelSvg(),
                                                         std::move(elements));
}

}  // namespace pulp_template
