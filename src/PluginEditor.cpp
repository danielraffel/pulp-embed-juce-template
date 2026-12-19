#include "PluginEditor.h"

#include "GainKnobView.h"

#include <cstdlib>

namespace {
juce::File outDir() {
    if (auto* e = std::getenv("PULP_EMBED_OUT"); e && *e)
        return juce::File(juce::String::fromUTF8(e));
    return juce::File("/tmp");
}

// Self-check fires on env PULP_EMBED_SELFCHECK=1 OR a `--screenshot` command-line
// argument (Standalone wrapper). Both routes render headlessly and quit.
bool wantSelfCheck() {
    if (auto* e = std::getenv("PULP_EMBED_SELFCHECK"); e && *e && juce::String(e) != "0")
        return true;
    if (auto* app = juce::JUCEApplicationBase::getInstance())
        if (app->getCommandLineParameters().contains("--screenshot"))
            return true;
    return false;
}
}  // namespace

PulpEmbedTemplateEditor::PulpEmbedTemplateEditor(PulpEmbedTemplateProcessor& p)
    : juce::AudioProcessorEditor(&p) {
    // Mount the hand-authored native Pulp view (fixture panel + one knob) and
    // bind its param_key'd control to this plugin's APVTS parameters. The knob's
    // param_key ("gain") resolves to ParameterID{"gain"} → boundParameterCount()
    // == 1. A dragged knob writes the host param; automation pushes it back.
    embed_ = std::make_unique<pulp_juce::PulpEmbedComponent>(
        pulp::embed::NativeViewFactory{&pulp_template::makeGainKnobEditor},
        pulp_template::kDesignWidth, pulp_template::kDesignHeight, p);

    if (!embed_->isValid())
        juce::Logger::writeToLog("Pulp embed failed: " + embed_->lastError());

    // Loud sanity check: the whole promise of the template is this equals 1.
    jassert(!embed_->isValid() || embed_->boundParameterCount() == 1);

    addAndMakeVisible(*embed_);
    setSize(pulp_template::kDesignWidth, pulp_template::kDesignHeight);

    selfCheck_ = wantSelfCheck();
    if (selfCheck_)
        startTimer(250);  // poll until attached, then capture + quit
}

PulpEmbedTemplateEditor::~PulpEmbedTemplateEditor() { stopTimer(); }

void PulpEmbedTemplateEditor::resized() {
    if (embed_) embed_->setBounds(getLocalBounds());
}

void PulpEmbedTemplateEditor::timerCallback() {
    if (embed_ == nullptr) { stopTimer(); return; }
    if (!embed_->isOpened()) { if (++waits_ < 40) return; }
    if (++frames_ < 6) return;  // ~1.5s of live frames after attach

    const auto dir = outDir();
    const bool live = embed_->writeCapturePng(dir.getChildFile("template-live-capture.png"));
    const bool det  = embed_->writeRenderPng(dir.getChildFile("template-render.png"),
                                             pulp_template::kDesignWidth,
                                             pulp_template::kDesignHeight);
    const int bound = embed_->boundParameterCount();
    const bool opened = embed_->isOpened();
    const bool passed = opened && live && det && bound == 1;
    const juce::String line = juce::String("SELFCHECK opened=") + (opened ? "1" : "0")
        + " gpu=" + (embed_->isGpuBacked() ? "1" : "0")
        + " liveCapture=" + (live ? "ok" : "FAIL")
        + " deterministic=" + (det ? "ok" : "FAIL")
        + " boundParams=" + juce::String(bound)
        + " size=" + juce::String(getWidth()) + "x" + juce::String(getHeight());
    juce::Logger::writeToLog(line);
    fprintf(stderr, "%s\n", line.toRawUTF8());
    stopTimer();
    // Non-zero exit if attachment, capture, sizing, or binding failed.
    if (auto* app = juce::JUCEApplicationBase::getInstance())
        app->setApplicationReturnValue(passed ? 0 : 1);
    juce::JUCEApplication::getInstance()->systemRequestedQuit();
}
