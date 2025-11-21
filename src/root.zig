//! Coffee UI - A retained mode widget tree UI library for Zig
//!
//! This is the main entry point for the library. It exports all public APIs
//! that consumers can use to build cross-platform GUI applications.

const std = @import("std");

/// Platform abstraction layer for window management and events
pub const platform = @import("platform.zig");

test {
    std.testing.refAllDecls(@This());
}
