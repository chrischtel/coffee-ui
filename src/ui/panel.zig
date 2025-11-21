//! Panel widget - a simple container with background color

const std = @import("std");
const widget_mod = @import("widget.zig");
const Widget = widget_mod.Widget;
const WidgetBase = widget_mod.WidgetBase;
const Rect = widget_mod.Rect;
const Color = widget_mod.Color;
const Renderer = widget_mod.Renderer;
const Event = widget_mod.Event;

pub const Panel = struct {
    base: WidgetBase,
    background_color: Color,
    border_color: ?Color = null,
    border_thickness: f32 = 0,
    children: std.ArrayList(Widget),
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator, x: f32, y: f32, width: f32, height: f32) !*Panel {
        const self = try allocator.create(Panel);
        self.* = .{
            .base = WidgetBase.init(x, y, width, height),
            .background_color = .{ .r = 0.2, .g = 0.2, .b = 0.2, .a = 1.0 }, // Default gray
            .children = std.ArrayList(Widget).empty,
            .allocator = allocator,
        };
        return self;
    }

    pub fn widget(self: *Panel) Widget {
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

    pub fn addChild(self: *Panel, child: Widget) !void {
        try self.children.append(self.allocator, child);
    }

    fn deinitImpl(ptr: *anyopaque) void {
        const self: *Panel = @ptrCast(@alignCast(ptr));
        for (self.children.items) |child| {
            child.deinit();
        }
        self.children.deinit(self.allocator);
        self.allocator.destroy(self);
    }

    fn layoutImpl(ptr: *anyopaque, available: Rect) void {
        const self: *Panel = @ptrCast(@alignCast(ptr));
        self.base.bounds = available;

        // Layout children (simple: each child gets the full panel area for now)
        for (self.children.items) |child| {
            child.layout(self.base.bounds);
        }
    }

    fn handleEventImpl(ptr: *anyopaque, event: Event) bool {
        const self: *Panel = @ptrCast(@alignCast(ptr));
        if (!self.base.visible or !self.base.enabled) return false;

        // Children handle events first (reverse order for top-to-bottom)
        var i = self.children.items.len;
        while (i > 0) {
            i -= 1;
            if (self.children.items[i].handleEvent(event)) {
                return true;
            }
        }

        return false;
    }

    fn renderImpl(ptr: *anyopaque, renderer: Renderer) void {
        const self: *Panel = @ptrCast(@alignCast(ptr));
        if (!self.base.visible) return;

        // Draw background
        renderer.drawRect(self.base.bounds, self.background_color);

        // Draw border if specified
        if (self.border_color) |border| {
            renderer.drawRectOutline(self.base.bounds, border, self.border_thickness);
        }

        // Render children
        for (self.children.items) |child| {
            child.render(renderer);
        }
    }

    fn getBoundsImpl(ptr: *anyopaque) Rect {
        const self: *Panel = @ptrCast(@alignCast(ptr));
        return self.base.bounds;
    }
};
