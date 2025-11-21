# coffee-ui

A retained-mode widget tree UI library for Zig with GPU-accelerated rendering.

## Features

- Cross-platform window management (Windows, with future support for X11, Wayland, macOS, WASM)
- WebGPU-based GPU-accelerated rendering
- Event handling (mouse, keyboard, window events)
- Clipboard support
- High-precision timers
- Custom cursor support

## Dependencies

### wgpu-native

This project uses WebGPU via the wgpu-native C library. You need to download and set up the library:

1. Download wgpu-native from: https://github.com/gfx-rs/wgpu-native/releases
   - For Windows, download the `wgpu-windows-x86_64-release.zip`
   
2. Extract the archive

3. Set up the library path:
   - Option A: Copy `wgpu_native.dll` and `wgpu_native.lib` to your project directory
   - Option B: Add the wgpu-native `bin` directory to your system PATH
   - Option C: Update `build.zig` to point to your wgpu-native installation

## Building

```bash
zig build
```

## Running

```bash
zig build run
```

## Project Structure

```
src/
├── platform/          # Platform abstraction layer
│   ├── backend.zig    # Abstract platform interface
│   └── windows.zig    # Windows Win32 implementation
├── renderer/          # Rendering abstraction layer
│   ├── backend.zig    # Abstract renderer interface
│   └── webgpu.zig     # WebGPU implementation
├── wgpu-c.zig         # WebGPU C bindings
├── platform.zig       # Platform module exports
├── renderer.zig       # Renderer module exports
├── root.zig           # Library root
└── main.zig           # Demo application
```

## Status

Currently implemented:
- ✅ Windows platform backend with full event handling
- ✅ WebGPU renderer initialization and clear operations
- ✅ Basic demo with animated rainbow background

TODO:
- ⚠️ Rectangle and shape rendering
- ⚠️ Texture support
- ❌ Text rendering
- ❌ Widget tree system
- ❌ Layout engine
- ❌ Additional platform backends (X11, Wayland, macOS, WASM)
