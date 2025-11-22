//! Label widget - displays text (placeholder until text rendering is implemented)

const std = @import("std");
const widget_mod = @import("widget.zig");
const Widget = widget_mod.Widget;
const WidgetBase = widget_mod.WidgetBase;
const Rect = widget_mod.Rect;
const Color = widget_mod.Color;
const Renderer = widget_mod.Renderer;
const Event = widget_mod.Event;

pub const Label = struct {
    base: WidgetBase,
    text: []const u8,
    text_color: Color,
    bg_color: ?Color = null, // Optional background

    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator, x: f32, y: f32, width: f32, height: f32, text: []const u8) !*Label {
        const self = try allocator.create(Label);
        self.* = .{
            .base = WidgetBase.init(x, y, width, height),
            .text = text,
            .text_color = Color{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 },
            .allocator = allocator,
        };
        return self;
    }

    pub fn widget(self: *Label) Widget {
        return .{
            .ptr = self,
            .vtable = &.{
                .deinit = deinitImpl,
                .layout = layoutImpl,
                .handleEvent = handleEventImpl,
                .render = renderImpl,
                .getBounds = getBoundsImpl,
            },
        };
    }

    fn deinitImpl(ptr: *anyopaque) void {
        const self: *Label = @ptrCast(@alignCast(ptr));
        self.allocator.destroy(self);
    }

    fn layoutImpl(ptr: *anyopaque, available: Rect) void {
        const self: *Label = @ptrCast(@alignCast(ptr));
        self.base.bounds = available;
    }

    fn handleEventImpl(ptr: *anyopaque, event: Event) bool {
        _ = ptr;
        _ = event;
        // Labels don't handle events
        return false;
    }

    fn renderImpl(ptr: *anyopaque, renderer: Renderer) void {
        const self: *Label = @ptrCast(@alignCast(ptr));
        if (!self.base.visible) return;

        // Draw background if specified
        if (self.bg_color) |bg| {
            renderer.drawRect(self.base.bounds, bg);
        }

        // TODO: Draw text when text rendering is implemented
        // For now, just draw a colored rectangle to show the label area
        const placeholder_color = Color{ .r = 0.2, .g = 0.2, .b = 0.2, .a = 0.5 };
        renderer.drawRectOutline(self.base.bounds, placeholder_color, 1.0);

        _ = self.text;
        _ = self.text_color;
    }

    fn getBoundsImpl(ptr: *anyopaque) Rect {
        const self: *Label = @ptrCast(@alignCast(ptr));
        return self.base.bounds;
    }
};
