# 0001. Swift for macOS, Rust for Windows, one shared spec

Status: accepted (2026-12-04)

## Context
AppCycler is a native macOS app (AppKit, SwiftUI, Liquid Glass). We want a Windows version too.
Every source file depends on a macOS framework, so a Windows port is a rewrite, not a tweak.

## Decision
Keep the macOS app in Swift. Build the Windows app in Rust. Both follow `docs/spec.md`.

## Why
- Native on each platform keeps the app light and fast, which is its main selling point.
- A shared written spec keeps the two apps from drifting apart.

## Ruled out
- **One cross-platform codebase** (for example Tauri): a web or heavy UI layer would cost the low
  latency and small footprint.
- **Swift on Windows**: it runs, but the UI and glass effect would still call Win32 directly,
  so most of the code would be rewritten anyway.
