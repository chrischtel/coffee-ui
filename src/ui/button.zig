//! Button widget - interactive button with hover and click states

const std = @import("std");
const widget_mod = @import("widget.zig");
const Widget = widget_mod.Widget;
const WidgetBase = widget_mod.WidgetBase;
const Rect = widget_mod.Rect;
const Color = widget_mod.Color;
const Renderer = widget_mod.Renderer;
const Event = widget_mod.Event;

pub const Button = struct {
    base: WidgetBase,
    label: []const u8,
    normal_color: Color,
    hover_color: Color,
    pressed_color: Color,
    text_color: Color,

    // State
    is_hovered: bool = false,
    is_pressed: bool = false,

    // Callback
    on_click: ?*const fn (*Button) void = null,

    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator, x: f32, y: f32, width: f32, height: f32, label: []const u8) !*Button {
        const self = try allocator.create(Button);
        self.* = .{
            .base = WidgetBase.init(x, y, width, height),
            .label = label,
            .normal_color = Color{ .r = 0.3, .g = 0.3, .b = 0.8, .a = 1.0 },
            .hover_color = Color{ .r = 0.4, .g = 0.4, .b = 0.9, .a = 1.0 },
            .pressed_color = Color{ .r = 0.2, .g = 0.2, .b = 0.7, .a = 1.0 },
            .text_color = Color{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 },
            .allocator = allocator,
        };
        return self;
    }

    pub fn widget(self: *Button) Widget {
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

    pub fn setOnClick(self: *Button, callback: *const fn (*Button) void) void {
        self.on_click = callback;
    }

    fn deinitImpl(ptr: *anyopaque) void {
        const self: *Button = @ptrCast(@alignCast(ptr));
        self.allocator.destroy(self);
    }

    fn layoutImpl(ptr: *anyopaque, available: Rect) void {
        _ = ptr;
        _ = available;
        // For now, buttons keep their specified size
        // In a real layout system, this would respect constraints
    }

    fn handleEventImpl(ptr: *anyopaque, event: Event) bool {
        const self: *Button = @ptrCast(@alignCast(ptr));
        if (!self.base.visible or !self.base.enabled) return false;

        switch (event) {
            .mouse_move => |pos| {
                const was_hovered = self.is_hovered;
                self.is_hovered = self.base.contains(@floatFromInt(pos.x), @floatFromInt(pos.y));
                return self.is_hovered != was_hovered;
            },
            .mouse_button => |btn| {
                if (self.is_hovered) {
                    if (btn.button == .left) {
                        if (btn.pressed) {
                            self.is_pressed = true;
                        } else if (self.is_pressed) {
                            self.is_pressed = false;
                            // Click!
                            if (self.on_click) |callback| {
                                callback(self);
                            }
                        }
                        return true;
                    }
                } else if (!btn.pressed) {
                    self.is_pressed = false;
                }
            },
            else => {},
        }

        return false;
    }

    fn renderImpl(ptr: *anyopaque, renderer: Renderer) void {
        const self: *Button = @ptrCast(@alignCast(ptr));
        if (!self.base.visible) return;

        // Choose color based on state
        const bg_color = if (self.is_pressed)
            self.pressed_color
        else if (self.is_hovered)
            self.hover_color
        else
            self.normal_color;

        // Draw button background
        renderer.drawRect(self.base.bounds, bg_color);

        // Draw border
        const border_color = if (self.is_hovered)
            Color{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 0.8 }
        else
            Color{ .r = 0.0, .g = 0.0, .b = 0.0, .a = 0.5 };

        renderer.drawRectOutline(self.base.bounds, border_color, 2.0);

        // TODO: Draw text label (will need text rendering system)
        // For now, we can just show the button shape
        _ = self.label;
        _ = self.text_color;
    }

    fn getBoundsImpl(ptr: *anyopaque) Rect {
        const self: *Button = @ptrCast(@alignCast(ptr));
        return self.base.bounds;
    }
};
