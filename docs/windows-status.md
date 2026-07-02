# Windows support — status and commitment

**Status: in progress. Render + bind first; full input / DPI / resize parity may
trail.**

_Last updated: 2026-07-02._

macOS is the shipping platform today. A mac-only editor swap is not adoptable for
the commercial JUCE market, so Windows is being brought up in parallel. This page
states where it stands with a concrete, date-shaped commitment — not "revisit
later".

## The one blocker, and the plan

Everything on the Windows path is wired **except a prebuilt Windows Skia
archive**. Pulp renders through Skia (Graphite + Dawn); with no published
`win-x64` Skia archive, Pulp configures **GPU-OFF on Windows** and the embed SDK
cannot render. This is a scoped infra task, not a design gap.

| Milestone | Target | State |
|-----------|--------|-------|
| Publish pinned `win-x64` Skia archive (same `chrome/m150` pin + Graphite/Dawn config as mac/linux) | **2026 Q3** | build recipe ready in `skia-builder`; needs a multi-hour build + release publish |
| Register the archive in Pulp's `tools/deps/manifest.json` (`win-x64`) | with the above | `fetch_skia_for_release.py` already aliases `windows-x64 → win-x64`; only the asset + sha256 are missing |
| `pulp-view-embed` + this template **render + bind** on Windows (HWND host) | **2026 Q3**, right after the archive | host path already exists (below) |
| Full input / DPI / resize parity | **2026 Q4** | tracked separately; the corner-grip / high-DPI transform work trails render+bind |

The recipe to produce the archive lives in the Skia builder fork
(`skia-builder`, `recipes/build-pulp-win-x64-archive.sh`) and matches the
existing darwin/linux archive scripts (same `chrome/m150` pin, same
Graphite/Dawn GN args, same `skia-build-<platform>-gpu-release.zip` layout). It
still needs to be run + published; see that repo's `recipes/README.md`.

## The Windows host path (already in core)

The embed's cross-platform seam is `pulp::view::PluginViewHost`, mounted into the
foreign host as a child native view:

- **macOS** parents Pulp's child `NSView` through `juce::NSViewComponent`.
- **Windows** parents Pulp's child **`HWND`** through `juce::HWNDComponent` — the
  exact same shape. Pulp's Windows `PluginViewHost` factory + child-HWND host
  (with `IDropTarget` for drag-in) are plumbed in core hosts, and the embed's
  `HOST_CREATE` path is wired for it. The letterbox / viewport transform math
  (`compute_design_viewport_transform`) is platform-agnostic and already runs
  inside the embed.

So once Skia renders on Windows, the Windows adapter is "swap `NSViewComponent`
for `HWNDComponent`" — no new architecture. Render + bind (the knob in this
template writing the `gain` parameter) is expected to work as soon as the archive
lands; parity of native mouse-move hover routing, per-monitor DPI scaling, and
host-window resize follows in Q4.

## What this means for you today

- Build and ship the **macOS** artifacts from this template now.
- Track Windows here; when the archive is published this page flips the first two
  rows to done and documents the Windows configure/build commands.
