//! Rendering backend interface
//! Abstract interface for GPU-accelerated 2D rendering

const std = @import("std");

/// Color represented as RGBA with values 0.0-1.0
pub const Color = struct {
    r: f32,
    g: f32,
    b: f32,
    a: f32,

    pub fn fromRgba(r: u8, g: u8, b: u8, a: u8) Color {
        return .{
            .r = @as(f32, @floatFromInt(r)) / 255.0,
            .g = @as(f32, @floatFromInt(g)) / 255.0,
            .b = @as(f32, @floatFromInt(b)) / 255.0,
            .a = @as(f32, @floatFromInt(a)) / 255.0,
        };
    }

    pub fn fromRgb(r: u8, g: u8, b: u8) Color {
        return fromRgba(r, g, b, 255);
    }
};

/// 2D Point
pub const Point = struct {
    x: f32,
    y: f32,
};

/// 2D Rectangle
pub const Rect = struct {
    x: f32,
    y: f32,
    width: f32,
    height: f32,
};

/// Size structure
pub const Size = struct {
    width: u32,
    height: u32,
};

/// Texture handle
pub const Texture = struct {
    ptr: *anyopaque,
    vtable: *const TextureVTable,

    pub const TextureVTable = struct {
        deinit: *const fn (ptr: *anyopaque) void,
        getSize: *const fn (ptr: *anyopaque) Size,
    };

    pub fn deinit(self: Texture) void {
        self.vtable.deinit(self.ptr);
    }

    pub fn getSize(self: Texture) Size {
        return self.vtable.getSize(self.ptr);
    }
};

/// Rendering backend interface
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
        createTexture: *const fn (ptr: *anyopaque, width: u32, height: u32, data: []const u8) anyerror!Texture,
        drawTexture: *const fn (ptr: *anyopaque, texture: Texture, dest: Rect) void,
        getSize: *const fn (ptr: *anyopaque) Size,
        resize: *const fn (ptr: *anyopaque, width: u32, height: u32) anyerror!void,
    };

    pub fn deinit(self: Renderer) void {
        self.vtable.deinit(self.ptr);
    }

    /// Begin a new frame
    pub fn beginFrame(self: Renderer) !void {
        return self.vtable.beginFrame(self.ptr);
    }

    /// End the current frame and present
    pub fn endFrame(self: Renderer) !void {
        return self.vtable.endFrame(self.ptr);
    }

    /// Clear the screen with a color
    pub fn clear(self: Renderer, color: Color) void {
        self.vtable.clear(self.ptr, color);
    }

    /// Draw a filled rectangle
    pub fn drawRect(self: Renderer, rect: Rect, color: Color) void {
        self.vtable.drawRect(self.ptr, rect, color);
    }

    /// Draw a rectangle outline
    pub fn drawRectOutline(self: Renderer, rect: Rect, color: Color, thickness: f32) void {
        self.vtable.drawRectOutline(self.ptr, rect, color, thickness);
    }

    /// Create a texture from RGBA data
    pub fn createTexture(self: Renderer, width: u32, height: u32, data: []const u8) !Texture {
        return self.vtable.createTexture(self.ptr, width, height, data);
    }

    /// Draw a texture to the screen
    pub fn drawTexture(self: Renderer, texture: Texture, dest: Rect) void {
        self.vtable.drawTexture(self.ptr, texture, dest);
    }

    /// Get the current render target size
    pub fn getSize(self: Renderer) Size {
        return self.vtable.getSize(self.ptr);
    }

    /// Resize the render target
    pub fn resize(self: Renderer, width: u32, height: u32) !void {
        return self.vtable.resize(self.ptr, width, height);
    }
};
