const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI - Coffee Theme Demo\n", .{});
    std.debug.print("==============================\n\n", .{});

    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    const window = try backend.createWindow(.{
        .title = "Coffee UI - Coffee Theme ☕",
        .width = 1400,
        .height = 900,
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

    // Rich gradient background
    const root = try ui.Panel.init(
        allocator,
        0,
        0,
        @floatFromInt(window_size.width),
        @floatFromInt(window_size.height),
    );
    root.background_color = .{ .r = 0.08, .g = 0.06, .b = 0.05, .a = 1.0 };
    ui_context.setRoot(root.widget());

    // Create a warm gradient background with multiple panels
    const grad_colors = [_]struct { y: f32, r: f32, g: f32, b: f32 }{
        .{ .y = 0, .r = 0.15, .g = 0.10, .b = 0.08 },
        .{ .y = 150, .r = 0.18, .g = 0.12, .b = 0.09 },
        .{ .y = 300, .r = 0.20, .g = 0.14, .b = 0.10 },
        .{ .y = 450, .r = 0.18, .g = 0.12, .b = 0.09 },
        .{ .y = 600, .r = 0.15, .g = 0.10, .b = 0.08 },
        .{ .y = 750, .r = 0.12, .g = 0.08, .b = 0.06 },
    };

    for (grad_colors) |grad| {
        const strip = try ui.Panel.init(allocator, 0, grad.y, @floatFromInt(window_size.width), 150);
        strip.background_color = .{ .r = grad.r, .g = grad.g, .b = grad.b, .a = 1.0 };
        try root.addChild(strip.widget());
    }

    // Hero section - large centered panel
    const hero = try ui.Panel.init(allocator, 100, 80, 1200, 300);
    hero.background_color = .{ .r = 0.25, .g = 0.18, .b = 0.12, .a = 0.95 };
    hero.border_color = .{ .r = 0.6, .g = 0.45, .b = 0.30, .a = 1.0 };
    hero.border_thickness = 4.0;
    try root.addChild(hero.widget());

    // Stylized coffee cup - much larger and centered
    const cup_outer = try ui.Panel.init(allocator, 450, 80, 300, 180);
    cup_outer.background_color = .{ .r = 0.35, .g = 0.25, .b = 0.18, .a = 1.0 };
    cup_outer.border_color = .{ .r = 0.6, .g = 0.45, .b = 0.30, .a = 1.0 };
    cup_outer.border_thickness = 5.0;
    try hero.addChild(cup_outer.widget());

    const cup_inner = try ui.Panel.init(allocator, 470, 100, 260, 140);
    cup_inner.background_color = .{ .r = 0.15, .g = 0.10, .b = 0.08, .a = 1.0 };
    try hero.addChild(cup_inner.widget());

    // Coffee liquid with gradient effect
    const coffee_layers = [_]struct { y: f32, h: f32, r: f32, g: f32, b: f32 }{
        .{ .y = 180, .h = 30, .r = 0.25, .g = 0.15, .b = 0.10 },
        .{ .y = 210, .h = 30, .r = 0.30, .g = 0.20, .b = 0.12 },
    };

    for (coffee_layers) |layer| {
        const coffee = try ui.Panel.init(allocator, 480, layer.y, 240, layer.h);
        coffee.background_color = .{ .r = layer.r, .g = layer.g, .b = layer.b, .a = 1.0 };
        try hero.addChild(coffee.widget());
    }

    // Handle
    const handle = try ui.Panel.init(allocator, 760, 120, 60, 100);
    handle.background_color = .{ .r = 0.35, .g = 0.25, .b = 0.18, .a = 0.0 };
    handle.border_color = .{ .r = 0.6, .g = 0.45, .b = 0.30, .a = 1.0 };
    handle.border_thickness = 6.0;
    try hero.addChild(handle.widget());

    // Steam - more artistic
    const steam_particles = [_]struct { x: f32, y: f32, w: f32, h: f32, a: f32 }{
        .{ .x = 520, .y = 20, .w = 15, .h = 50, .a = 0.6 },
        .{ .x = 560, .y = 10, .w = 20, .h = 60, .a = 0.7 },
        .{ .x = 600, .y = 5, .w = 18, .h = 70, .a = 0.8 },
        .{ .x = 640, .y = 15, .w = 15, .h = 55, .a = 0.65 },
        .{ .x = 680, .y = 25, .w = 12, .h = 45, .a = 0.5 },
    };

    for (steam_particles) |steam| {
        const particle = try ui.Panel.init(allocator, steam.x, steam.y, steam.w, steam.h);
        particle.background_color = .{ .r = 0.9, .g = 0.85, .b = 0.75, .a = steam.a };
        try hero.addChild(particle.widget());
    }

    // Title text
    const main_title = try ui.Label.init(allocator, 50, 30, 400, 50, "COFFEE UI");
    main_title.text_color = .{ .r = 1.0, .g = 0.9, .b = 0.7, .a = 1.0 };
    try hero.addChild(main_title.widget());

    const subtitle = try ui.Label.init(allocator, 50, 80, 350, 30, "Premium Widget Framework");
    subtitle.text_color = .{ .r = 0.8, .g = 0.7, .b = 0.55, .a = 1.0 };
    try hero.addChild(subtitle.widget());

    // Coffee menu cards - horizontal layout
    const menu_y: f32 = 420;
    const menu_items = [_]struct { x: f32, label: []const u8, r: f32, g: f32, b: f32 }{
        .{ .x = 100, .label = "Espresso", .r = 0.4, .g = 0.25, .b = 0.15 },
        .{ .x = 330, .label = "Cappuccino", .r = 0.5, .g = 0.35, .b = 0.25 },
        .{ .x = 560, .label = "Latte", .r = 0.6, .g = 0.45, .b = 0.35 },
        .{ .x = 790, .label = "Mocha", .r = 0.45, .g = 0.30, .b = 0.25 },
        .{ .x = 1020, .label = "Americano", .r = 0.35, .g = 0.22, .b = 0.15 },
    };

    for (menu_items) |item| {
        const card = try ui.Panel.init(allocator, item.x, menu_y, 200, 280);
        card.background_color = .{ .r = 0.2, .g = 0.15, .b = 0.12, .a = 0.9 };
        card.border_color = .{ .r = 0.5, .g = 0.38, .b = 0.28, .a = 1.0 };
        card.border_thickness = 3.0;
        try root.addChild(card.widget());

        // Coffee indicator color
        const indicator = try ui.Panel.init(allocator, 30, 20, 140, 140);
        indicator.background_color = .{ .r = item.r, .g = item.g, .b = item.b, .a = 1.0 };
        indicator.border_color = .{ .r = item.r + 0.2, .g = item.g + 0.2, .b = item.b + 0.2, .a = 1.0 };
        indicator.border_thickness = 4.0;
        try card.addChild(indicator.widget());

        // Inner circle effect
        const inner = try ui.Panel.init(allocator, 50, 40, 100, 100);
        inner.background_color = .{ .r = item.r - 0.1, .g = item.g - 0.1, .b = item.b - 0.1, .a = 1.0 };
        try card.addChild(inner.widget());

        // Label
        const label = try ui.Label.init(allocator, 20, 175, 160, 30, item.label);
        label.text_color = .{ .r = 0.9, .g = 0.85, .b = 0.75, .a = 1.0 };
        try card.addChild(label.widget());

        // Order button
        const btn = try ui.Button.init(allocator, 25, 220, 150, 45, "Order");
        btn.normal_color = .{ .r = item.r, .g = item.g, .b = item.b, .a = 1.0 };
        btn.hover_color = .{ .r = item.r + 0.15, .g = item.g + 0.15, .b = item.b + 0.15, .a = 1.0 };
        btn.pressed_color = .{ .r = item.r - 0.1, .g = item.g - 0.1, .b = item.b - 0.1, .a = 1.0 };
        btn.setOnClick(onCoffeeSelected);
        try card.addChild(btn.widget());
    }

    // Bottom accent panels for visual interest
    const accent_colors = [_]struct { x: f32, w: f32, r: f32, g: f32, b: f32 }{
        .{ .x = 0, .w = 350, .r = 0.35, .g = 0.22, .b = 0.15 },
        .{ .x = 350, .w = 350, .r = 0.45, .g = 0.30, .b = 0.20 },
        .{ .x = 700, .w = 350, .r = 0.55, .g = 0.38, .b = 0.25 },
        .{ .x = 1050, .w = 350, .r = 0.45, .g = 0.30, .b = 0.20 },
    };

    for (accent_colors) |accent| {
        const panel = try ui.Panel.init(allocator, accent.x, 750, accent.w, 150);
        panel.background_color = .{ .r = accent.r, .g = accent.g, .b = accent.b, .a = 0.6 };
        try root.addChild(panel.widget());
    }

    ui_context.layout(@floatFromInt(window_size.width), @floatFromInt(window_size.height));

    std.debug.print("☕ Coffee theme demo running!\n", .{});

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
        renderer.clear(.{ .r = 0.1, .g = 0.08, .b = 0.06, .a = 1.0 });
        ui_context.render(ui.rendererToWidget(renderer));
        try renderer.endFrame();

        frame_count += 1;
        if (current_time - last_time >= 1.0) {
            frame_count = 0;
            last_time = current_time;
        }

        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    std.debug.print("☕ Thanks for visiting!\n", .{});
}

fn onCoffeeSelected(button: *ui.Button) void {
    _ = button;
    std.debug.print("☕ Coffee selected!\n", .{});
}

fn onOrderClick(button: *ui.Button) void {
    _ = button;
    std.debug.print("☕ Order placed! Brewing your coffee...\n", .{});
}
