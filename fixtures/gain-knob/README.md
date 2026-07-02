# `gain-knob` fixture design bundle

One panel, one knob. This is the template's stand-in for the design you would
normally produce with `pulp import-design` (Figma / Stitch / v0 / Pencil / Claude
Design) or a hand-authored SVG capture of an existing JUCE editor.

- `panel.svg` — the static backdrop (panel, title, knob body). The **interactive
  knob** (needle geometry + hit region + the `param_key` that binds it to the
  host) is declared in `src/GainKnobView.h` as a `pulp::view::DesignFrameElement`,
  not in the SVG. That split is deliberate: the SVG carries look, the
  `DesignFrameElement` table carries behaviour and binding.

## How the binding works

The one knob's `DesignFrameElement::param_key` is `"gain"`. `PulpEmbedComponent`
matches that key against the host's `juce::AudioProcessor` parameter IDs
(`APVTS ParameterID`), so the design control keyed `"gain"` drives the plugin's
`"gain"` parameter bidirectionally:

```
DesignFrameElement.param_key == "gain"   ⇄   APVTS ParameterID { "gain", 1 }
```

Drag the knob → begin/set/end gesture on the host param. Host automation / preset
recall → the knob follows (polled on the embed's 30 Hz tick).
`PulpEmbedComponent::boundParameterCount()` returns `1` for this fixture.

## Swapping in your own design

1. Import or capture your design as an SVG (or a `pulp import-design --emit js`
   bundle / DesignIR JSON).
2. Replace `panel.svg` (or point `GainKnobView` at your bundle).
3. Tag each interactive control's `param_key` with the matching APVTS
   `ParameterID`. Unmatched controls stay visual-only.
