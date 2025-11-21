//! UI Context - manages widget tree, event routing, and frame updates

const std = @import("std");
const widget_mod = @import("widget.zig");
const Widget = widget_mod.Widget;
const Event = widget_mod.Event;
const Renderer = widget_mod.Renderer;

pub const UIContext = struct {
    root_widget: ?Widget = null,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) UIContext {
        return .{
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *UIContext) void {
        if (self.root_widget) |root| {
            root.deinit();
        }
    }

    pub fn setRoot(self: *UIContext, root: Widget) void {
        if (self.root_widget) |old_root| {
            old_root.deinit();
        }
        self.root_widget = root;
    }

    pub fn handleEvent(self: *UIContext, event: Event) bool {
        if (self.root_widget) |root| {
            return root.handleEvent(event);
        }
        return false;
    }

    pub fn layout(self: *UIContext, width: f32, height: f32) void {
        if (self.root_widget) |root| {
            const available = widget_mod.Rect{
                .x = 0,
                .y = 0,
                .width = width,
                .height = height,
            };
            root.layout(available);
        }
    }

    pub fn render(self: *UIContext, renderer: Renderer) void {
        if (self.root_widget) |root| {
            root.render(renderer);
        }
    }
};
