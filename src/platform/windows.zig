//! Windows platform backend implementation using Win32 API

const std = @import("std");
const backend = @import("backend.zig");

const windows = std.os.windows;

// Type aliases
const HWND = windows.HWND;
const HINSTANCE = windows.HINSTANCE;
const HMENU = windows.HMENU;
const LPVOID = windows.LPVOID;
const WPARAM = windows.WPARAM;
const LPARAM = windows.LPARAM;
const LRESULT = windows.LRESULT;
const UINT = windows.UINT;
const DWORD = windows.DWORD;
const BOOL = windows.BOOL;
const ATOM = u16;
const HCURSOR = windows.HCURSOR;
const HANDLE = windows.HANDLE;
const UINT_PTR = usize;

// Structures
const POINT = extern struct {
    x: i32,
    y: i32,
};

const RECT = extern struct {
    left: i32,
    top: i32,
    right: i32,
    bottom: i32,
};

const MSG = extern struct {
    hWnd: ?HWND,
    message: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
    time: DWORD,
    pt: POINT,
    lPrivate: DWORD,
};

const WNDCLASSEXW = extern struct {
    cbSize: UINT,
    style: UINT,
    lpfnWndProc: *const fn (HWND, UINT, WPARAM, LPARAM) callconv(.winapi) LRESULT,
    cbClsExtra: i32,
    cbWndExtra: i32,
    hInstance: HINSTANCE,
    hIcon: ?windows.HICON,
    hCursor: ?windows.HCURSOR,
    hbrBackground: ?windows.HBRUSH,
    lpszMenuName: ?[*:0]const u16,
    lpszClassName: [*:0]const u16,
    hIconSm: ?windows.HICON,
};

// Win32 API declarations
const user32 = struct {
    extern "user32" fn RegisterClassExW(*const WNDCLASSEXW) callconv(.winapi) ATOM;
    extern "user32" fn CreateWindowExW(
        dwExStyle: DWORD,
        lpClassName: [*:0]const u16,
        lpWindowName: [*:0]const u16,
        dwStyle: DWORD,
        X: i32,
        Y: i32,
        nWidth: i32,
        nHeight: i32,
        hWndParent: ?HWND,
        hMenu: ?HMENU,
        hInstance: HINSTANCE,
        lpParam: ?LPVOID,
    ) callconv(.winapi) ?HWND;
    extern "user32" fn DefWindowProcW(HWND, UINT, WPARAM, LPARAM) callconv(.winapi) LRESULT;
    extern "user32" fn PostQuitMessage(nExitCode: i32) callconv(.winapi) void;
    extern "user32" fn PeekMessageW(lpMsg: *MSG, hWnd: ?HWND, wMsgFilterMin: UINT, wMsgFilterMax: UINT, wRemoveMsg: UINT) callconv(.winapi) BOOL;
    extern "user32" fn TranslateMessage(lpMsg: *const MSG) callconv(.winapi) BOOL;
    extern "user32" fn DispatchMessageW(lpMsg: *const MSG) callconv(.winapi) LRESULT;
    extern "user32" fn ShowWindow(hWnd: HWND, nCmdShow: i32) callconv(.winapi) BOOL;
    extern "user32" fn UpdateWindow(hWnd: HWND) callconv(.winapi) BOOL;
    extern "user32" fn DestroyWindow(hWnd: HWND) callconv(.winapi) BOOL;
    extern "user32" fn SetWindowTextW(hWnd: HWND, lpString: [*:0]const u16) callconv(.winapi) BOOL;
    extern "user32" fn GetClientRect(hWnd: HWND, lpRect: *RECT) callconv(.winapi) BOOL;
    extern "user32" fn SetCursor(hCursor: ?HCURSOR) callconv(.winapi) ?HCURSOR;
    extern "user32" fn LoadCursorW(hInstance: ?HINSTANCE, lpCursorName: LPVOID) callconv(.winapi) ?HCURSOR;
    extern "user32" fn SetForegroundWindow(hWnd: HWND) callconv(.winapi) BOOL;
    extern "user32" fn SetFocus(hWnd: HWND) callconv(.winapi) ?HWND;
    extern "user32" fn OpenClipboard(hWndNewOwner: ?HWND) callconv(.winapi) BOOL;
    extern "user32" fn CloseClipboard() callconv(.winapi) BOOL;
    extern "user32" fn EmptyClipboard() callconv(.winapi) BOOL;
    extern "user32" fn SetClipboardData(uFormat: UINT, hMem: HANDLE) callconv(.winapi) ?HANDLE;
    extern "user32" fn GetClipboardData(uFormat: UINT) callconv(.winapi) ?HANDLE;
    extern "user32" fn SetTimer(hWnd: ?HWND, nIDEvent: UINT_PTR, uElapse: UINT, lpTimerFunc: ?*anyopaque) callconv(.winapi) UINT_PTR;
    extern "user32" fn KillTimer(hWnd: ?HWND, uIDEvent: UINT_PTR) callconv(.winapi) BOOL;
};

pub const kernel32 = struct {
    pub extern "kernel32" fn GetModuleHandleW(lpModuleName: ?[*:0]const u16) callconv(.winapi) ?HINSTANCE;
    pub extern "kernel32" fn QueryPerformanceCounter(lpPerformanceCount: *i64) callconv(.winapi) BOOL;
    pub extern "kernel32" fn QueryPerformanceFrequency(lpFrequency: *i64) callconv(.winapi) BOOL;
    pub extern "kernel32" fn GlobalAlloc(uFlags: UINT, dwBytes: usize) callconv(.winapi) ?HANDLE;
    pub extern "kernel32" fn GlobalLock(hMem: HANDLE) callconv(.winapi) ?LPVOID;
    pub extern "kernel32" fn GlobalUnlock(hMem: HANDLE) callconv(.winapi) BOOL;
    pub extern "kernel32" fn GlobalSize(hMem: HANDLE) callconv(.winapi) usize;
};

// Constants
const WS_OVERLAPPEDWINDOW: DWORD = 0x00CF0000;
const WS_VISIBLE: DWORD = 0x10000000;
const CW_USEDEFAULT: i32 = @bitCast(@as(u32, 0x80000000));
const SW_SHOW: i32 = 5;
const SW_HIDE: i32 = 0;
const PM_REMOVE: UINT = 0x0001;
const WM_QUIT: UINT = 0x0012;
const WM_DESTROY: UINT = 0x0002;
const WM_CLOSE: UINT = 0x0010;
const WM_SIZE: UINT = 0x0005;
const WM_SETFOCUS: UINT = 0x0007;
const WM_KILLFOCUS: UINT = 0x0008;
const WM_KEYDOWN: UINT = 0x0100;
const WM_KEYUP: UINT = 0x0101;
const WM_MOUSEMOVE: UINT = 0x0200;
const WM_LBUTTONDOWN: UINT = 0x0201;
const WM_LBUTTONUP: UINT = 0x0202;
const WM_RBUTTONDOWN: UINT = 0x0204;
const WM_RBUTTONUP: UINT = 0x0205;
const WM_MBUTTONDOWN: UINT = 0x0207;
const WM_MBUTTONUP: UINT = 0x0208;
const WM_MOUSEWHEEL: UINT = 0x020A;

const CS_HREDRAW: UINT = 0x0002;
const CS_VREDRAW: UINT = 0x0001;
const CS_OWNDC: UINT = 0x0020;

// Cursor constants
const IDC_ARROW: LPVOID = @ptrFromInt(32512);
const IDC_IBEAM: LPVOID = @ptrFromInt(32513);
const IDC_WAIT: LPVOID = @ptrFromInt(32514);
const IDC_CROSS: LPVOID = @ptrFromInt(32515);
const IDC_SIZEWE: LPVOID = @ptrFromInt(32644);
const IDC_SIZENS: LPVOID = @ptrFromInt(32645);
const IDC_SIZEALL: LPVOID = @ptrFromInt(32646);
const IDC_NO: LPVOID = @ptrFromInt(32648);
const IDC_HAND: LPVOID = @ptrFromInt(32649);
const IDC_SIZENWSE: LPVOID = @ptrFromInt(32642);
const IDC_SIZENESW: LPVOID = @ptrFromInt(32643);

// Clipboard format
const CF_UNICODETEXT: UINT = 13;

// Memory flags
const GMEM_MOVEABLE: UINT = 0x0002;

/// Windows backend state
pub const WindowsBackend = struct {
    allocator: std.mem.Allocator,
    hinstance: HINSTANCE,
    class_registered: bool = false,
    event_queue: std.ArrayList(backend.Event),
    perf_frequency: i64,
    start_time: i64,
    next_timer_id: u32 = 1,

    const CLASS_NAME = std.unicode.utf8ToUtf16LeStringLiteral("CoffeeUIWindow");

    pub fn init(allocator: std.mem.Allocator) !*WindowsBackend {
        const self = try allocator.create(WindowsBackend);
        errdefer allocator.destroy(self);

        const hinstance = kernel32.GetModuleHandleW(null) orelse return error.GetModuleHandleFailed;

        // Initialize high-resolution timer
        var perf_frequency: i64 = 0;
        var start_time: i64 = 0;
        _ = kernel32.QueryPerformanceFrequency(&perf_frequency);
        _ = kernel32.QueryPerformanceCounter(&start_time);

        self.* = .{
            .allocator = allocator,
            .hinstance = hinstance,
            .event_queue = std.ArrayList(backend.Event).empty,
            .perf_frequency = perf_frequency,
            .start_time = start_time,
        };

        return self;
    }

    fn registerWindowClass(self: *WindowsBackend) !void {
        if (self.class_registered) return;

        const wc = WNDCLASSEXW{
            .cbSize = @sizeOf(WNDCLASSEXW),
            .style = CS_HREDRAW | CS_VREDRAW | CS_OWNDC,
            .lpfnWndProc = windowProc,
            .cbClsExtra = 0,
            .cbWndExtra = 0,
            .hInstance = self.hinstance,
            .hIcon = null,
            .hCursor = null,
            .hbrBackground = @ptrFromInt(6), // COLOR_WINDOW + 1 (white background)
            .lpszMenuName = null,
            .lpszClassName = CLASS_NAME,
            .hIconSm = null,
        };

        if (user32.RegisterClassExW(&wc) == 0) {
            return error.RegisterClassFailed;
        }

        self.class_registered = true;
    }

    pub fn deinitImpl(ptr: *anyopaque) void {
        const self: *WindowsBackend = @ptrCast(@alignCast(ptr));
        self.event_queue.deinit(self.allocator);
        self.allocator.destroy(self);
    }

    pub fn pollEventsImpl(ptr: *anyopaque, event: *backend.Event) ?void {
        const self: *WindowsBackend = @ptrCast(@alignCast(ptr));

        // First check our event queue
        if (self.event_queue.items.len > 0) {
            event.* = self.event_queue.orderedRemove(0);
            return;
        }

        // Then check Windows message queue
        var msg: MSG = undefined;
        if (user32.PeekMessageW(&msg, null, 0, 0, PM_REMOVE) != 0) {
            _ = user32.TranslateMessage(&msg);
            _ = user32.DispatchMessageW(&msg);

            if (msg.message == WM_QUIT) {
                event.* = .quit;
                return;
            }
        }

        return null;
    }

    pub fn createWindowImpl(ptr: *anyopaque, options: backend.WindowOptions) !backend.Window {
        const self: *WindowsBackend = @ptrCast(@alignCast(ptr));

        try self.registerWindowClass();

        const title_w = try std.unicode.utf8ToUtf16LeAllocZ(self.allocator, options.title);
        defer self.allocator.free(title_w);

        var style: DWORD = WS_OVERLAPPEDWINDOW;
        if (options.visible) {
            style |= WS_VISIBLE;
        }

        const hwnd = user32.CreateWindowExW(
            0,
            CLASS_NAME,
            title_w.ptr,
            style,
            CW_USEDEFAULT,
            CW_USEDEFAULT,
            @intCast(options.width),
            @intCast(options.height),
            null,
            null,
            self.hinstance,
            null,
        ) orelse return error.CreateWindowFailed;

        const win = try self.allocator.create(WindowsWindow);
        win.* = .{
            .hwnd = hwnd,
            .allocator = self.allocator,
        };

        if (options.visible) {
            _ = user32.ShowWindow(hwnd, SW_SHOW);
            _ = user32.UpdateWindow(hwnd);
        }

        return backend.Window{
            .ptr = win,
            .vtable = &windows_window_vtable,
        };
    }

    pub fn getTimeImpl(ptr: *anyopaque) f64 {
        const self: *WindowsBackend = @ptrCast(@alignCast(ptr));
        var current_time: i64 = 0;
        _ = kernel32.QueryPerformanceCounter(&current_time);
        const elapsed = current_time - self.start_time;
        return @as(f64, @floatFromInt(elapsed)) / @as(f64, @floatFromInt(self.perf_frequency));
    }

    pub fn getClipboardTextImpl(ptr: *anyopaque, allocator: std.mem.Allocator) ![]const u8 {
        _ = ptr;
        if (user32.OpenClipboard(null) == 0) {
            return error.ClipboardOpenFailed;
        }
        defer _ = user32.CloseClipboard();

        const hMem = user32.GetClipboardData(CF_UNICODETEXT) orelse return error.ClipboardDataNotAvailable;
        const data = kernel32.GlobalLock(hMem) orelse return error.ClipboardLockFailed;
        defer _ = kernel32.GlobalUnlock(hMem);

        const size = kernel32.GlobalSize(hMem);
        const u16_data: [*]const u16 = @ptrCast(@alignCast(data));
        const u16_len = size / 2;

        // Find null terminator
        var len: usize = 0;
        while (len < u16_len and u16_data[len] != 0) : (len += 1) {}

        return std.unicode.utf16LeToUtf8Alloc(allocator, u16_data[0..len]);
    }

    pub fn setClipboardTextImpl(ptr: *anyopaque, text: []const u8) !void {
        const self: *WindowsBackend = @ptrCast(@alignCast(ptr));

        const utf16_text = try std.unicode.utf8ToUtf16LeAllocZ(self.allocator, text);
        defer self.allocator.free(utf16_text);

        if (user32.OpenClipboard(null) == 0) {
            return error.ClipboardOpenFailed;
        }
        defer _ = user32.CloseClipboard();

        _ = user32.EmptyClipboard();

        const size = utf16_text.len * 2;
        const hMem = kernel32.GlobalAlloc(GMEM_MOVEABLE, size) orelse return error.ClipboardAllocFailed;
        const data = kernel32.GlobalLock(hMem) orelse return error.ClipboardLockFailed;

        const dest: [*]u16 = @ptrCast(@alignCast(data));
        @memcpy(dest[0..utf16_text.len], utf16_text);

        _ = kernel32.GlobalUnlock(hMem);

        if (user32.SetClipboardData(CF_UNICODETEXT, hMem) == null) {
            return error.ClipboardSetFailed;
        }
    }

    pub fn setTimerImpl(ptr: *anyopaque, interval_ms: u32, callback: backend.TimerCallback, user_data: ?*anyopaque) !u32 {
        const self: *WindowsBackend = @ptrCast(@alignCast(ptr));
        _ = callback;
        _ = user_data;

        const timer_id = self.next_timer_id;
        self.next_timer_id += 1;

        // Note: Windows timers use window message loop, for production you'd want to
        // store callback/user_data and handle WM_TIMER messages
        if (user32.SetTimer(null, timer_id, interval_ms, null) == 0) {
            return error.TimerCreationFailed;
        }

        return timer_id;
    }

    pub fn cancelTimerImpl(ptr: *anyopaque, timer_id: u32) void {
        _ = ptr;
        _ = user32.KillTimer(null, timer_id);
    }

    pub fn asBackend(self: *WindowsBackend) backend.Backend {
        return backend.Backend{
            .ptr = self,
            .vtable = &vtable,
        };
    }

    const vtable = backend.Backend.VTable{
        .deinit = deinitImpl,
        .poll_events = pollEventsImpl,
        .create_window = createWindowImpl,
        .get_time = getTimeImpl,
        .get_clipboard_text = getClipboardTextImpl,
        .set_clipboard_text = setClipboardTextImpl,
        .set_timer = setTimerImpl,
        .cancel_timer = cancelTimerImpl,
    };
};

/// Windows window handle
const WindowsWindow = struct {
    hwnd: HWND,
    allocator: std.mem.Allocator,

    fn deinitImpl(ptr: *anyopaque) void {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        _ = user32.DestroyWindow(self.hwnd);
        self.allocator.destroy(self);
    }

    fn showImpl(ptr: *anyopaque) void {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        _ = user32.ShowWindow(self.hwnd, SW_SHOW);
    }

    fn hideImpl(ptr: *anyopaque) void {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        _ = user32.ShowWindow(self.hwnd, SW_HIDE);
    }

    fn setTitleImpl(ptr: *anyopaque, title: []const u8) void {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        const title_w = std.unicode.utf8ToUtf16LeAllocZ(self.allocator, title) catch return;
        defer self.allocator.free(title_w);
        _ = user32.SetWindowTextW(self.hwnd, title_w.ptr);
    }

    fn getSizeImpl(ptr: *anyopaque) backend.Size {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        var rect: RECT = undefined;
        if (user32.GetClientRect(self.hwnd, &rect) != 0) {
            return .{
                .width = @intCast(rect.right - rect.left),
                .height = @intCast(rect.bottom - rect.top),
            };
        }
        return .{ .width = 0, .height = 0 };
    }

    fn setCursorImpl(ptr: *anyopaque, cursor: backend.CursorType) void {
        _ = ptr;
        const cursor_id: LPVOID = switch (cursor) {
            .arrow => IDC_ARROW,
            .ibeam => IDC_IBEAM,
            .crosshair => IDC_CROSS,
            .hand => IDC_HAND,
            .resize_ew => IDC_SIZEWE,
            .resize_ns => IDC_SIZENS,
            .resize_nwse => IDC_SIZENWSE,
            .resize_nesw => IDC_SIZENESW,
            .resize_all => IDC_SIZEALL,
            .not_allowed => IDC_NO,
            .wait => IDC_WAIT,
            .hidden => return, // TODO: Hide cursor
        };
        const hCursor = user32.LoadCursorW(null, cursor_id);
        _ = user32.SetCursor(hCursor);
    }

    fn focusImpl(ptr: *anyopaque) void {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        _ = user32.SetForegroundWindow(self.hwnd);
        _ = user32.SetFocus(self.hwnd);
    }

    fn getNativeHandleImpl(ptr: *anyopaque) *anyopaque {
        const self: *WindowsWindow = @ptrCast(@alignCast(ptr));
        return @ptrCast(self.hwnd);
    }
};

const windows_window_vtable = backend.Window.WindowVTable{
    .deinit = WindowsWindow.deinitImpl,
    .show = WindowsWindow.showImpl,
    .hide = WindowsWindow.hideImpl,
    .set_title = WindowsWindow.setTitleImpl,
    .get_size = WindowsWindow.getSizeImpl,
    .set_cursor = WindowsWindow.setCursorImpl,
    .focus = WindowsWindow.focusImpl,
    .get_native_handle = WindowsWindow.getNativeHandleImpl,
};

fn windowProc(hwnd: HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) LRESULT {
    switch (msg) {
        WM_CLOSE => {
            user32.PostQuitMessage(0);
            return 0;
        },
        WM_DESTROY => {
            return 0;
        },
        WM_SIZE => {
            // Force window to redraw when resized
            _ = user32.UpdateWindow(hwnd);
            return 0;
        },
        else => {},
    }
    return user32.DefWindowProcW(hwnd, msg, wparam, lparam);
}

/// Initialize the Windows backend
pub fn init(allocator: std.mem.Allocator) !backend.Backend {
    const win_backend = try WindowsBackend.init(allocator);
    return win_backend.asBackend();
}
