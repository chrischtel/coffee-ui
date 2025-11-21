const std = @import("std");
const coffee_ui = @import("coffee_ui");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Coffee UI Demo - Windows Backend\n", .{});
    std.debug.print("================================\n\n", .{});

    // Initialize the platform backend
    var backend = try coffee_ui.platform.init(allocator);
    defer backend.deinit();

    std.debug.print("Platform backend initialized successfully!\n", .{});

    // Create a window
    const window = try backend.createWindow(.{
        .title = "Coffee UI - Demo Window",
        .width = 800,
        .height = 600,
        .resizable = true,
        .visible = true,
    });
    defer window.deinit();

    std.debug.print("Window created successfully!\n", .{});
    std.debug.print("Running event loop... (close the window to exit)\n\n", .{});

    // Test clipboard
    try backend.setClipboardText("Hello from Coffee UI!");
    std.debug.print("Clipboard text set\n", .{});

    // Test high-precision timer
    const start = backend.getTime();
    std.debug.print("Start time: {d:.6}s\n", .{start});

    // Test cursor API
    window.setCursor(.hand);
    std.debug.print("Cursor set to hand\n\n", .{});

    // Simple event loop
    var running = true;
    var last_time = backend.getTime();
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
                },
                else => {},
            }
        }

        const current_time = backend.getTime();
        if (current_time - last_time >= 1.0) {
            std.debug.print("Time: {d:.2}s\n", .{current_time});
            last_time = current_time;
        }

        // Small sleep to prevent busy-waiting
        std.Thread.sleep(1 * std.time.ns_per_ms);
    }

    // Test clipboard read
    if (backend.getClipboardText(allocator)) |text| {
        defer allocator.free(text);
        std.debug.print("Clipboard contains: {s}\n", .{text});
    } else |_| {
        std.debug.print("Failed to read clipboard\n", .{});
    }

    std.debug.print("\nDemo completed successfully!\n", .{});
}
