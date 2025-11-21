const std = @import("std");
const coffee_ui = @import("coffee_ui");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI Demo - Vulkan Renderer\n", .{});
    std.debug.print("=================================\n\n", .{});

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
    std.debug.print("Running event loop... (close the window to exit)\n\n", .{});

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
                },
                else => {},
            }
        }

        // Render frame with animated content
        const current_time = backend.getTime();
        const hue = @mod(@as(f32, @floatCast(current_time)), 6.0);
        const bg_color = hueToRgb(hue);

        renderer.beginFrame() catch |err| {
            std.debug.print("Failed to begin frame: {}\n", .{err});
            break;
        };

        // Clear with animated background color
        renderer.clear(bg_color);

        // Draw some animated rectangles
        const size = renderer.getSize();
        const time_f32 = @as(f32, @floatCast(current_time));

        // Bouncing rectangle
        const bounce_x = 50.0 + @abs(@sin(time_f32 * 2.0)) * (@as(f32, @floatFromInt(size.width)) - 150.0);
        const bounce_y = 50.0 + @abs(@cos(time_f32 * 1.5)) * (@as(f32, @floatFromInt(size.height)) - 150.0);
        renderer.drawRect(.{ .x = bounce_x, .y = bounce_y, .width = 100, .height = 100 }, .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 0.9 });

        // Rotating color rectangles
        const center_x = @as(f32, @floatFromInt(size.width)) / 2.0;
        const center_y = @as(f32, @floatFromInt(size.height)) / 2.0;
        const radius = 200.0;

        for (0..6) |i| {
            const angle = time_f32 + @as(f32, @floatFromInt(i)) * std.math.pi / 3.0;
            const x = center_x + @cos(angle) * radius - 40.0;
            const y = center_y + @sin(angle) * radius - 40.0;
            const rect_color = hueToRgb(@as(f32, @floatFromInt(i)));
            renderer.drawRect(.{ .x = x, .y = y, .width = 80, .height = 80 }, rect_color);
        }

        // Draw outline rectangle in center
        renderer.drawRectOutline(.{ .x = center_x - 100, .y = center_y - 100, .width = 200, .height = 200 }, .{ .r = 1.0, .g = 1.0, .b = 0.0, .a = 1.0 }, 3.0);

        renderer.endFrame() catch |err| {
            std.debug.print("Failed to end frame: {}\n", .{err});
            break;
        };

        frame_count += 1;
        if (current_time - last_time >= 1.0) {
            std.debug.print("Time: {d:.2}s | FPS: {} | BG: R={d:.2} G={d:.2} B={d:.2}\n", .{ current_time, frame_count, bg_color.r, bg_color.g, bg_color.b });
            frame_count = 0;
            last_time = current_time;
        }

        // Small sleep to prevent busy-waiting
        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    std.debug.print("\nDemo completed successfully!\n", .{});
}

// Helper function to convert hue (0-6) to RGB color
fn hueToRgb(hue: f32) coffee_ui.renderer.Color {
    const h = @mod(hue, 6.0);
    const x = 1.0 - @abs(@mod(h, 2.0) - 1.0);

    var r: f32 = 0;
    var g: f32 = 0;
    var b: f32 = 0;

    if (h < 1.0) {
        r = 1.0;
        g = x;
    } else if (h < 2.0) {
        r = x;
        g = 1.0;
    } else if (h < 3.0) {
        g = 1.0;
        b = x;
    } else if (h < 4.0) {
        g = x;
        b = 1.0;
    } else if (h < 5.0) {
        r = x;
        b = 1.0;
    } else {
        r = 1.0;
        b = x;
    }

    return .{ .r = r, .g = g, .b = b, .a = 1.0 };
}
