# Platform status

The template uses the same `pulp_view_embed.h` C ABI on every platform. The current CI matrix is macOS arm64 first. Windows and Linux jobs are present and fail with an explicit SDK message until Vellum publishes those assets.

| Platform | Current state | Blocker |
|---|---|---|
| macOS arm64 | CI builds VST3, AU, and Standalone against Pulp 1.300.4 and Vellum 0.2.6. It runs the DesignIR validation and GUI-labeled render check | The render check requires the macOS runner |
| Windows x64 | Non-required CI job is wired but currently stops before configure | Vellum SDK asset and platform backend are not published. JUCE HWND hosting still needs a runner proof |
| Linux x64 | Non-required CI job is wired but currently stops before configure | Vellum SDK asset and platform backend are not published. JUCE X11 hosting still needs a runner proof |

CI pins `pulp-view-embed` to `895394d13409ab9db8bdc2fd86dfabecd3f2f3dd` until that commit is merged. It pins `pulp-embed-juce` to `02c81e5e1e807585cccb86ecb8ee813c01f27709` and verifies the Pulp and Vellum release archives against `SHA256SUMS`.
