const std = @import("std");
const coffee_ui = @import("coffee_ui");
const ui = coffee_ui.ui;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI - Advanced Layout System Demo\n", .{});
    std.debug.print("========================================\n\n", .{});

    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    const window = try backend.createWindow(.{
        .title = "Coffee UI - Layout Showcase",
        .width = 1600,
        .height = 1000,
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

    // === ROOT CONTAINER - VERTICAL LAYOUT ===
    const root = try ui.Container.init(allocator);
    root.layout = .{
        .type = .flex,
        .flex_direction = .column,
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .gap = 20,
        .padding = ui.Spacing.all(20),
    };
    root.background_color = .{ .r = 0.08, .g = 0.06, .b = 0.05, .a = 1.0 };
    ui_context.setRoot(root.widget());

    // === HEADER - HORIZONTAL FLEXBOX ===
    const header = try ui.Container.init(allocator);
    header.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .justify_content = .space_between,
        .align_items = .center,
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(80),
        .padding = ui.Spacing.symmetric(30, 15),
        .gap = 20,
    };
    header.background_color = .{ .r = 0.25, .g = 0.18, .b = 0.12, .a = 1.0 };
    header.border_color = .{ .r = 0.6, .g = 0.45, .b = 0.30, .a = 1.0 };
    header.border_thickness = 3.0;
    try root.addChildWithLayout(header.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(80),
    });

    // Header title
    const title = try ui.Label.init(allocator, 0, 0, 300, 50, "Layout System");
    title.text_color = .{ .r = 1.0, .g = 0.9, .b = 0.7, .a = 1.0 };
    try header.addChildWithLayout(title.widget(), .{
        .width = ui.Size.content(),
        .height = ui.Size.fixed(50),
    });

    // Header buttons (flex grow to fill space)
    const header_buttons = try ui.Container.init(allocator);
    header_buttons.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .gap = 15,
        .align_items = .center,
    };
    try header.addChildWithLayout(header_buttons.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    const btn_labels = [_][]const u8{ "Flex", "Grid", "Stack", "Responsive" };
    for (btn_labels) |label| {
        const btn = try ui.Button.init(allocator, 0, 0, 100, 40, label);
        btn.normal_color = .{ .r = 0.5, .g = 0.35, .b = 0.25, .a = 1.0 };
        btn.hover_color = .{ .r = 0.6, .g = 0.45, .b = 0.35, .a = 1.0 };
        btn.pressed_color = .{ .r = 0.4, .g = 0.25, .b = 0.15, .a = 1.0 };
        try header_buttons.addChildWithLayout(btn.widget(), .{
            .width = ui.Size.fixed(100),
            .height = ui.Size.fixed(40),
        });
    }

    // === MAIN CONTENT - HORIZONTAL SPLIT ===
    const main_content = try ui.Container.init(allocator);
    main_content.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .gap = 20,
    };
    try root.addChildWithLayout(main_content.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    // === LEFT PANEL - FLEXBOX SHOWCASE ===
    const left_panel = try ui.Container.init(allocator);
    left_panel.layout = .{
        .type = .flex,
        .flex_direction = .column,
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .gap = 15,
        .padding = ui.Spacing.all(20),
    };
    left_panel.background_color = .{ .r = 0.15, .g = 0.12, .b = 0.10, .a = 1.0 };
    left_panel.border_color = .{ .r = 0.5, .g = 0.38, .b = 0.28, .a = 1.0 };
    left_panel.border_thickness = 2.0;
    try main_content.addChildWithLayout(left_panel.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    const left_title = try ui.Label.init(allocator, 0, 0, 200, 30, "Flexbox Layout");
    left_title.text_color = .{ .r = 0.9, .g = 0.85, .b = 0.75, .a = 1.0 };
    try left_panel.addChildWithLayout(left_title.widget(), .{
        .height = ui.Size.fixed(30),
    });

    // Flex row example - space-between
    const flex_row1 = try ui.Container.init(allocator);
    flex_row1.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .justify_content = .space_between,
        .height = ui.Size.fixed(60),
        .width = ui.Size.fill(1),
        .gap = 10,
    };
    try left_panel.addChildWithLayout(flex_row1.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(60),
    });

    const colors1 = [_]ui.widget.Color{
        .{ .r = 0.6, .g = 0.35, .b = 0.25, .a = 1.0 },
        .{ .r = 0.5, .g = 0.45, .b = 0.30, .a = 1.0 },
        .{ .r = 0.7, .g = 0.50, .b = 0.35, .a = 1.0 },
    };

    for (colors1) |color| {
        const box = try ui.Panel.init(allocator, 0, 0, 80, 60);
        box.background_color = color;
        box.border_color = .{ .r = color.r + 0.15, .g = color.g + 0.15, .b = color.b + 0.15, .a = 1.0 };
        box.border_thickness = 2.0;
        try flex_row1.addChildWithLayout(box.widget(), .{
            .width = ui.Size.fixed(80),
            .height = ui.Size.fill(1),
        });
    }

    // Flex row example - center
    const flex_row2 = try ui.Container.init(allocator);
    flex_row2.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .justify_content = .center,
        .align_items = .center,
        .height = ui.Size.fixed(80),
        .width = ui.Size.fill(1),
        .gap = 15,
    };
    try left_panel.addChildWithLayout(flex_row2.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(80),
    });

    for (0..4) |i| {
        const size: f32 = 40 + @as(f32, @floatFromInt(i)) * 10;
        const box = try ui.Panel.init(allocator, 0, 0, size, size);
        box.background_color = .{ .r = 0.4 + @as(f32, @floatFromInt(i)) * 0.1, .g = 0.25, .b = 0.15, .a = 1.0 };
        try flex_row2.addChildWithLayout(box.widget(), .{
            .width = ui.Size.fixed(size),
            .height = ui.Size.fixed(size),
        });
    }

    // Flex with grow - filling available space
    const flex_grow = try ui.Container.init(allocator);
    flex_grow.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .height = ui.Size.fixed(100),
        .width = ui.Size.fill(1),
        .gap = 10,
    };
    try left_panel.addChildWithLayout(flex_grow.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(100),
    });

    // Fixed width box
    const fixed_box = try ui.Panel.init(allocator, 0, 0, 100, 100);
    fixed_box.background_color = .{ .r = 0.45, .g = 0.30, .b = 0.20, .a = 1.0 };
    try flex_grow.addChildWithLayout(fixed_box.widget(), .{
        .width = ui.Size.fixed(100),
        .height = ui.Size.fill(1),
    });

    // Growing box - takes remaining space
    const grow_box = try ui.Panel.init(allocator, 0, 0, 0, 100);
    grow_box.background_color = .{ .r = 0.55, .g = 0.40, .b = 0.28, .a = 1.0 };
    try flex_grow.addChildWithLayout(grow_box.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    // Another fixed box
    const fixed_box2 = try ui.Panel.init(allocator, 0, 0, 100, 100);
    fixed_box2.background_color = .{ .r = 0.45, .g = 0.30, .b = 0.20, .a = 1.0 };
    try flex_grow.addChildWithLayout(fixed_box2.widget(), .{
        .width = ui.Size.fixed(100),
        .height = ui.Size.fill(1),
    });

    // === CENTER PANEL - GRID SHOWCASE ===
    const center_panel = try ui.Container.init(allocator);
    center_panel.layout = .{
        .type = .flex,
        .flex_direction = .column,
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .gap = 15,
        .padding = ui.Spacing.all(20),
    };
    center_panel.background_color = .{ .r = 0.15, .g = 0.12, .b = 0.10, .a = 1.0 };
    center_panel.border_color = .{ .r = 0.5, .g = 0.38, .b = 0.28, .a = 1.0 };
    center_panel.border_thickness = 2.0;
    try main_content.addChildWithLayout(center_panel.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    const center_title = try ui.Label.init(allocator, 0, 0, 200, 30, "Grid Layout");
    center_title.text_color = .{ .r = 0.9, .g = 0.85, .b = 0.75, .a = 1.0 };
    try center_panel.addChildWithLayout(center_title.widget(), .{
        .height = ui.Size.fixed(30),
    });

    // Grid with 4 columns
    const grid4 = try ui.Container.init(allocator);
    grid4.layout = .{
        .type = .grid,
        .grid_config = .{ .columns = 4, .rows = 0 },
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(240),
        .gap = 12,
    };
    try center_panel.addChildWithLayout(grid4.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(240),
    });

    // Create grid items
    for (0..12) |i| {
        const hue = @as(f32, @floatFromInt(i)) / 12.0;
        const box = try ui.Panel.init(allocator, 0, 0, 50, 50);
        box.background_color = .{ .r = 0.3 + hue * 0.4, .g = 0.2 + hue * 0.3, .b = 0.15 + hue * 0.2, .a = 1.0 };
        box.border_color = .{ .r = 0.8, .g = 0.7, .b = 0.6, .a = 1.0 };
        box.border_thickness = 2.0;
        try grid4.addChildWithLayout(box.widget(), .{
            .width = ui.Size.fill(1),
            .height = ui.Size.fill(1),
        });
    }

    // Grid with 3 columns - different sizes
    const grid3 = try ui.Container.init(allocator);
    grid3.layout = .{
        .type = .grid,
        .grid_config = .{ .columns = 3, .rows = 0 },
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .gap = 15,
    };
    try center_panel.addChildWithLayout(grid3.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    const grid_items = [_]struct { label: []const u8, r: f32, g: f32, b: f32 }{
        .{ .label = "Item 1", .r = 0.6, .g = 0.4, .b = 0.3 },
        .{ .label = "Item 2", .r = 0.5, .g = 0.45, .b = 0.35 },
        .{ .label = "Item 3", .r = 0.7, .g = 0.5, .b = 0.35 },
        .{ .label = "Item 4", .r = 0.45, .g = 0.35, .b = 0.25 },
        .{ .label = "Item 5", .r = 0.55, .g = 0.4, .b = 0.3 },
        .{ .label = "Item 6", .r = 0.65, .g = 0.45, .b = 0.32 },
    };

    for (grid_items) |item| {
        const card = try ui.Container.init(allocator);
        card.layout = .{
            .type = .flex,
            .flex_direction = .column,
            .justify_content = .center,
            .align_items = .center,
            .padding = ui.Spacing.all(15),
        };
        card.background_color = .{ .r = item.r, .g = item.g, .b = item.b, .a = 1.0 };
        card.border_color = .{ .r = item.r + 0.2, .g = item.g + 0.2, .b = item.b + 0.2, .a = 1.0 };
        card.border_thickness = 3.0;

        const label = try ui.Label.init(allocator, 0, 0, 100, 30, item.label);
        label.text_color = .{ .r = 1.0, .g = 0.95, .b = 0.85, .a = 1.0 };
        try card.addChildWithLayout(label.widget(), .{
            .width = ui.Size.fixed(100),
            .height = ui.Size.fixed(30),
        });

        try grid3.addChildWithLayout(card.widget(), .{
            .width = ui.Size.fill(1),
            .height = ui.Size.fill(1),
        });
    }

    // === RIGHT PANEL - CENTERED/STACKED ===
    const right_panel = try ui.Container.init(allocator);
    right_panel.layout = .{
        .type = .flex,
        .flex_direction = .column,
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .gap = 15,
        .padding = ui.Spacing.all(20),
    };
    right_panel.background_color = .{ .r = 0.15, .g = 0.12, .b = 0.10, .a = 1.0 };
    right_panel.border_color = .{ .r = 0.5, .g = 0.38, .b = 0.28, .a = 1.0 };
    right_panel.border_thickness = 2.0;
    try main_content.addChildWithLayout(right_panel.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    const right_title = try ui.Label.init(allocator, 0, 0, 200, 30, "Centered & Stack");
    right_title.text_color = .{ .r = 0.9, .g = 0.85, .b = 0.75, .a = 1.0 };
    try right_panel.addChildWithLayout(right_title.widget(), .{
        .height = ui.Size.fixed(30),
    });

    // Centered content
    const centered = try ui.Container.init(allocator);
    centered.layout = .{
        .type = .flex,
        .justify_content = .center,
        .align_items = .center,
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(200),
    };
    centered.background_color = .{ .r = 0.12, .g = 0.10, .b = 0.08, .a = 1.0 };
    try right_panel.addChildWithLayout(centered.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(200),
    });

    const centered_box = try ui.Panel.init(allocator, 0, 0, 120, 120);
    centered_box.background_color = .{ .r = 0.7, .g = 0.5, .b = 0.35, .a = 1.0 };
    centered_box.border_color = .{ .r = 0.9, .g = 0.8, .b = 0.7, .a = 1.0 };
    centered_box.border_thickness = 4.0;
    try centered.addChildWithLayout(centered_box.widget(), .{
        .width = ui.Size.fixed(120),
        .height = ui.Size.fixed(120),
    });

    // Stack layout - overlapping elements
    const stack = try ui.Container.init(allocator);
    stack.layout = .{
        .type = .stack,
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .padding = ui.Spacing.all(30),
    };
    try right_panel.addChildWithLayout(stack.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fill(1),
        .flex_grow = 1,
    });

    // Background layer
    const stack_bg = try ui.Panel.init(allocator, 0, 0, 200, 200);
    stack_bg.background_color = .{ .r = 0.3, .g = 0.2, .b = 0.15, .a = 1.0 };
    try stack.addChild(stack_bg.widget());

    // Middle layer (smaller, centered on top)
    const stack_center = try ui.Container.init(allocator);
    stack_center.layout = .{
        .type = .flex,
        .justify_content = .center,
        .align_items = .center,
    };
    const stack_mid = try ui.Panel.init(allocator, 0, 0, 150, 150);
    stack_mid.background_color = .{ .r = 0.5, .g = 0.35, .b = 0.25, .a = 0.9 };
    try stack_center.addChildWithLayout(stack_mid.widget(), .{
        .width = ui.Size.fixed(150),
        .height = ui.Size.fixed(150),
    });
    try stack.addChild(stack_center.widget());

    // Top layer (smallest)
    const stack_top_container = try ui.Container.init(allocator);
    stack_top_container.layout = .{
        .type = .flex,
        .justify_content = .center,
        .align_items = .center,
    };
    const stack_top = try ui.Panel.init(allocator, 0, 0, 100, 100);
    stack_top.background_color = .{ .r = 0.7, .g = 0.5, .b = 0.35, .a = 0.8 };
    stack_top.border_color = .{ .r = 1.0, .g = 0.9, .b = 0.7, .a = 1.0 };
    stack_top.border_thickness = 3.0;
    try stack_top_container.addChildWithLayout(stack_top.widget(), .{
        .width = ui.Size.fixed(100),
        .height = ui.Size.fixed(100),
    });
    try stack.addChild(stack_top_container.widget());

    // === FOOTER ===
    const footer = try ui.Container.init(allocator);
    footer.layout = .{
        .type = .flex,
        .flex_direction = .row,
        .justify_content = .space_around,
        .align_items = .center,
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(60),
        .padding = ui.Spacing.all(15),
        .gap = 20,
    };
    footer.background_color = .{ .r = 0.2, .g = 0.15, .b = 0.12, .a = 1.0 };
    footer.border_color = .{ .r = 0.5, .g = 0.38, .b = 0.28, .a = 1.0 };
    footer.border_thickness = 2.0;
    try root.addChildWithLayout(footer.widget(), .{
        .width = ui.Size.fill(1),
        .height = ui.Size.fixed(60),
    });

    const footer_labels = [_][]const u8{ "Flex: ✓", "Grid: ✓", "Stack: ✓", "Responsive: ✓" };
    for (footer_labels) |label_text| {
        const label = try ui.Label.init(allocator, 0, 0, 150, 30, label_text);
        label.text_color = .{ .r = 0.8, .g = 0.75, .b = 0.65, .a = 1.0 };
        try footer.addChildWithLayout(label.widget(), .{
            .width = ui.Size.fixed(150),
            .height = ui.Size.fixed(30),
        });
    }

    ui_context.layout(@floatFromInt(window_size.width), @floatFromInt(window_size.height));

    std.debug.print("🎨 Layout system demo running!\n", .{});
    std.debug.print("Features demonstrated:\n", .{});
    std.debug.print("  - Flexbox with justify-content & align-items\n", .{});
    std.debug.print("  - Auto-sizing grid layouts\n", .{});
    std.debug.print("  - Centered content\n", .{});
    std.debug.print("  - Stack (overlapping) layouts\n", .{});
    std.debug.print("  - Flex grow/shrink\n", .{});
    std.debug.print("  - Gap & padding controls\n", .{});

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
        renderer.clear(.{ .r = 0.05, .g = 0.04, .b = 0.03, .a = 1.0 });
        ui_context.render(ui.rendererToWidget(renderer));
        try renderer.endFrame();

        frame_count += 1;
        if (current_time - last_time >= 1.0) {
            frame_count = 0;
            last_time = current_time;
        }

        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    std.debug.print("✨ Layout demo complete!\n", .{});
}
