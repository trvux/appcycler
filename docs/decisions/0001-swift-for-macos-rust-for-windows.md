# 0001. Swift for macOS, Rust for Windows, one shared spec

Status: accepted (2026-12-04), amended (2026-12-04)

## Context
AppCycler is a native macOS app (AppKit, SwiftUI, Liquid Glass). We want a Windows version too.
Every source file depends on a macOS framework, so a Windows port is a rewrite, not a tweak.

## Decision
Keep the macOS app in Swift. A Windows version is welcome, with Rust as the suggested language.
Both follow `docs/spec.md`.

The maintainer builds and maintains the macOS app only. The Windows version is left to the
community (see issue #35). The spec, the architecture overview and `CONTRIBUTING.md` exist so
someone can build it without reading the Swift code.

## Why
- Native on each platform keeps the app light and fast, which is its main selling point.
- A shared written spec keeps the two apps from drifting apart.

## Ruled out
- **One cross-platform codebase** (for example Tauri): a web or heavy UI layer would cost the low
  latency and small footprint.
- **Swift on Windows**: it runs, but the UI and glass effect would still call Win32 directly,
  so most of the code would be rewritten anyway.
