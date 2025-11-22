//! Container widget - advanced layout container with flex, grid, and constraint support
//!
//! The Container is the primary widget for building complex layouts. It supports:
//! - Flexbox layouts (row/column with alignment)
//! - Grid layouts (auto-sizing grids)
//! - Stack layouts (overlapping children)
//! - Automatic sizing based on content
//! - Responsive behavior

const std = @import("std");
const widget_mod = @import("widget.zig");
const layout_mod = @import("layout.zig");
const Widget = widget_mod.Widget;
const WidgetBase = widget_mod.WidgetBase;
const Rect = widget_mod.Rect;
const Color = widget_mod.Color;
const Renderer = widget_mod.Renderer;
const Event = widget_mod.Event;
const Layout = layout_mod.Layout;
const LayoutEngine = layout_mod.LayoutEngine;
const LayoutResult = layout_mod.LayoutResult;
const ChildInfo = layout_mod.ChildInfo;

pub const Container = struct {
    base: WidgetBase,
    layout: Layout,
    background_color: ?Color = null,
    border_color: ?Color = null,
    border_thickness: f32 = 0,
    children: std.ArrayList(ChildWidget),
    allocator: std.mem.Allocator,
    computed_bounds: LayoutResult = .{ .x = 0, .y = 0, .width = 0, .height = 0 },

    const ChildWidget = struct {
        widget: Widget,
        layout: Layout = .{},
        computed_bounds: LayoutResult = .{ .x = 0, .y = 0, .width = 0, .height = 0 },
    };

    pub fn init(allocator: std.mem.Allocator) !*Container {
        const self = try allocator.create(Container);
        self.* = .{
            .base = WidgetBase.init(0, 0, 100, 100),
            .layout = Layout.flexRow(),
            .children = std.ArrayList(ChildWidget).empty,
            .allocator = allocator,
        };
        return self;
    }

    pub fn initWithLayout(allocator: std.mem.Allocator, layout: Layout) !*Container {
        const self = try allocator.create(Container);
        self.* = .{
            .base = WidgetBase.init(0, 0, 100, 100),
            .layout = layout,
            .children = std.ArrayList(ChildWidget).init(allocator),
            .allocator = allocator,
        };
        return self;
    }

    pub fn widget(self: *Container) Widget {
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

    /// Add a child with default layout properties
    pub fn addChild(self: *Container, child: Widget) !void {
        try self.children.append(self.allocator, .{
            .widget = child,
            .layout = .{},
        });
    }

    /// Add a child with specific layout properties
    pub fn addChildWithLayout(self: *Container, child: Widget, child_layout: Layout) !void {
        try self.children.append(self.allocator, .{
            .widget = child,
            .layout = child_layout,
        });
    }

    /// Configure as flex row
    pub fn asFlexRow(self: *Container) *Container {
        self.layout = Layout.flexRow();
        return self;
    }

    /// Configure as flex column
    pub fn asFlexColumn(self: *Container) *Container {
        self.layout = Layout.flexColumn();
        return self;
    }

    /// Configure as grid
    pub fn asGrid(self: *Container, columns: u32, rows: u32) *Container {
        self.layout = Layout.grid(columns, rows);
        return self;
    }

    /// Configure as centered
    pub fn asCentered(self: *Container) *Container {
        self.layout = Layout.centered();
        return self;
    }

    /// Set gap between children
    pub fn setGap(self: *Container, gap: f32) *Container {
        self.layout.gap = gap;
        return self;
    }

    /// Set padding
    pub fn setPadding(self: *Container, padding: layout_mod.Spacing) *Container {
        self.layout.padding = padding;
        return self;
    }

    /// Set justify content
    pub fn setJustifyContent(self: *Container, justify: layout_mod.JustifyContent) *Container {
        self.layout.justify_content = justify;
        return self;
    }

    /// Set align items
    pub fn setAlignItems(self: *Container, align_mode: layout_mod.AlignItems) *Container {
        self.layout.align_items = align_mode;
        return self;
    }

    fn deinitImpl(ptr: *anyopaque) void {
        const self: *Container = @ptrCast(@alignCast(ptr));
        for (self.children.items) |child| {
            child.widget.deinit();
        }
        self.children.deinit(self.allocator);
        self.allocator.destroy(self);
    }

    fn layoutImpl(ptr: *anyopaque, available: Rect) void {
        const self: *Container = @ptrCast(@alignCast(ptr));

        // Calculate our own bounds
        self.computed_bounds = LayoutEngine.calculate(
            self.layout,
            available.width,
            available.height,
            self.children.items.len,
        );

        // Update base bounds
        self.base.bounds = .{
            .x = available.x + self.computed_bounds.x,
            .y = available.y + self.computed_bounds.y,
            .width = self.computed_bounds.width,
            .height = self.computed_bounds.height,
        };

        if (self.children.items.len == 0) return;

        // Collect child info
        var child_infos = self.allocator.alloc(ChildInfo, self.children.items.len) catch return;
        defer self.allocator.free(child_infos);

        for (self.children.items, 0..) |child, i| {
            child_infos[i] = .{
                .layout = child.layout,
            };
        }

        // Calculate child positions based on layout type
        var results = self.allocator.alloc(LayoutResult, self.children.items.len) catch return;
        defer self.allocator.free(results);

        // Create absolute bounds for layout engine (it needs absolute coordinates)
        const absolute_bounds = LayoutResult{
            .x = self.base.bounds.x,
            .y = self.base.bounds.y,
            .width = self.computed_bounds.width,
            .height = self.computed_bounds.height,
        };

        switch (self.layout.type) {
            .flex => {
                LayoutEngine.calculateFlexChildren(
                    self.layout,
                    absolute_bounds,
                    child_infos,
                    results,
                );
            },
            .grid => {
                LayoutEngine.calculateGridChildren(
                    self.layout,
                    absolute_bounds,
                    child_infos,
                    results,
                );
            },
            .absolute => {
                // Position children at their specified positions
                for (self.children.items, 0..) |_, i| {
                    const child_layout = child_infos[i].layout;
                    results[i] = LayoutEngine.calculate(
                        child_layout,
                        self.computed_bounds.width,
                        self.computed_bounds.height,
                        0,
                    );
                    results[i].x += self.base.bounds.x;
                    results[i].y += self.base.bounds.y;
                }
            },
            .stack => {
                // Stack all children on top of each other
                const content_x = self.base.bounds.x + self.layout.padding.left;
                const content_y = self.base.bounds.y + self.layout.padding.top;
                const content_w = self.computed_bounds.width - self.layout.padding.left - self.layout.padding.right;
                const content_h = self.computed_bounds.height - self.layout.padding.top - self.layout.padding.bottom;

                for (0..self.children.items.len) |i| {
                    results[i] = .{
                        .x = content_x,
                        .y = content_y,
                        .width = content_w,
                        .height = content_h,
                    };
                }
            },
        }

        // Store computed bounds and layout children
        for (self.children.items, 0..) |*child, i| {
            child.computed_bounds = results[i];

            const child_available = Rect{
                .x = results[i].x,
                .y = results[i].y,
                .width = results[i].width,
                .height = results[i].height,
            };

            child.widget.layout(child_available);
        }
    }

    fn handleEventImpl(ptr: *anyopaque, event: Event) bool {
        const self: *Container = @ptrCast(@alignCast(ptr));
        if (!self.base.visible or !self.base.enabled) return false;

        // Children handle events first (reverse order for top-to-bottom)
        var i = self.children.items.len;
        while (i > 0) {
            i -= 1;
            if (self.children.items[i].widget.handleEvent(event)) {
                return true;
            }
        }

        return false;
    }

    fn renderImpl(ptr: *anyopaque, renderer: Renderer) void {
        const self: *Container = @ptrCast(@alignCast(ptr));
        if (!self.base.visible) return;

        // Draw background if specified
        if (self.background_color) |bg| {
            renderer.drawRect(self.base.bounds, bg);
        }

        // Draw border if specified
        if (self.border_color) |border| {
            renderer.drawRectOutline(self.base.bounds, border, self.border_thickness);
        }

        // Render children
        for (self.children.items) |child| {
            child.widget.render(renderer);
        }
    }

    fn getBoundsImpl(ptr: *anyopaque) Rect {
        const self: *Container = @ptrCast(@alignCast(ptr));
        return self.base.bounds;
    }
};
