# Coffee UI Architecture

## Overview

So, Coffee UI is my attempt at building a proper cross-platform UI library for Zig. The idea is simple: custom-rendered widgets using Vulkan for the graphics, no native OS widgets that look different everywhere. Everything draws the same way on every platform.

The whole thing is split into three layers that talk to each other: Platform (windows and events), Renderer (drawing stuff), and UI (the actual widgets).

## Core Layers

### 1. Platform Layer (`src/platform/`)

This is where we deal with the annoying OS-specific stuff - creating windows, handling mouse clicks, keyboard input, all that.

**The main pieces** (`platform/backend.zig`):
- `Backend` - Wraps the platform-specific code behind a clean interface (using VTable pattern)
- `Window` - Everything you need to manage a window
- `Event` - All the events the platform can throw at us

**Events we handle**:
```zig
pub const Event = union(enum) {
    quit,
    window_close,
    window_resize: struct { width: u32, height: u32 },
    window_focus: bool,
    key_down: struct { key: Key, modifiers: Modifiers },
    key_up: struct { key: Key, modifiers: Modifiers },
    mouse_move: struct { x: i32, y: i32 },
    mouse_button_down: struct { button: MouseButton, x: i32, y: i32 },
    mouse_button_up: struct { button: MouseButton, x: i32, y: i32 },
    mouse_wheel: struct { delta: f32 },
};
```

Mouse buttons are just `left`, `right`, and `middle` - nothing fancy.

**What's implemented so far**:
- Windows support via Win32 API (`platform/windows.zig`)
- Proper DPI scaling on Windows (Per-Monitor V2 via the manifest file)

### 2. Renderer Layer (`src/renderer/`)

This is where the magic happens - all the actual drawing using the GPU. Right now it's Vulkan-only, but the interface is generic enough that we could add other backends later.

**The basic types** (`renderer/backend.zig`):
```zig
pub const Rect = struct {
    x: f32,
    y: f32,
    width: f32,
    height: f32,
};

pub const Color = struct {
    r: f32,  // 0.0 to 1.0
    g: f32,
    b: f32,
    a: f32,
};

pub const Size = struct {
    width: u32,
    height: u32,
};
```

**What you can do with the renderer**:
```zig
pub const Renderer = struct {
    ptr: *anyopaque,
    vtable: *const VTable,
    
    pub fn beginFrame(self: Renderer) !void
    pub fn endFrame(self: Renderer) !void
    pub fn clear(self: Renderer, color: Color) void
    pub fn drawRect(self: Renderer, rect: Rect, color: Color) void
    pub fn drawRectOutline(self: Renderer, rect: Rect, color: Color, thickness: f32) void
    pub fn getSize(self: Renderer) Size
    pub fn resize(self: Renderer, width: u32, height: u32) !void
};
```

**How it works under the hood**:
- Vulkan implementation in `renderer/vulkan.zig`
- Batches up to 10,000 vertices per frame (no need to flush constantly)
- Double buffered - two frames in flight for smooth rendering
- Handles window resizing without breaking

**The Vulkan bits**:
- Dead simple vertex color shader (see `renderer/shaders/`)
- Renders everything as triangles with alpha blending
- Uses mailbox present mode when available (less tearing)

### 3. UI Layer (`src/ui/`)

This is the actual UI part - all the buttons, panels, labels, etc. It's a retained-mode system, which means you build a tree of widgets once and then the system handles rendering and events for you.

**The Widget interface** (`ui/widget.zig`):

Every widget implements this interface (again using VTables for polymorphism):

```zig
pub const Widget = struct {
    ptr: *anyopaque,
    vtable: *const VTable,
    
    pub const VTable = struct {
        deinit: *const fn (ptr: *anyopaque) void,
        layout: *const fn (ptr: *anyopaque, available: Rect) void,
        handleEvent: *const fn (ptr: *anyopaque, event: Event) bool,
        render: *const fn (ptr: *anyopaque, renderer: Renderer) void,
        getBounds: *const fn (ptr: *anyopaque) Rect,
    };
};
```

**Widget Event System**:
```zig
pub const Event = union(enum) {
    mouse_move: struct { x: i32, y: i32 },
    mouse_button: struct { button: MouseButton, pressed: bool },
    key: struct { code: u32, pressed: bool },
};
```

**WidgetBase Helper**:
```zig
pub const WidgetBase = struct {
    bounds: Rect,
    visible: bool = true,
    enabled: bool = true,
    
    pub fn init(x: f32, y: f32, width: f32, height: f32) WidgetBase
    pub fn contains(self: *const WidgetBase, x: f32, y: f32) bool
};
```

**Widgets we have so far**:

**Panel** (`ui/panel.zig`):
Basically a container - has a background color, optional border, and can hold child widgets. Events bubble through to children in reverse order (so top widgets get priority).
```zig
pub fn init(allocator: std.mem.Allocator, x: f32, y: f32, width: f32, height: f32) !*Panel
pub fn addChild(self: *Panel, child: Widget) !void
```

**Button** (`ui/button.zig`):
An actual clickable button! Has hover and pressed states, changes color when you interact with it, and you can hook up a callback to handle clicks.
```zig
pub fn init(allocator: std.mem.Allocator, x: f32, y: f32, width: f32, height: f32, label: []const u8) !*Button
pub fn setOnClick(self: *Button, callback: *const fn (*Button) void) void
```

**Label** (`ui/label.zig`):
For displaying text. Well, it will display text once I add proper text rendering - right now it's just a placeholder that draws an outline.
```zig
pub fn init(allocator: std.mem.Allocator, x: f32, y: f32, width: f32, height: f32, text: []const u8) !*Label
```

**UI Context** (`ui/ui_context.zig`):

This manages your whole widget tree - it's where you stick your root widget and then it handles all the event routing and rendering:

```zig
pub const UIContext = struct {
    pub fn init(allocator: std.mem.Allocator) UIContext
    pub fn setRoot(self: *UIContext, root: Widget) void
    pub fn handleEvent(self: *UIContext, event: Event) bool
    pub fn layout(self: *UIContext, width: f32, height: f32) void
    pub fn render(self: *UIContext, renderer: Renderer) void
};
```

## Module Bridge (`src/ui.zig`)

This is basically the glue between the coffee_ui types and the widget types. Since widgets define their own Renderer interface (to avoid circular dependencies), we need adapters:

**Helper functions**:
```zig
// Convert backend Renderer to widget Renderer
pub fn rendererToWidget(renderer: Renderer) widget.Renderer

// Convert platform Event to widget Event
pub fn platformEventToWidget(event: PlatformEvent) ?WidgetEvent
```

**How it works**:
- Uses a thread-local adapter instance (no allocations needed)
- VTable adapter translates between the two renderer interfaces
- Filters events - right now only mouse events make it through to widgets

## How Things Work

### VTable Pattern Everywhere
I'm using VTables for all the polymorphism - it's basically manual vtables like C++ would generate, but explicit. Looks like this:
```zig
pub const Interface = struct {
    ptr: *anyopaque,
    vtable: *const VTable,
    
    pub const VTable = struct {
        method1: *const fn(ptr: *anyopaque, ...) ReturnType,
        method2: *const fn(ptr: *anyopaque, ...) ReturnType,
    };
};
```

### Widget Lifecycle
Pretty straightforward:
1. **Creation**: Call `Widget.init()` to allocate it
2. **Layout**: Call `widget.layout(available_rect)` to position it
3. **Events**: Feed events through `widget.handleEvent(event)`
4. **Render**: Draw it with `widget.render(renderer)`
5. **Cleanup**: Don't forget `widget.deinit()` or you'll leak memory

### How Events Flow
```
Platform Event → UIContext → Root Widget → Children (recursively)
                                           ↓
                                    First widget that handles it returns true
```

### Rendering Flow
```
Main Loop → beginFrame() → clear() → UIContext.render() → Walks widget tree depth-first
                                                         ↓
                                                    endFrame()
```

## Building It

**Important files**:
- `build.zig` - Build configuration
- `build.zig.zon` - Dependencies (if we had any external ones)
- `coffee-ui.manifest` - Windows DPI scaling config

**How to build**:
- `zig build` - Compiles everything
- `zig build run` - Compiles and runs

**What you need**:
- Vulkan SDK installed on your system
- That's it, really

## Coordinate System

Nothing fancy - standard computer graphics coordinates:
- Origin at top-left (0, 0)
- X goes left to right →
- Y goes top to bottom ↓
- Everything in pixels

## Colors

RGBA with floats from 0.0 to 1.0:
```zig
Color{ .r = 1.0, .g = 0.5, .b = 0.0, .a = 1.0 }  // Orange, fully opaque
```

## Thread Safety

There isn't any. Everything assumes you're calling from one thread:
- Poll events from your main thread
- Don't touch the renderer from multiple threads
- Widget tree isn't synchronized at all

If you need multi-threading, you'll have to add your own synchronization.

## Memory Management

Manual, like everything in Zig:
- You pass an allocator to widgets, they use it
- UIContext owns the root widget, widgets own their children
- Always call `deinit()` or you leak
- No garbage collector to save you

## Performance

**Renderer**:
- Batches up to 10,000 vertices before flushing
- Minimizes draw calls by batching everything
- Frame rate depends on v-sync (usually 60 FPS)

**UI**:
- Event handling is O(n) - walks through all widgets
- Layout is O(n) - depth-first tree walk
- Rendering is O(n) - another depth-first walk

Not the most optimized thing in the world, but it works fine for typical UI with a few hundred widgets.

## What's Next

The core stuff above is fairly stable, but there's plenty of room to add:

- Linux and macOS support (shouldn't be too hard)
- Other renderer backends if Vulkan isn't available
- More widgets (TextBox, Checkbox, Slider, ComboBox, all that)
- Proper layout managers (Flex, Grid, Stack layouts)
- Real text rendering (this is a big one)
- Themes and styling
- Maybe some animation support

But for now, the foundation is there and working.
