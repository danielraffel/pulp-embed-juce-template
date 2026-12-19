# pulp-embed-juce-template

A starter JUCE audio plugin that embeds a Vellum design through `pulp-view-embed` and `pulp-embed-juce`. Vellum supplies the imported UI. Pulp supplies DSP and parameter state. The sample has one `gain` knob bound to the JUCE APVTS parameter with the same ID.

## Support matrix

| Platform | Formats | CI status |
|---|---|---|
| macOS arm64 | VST3, AU, Standalone | The three formats build against Pulp v1.300.4 and Vellum 0.2.6. The headless render check is a GUI test for the macOS CI runner. |
| Windows x64 | VST3, AU, Standalone | Not run. A Vellum SDK release asset and platform host proof are required. |
| Linux x64 | VST3, Standalone | Not run. A Vellum SDK release asset and platform host proof are required. |
| iOS | AUv3 | Not tested in this repository |

Windows and Linux remain blocked by the published Vellum SDK assets and platform backends. JUCE host integration also needs validation on those runners. The C ABI header `pulp_view_embed.h` stays unchanged while the Vellum-backed adapter port lands.

## Required SDKs

- Vellum SDK `0.2.6` for the target platform.
- Pulp SDK `1.300.4`.
- Vellum SDK `0.2.6`.
- `pulp-view-embed` at ref `895394d13409ab9db8bdc2fd86dfabecd3f2f3dd` and `pulp-embed-juce` at ref `5f10414e1b9bdef7798d7383f415d04333ecf860`. Their paths are configurable with `PULP_VIEW_EMBED_DIR` and `PULP_EMBED_JUCE_DIR`.
- CMake 3.24 or newer and a C++20 compiler.

The Vellum SDK path is passed with `-DPULP_VELLUM_SDK_DIR=/path/to/vellum-sdk`. CI downloads both release archives and verifies each archive against its release `SHA256SUMS` asset before extraction.

## Quickstart

Validate the checked-in Vellum DesignIR fixture. Vellum 0.2.6 does not include a `pulp-import-design` executable, so the script uses the checked-in offline import result unless `PULP_IMPORT_DESIGN` points to a compatible importer.

```bash
export PULP_SDK_DIR=/path/to/pulp-sdk
./scripts/import-design.sh build/imported-design

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$PULP_SDK_DIR" \
  -DPULP_VIEW_EMBED_DIR=/path/to/pulp-view-embed \
  -DPULP_EMBED_JUCE_DIR=/path/to/pulp-embed-juce \
  -DPULP_VELLUM_SDK_DIR=/path/to/vellum-sdk
~/bin/leased-build -- cmake --build build --target \
  PulpEmbedTemplate_VST3 PulpEmbedTemplate_AU PulpEmbedTemplate_Standalone
```

The macOS CI runner runs the Standalone self-check. It verifies attachment, the 360 by 240 editor size, the parameter binding, two captures, and non-transparent pixels in the deterministic capture. It creates an application window and is not run in the local sandbox.

```bash
./scripts/headless-selfcheck.sh \
  build/PulpEmbedTemplate_artefacts/Release/Standalone/'Pulp Embed Template.app'/Contents/MacOS/'Pulp Embed Template' \
  build/selfcheck
```

Use `PULP_EMBED_OUT` to select another capture directory.

## Create a plugin from this template

Use GitHub's template action or clone the repository into a new directory. Rename the product and bundle identifiers in `CMakeLists.txt`, declare the plugin parameters in `src/PluginProcessor.cpp`, and replace `fixtures/gain-knob/`. Each interactive imported control needs a `param_key` that matches a Pulp parameter ID. Run the import and self-check commands above from the clean clone.

## Migration from the old Pulp-UI version

Replace the old Pulp-UI editor with `PulpEmbedComponent` and keep the parameter IDs in the APVTS. Re-import the design with `pulp-import-design`. The old UI runtime and its generated bindings are not inputs to this template. Keep `pulp_view_embed.h` at the ABI version used by the adapter port.

## Repository layout

- `src/` contains the JUCE processor, editor, and sample native view.
- `fixtures/gain-knob/` contains the sample design source and backdrop.
- `scripts/import-design.sh` validates the offline Vellum DesignIR fixture.
- `scripts/headless-selfcheck.sh` validates the Standalone capture.
- `cmake/ResolvePulpEmbed.cmake` resolves the SDK and adapter paths.

## License

The template source is MIT. JUCE remains under its own license.
