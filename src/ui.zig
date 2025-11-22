//! UI module - retained-mode widget system
//! This provides a bridge between coffee_ui types and UI widgets

const std = @import("std");
const platform_backend = @import("platform/backend.zig");
const renderer_backend = @import("renderer/backend.zig");

// Re-export widget types
pub const widget = @import("ui/widget.zig");
pub const Widget = widget.Widget;
pub const WidgetBase = widget.WidgetBase;

// Re-export concrete widget implementations
pub const Panel = @import("ui/panel.zig").Panel;
pub const Button = @import("ui/button.zig").Button;
pub const Label = @import("ui/label.zig").Label;
pub const Container = @import("ui/container.zig").Container;

// Re-export layout system
pub const layout = @import("ui/layout.zig");
pub const Layout = layout.Layout;
pub const LayoutType = layout.LayoutType;
pub const FlexDirection = layout.FlexDirection;
pub const JustifyContent = layout.JustifyContent;
pub const AlignItems = layout.AlignItems;
pub const AlignSelf = layout.AlignSelf;
pub const FlexWrap = layout.FlexWrap;
pub const SizeMode = layout.SizeMode;
pub const Size = layout.Size;
pub const Spacing = layout.Spacing;
pub const Constraints = layout.Constraints;

// Re-export UI context
pub const UIContext = @import("ui/ui_context.zig").UIContext;

// Type aliases for convenience
pub const Renderer = renderer_backend.Renderer;
pub const PlatformEvent = platform_backend.Event;
pub const WidgetEvent = widget.Event;

// Adapter VTable for converting backend Renderer to widget Renderer
const RendererAdapter = struct {
    backend_renderer: Renderer,

    const vtable_instance = widget.Renderer.VTable{
        .deinit = deinitAdapter,
        .beginFrame = beginFrameAdapter,
        .endFrame = endFrameAdapter,
        .clear = clearAdapter,
        .drawRect = drawRectAdapter,
        .drawRectOutline = drawRectOutlineAdapter,
        .getSize = getSizeAdapter,
    };

    fn deinitAdapter(ptr: *anyopaque) void {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        _ = self;
        // Don't deinit the backend renderer, it's owned by main
    }

    fn beginFrameAdapter(ptr: *anyopaque) anyerror!void {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        return self.backend_renderer.beginFrame();
    }

    fn endFrameAdapter(ptr: *anyopaque) anyerror!void {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        return self.backend_renderer.endFrame();
    }

    fn clearAdapter(ptr: *anyopaque, color: widget.Color) void {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        self.backend_renderer.clear(.{ .r = color.r, .g = color.g, .b = color.b, .a = color.a });
    }

    fn drawRectAdapter(ptr: *anyopaque, rect: widget.Rect, color: widget.Color) void {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        self.backend_renderer.drawRect(.{ .x = rect.x, .y = rect.y, .width = rect.width, .height = rect.height }, .{ .r = color.r, .g = color.g, .b = color.b, .a = color.a });
    }

    fn drawRectOutlineAdapter(ptr: *anyopaque, rect: widget.Rect, color: widget.Color, thickness: f32) void {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        self.backend_renderer.drawRectOutline(.{ .x = rect.x, .y = rect.y, .width = rect.width, .height = rect.height }, .{ .r = color.r, .g = color.g, .b = color.b, .a = color.a }, thickness);
    }

    fn getSizeAdapter(ptr: *anyopaque) widget.Size {
        const self: *RendererAdapter = @ptrCast(@alignCast(ptr));
        const size = self.backend_renderer.getSize();
        return .{ .width = size.width, .height = size.height };
    }
};

// Thread-local adapter instance to avoid allocation
threadlocal var renderer_adapter: RendererAdapter = undefined;

// Helper to convert renderer.Renderer to widget.Renderer
pub fn rendererToWidget(renderer: Renderer) widget.Renderer {
    renderer_adapter = RendererAdapter{ .backend_renderer = renderer };
    return .{
        .ptr = &renderer_adapter,
        .vtable = &RendererAdapter.vtable_instance,
    };
}

// Helper to convert platform.Event to widget.Event
pub fn platformEventToWidget(event: PlatformEvent) ?WidgetEvent {
    return switch (event) {
        .mouse_move => |pos| widget.Event{ .mouse_move = .{ .x = pos.x, .y = pos.y } },
        .mouse_button_down => |btn| widget.Event{ .mouse_button = .{
            .button = switch (btn.button) {
                .left => .left,
                .right => .right,
                .middle => .middle,
            },
            .pressed = true,
        } },
        .mouse_button_up => |btn| widget.Event{ .mouse_button = .{
            .button = switch (btn.button) {
                .left => .left,
                .right => .right,
                .middle => .middle,
            },
            .pressed = false,
        } },
        else => null,
    };
}
