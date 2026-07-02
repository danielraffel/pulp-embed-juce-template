// PulpEmbedTemplateProcessor — a minimal JUCE audio plugin (VST3 + AU +
// Standalone) whose editor is a Pulp native view embedded via PulpEmbedComponent.
//
// DSP is a single "gain" scalar applied to the buffer; the point of the template
// is the UI binding, not the DSP. The one APVTS parameter ("gain") is what the
// embedded knob's `param_key` binds to.
#pragma once

#include <juce_audio_processors/juce_audio_processors.h>

class PulpEmbedTemplateProcessor final : public juce::AudioProcessor {
public:
    PulpEmbedTemplateProcessor();
    ~PulpEmbedTemplateProcessor() override = default;

    void prepareToPlay(double sampleRate, int samplesPerBlock) override;
    void releaseResources() override {}
    bool isBusesLayoutSupported(const BusesLayout&) const override;
    void processBlock(juce::AudioBuffer<float>&, juce::MidiBuffer&) override;

    juce::AudioProcessorEditor* createEditor() override;
    bool hasEditor() const override { return true; }

    const juce::String getName() const override { return JucePlugin_Name; }
    bool acceptsMidi() const override { return false; }
    bool producesMidi() const override { return false; }
    bool isMidiEffect() const override { return false; }
    double getTailLengthSeconds() const override { return 0.0; }

    int getNumPrograms() override { return 1; }
    int getCurrentProgram() override { return 0; }
    void setCurrentProgram(int) override {}
    const juce::String getProgramName(int) override { return {}; }
    void changeProgramName(int, const juce::String&) override {}

    void getStateInformation(juce::MemoryBlock& dest) override {
        if (auto state = apvts.copyState(); state.isValid())
            if (auto xml = state.createXml())
                copyXmlToBinary(*xml, dest);
    }
    void setStateInformation(const void* data, int size) override {
        if (auto xml = getXmlFromBinary(data, size))
            apvts.replaceState(juce::ValueTree::fromXml(*xml));
    }

    // The one parameter the embedded design binds to. Its ParameterID ("gain")
    // is exactly the DesignFrameElement::param_key in src/GainKnobView.h.
    juce::AudioProcessorValueTreeState apvts;

private:
    static juce::AudioProcessorValueTreeState::ParameterLayout createParameterLayout();
    JUCE_DECLARE_NON_COPYABLE_WITH_LEAK_DETECTOR(PulpEmbedTemplateProcessor)
};
