# pulp-embed-juce-template

A starter JUCE plugin whose editor is a Vellum view mounted in your plugin window. Clone it, replace the sample view, and keep your own DSP and parameters. The sample has one `gain` knob bound to the JUCE parameter with the same ID.

The view is rendered by [Vellum](https://github.com/Generous-Corp/vellum), a UI framework built as the front end for [Pulp](https://github.com/Generous-Corp/pulp), an audio plugin framework. It is mounted through [pulp-embed-juce](https://github.com/danielraffel/pulp-embed-juce) and [pulp-view-embed](https://github.com/danielraffel/pulp-view-embed).

Status: experiment. Not for production use.

## Support

| Platform | Formats | Built and tested in CI | Not supported yet |
|---|---|---|---|
| macOS arm64 | VST3, AU, Standalone | Builds all three formats, runs the non-GUI tests and the Standalone render check | |
| Windows x64 | VST3, Standalone | Nothing. The job fails with "Vellum SDK ... not published" | Everything, until Vellum ships a Windows SDK. JUCE `HWND` hosting also needs a runner proof |
| Linux x64 | VST3, Standalone | Nothing. The job fails with "Vellum SDK ... not published" | Everything, until Vellum ships a Linux SDK. JUCE X11 hosting also needs a runner proof |

AU is macOS only. iOS is not tested. The render check creates a window, is labeled `gui`, and runs in GitHub CI only. Locally, use `ctest -LE gui`. Details are in [docs/windows-status.md](docs/windows-status.md).

## Requirements

- Vellum SDK 0.2.6 and Pulp SDK v1.300.4, both for macOS arm64.
- Checkouts of [pulp-view-embed](https://github.com/danielraffel/pulp-view-embed) and [pulp-embed-juce](https://github.com/danielraffel/pulp-embed-juce). CI pins pulp-view-embed at `895394d13409ab9db8bdc2fd86dfabecd3f2f3dd` and pulp-embed-juce at `02c81e5e1e807585cccb86ecb8ee813c01f27709`.
- CMake 3.24 or newer and a C++20 compiler.

## Quickstart

```bash
export PULP_SDK_DIR=/path/to/pulp-sdk
export VELLUM_SDK_ROOT=/path/to/unpacked/vellum-sdk-archive   # holds vellum_cli.py
export PULP_VIEW_EMBED_DIR=/path/to/pulp-view-embed
./scripts/import-design.sh build/imported-design

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$PULP_SDK_DIR" \
  -DPULP_VIEW_EMBED_DIR="$PULP_VIEW_EMBED_DIR" \
  -DPULP_EMBED_JUCE_DIR=/path/to/pulp-embed-juce \
  -DPULP_VELLUM_SDK_DIR=/path/to/vellum-sdk
cmake --build build --target \
  PulpEmbedTemplate_VST3 PulpEmbedTemplate_AU PulpEmbedTemplate_Standalone
```

The plugin editor mounts a hand-built Vellum knob, the view in `src/GainKnobView.h`. It does not load an imported design.

`scripts/import-design.sh` shows the import path for a designed UI. It runs `vellum import` from the Vellum SDK archive on pulp-view-embed's sample Figma export and writes `build/imported-design/imported-ui.ir.json`. That output is not what the plugin loads. Pass another `*.pulp.json` as the second argument to import your own design.

The Vellum 0.2.6 SDK has no `vellum` binary yet. Until the launcher ships, run `python3 -s -E <vellum-sdk>/vellum_cli.py <command>` wherever this README says `vellum <command>`. python3 is required. The script calls `vellum_cli.py` through python3 for you. The Figma importer drops audio widget bindings, so knobs are imported as plain shapes, and you bind them by hand as `GainKnobView` does. The script also sets each `audio_widget` to `none` first, because the Figma route rejects them.

To check the Standalone build without a DAW:

```bash
./scripts/headless-selfcheck.sh \
  build/PulpEmbedTemplate_artefacts/Release/Standalone/'Pulp Embed Template.app'/Contents/MacOS/'Pulp Embed Template' \
  build/selfcheck
```

It checks that the view attaches at 360 by 240, that the parameter binding resolves, and that two captures were written with non-transparent pixels. Set `PULP_EMBED_OUT` to change the capture directory.

## Making it your plugin

Use GitHub's template button or clone into a new directory. Then:

1. Rename the product and bundle identifiers in `CMakeLists.txt`.
2. Declare your parameters in `src/PluginProcessor.cpp`.
3. Replace `src/GainKnobView.h` and `fixtures/gain-knob/` with your view or an imported design.
4. Give each interactive control a `param_key` equal to its JUCE parameter ID.

If you already have a JUCE editor, replace it with `PulpEmbedComponent` and keep your parameter IDs.

## Layout

- `src/`: the JUCE processor, the editor and the knob view.
- `test/`: the non-GUI check that the knob key matches the parameter ID.
- `fixtures/gain-knob/`: the sample design source.
- `scripts/`: design import validation and the Standalone render check.
- `cmake/ResolvePulpEmbed.cmake`: finds the SDKs and adapter sources.

## License

The template source is MIT. JUCE keeps its own license.
