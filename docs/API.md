# Coffee UI API Reference

## Platform API

### Backend Initialization

```zig
const coffee_ui = @import("coffee_ui");

var backend = try coffee_ui.platform.init(allocator);
defer backend.deinit();
```

### Window Management

**Create Window**:
```zig
const window = try backend.createWindow(.{
    .title = "My Window",
    .width = 800,
    .height = 600,
    .resizable = true,
    .visible = true,
});
defer window.deinit();
```

**Window Operations**:
```zig
// Get window size
const size = window.getSize();  // Returns Size{ width: u32, height: u32 }

// Get native handle (platform-specific)
const handle = window.getNativeHandle();  // Returns *anyopaque
```

### Event Loop

```zig
var event: coffee_ui.platform.Event = undefined;
while (backend.pollEvents(&event)) |_| {
    switch (event) {
        .quit => running = false,
        .window_close => running = false,
        .window_resize => |size| {
            // Handle resize
        },
        .mouse_move => |pos| {
            // pos.x, pos.y
        },
        .mouse_button_down => |btn| {
            // btn.button (.left, .right, .middle)
            // btn.x, btn.y
        },
        .mouse_button_up => |btn| {
            // Same as mouse_button_down
        },
        .key_down => |key| {
            // key.key, key.modifiers
        },
        .key_up => |key| {
            // key.key, key.modifiers
        },
        else => {},
    }
}
```

**Timing**:
```zig
const current_time = backend.getTime();  // Returns f64 (seconds)
```

## Renderer API

### Initialization

```zig
const window_size = window.getSize();
const window_handle = window.getNativeHandle();

var renderer = try coffee_ui.renderer.init(
    allocator,
    window_handle,
    window_size.width,
    window_size.height
);
defer renderer.deinit();
```

### Frame Operations

```zig
// Begin frame
try renderer.beginFrame();

// Clear screen
renderer.clear(.{ .r = 0.1, .g = 0.1, .b = 0.15, .a = 1.0 });

// Draw operations...

// End frame and present
try renderer.endFrame();
```

### Drawing Operations

**Filled Rectangle**:
```zig
renderer.drawRect(
    .{ .x = 100, .y = 50, .width = 200, .height = 100 },
    .{ .r = 1.0, .g = 0.0, .b = 0.0, .a = 1.0 }  // Red
);
```

**Rectangle Outline**:
```zig
renderer.drawRectOutline(
    .{ .x = 100, .y = 50, .width = 200, .height = 100 },
    .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 },  // White
    2.0  // thickness in pixels
);
```

**Get Renderer Size**:
```zig
const size = renderer.getSize();  // Returns Size{ width: u32, height: u32 }
```

**Resize**:
```zig
try renderer.resize(new_width, new_height);
```

## UI Widget API

### UIContext

**Create Context**:
```zig
const ui = coffee_ui.ui;

var ui_context = ui.UIContext.init(allocator);
defer ui_context.deinit();
```

**Set Root Widget**:
```zig
const root = try ui.Panel.init(allocator, 0, 0, 800, 600);
ui_context.setRoot(root.widget());
```

**Layout**:
```zig
ui_context.layout(window_width, window_height);
```

**Event Handling**:
```zig
// Convert platform event to widget event
if (ui.platformEventToWidget(platform_event)) |widget_event| {
    _ = ui_context.handleEvent(widget_event);
}
```

**Rendering**:
```zig
ui_context.render(ui.rendererToWidget(renderer));
```

### Panel Widget

**Create Panel**:
```zig
const panel = try ui.Panel.init(allocator, x, y, width, height);
```

**Configure Panel**:
```zig
panel.background_color = .{ .r = 0.2, .g = 0.2, .b = 0.25, .a = 1.0 };
panel.border_color = .{ .r = 0.4, .g = 0.6, .b = 0.8, .a = 1.0 };
panel.border_thickness = 2.0;
```

**Add Children**:
```zig
const child = try ui.Button.init(allocator, 10, 10, 100, 40, "Button");
try panel.addChild(child.widget());
```

**Get Widget Interface**:
```zig
const widget = panel.widget();  // Returns Widget
```

### Button Widget

**Create Button**:
```zig
const button = try ui.Button.init(allocator, x, y, width, height, "Label Text");
```

**Set Click Callback**:
```zig
fn onButtonClick(button: *ui.Button) void {
    std.debug.print("Button clicked!\n", .{});
}

button.setOnClick(onButtonClick);
```

**Configure Button Colors**:
```zig
button.normal_color = .{ .r = 0.3, .g = 0.3, .b = 0.8, .a = 1.0 };
button.hover_color = .{ .r = 0.4, .g = 0.4, .b = 0.9, .a = 1.0 };
button.pressed_color = .{ .r = 0.2, .g = 0.2, .b = 0.7, .a = 1.0 };
button.text_color = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 };
```

**Enable/Disable**:
```zig
button.base.enabled = false;  // Disable interaction
button.base.visible = false;  // Hide completely
```

### Label Widget

**Create Label**:
```zig
const label = try ui.Label.init(allocator, x, y, width, height, "Text");
```

**Configure Label**:
```zig
label.text_color = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 };
label.bg_color = .{ .r = 0.1, .g = 0.1, .b = 0.1, .a = 1.0 };  // Optional
```

### Widget Base

All widgets have a `base` field with common properties:

```zig
widget.base.bounds = .{ .x = 10, .y = 20, .width = 100, .height = 50 };
widget.base.visible = true;   // Show/hide
widget.base.enabled = true;   // Enable/disable interaction

// Check if point is inside widget
const inside = widget.base.contains(mouse_x, mouse_y);
```

### Direct Widget Interface

All widgets can be converted to the Widget interface:

```zig
const widget = some_widget.widget();

widget.deinit();                    // Free widget
widget.layout(available_rect);      // Position widget
const handled = widget.handleEvent(event);  // Process event
widget.render(renderer);            // Draw widget
const bounds = widget.getBounds();  // Get position/size
```

## Complete Example

```zig
const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Initialize platform
    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    // Create window
    const window = try backend.createWindow(.{
        .title = "Coffee UI Demo",
        .width = 800,
        .height = 600,
    });
    defer window.deinit();

    // Initialize renderer
    const window_size = window.getSize();
    var renderer = try coffee_ui.renderer.init(
        allocator,
        window.getNativeHandle(),
        window_size.width,
        window_size.height
    );
    defer renderer.deinit();

    // Create UI
    var ui_context = ui.UIContext.init(allocator);
    defer ui_context.deinit();

    const root = try ui.Panel.init(
        allocator,
        0, 0,
        @floatFromInt(window_size.width),
        @floatFromInt(window_size.height)
    );
    root.background_color = .{ .r = 0.1, .g = 0.1, .b = 0.15, .a = 1.0 };
    ui_context.setRoot(root.widget());

    const button = try ui.Button.init(allocator, 300, 250, 200, 100, "Click Me");
    button.setOnClick(onButtonClick);
    try root.addChild(button.widget());

    ui_context.layout(
        @floatFromInt(window_size.width),
        @floatFromInt(window_size.height)
    );

    // Main loop
    var running = true;
    while (running) {
        var event: coffee_ui.platform.Event = undefined;
        while (backend.pollEvents(&event)) |_| {
            switch (event) {
                .quit, .window_close => running = false,
                .window_resize => |size| {
                    try renderer.resize(size.width, size.height);
                    ui_context.layout(@floatFromInt(size.width), @floatFromInt(size.height));
                },
                .mouse_move, .mouse_button_down, .mouse_button_up => {
                    if (ui.platformEventToWidget(event)) |widget_event| {
                        _ = ui_context.handleEvent(widget_event);
                    }
                },
                else => {},
            }
        }

        try renderer.beginFrame();
        renderer.clear(.{ .r = 0.05, .g = 0.05, .b = 0.08, .a = 1.0 });
        ui_context.render(ui.rendererToWidget(renderer));
        try renderer.endFrame();

        std.Thread.sleep(1 * std.time.ns_per_ms);
    }
}

fn onButtonClick(button: *ui.Button) void {
    _ = button;
    std.debug.print("Button clicked!\n", .{});
}
```

## Type Reference

### Core Types

```zig
// Geometry
pub const Rect = struct {
    x: f32,
    y: f32,
    width: f32,
    height: f32,
};

pub const Size = struct {
    width: u32,
    height: u32,
};

// Color (all components 0.0 to 1.0)
pub const Color = struct {
    r: f32,
    g: f32,
    b: f32,
    a: f32,
};

// Mouse buttons
pub const MouseButton = enum {
    left,
    right,
    middle,
};
```

## Error Handling

All fallible operations return error unions:

```zig
const renderer = try coffee_ui.renderer.init(...);  // Can fail
try renderer.beginFrame();                          // Can fail
try renderer.endFrame();                            // Can fail
```

Common errors:
- Memory allocation failures
- Vulkan initialization errors
- Window creation failures
- Frame synchronization errors

Always use `try` or explicit error handling for these operations.
