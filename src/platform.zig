//! Platform abstraction layer
//! This module provides cross-platform window and event management

const std = @import("std");
const builtin = @import("builtin");

pub const backend = @import("platform/backend.zig");

// Re-export common types
pub const Backend = backend.Backend;
pub const Window = backend.Window;
pub const WindowOptions = backend.WindowOptions;
pub const Event = backend.Event;
pub const Key = backend.Key;
pub const Modifiers = backend.Modifiers;
pub const MouseButton = backend.MouseButton;
pub const Size = backend.Size;
pub const CursorType = backend.CursorType;
pub const TimerCallback = backend.TimerCallback;

/// Initialize the platform backend for the current OS
pub fn init(allocator: std.mem.Allocator) !Backend {
    return switch (builtin.os.tag) {
        .windows => @import("platform/windows.zig").init(allocator),
        // Future platform support:
        // .linux => @import("platform/x11.zig").init(allocator),
        // .macos => @import("platform/macos.zig").init(allocator),
        // .wasi, .emscripten => @import("platform/wasm.zig").init(allocator),
        else => error.UnsupportedPlatform,
    };
}
