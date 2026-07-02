# pulp-embed-juce-template

A GitHub-template-shaped starter for a **JUCE audio plugin with a Pulp editor**.

The promise: **clone → build → a bound knob**, without reading any other repo.

You get a minimal VST3 / AU / Standalone plugin whose editor *is* a Pulp native
GPU view — one panel, one knob — and that knob is wired end-to-end to a real
`juce::AudioProcessor` parameter. Drag it in a DAW and it writes automation;
move the parameter and the knob follows.

```
DesignFrameElement.param_key == "gain"   ⇄   APVTS ParameterID { "gain", 1 }
```

That one string is the whole binding contract. Tag a design control's
`param_key` with your parameter ID and `PulpEmbedComponent` binds it
bidirectionally; unmatched controls stay visual-only.

---

## Quick start

```bash
# Use this template on GitHub ("Use this template"), or:
git clone <your-fork> my-plugin && cd my-plugin

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH=/path/to/pulp-sdk
cmake --build build -j

# Headless proof the bound knob renders inside the real plugin editor:
open build/PulpEmbedTemplate_artefacts/Release/Standalone/*.app   # or, headless:
PULP_EMBED_SELFCHECK=1 \
  build/PulpEmbedTemplate_artefacts/Release/Standalone/*.app/Contents/MacOS/* 
#   the Standalone also accepts:  <app> --screenshot
# → SELFCHECK opened=1 gpu=1 liveCapture=ok deterministic=ok boundParams=1
#   writes template-live-capture.png + template-render.png to $PULP_EMBED_OUT (/tmp)
```

`boundParams=1` is the success signal: the design's `gain` knob resolved to the
plugin's `gain` parameter. (The self-check exits non-zero if it is not 1, so CI
can gate on it.)

---

## What builds today (and what's blocked)

This template needs three inputs. Two are small source deps resolved for you;
the third — the Pulp SDK — is the one thing you supply via `CMAKE_PREFIX_PATH`.

| Input | How it's resolved | Status |
|-------|-------------------|--------|
| **Pulp SDK** (`find_package(Pulp)`) | `CMAKE_PREFIX_PATH` → an unpacked SDK tarball, **or** a local Pulp build/install tree | *Signed Phase-D tarball not yet published.* A **locally built SDK works today.** |
| **pulp-view-embed** | sibling checkout, or pinned git tag | ✅ |
| **pulp-embed-juce** | sibling checkout, or pinned git tag (brings in JUCE via FetchContent) | ✅ |

There are two artifact modes (`cmake/ResolvePulpEmbed.cmake`, auto-selected;
override with `-DPULP_EMBED_ARTIFACTS=prebuilt|siblings`):

### Prebuilt (Phase-D) — the eventual "clone → build" path

Pulp SDK from a **downloaded, signed + notarized SDK tarball**; pulp-view-embed
and pulp-embed-juce from **pinned, coordinated git tags**. Nothing to check out.

```bash
# once Phase-D publishes the tarball + tags:
curl -fSL <release-url>/pulp-sdk-<ver>-mac-arm64.tar.gz | tar xz
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH=$PWD/pulp-sdk-<ver> \
      -DPULP_EMBED_ARTIFACTS=prebuilt
```

**Status:** the *signed* SDK tarball is not published yet (Phase D of the JUCE
port accelerator). Until then, use the sibling path below — it builds today.

### Siblings — the pre-release path that works right now

Check the two adapter repos out next to this one and point `CMAKE_PREFIX_PATH` at
a local Pulp SDK build:

```
Code/
├── pulp/                     # build once: cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
├── pulp-view-embed/          # git clone
├── pulp-embed-juce/          # git clone
└── my-plugin/                # this template
```

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH=/path/to/pulp/build           # local Pulp SDK
#     (sibling ../pulp-view-embed + ../pulp-embed-juce are auto-detected;
#      or pass -DPULP_VIEW_EMBED_DIR=... -DPULP_EMBED_JUCE_DIR=...)
cmake --build build -j
```

If `find_package(Pulp)` fails, the configure step prints exactly which artifact /
path it needs — that message is the source of truth.

---

## Layout

```
CMakeLists.txt                 # the plugin target (VST3/AU/Standalone)
cmake/ResolvePulpEmbed.cmake   # SDK + view-embed + embed-juce resolution (2 modes)
src/
  PluginProcessor.{h,cpp}      # one "gain" APVTS parameter + trivial gain DSP
  PluginEditor.{h,cpp}         # hosts PulpEmbedComponent; --screenshot self-check
  GainKnobView.h               # builds the native DesignFrameView (panel + bound knob)
fixtures/gain-knob/
  panel.svg                    # the fixture design bundle (static backdrop)
  README.md                    # how the binding works + how to swap your design
docs/windows-status.md         # Windows support status + commitment
.github/workflows/ci.yml       # builds green from cache on macOS
```

## Make it yours

1. Rename the plugin (`PRODUCT_NAME`, `PLUGIN_CODE`, `BUNDLE_ID` in
   `CMakeLists.txt`), and the class names in `src/`.
2. Declare your real parameters in `PluginProcessor::createParameterLayout()`.
3. Replace `fixtures/gain-knob/` with your own design (see its README), and give
   each interactive control a `param_key` equal to its `ParameterID`.
4. Keep `boundParameterCount()` honest — the self-check asserts it.

## AU note

AU is **off by default** (`-DPULP_TEMPLATE_BUILD_AU=ON` to enable). JUCE vendors
its own AudioUnitSDK, which collides with an *installed* Pulp SDK that exports
its own AudioUnitSDK headers publicly. AU builds fine against a source Pulp
checkout; VST3 + Standalone exercise the identical editor either way.

## Platform

macOS today (JUCE `NSViewComponent` over Pulp's NSView child). Windows is
in progress — render + bind first. See [docs/windows-status.md](docs/windows-status.md).

## License

MIT for this template's own source. Depends on JUCE under **your own JUCE
license** — see [LICENSE](LICENSE).
