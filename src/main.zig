const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;
const UIContext = ui.UIContext;
const Panel = ui.Panel;
const Button = ui.Button;
const Label = ui.Label;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI Demo - Widget System\n", .{});
    std.debug.print("==============================\n\n", .{});

    // Initialize the platform backend
    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    std.debug.print("Platform backend initialized successfully!\n", .{});

    // Create a window
    const window = try backend.createWindow(.{
        .title = "Coffee UI - Vulkan Demo",
        .width = 800,
        .height = 600,
        .resizable = true,
        .visible = true,
    });
    defer window.deinit();

    std.debug.print("Window created successfully!\n", .{});

    // Initialize Vulkan renderer
    const window_size = window.getSize();
    const window_handle = window.getNativeHandle();
    var renderer = try coffee_ui.renderer.init(allocator, window_handle, window_size.width, window_size.height);
    defer renderer.deinit();

    std.debug.print("Vulkan renderer initialized successfully!\n", .{});

    // Initialize UI context and create widget tree
    var ui_context = UIContext.init(allocator);
    defer ui_context.deinit();

    // Create root panel
    const root = try Panel.init(allocator, 0, 0, @floatFromInt(window_size.width), @floatFromInt(window_size.height));
    root.background_color = .{ .r = 0.1, .g = 0.1, .b = 0.15, .a = 1.0 };
    ui_context.setRoot(root.widget());

    // Create a centered panel with some widgets
    const panel = try Panel.init(allocator, 250, 150, 300, 300);
    panel.background_color = .{ .r = 0.2, .g = 0.2, .b = 0.25, .a = 1.0 };
    panel.border_color = .{ .r = 0.4, .g = 0.6, .b = 0.8, .a = 1.0 };
    panel.border_thickness = 2.0;
    try root.addChild(panel.widget());

    // Add a title label
    const title = try Label.init(allocator, 20, 20, 260, 40, "Coffee UI Demo");
    title.text_color = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 };
    try panel.addChild(title.widget());

    // Add some buttons
    const btn1 = try Button.init(allocator, 50, 80, 200, 40, "Click Me!");
    btn1.setOnClick(onButton1Click);
    try panel.addChild(btn1.widget());

    const btn2 = try Button.init(allocator, 50, 140, 200, 40, "Another Button");
    btn2.setOnClick(onButton2Click);
    try panel.addChild(btn2.widget());

    const btn3 = try Button.init(allocator, 50, 200, 200, 40, "Disabled");
    btn3.base.enabled = false;
    try panel.addChild(btn3.widget());

    std.debug.print("UI widgets created successfully!\n", .{});
    std.debug.print("Running event loop... (close the window to exit)\n\n", .{});

    // Initial layout
    ui_context.layout(@floatFromInt(window_size.width), @floatFromInt(window_size.height));

    // Simple event loop
    var running = true;
    var last_time = backend.getTime();
    var frame_count: u32 = 0;
    while (running) {
        var event: coffee_ui.platform.Event = undefined;
        while (backend.pollEvents(&event)) |_| {
            switch (event) {
                .quit => {
                    std.debug.print("Quit event received\n", .{});
                    running = false;
                },
                .window_close => {
                    std.debug.print("Window close event received\n", .{});
                    running = false;
                },
                .window_resize => |size| {
                    std.debug.print("Window resized: {}x{}\n", .{ size.width, size.height });
                    renderer.resize(size.width, size.height) catch |err| {
                        std.debug.print("Failed to resize renderer: {}\n", .{err});
                    };
                    ui_context.layout(@floatFromInt(size.width), @floatFromInt(size.height));
                },
                .mouse_move, .mouse_button_down, .mouse_button_up => {
                    if (coffee_ui.ui.platformEventToWidget(event)) |widget_event| {
                        _ = ui_context.handleEvent(widget_event);
                    }
                },
                else => {},
            }
        }

        // Render frame
        const current_time = backend.getTime();

        renderer.beginFrame() catch |err| {
            std.debug.print("Failed to begin frame: {}\n", .{err});
            break;
        };

        // Clear with solid background
        renderer.clear(.{ .r = 0.05, .g = 0.05, .b = 0.08, .a = 1.0 });

        // Render UI
        ui_context.render(ui.rendererToWidget(renderer));

        renderer.endFrame() catch |err| {
            std.debug.print("Failed to end frame: {}\n", .{err});
            break;
        };

        frame_count += 1;
        if (current_time - last_time >= 1.0) {
            std.debug.print("Time: {d:.2}s | FPS: {}\n", .{ current_time, frame_count });
            frame_count = 0;
            last_time = current_time;
        }

        // Small sleep to prevent busy-waiting
        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    std.debug.print("\nDemo completed successfully!\n", .{});
}

// Button click callbacks
fn onButton1Click(button: *Button) void {
    _ = button;
    std.debug.print("Button 1 clicked!\n", .{});
}

fn onButton2Click(button: *Button) void {
    _ = button;
    std.debug.print("Button 2 clicked!\n", .{});
}
