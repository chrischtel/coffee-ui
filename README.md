# Coffee UI

A retained-mode UI library for Zig with custom-rendered widgets using Vulkan.

## What is this?

Coffee UI is a cross-platform UI toolkit where everything is rendered the same way on every platform - no native widgets that look different on Windows vs Mac. All widgets are custom-drawn using GPU acceleration, giving you consistent appearance and behavior everywhere.

The architecture is pretty straightforward: platform layer handles windows and events, renderer layer does the GPU drawing, and the UI layer manages your widget tree.

## Features

**Currently working:**
- Windows support (Win32 API with proper DPI scaling)
- Vulkan-based renderer with vertex batching
- Basic widget system (Panel, Button, Label)
- Event handling (mouse, keyboard, window resize)
- Retained-mode widget tree with automatic layout and event routing

**Planned:**
- Linux support (X11/Wayland)
- macOS support
- Text rendering (currently just placeholders)
- More widgets (TextBox, Checkbox, Slider, etc.)
- Layout managers (Flex, Grid, Stack)
- Themes and styling

## Requirements

You'll need:
- Zig 0.15.2 or later
- Vulkan SDK installed on your system

That's it. No other dependencies.

## Building

```bash
zig build
```

## Running the Demo

```bash
zig build run
```

This launches a demo window with a few buttons and panels showing off the widget system.

## Project Structure

## Documentation

Check out the `docs/` folder for more details:
- **ARCHITECTURE.md** - System design, patterns, and how everything fits together
- **API.md** - Complete API reference with examples

## Quick Example

```zig
const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    // Platform and renderer setup
    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();
    
    const window = try backend.createWindow(.{
        .title = "Hello Coffee UI",
        .width = 800,
        .height = 600,
    });
    defer window.deinit();

    var renderer = try coffee_ui.renderer.init(
        allocator,
        window.getNativeHandle(),
        800, 600
    );
    defer renderer.deinit();

    // Create UI
    var ui_context = ui.UIContext.init(allocator);
    defer ui_context.deinit();

    const root = try ui.Panel.init(allocator, 0, 0, 800, 600);
    ui_context.setRoot(root.widget());

    const button = try ui.Button.init(allocator, 300, 250, 200, 100, "Click Me!");
    button.setOnClick(onButtonClick);
    try root.addChild(button.widget());

    // Main loop
    var running = true;
    while (running) {
        var event: coffee_ui.platform.Event = undefined;
        while (backend.pollEvents(&event)) |_| {
            if (event == .quit or event == .window_close) running = false;
            
            if (ui.platformEventToWidget(event)) |widget_event| {
                _ = ui_context.handleEvent(widget_event);
            }
        }

        try renderer.beginFrame();
        renderer.clear(.{ .r = 0.1, .g = 0.1, .b = 0.15, .a = 1.0 });
        ui_context.render(ui.rendererToWidget(renderer));
        try renderer.endFrame();
    }
}

fn onButtonClick(button: *ui.Button) void {
    _ = button;
    std.debug.print("Button clicked!\n", .{});
}
```

This is a personal project, use it however you want. See LICENSE file for details.
