#include "PluginProcessor.h"

#include "PluginEditor.h"

namespace {
constexpr const char* kGainParamKey = "gain";
}

juce::AudioProcessorValueTreeState::ParameterLayout
PulpEmbedTemplateProcessor::createParameterLayout() {
    // ParameterID "gain" == the embedded knob's DesignFrameElement::param_key.
    // That single string is the whole binding contract.
    return {
        std::make_unique<juce::AudioParameterFloat>(
            juce::ParameterID{kGainParamKey, 1}, "Gain",
            juce::NormalisableRange<float>(0.0f, 1.0f), 0.8f),
    };
}

PulpEmbedTemplateProcessor::PulpEmbedTemplateProcessor()
    : AudioProcessor(BusesProperties()
                         .withInput("Input", juce::AudioChannelSet::stereo(), true)
                         .withOutput("Output", juce::AudioChannelSet::stereo(), true)),
      apvts(*this, nullptr, juce::Identifier("PARAMS"), createParameterLayout()) {}

void PulpEmbedTemplateProcessor::prepareToPlay(double, int) {}

bool PulpEmbedTemplateProcessor::isBusesLayoutSupported(const BusesLayout& layouts) const {
    const auto& out = layouts.getMainOutputChannelSet();
    if (out != juce::AudioChannelSet::mono() && out != juce::AudioChannelSet::stereo())
        return false;
    return layouts.getMainInputChannelSet() == out;
}

void PulpEmbedTemplateProcessor::processBlock(juce::AudioBuffer<float>& buffer,
                                              juce::MidiBuffer&) {
    juce::ScopedNoDenormals noDenormals;

    for (int ch = getTotalNumInputChannels(); ch < getTotalNumOutputChannels(); ++ch)
        buffer.clear(ch, 0, buffer.getNumSamples());

    // Trivial DSP so the bound parameter audibly does something: apply gain.
    const float gain = apvts.getRawParameterValue(kGainParamKey)->load();
    buffer.applyGain(gain);
}

juce::AudioProcessorEditor* PulpEmbedTemplateProcessor::createEditor() {
    return new PulpEmbedTemplateEditor(*this);
}

juce::AudioProcessor* JUCE_CALLTYPE createPluginFilter() {
    return new PulpEmbedTemplateProcessor();
}
