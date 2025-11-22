const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI - Gradient Showcase\n", .{});
    std.debug.print("==============================\n\n", .{});

    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    const window = try backend.createWindow(.{
        .title = "Coffee UI - Gradient Showcase",
        .width = 1200,
        .height = 800,
        .resizable = true,
        .visible = true,
    });
    defer window.deinit();

    const window_size = window.getSize();
    var renderer = try coffee_ui.renderer.init(
        allocator,
        window.getNativeHandle(),
        window_size.width,
        window_size.height,
    );
    defer renderer.deinit();

    var ui_context = ui.UIContext.init(allocator);
    defer ui_context.deinit();

    const root = try ui.Panel.init(
        allocator,
        0,
        0,
        @floatFromInt(window_size.width),
        @floatFromInt(window_size.height),
    );
    root.background_color = .{ .r = 0.05, .g = 0.05, .b = 0.08, .a = 1.0 };
    ui_context.setRoot(root.widget());

    // Title
    const title_panel = try ui.Panel.init(allocator, 50, 30, 1100, 80);
    title_panel.background_color = .{ .r = 0.12, .g = 0.12, .b = 0.18, .a = 1.0 };
    title_panel.border_color = .{ .r = 0.3, .g = 0.3, .b = 0.5, .a = 1.0 };
    title_panel.border_thickness = 3.0;
    try root.addChild(title_panel.widget());

    const title = try ui.Label.init(allocator, 400, 20, 300, 40, "Color Gradients");
    title.text_color = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 };
    try title_panel.addChild(title.widget());

    // Create gradient strips (simulated with panels)
    const gradients = [_]struct { x: f32, y: f32, colors: []const struct { r: f32, g: f32, b: f32 } }{
        .{ .x = 50, .y = 150, .colors = &.{
            .{ .r = 1.0, .g = 0.0, .b = 0.0 },
            .{ .r = 1.0, .g = 0.5, .b = 0.0 },
            .{ .r = 1.0, .g = 1.0, .b = 0.0 },
            .{ .r = 0.5, .g = 1.0, .b = 0.0 },
            .{ .r = 0.0, .g = 1.0, .b = 0.0 },
        } },
        .{ .x = 50, .y = 270, .colors = &.{
            .{ .r = 0.0, .g = 1.0, .b = 0.0 },
            .{ .r = 0.0, .g = 1.0, .b = 0.5 },
            .{ .r = 0.0, .g = 1.0, .b = 1.0 },
            .{ .r = 0.0, .g = 0.5, .b = 1.0 },
            .{ .r = 0.0, .g = 0.0, .b = 1.0 },
        } },
        .{ .x = 50, .y = 390, .colors = &.{
            .{ .r = 0.0, .g = 0.0, .b = 1.0 },
            .{ .r = 0.5, .g = 0.0, .b = 1.0 },
            .{ .r = 1.0, .g = 0.0, .b = 1.0 },
            .{ .r = 1.0, .g = 0.0, .b = 0.5 },
            .{ .r = 1.0, .g = 0.0, .b = 0.0 },
        } },
        .{ .x = 50, .y = 510, .colors = &.{
            .{ .r = 0.2, .g = 0.2, .b = 0.2 },
            .{ .r = 0.4, .g = 0.4, .b = 0.4 },
            .{ .r = 0.6, .g = 0.6, .b = 0.6 },
            .{ .r = 0.8, .g = 0.8, .b = 0.8 },
            .{ .r = 1.0, .g = 1.0, .b = 1.0 },
        } },
        .{ .x = 50, .y = 630, .colors = &.{
            .{ .r = 1.0, .g = 0.8, .b = 0.2 },
            .{ .r = 1.0, .g = 0.6, .b = 0.4 },
            .{ .r = 0.8, .g = 0.4, .b = 0.6 },
            .{ .r = 0.6, .g = 0.2, .b = 0.8 },
            .{ .r = 0.4, .g = 0.0, .b = 1.0 },
        } },
    };

    for (gradients) |gradient| {
        const strip_count = gradient.colors.len;
        const strip_width = 1100.0 / @as(f32, @floatFromInt(strip_count));

        for (gradient.colors, 0..) |color, i| {
            const x_pos = gradient.x + strip_width * @as(f32, @floatFromInt(i));
            const panel = try ui.Panel.init(allocator, x_pos, gradient.y, strip_width, 100);
            panel.background_color = .{ .r = color.r, .g = color.g, .b = color.b, .a = 1.0 };
            try root.addChild(panel.widget());
        }
    }

    // Interactive color buttons
    const btn_panel = try ui.Panel.init(allocator, 400, 140, 400, 600);
    btn_panel.background_color = .{ .r = 0.1, .g = 0.1, .b = 0.15, .a = 0.8 };
    btn_panel.border_color = .{ .r = 0.4, .g = 0.4, .b = 0.6, .a = 1.0 };
    btn_panel.border_thickness = 2.0;
    try root.addChild(btn_panel.widget());

    const btn_title = try ui.Label.init(allocator, 100, 20, 200, 40, "Color Palette");
    btn_title.text_color = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 };
    try btn_panel.addChild(btn_title.widget());

    const color_buttons = [_]struct { y: f32, label: []const u8, r: f32, g: f32, b: f32 }{
        .{ .y = 80, .label = "Sunset Orange", .r = 1.0, .g = 0.5, .b = 0.2 },
        .{ .y = 160, .label = "Ocean Blue", .r = 0.2, .g = 0.5, .b = 1.0 },
        .{ .y = 240, .label = "Forest Green", .r = 0.2, .g = 0.8, .b = 0.3 },
        .{ .y = 320, .label = "Royal Purple", .r = 0.6, .g = 0.2, .b = 0.8 },
        .{ .y = 400, .label = "Cherry Red", .r = 0.9, .g = 0.2, .b = 0.3 },
        .{ .y = 480, .label = "Golden Yellow", .r = 1.0, .g = 0.8, .b = 0.2 },
    };

    for (color_buttons) |btn_info| {
        const btn = try ui.Button.init(allocator, 50, btn_info.y, 300, 60, btn_info.label);
        btn.normal_color = .{ .r = btn_info.r, .g = btn_info.g, .b = btn_info.b, .a = 1.0 };
        btn.hover_color = .{ .r = @min(btn_info.r + 0.15, 1.0), .g = @min(btn_info.g + 0.15, 1.0), .b = @min(btn_info.b + 0.15, 1.0), .a = 1.0 };
        btn.pressed_color = .{ .r = @max(btn_info.r - 0.15, 0.0), .g = @max(btn_info.g - 0.15, 0.0), .b = @max(btn_info.b - 0.15, 0.0), .a = 1.0 };
        btn.setOnClick(onColorSelected);
        try btn_panel.addChild(btn.widget());
    }

    ui_context.layout(@floatFromInt(window_size.width), @floatFromInt(window_size.height));

    std.debug.print("Gradient showcase running!\n", .{});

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
        renderer.clear(.{ .r = 0.02, .g = 0.02, .b = 0.04, .a = 1.0 });
        ui_context.render(ui.rendererToWidget(renderer));
        try renderer.endFrame();

        frame_count += 1;
        if (current_time - last_time >= 1.0) {
            frame_count = 0;
            last_time = current_time;
        }

        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    std.debug.print("Gradient showcase finished!\n", .{});
}

fn onColorSelected(button: *ui.Button) void {
    _ = button;
    std.debug.print("🎨 Color selected!\n", .{});
}
