const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI - Basic Example\n", .{});
    std.debug.print("=========================\n\n", .{});

    // Initialize platform
    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    // Create window
    const window = try backend.createWindow(.{
        .title = "Coffee UI - Basic Example",
        .width = 800,
        .height = 600,
        .resizable = true,
        .visible = true,
    });
    defer window.deinit();

    // Initialize renderer
    const window_size = window.getSize();
    var renderer = try coffee_ui.renderer.init(
        allocator,
        window.getNativeHandle(),
        window_size.width,
        window_size.height,
    );
    defer renderer.deinit();

    // Create UI
    var ui_context = ui.UIContext.init(allocator);
    defer ui_context.deinit();

    const root = try ui.Panel.init(
        allocator,
        0,
        0,
        @floatFromInt(window_size.width),
        @floatFromInt(window_size.height),
    );
    root.background_color = .{ .r = 0.95, .g = 0.95, .b = 0.95, .a = 1.0 };
    ui_context.setRoot(root.widget());

    // Title panel
    const title_panel = try ui.Panel.init(allocator, 50, 50, 700, 80);
    title_panel.background_color = .{ .r = 0.2, .g = 0.5, .b = 0.8, .a = 1.0 };
    title_panel.border_color = .{ .r = 0.15, .g = 0.4, .b = 0.65, .a = 1.0 };
    title_panel.border_thickness = 3.0;
    try root.addChild(title_panel.widget());

    const title = try ui.Label.init(allocator, 20, 20, 660, 40, "Welcome to Coffee UI!");
    title.text_color = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 };
    try title_panel.addChild(title.widget());

    // Button panel
    const button_panel = try ui.Panel.init(allocator, 200, 200, 400, 250);
    button_panel.background_color = .{ .r = 0.85, .g = 0.85, .b = 0.85, .a = 1.0 };
    button_panel.border_color = .{ .r = 0.6, .g = 0.6, .b = 0.6, .a = 1.0 };
    button_panel.border_thickness = 2.0;
    try root.addChild(button_panel.widget());

    // Add buttons
    const btn1 = try ui.Button.init(allocator, 50, 30, 300, 50, "Click Me!");
    btn1.normal_color = .{ .r = 0.3, .g = 0.7, .b = 0.3, .a = 1.0 };
    btn1.hover_color = .{ .r = 0.4, .g = 0.8, .b = 0.4, .a = 1.0 };
    btn1.pressed_color = .{ .r = 0.2, .g = 0.6, .b = 0.2, .a = 1.0 };
    btn1.setOnClick(onButton1Click);
    try button_panel.addChild(btn1.widget());

    const btn2 = try ui.Button.init(allocator, 50, 100, 300, 50, "Another Button");
    btn2.normal_color = .{ .r = 0.7, .g = 0.3, .b = 0.3, .a = 1.0 };
    btn2.hover_color = .{ .r = 0.8, .g = 0.4, .b = 0.4, .a = 1.0 };
    btn2.pressed_color = .{ .r = 0.6, .g = 0.2, .b = 0.2, .a = 1.0 };
    btn2.setOnClick(onButton2Click);
    try button_panel.addChild(btn2.widget());

    const btn3 = try ui.Button.init(allocator, 50, 170, 300, 50, "Disabled");
    btn3.base.enabled = false;
    btn3.normal_color = .{ .r = 0.5, .g = 0.5, .b = 0.5, .a = 1.0 };
    try button_panel.addChild(btn3.widget());

    // Initial layout
    ui_context.layout(@floatFromInt(window_size.width), @floatFromInt(window_size.height));

    std.debug.print("Basic example running!\n", .{});

    // Main loop
    var running = true;
    var last_time = backend.getTime();
    var frame_count: u32 = 0;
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

        const current_time = backend.getTime();

        try renderer.beginFrame();
        renderer.clear(.{ .r = 0.9, .g = 0.9, .b = 0.9, .a = 1.0 });
        ui_context.render(ui.rendererToWidget(renderer));
        try renderer.endFrame();

        frame_count += 1;
        if (current_time - last_time >= 1.0) {
            std.debug.print("FPS: {}\n", .{frame_count});
            frame_count = 0;
            last_time = current_time;
        }

        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    std.debug.print("Basic example finished!\n", .{});
}

fn onButton1Click(button: *ui.Button) void {
    _ = button;
    std.debug.print("✓ Green button clicked!\n", .{});
}

fn onButton2Click(button: *ui.Button) void {
    _ = button;
    std.debug.print("✓ Red button clicked!\n", .{});
}
