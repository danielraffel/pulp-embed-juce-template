# Platform status

The template uses the same `pulp_view_embed.h` C ABI on every platform. The current CI matrix is macOS arm64 first. Windows and Linux jobs are present and fail with an explicit SDK message until Vellum publishes those assets.

| Platform | Current state | Blocker |
|---|---|---|
| macOS arm64 | CI builds VST3, AU, and Standalone and runs the import and render checks when both SDK assets are configured | None known in this repository |
| Windows x64 | Non-required CI job is wired but currently stops before configure | Vellum SDK asset and platform backend are not published. JUCE HWND hosting still needs a runner proof |
| Linux x64 | Non-required CI job is wired but currently stops before configure | Vellum SDK asset and platform backend are not published. JUCE X11 hosting still needs a runner proof |

When the Vellum-backed `pulp-view-embed` port lands, set `PULP_VIEW_EMBED_DIR` to that checkout, pass `PULP_VELLUM_SDK_DIR`, and pin the adapter commit in CI. The host finisher records those exact values in `NEEDS-LEAD.md`.
