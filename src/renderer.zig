//! Rendering abstraction layer

const std = @import("std");
const builtin = @import("builtin");

pub const backend = @import("renderer/backend.zig");

// Re-export common types
pub const Renderer = backend.Renderer;
pub const Color = backend.Color;
pub const Point = backend.Point;
pub const Rect = backend.Rect;
pub const Texture = backend.Texture;

/// Initialize the rendering backend with Vulkan
pub fn init(allocator: std.mem.Allocator, window_handle: *anyopaque, width: u32, height: u32) !Renderer {
    const VulkanRenderer = @import("renderer/vulkan.zig").VulkanRenderer;
    const vk_renderer = try VulkanRenderer.init(allocator, window_handle, width, height);
    return vk_renderer.renderer_interface;
}
