//! Base widget abstraction for the UI system
//! All widgets implement this interface for layout, events, and rendering

const std = @import("std");

// Forward declare types that will be provided by the application
// This breaks the circular dependency with coffee_ui module

pub const Rect = struct {
    x: f32,
    y: f32,
    width: f32,
    height: f32,
};

pub const Color = struct {
    r: f32,
    g: f32,
    b: f32,
    a: f32,
};

pub const Renderer = struct {
    ptr: *anyopaque,
    vtable: *const VTable,

    pub const VTable = struct {
        deinit: *const fn (ptr: *anyopaque) void,
        beginFrame: *const fn (ptr: *anyopaque) anyerror!void,
        endFrame: *const fn (ptr: *anyopaque) anyerror!void,
        clear: *const fn (ptr: *anyopaque, color: Color) void,
        drawRect: *const fn (ptr: *anyopaque, rect: Rect, color: Color) void,
        drawRectOutline: *const fn (ptr: *anyopaque, rect: Rect, color: Color, thickness: f32) void,
        getSize: *const fn (ptr: *anyopaque) Size,
    };

    pub fn drawRect(self: Renderer, rect: Rect, color: Color) void {
        self.vtable.drawRect(self.ptr, rect, color);
    }

    pub fn drawRectOutline(self: Renderer, rect: Rect, color: Color, thickness: f32) void {
        self.vtable.drawRectOutline(self.ptr, rect, color, thickness);
    }
};

pub const Size = struct {
    width: u32,
    height: u32,
};

pub const MouseButton = enum {
    left,
    right,
    middle,
};

pub const Event = union(enum) {
    mouse_move: struct { x: i32, y: i32 },
    mouse_button: struct { button: MouseButton, pressed: bool },
    key: struct { code: u32, pressed: bool },
};

/// Base widget - all UI elements inherit from this
pub const Widget = struct {
    ptr: *anyopaque,
    vtable: *const VTable,

    pub const VTable = struct {
        deinit: *const fn (ptr: *anyopaque) void,
        layout: *const fn (ptr: *anyopaque, available: Rect) void,
        handleEvent: *const fn (ptr: *anyopaque, event: Event) bool,
        render: *const fn (ptr: *anyopaque, renderer: Renderer) void,
        getBounds: *const fn (ptr: *anyopaque) Rect,
    };

    pub fn deinit(self: Widget) void {
        self.vtable.deinit(self.ptr);
    }

    pub fn layout(self: Widget, available: Rect) void {
        self.vtable.layout(self.ptr, available);
    }

    pub fn handleEvent(self: Widget, event: Event) bool {
        return self.vtable.handleEvent(self.ptr, event);
    }

    pub fn render(self: Widget, renderer: Renderer) void {
        self.vtable.render(self.ptr, renderer);
    }

    pub fn getBounds(self: Widget) Rect {
        return self.vtable.getBounds(self.ptr);
    }
};

/// Common data that all widgets share
pub const WidgetBase = struct {
    bounds: Rect,
    visible: bool = true,
    enabled: bool = true,

    pub fn init(x: f32, y: f32, width: f32, height: f32) WidgetBase {
        return .{
            .bounds = .{ .x = x, .y = y, .width = width, .height = height },
        };
    }

    pub fn contains(self: *const WidgetBase, x: f32, y: f32) bool {
        return x >= self.bounds.x and x <= self.bounds.x + self.bounds.width and
            y >= self.bounds.y and y <= self.bounds.y + self.bounds.height;
    }
};
