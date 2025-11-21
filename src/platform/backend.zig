//! Platform backend interface
//! This defines the abstract interface that all platform backends must implement

const std = @import("std");

/// Window creation options
pub const WindowOptions = struct {
    title: []const u8 = "Coffee UI Window",
    width: u32 = 800,
    height: u32 = 600,
    resizable: bool = true,
    visible: bool = true,
};

/// Event types that can be received from the platform
pub const Event = union(enum) {
    quit,
    window_close,
    window_resize: struct {
        width: u32,
        height: u32,
    },
    window_focus: bool,
    key_down: struct {
        key: Key,
        modifiers: Modifiers,
    },
    key_up: struct {
        key: Key,
        modifiers: Modifiers,
    },
    mouse_move: struct {
        x: i32,
        y: i32,
    },
    mouse_button_down: struct {
        button: MouseButton,
        x: i32,
        y: i32,
    },
    mouse_button_up: struct {
        button: MouseButton,
        x: i32,
        y: i32,
    },
    mouse_wheel: struct {
        delta: f32,
    },
};

/// Keyboard key codes
pub const Key = enum {
    unknown,
    a,
    b,
    c,
    d,
    e,
    f,
    g,
    h,
    i,
    j,
    k,
    l,
    m,
    n,
    o,
    p,
    q,
    r,
    s,
    t,
    u,
    v,
    w,
    x,
    y,
    z,
    num_0,
    num_1,
    num_2,
    num_3,
    num_4,
    num_5,
    num_6,
    num_7,
    num_8,
    num_9,
    escape,
    enter,
    tab,
    backspace,
    space,
    left,
    right,
    up,
    down,
    left_shift,
    right_shift,
    left_ctrl,
    right_ctrl,
    left_alt,
    right_alt,
};

/// Keyboard modifiers
pub const Modifiers = packed struct {
    shift: bool = false,
    ctrl: bool = false,
    alt: bool = false,
    super: bool = false,
};

/// Mouse buttons
pub const MouseButton = enum {
    left,
    right,
    middle,
};

/// Cursor types
pub const CursorType = enum {
    arrow,
    ibeam,
    crosshair,
    hand,
    resize_ew, // East-West resize
    resize_ns, // North-South resize
    resize_nwse, // Northwest-Southeast resize
    resize_nesw, // Northeast-Southwest resize
    resize_all,
    not_allowed,
    wait,
    hidden,
};

/// Timer callback function type
pub const TimerCallback = *const fn (user_data: ?*anyopaque) void;

/// Abstract platform backend interface
pub const Backend = struct {
    ptr: *anyopaque,
    vtable: *const VTable,

    pub const VTable = struct {
        deinit: *const fn (ptr: *anyopaque) void,
        poll_events: *const fn (ptr: *anyopaque, event: *Event) ?void,
        create_window: *const fn (ptr: *anyopaque, options: WindowOptions) anyerror!Window,
        get_time: *const fn (ptr: *anyopaque) f64,
        get_clipboard_text: *const fn (ptr: *anyopaque, allocator: std.mem.Allocator) anyerror![]const u8,
        set_clipboard_text: *const fn (ptr: *anyopaque, text: []const u8) anyerror!void,
        set_timer: *const fn (ptr: *anyopaque, interval_ms: u32, callback: TimerCallback, user_data: ?*anyopaque) anyerror!u32,
        cancel_timer: *const fn (ptr: *anyopaque, timer_id: u32) void,
    };

    pub fn deinit(self: Backend) void {
        self.vtable.deinit(self.ptr);
    }

    pub fn pollEvents(self: Backend, event: *Event) ?void {
        return self.vtable.poll_events(self.ptr, event);
    }

    pub fn createWindow(self: Backend, options: WindowOptions) !Window {
        return self.vtable.create_window(self.ptr, options);
    }

    /// Get high precision time in seconds since backend initialization
    pub fn getTime(self: Backend) f64 {
        return self.vtable.get_time(self.ptr);
    }

    /// Get clipboard text (caller owns returned memory)
    pub fn getClipboardText(self: Backend, allocator: std.mem.Allocator) ![]const u8 {
        return self.vtable.get_clipboard_text(self.ptr, allocator);
    }

    /// Set clipboard text
    pub fn setClipboardText(self: Backend, text: []const u8) !void {
        return self.vtable.set_clipboard_text(self.ptr, text);
    }

    /// Set a timer that fires after interval_ms milliseconds
    /// Returns a timer ID that can be used to cancel the timer
    pub fn setTimer(self: Backend, interval_ms: u32, callback: TimerCallback, user_data: ?*anyopaque) !u32 {
        return self.vtable.set_timer(self.ptr, interval_ms, callback, user_data);
    }

    /// Cancel a timer by its ID
    pub fn cancelTimer(self: Backend, timer_id: u32) void {
        self.vtable.cancel_timer(self.ptr, timer_id);
    }
};

/// Size type for window dimensions
pub const Size = struct {
    width: u32,
    height: u32,
};

/// Window handle
pub const Window = struct {
    ptr: *anyopaque,
    vtable: *const WindowVTable,

    pub const WindowVTable = struct {
        deinit: *const fn (ptr: *anyopaque) void,
        show: *const fn (ptr: *anyopaque) void,
        hide: *const fn (ptr: *anyopaque) void,
        set_title: *const fn (ptr: *anyopaque, title: []const u8) void,
        get_size: *const fn (ptr: *anyopaque) Size,
        set_cursor: *const fn (ptr: *anyopaque, cursor: CursorType) void,
        focus: *const fn (ptr: *anyopaque) void,
        get_native_handle: *const fn (ptr: *anyopaque) *anyopaque,
    };

    pub fn deinit(self: Window) void {
        self.vtable.deinit(self.ptr);
    }

    pub fn show(self: Window) void {
        self.vtable.show(self.ptr);
    }

    pub fn hide(self: Window) void {
        self.vtable.hide(self.ptr);
    }

    pub fn setTitle(self: Window, title: []const u8) void {
        self.vtable.set_title(self.ptr, title);
    }

    pub fn getSize(self: Window) Size {
        return self.vtable.get_size(self.ptr);
    }

    /// Set the cursor type for this window
    pub fn setCursor(self: Window, cursor: CursorType) void {
        self.vtable.set_cursor(self.ptr, cursor);
    }

    /// Request focus for this window
    pub fn focus(self: Window) void {
        self.vtable.focus(self.ptr);
    }

    /// Get the native window handle (HWND on Windows, Window on X11, etc.)
    pub fn getNativeHandle(self: Window) *anyopaque {
        return self.vtable.get_native_handle(self.ptr);
    }
};
