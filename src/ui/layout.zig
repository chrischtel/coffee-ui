//! Advanced Layout System for Coffee UI
//!
//! This powerful layout engine provides:
//! - Flexbox-style layouts with direction, wrapping, alignment
//! - Grid layouts with auto-sizing
//! - Constraint-based positioning
//! - Automatic content sizing
//! - Gap/spacing controls
//! - Responsive layouts
//!
//! Usage:
//! ```zig
//! container.layout_type = .flex;
//! container.flex_direction = .row;
//! container.justify_content = .space_between;
//! container.align_items = .center;
//! container.gap = 10;
//! ```

const std = @import("std");

/// Layout type determines how children are positioned
pub const LayoutType = enum {
    /// No automatic layout - children positioned manually
    absolute,

    /// Flexbox-style layout - children arranged in row/column with flexible sizing
    flex,

    /// Grid layout - children arranged in rows and columns
    grid,

    /// Stack layout - children stacked on top of each other
    stack,
};

/// Direction for flex layouts
pub const FlexDirection = enum {
    row, // Horizontal left-to-right
    row_reverse, // Horizontal right-to-left
    column, // Vertical top-to-bottom
    column_reverse, // Vertical bottom-to-top
};

/// How to distribute space along main axis
pub const JustifyContent = enum {
    start, // Pack items at start
    end, // Pack items at end
    center, // Center items
    space_between, // Even spacing between items
    space_around, // Even spacing around items
    space_evenly, // Even spacing including edges
};

/// How to align items along cross axis
pub const AlignItems = enum {
    start, // Align to start
    end, // Align to end
    center, // Center items
    stretch, // Stretch to fill
};

/// How individual items align themselves
pub const AlignSelf = enum {
    auto, // Use parent's align_items
    start,
    end,
    center,
    stretch,
};

/// How content wraps in flex layouts
pub const FlexWrap = enum {
    no_wrap, // Single line
    wrap, // Wrap to next line
    wrap_reverse, // Wrap to previous line
};

/// Sizing modes for width/height
pub const SizeMode = enum {
    /// Fixed size in pixels
    fixed,

    /// Percentage of parent size (0.0 - 1.0)
    percent,

    /// Size based on content
    content,

    /// Fill remaining space (flex grow)
    fill,
};

/// Size specification with mode
pub const Size = struct {
    value: f32 = 0,
    mode: SizeMode = .fixed,

    pub fn fixed(pixels: f32) Size {
        return .{ .value = pixels, .mode = .fixed };
    }

    pub fn percent(pct: f32) Size {
        return .{ .value = pct, .mode = .percent };
    }

    pub fn content() Size {
        return .{ .mode = .content };
    }

    pub fn fill(grow: f32) Size {
        return .{ .value = grow, .mode = .fill };
    }
};

/// Spacing/padding specification
pub const Spacing = struct {
    left: f32 = 0,
    right: f32 = 0,
    top: f32 = 0,
    bottom: f32 = 0,

    pub fn all(value: f32) Spacing {
        return .{ .left = value, .right = value, .top = value, .bottom = value };
    }

    pub fn symmetric(h: f32, v: f32) Spacing {
        return .{ .left = h, .right = h, .top = v, .bottom = v };
    }

    pub fn horizontalOnly(value: f32) Spacing {
        return .{ .left = value, .right = value };
    }

    pub fn verticalOnly(value: f32) Spacing {
        return .{ .top = value, .bottom = value };
    }
};

/// Position constraints for absolute positioning
pub const Constraints = struct {
    left: ?f32 = null,
    right: ?f32 = null,
    top: ?f32 = null,
    bottom: ?f32 = null,

    pub fn pinLeft(value: f32) Constraints {
        return .{ .left = value };
    }

    pub fn pinRight(value: f32) Constraints {
        return .{ .right = value };
    }

    pub fn pinTop(value: f32) Constraints {
        return .{ .top = value };
    }

    pub fn pinBottom(value: f32) Constraints {
        return .{ .bottom = value };
    }
};

/// Grid layout configuration
pub const GridConfig = struct {
    /// Number of columns (0 = auto)
    columns: u32 = 0,

    /// Number of rows (0 = auto)
    rows: u32 = 0,

    /// Column template sizes
    column_template: []const Size = &[_]Size{},

    /// Row template sizes
    row_template: []const Size = &[_]Size{},

    /// Auto-flow direction
    auto_flow: enum { row, column, dense } = .row,
};

/// Complete layout properties
pub const Layout = struct {
    // === Layout Type ===
    type: LayoutType = .absolute,

    // === Sizing ===
    width: Size = Size.fixed(100),
    height: Size = Size.fixed(100),
    min_width: ?f32 = null,
    max_width: ?f32 = null,
    min_height: ?f32 = null,
    max_height: ?f32 = null,

    // === Spacing ===
    padding: Spacing = .{},
    margin: Spacing = .{},
    gap: f32 = 0, // Space between children

    // === Flex Layout ===
    flex_direction: FlexDirection = .row,
    flex_wrap: FlexWrap = .no_wrap,
    justify_content: JustifyContent = .start,
    align_items: AlignItems = .stretch,
    align_content: AlignItems = .stretch,

    // === Flex Item Properties ===
    flex_grow: f32 = 0,
    flex_shrink: f32 = 1,
    flex_basis: ?f32 = null,
    align_self: AlignSelf = .auto,

    // === Grid Layout ===
    grid_config: GridConfig = .{},
    grid_column: ?struct { start: u32, end: u32 } = null,
    grid_row: ?struct { start: u32, end: u32 } = null,

    // === Position ===
    constraints: Constraints = .{},

    // === Helpers ===

    pub fn flexRow() Layout {
        return .{
            .type = .flex,
            .flex_direction = .row,
        };
    }

    pub fn flexColumn() Layout {
        return .{
            .type = .flex,
            .flex_direction = .column,
        };
    }

    pub fn grid(columns: u32, rows: u32) Layout {
        return .{
            .type = .grid,
            .grid_config = .{ .columns = columns, .rows = rows },
        };
    }

    pub fn withPadding(self: Layout, padding: Spacing) Layout {
        var result = self;
        result.padding = padding;
        return result;
    }

    pub fn withGap(self: Layout, gap: f32) Layout {
        var result = self;
        result.gap = gap;
        return result;
    }

    pub fn centered() Layout {
        return .{
            .type = .flex,
            .justify_content = .center,
            .align_items = .center,
        };
    }
};

/// Result of a layout computation
pub const LayoutResult = struct {
    x: f32,
    y: f32,
    width: f32,
    height: f32,
};

/// Layout engine that computes positions and sizes
pub const LayoutEngine = struct {
    /// Calculate layout for a container and its children
    pub fn calculate(
        layout: Layout,
        available_width: f32,
        available_height: f32,
        children_count: usize,
    ) LayoutResult {
        var result: LayoutResult = .{
            .x = 0,
            .y = 0,
            .width = resolveSize(layout.width, available_width),
            .height = resolveSize(layout.height, available_height),
        };

        // Apply constraints
        if (layout.min_width) |min| result.width = @max(result.width, min);
        if (layout.max_width) |max| result.width = @min(result.width, max);
        if (layout.min_height) |min| result.height = @max(result.height, min);
        if (layout.max_height) |max| result.height = @min(result.height, max);

        // Apply margin
        result.x += layout.margin.left;
        result.y += layout.margin.top;
        result.width -= layout.margin.left + layout.margin.right;
        result.height -= layout.margin.top + layout.margin.bottom;

        _ = children_count; // Will be used for content sizing

        return result;
    }

    /// Calculate positions for flex children
    pub fn calculateFlexChildren(
        layout: Layout,
        container: LayoutResult,
        children: []const ChildInfo,
        results: []LayoutResult,
    ) void {
        if (children.len == 0) return;

        const is_row = layout.flex_direction == .row or layout.flex_direction == .row_reverse;
        const is_reverse = layout.flex_direction == .row_reverse or layout.flex_direction == .column_reverse;

        const content_x = container.x + layout.padding.left;
        const content_y = container.y + layout.padding.top;
        const content_w = @max(0, container.width - layout.padding.left - layout.padding.right);
        const content_h = @max(0, container.height - layout.padding.top - layout.padding.bottom);

        const main_available: f32 = if (is_row) content_w else content_h;
        const cross_available: f32 = if (is_row) content_h else content_w;

        const stack_cap = 32;
        var basis_stack: [stack_cap]f32 = undefined;
        var heap_basis: ?[]f32 = null;
        var basis: []f32 = basis_stack[0..0];

        if (children.len <= stack_cap) {
            basis = basis_stack[0..children.len];
        } else {
            const allocated = std.heap.page_allocator.alloc(f32, children.len) catch return;
            heap_basis = allocated;
            basis = allocated;
        }
        defer if (heap_basis) |slice| std.heap.page_allocator.free(slice);

        var total_basis: f32 = 0;
        var grow_sum: f32 = 0;
        var shrink_sum: f32 = 0;

        for (children, 0..) |child, i| {
            const basis_size = resolveFlexBasis(child, is_row, content_w, content_h);
            basis[i] = basis_size;
            total_basis += basis_size;
            grow_sum += flexGrowFactor(child, is_row);
            shrink_sum += child.layout.flex_shrink;
        }

        const total_gap = if (children.len > 1)
            layout.gap * @as(f32, @floatFromInt(children.len - 1))
        else
            0;

        var free_space = main_available - total_basis - total_gap;

        if (free_space > 0 and grow_sum > 0) {
            for (basis, 0..) |*value, i| {
                const grow = flexGrowFactor(children[i], is_row);
                if (grow > 0) {
                    const delta = free_space * (grow / grow_sum);
                    value.* += delta;
                }
            }
            free_space = 0;
        } else if (free_space < 0 and shrink_sum > 0) {
            const deficit = -free_space;
            for (basis, 0..) |*value, i| {
                const shrink = children[i].layout.flex_shrink;
                if (shrink > 0) {
                    const delta = deficit * (shrink / shrink_sum);
                    value.* = @max(0, value.* - delta);
                }
            }
            free_space = 0;
        }

        const used_space = blk: {
            var sum: f32 = 0;
            for (basis) |value| sum += value;
            break :blk sum + total_gap;
        };

        const remaining = @max(main_available - used_space, 0);

        var spacing = layout.gap;
        var lead: f32 = 0;
        const len_f = @as(f32, @floatFromInt(children.len));

        switch (layout.justify_content) {
            .start => {},
            .end => lead = remaining,
            .center => lead = remaining / 2.0,
            .space_between => {
                if (children.len > 1)
                    spacing = layout.gap + remaining / (len_f - 1)
                else
                    spacing = 0;
            },
            .space_around => {
                spacing = layout.gap + remaining / len_f;
                lead = spacing / 2.0;
            },
            .space_evenly => {
                spacing = layout.gap + remaining / (len_f + 1);
                lead = spacing;
            },
        }

        var pos = lead;

        for (0..children.len) |order_index| {
            const idx = if (is_reverse)
                children.len - 1 - order_index
            else
                order_index;

            const child = children[idx];
            const main_size = basis[idx];

            var cross_size = resolveCrossSize(child, cross_available, is_row);
            const align_mode = resolveAlignMode(layout.align_items, child.layout.align_self);
            const cross_pos = switch (align_mode) {
                .start => 0,
                .end => cross_available - cross_size,
                .center => (cross_available - cross_size) / 2.0,
                .stretch => blk: {
                    cross_size = cross_available;
                    break :blk 0;
                },
            };

            if (is_row) {
                const x = if (is_reverse)
                    content_x + content_w - pos - main_size
                else
                    content_x + pos;
                results[idx] = .{
                    .x = x,
                    .y = content_y + cross_pos,
                    .width = main_size,
                    .height = cross_size,
                };
            } else {
                const y = if (is_reverse)
                    content_y + content_h - pos - main_size
                else
                    content_y + pos;
                results[idx] = .{
                    .x = content_x + cross_pos,
                    .y = y,
                    .width = cross_size,
                    .height = main_size,
                };
            }

            pos += main_size + spacing;
        }
    }

    /// Calculate positions for grid children
    pub fn calculateGridChildren(
        layout: Layout,
        container_bounds: LayoutResult,
        children: []const ChildInfo,
        results: []LayoutResult,
    ) void {
        if (children.len == 0) return;

        const content_width = @max(0, container_bounds.width - layout.padding.left - layout.padding.right);
        const content_height = @max(0, container_bounds.height - layout.padding.top - layout.padding.bottom);

        // Determine grid dimensions
        var cols = layout.grid_config.columns;
        var rows = layout.grid_config.rows;

        if (cols == 0 and rows == 0) {
            // Auto-determine: square-ish grid
            cols = @intFromFloat(@ceil(@sqrt(@as(f32, @floatFromInt(children.len)))));
            if (cols == 0) cols = 1;
            rows = @intCast((children.len + cols - 1) / cols);
        } else if (cols == 0) {
            if (rows == 0) rows = 1;
            cols = @intCast((children.len + rows - 1) / rows);
        } else if (rows == 0) {
            if (cols == 0) cols = 1;
            rows = @intCast((children.len + cols - 1) / cols);
        }

        // Prevent division by zero
        if (cols == 0) cols = 1;
        if (rows == 0) rows = 1;

        const gap_total_x = if (cols > 1) layout.gap * @as(f32, @floatFromInt(cols - 1)) else 0;
        const gap_total_y = if (rows > 1) layout.gap * @as(f32, @floatFromInt(rows - 1)) else 0;

        const usable_width = @max(0, content_width - gap_total_x);
        const usable_height = @max(0, content_height - gap_total_y);

        const cell_width = usable_width / @as(f32, @floatFromInt(cols));
        const cell_height = usable_height / @as(f32, @floatFromInt(rows));

        for (children, 0..) |child, i| {
            const col: u32 = @intCast(i % cols);
            const row: u32 = @intCast(i / cols);

            const x = container_bounds.x + layout.padding.left +
                @as(f32, @floatFromInt(col)) * (cell_width + layout.gap);
            const y = container_bounds.y + layout.padding.top +
                @as(f32, @floatFromInt(row)) * (cell_height + layout.gap);

            var width = cell_width;
            var height = cell_height;

            // Apply child sizing preferences
            switch (child.layout.width.mode) {
                .fixed => width = @min(child.layout.width.value, cell_width),
                .percent => width = cell_width * child.layout.width.value,
                .fill => {},
                .content => {
                    if (child.content_width > 0) {
                        width = @min(child.content_width, cell_width);
                    }
                },
            }

            switch (child.layout.height.mode) {
                .fixed => height = @min(child.layout.height.value, cell_height),
                .percent => height = cell_height * child.layout.height.value,
                .fill => {},
                .content => {
                    if (child.content_height > 0) {
                        height = @min(child.content_height, cell_height);
                    }
                },
            }

            results[i] = .{
                .x = x,
                .y = y,
                .width = width,
                .height = height,
            };
        }
    }

    fn resolveSize(size: Size, available: f32) f32 {
        const safe_available = @max(0, available);
        return switch (size.mode) {
            .fixed => size.value,
            .percent => safe_available * size.value,
            .content => 0, // Requires measurement system
            .fill => safe_available * size.value,
        };
    }

    fn resolveFlexBasis(child: ChildInfo, is_row: bool, content_w: f32, content_h: f32) f32 {
        if (child.layout.flex_basis) |basis| return basis;

        if (is_row) {
            const raw = switch (child.layout.width.mode) {
                .fixed => child.layout.width.value,
                .percent => content_w * child.layout.width.value,
                .content => if (child.content_width > 0)
                    child.content_width
                else
                    child.layout.min_width orelse 0,
                .fill => 0,
            };
            return applyConstraints(raw, child.layout.min_width, child.layout.max_width);
        } else {
            const raw = switch (child.layout.height.mode) {
                .fixed => child.layout.height.value,
                .percent => content_h * child.layout.height.value,
                .content => if (child.content_height > 0)
                    child.content_height
                else
                    child.layout.min_height orelse 0,
                .fill => 0,
            };
            return applyConstraints(raw, child.layout.min_height, child.layout.max_height);
        }
    }

    fn resolveCrossSize(child: ChildInfo, cross_available: f32, is_row: bool) f32 {
        if (is_row) {
            const raw = switch (child.layout.height.mode) {
                .fixed => child.layout.height.value,
                .percent => cross_available * child.layout.height.value,
                .content => if (child.content_height > 0)
                    child.content_height
                else
                    child.layout.min_height orelse cross_available,
                .fill => cross_available,
            };
            return applyConstraints(raw, child.layout.min_height, child.layout.max_height);
        } else {
            const raw = switch (child.layout.width.mode) {
                .fixed => child.layout.width.value,
                .percent => cross_available * child.layout.width.value,
                .content => if (child.content_width > 0)
                    child.content_width
                else
                    child.layout.min_width orelse cross_available,
                .fill => cross_available,
            };
            return applyConstraints(raw, child.layout.min_width, child.layout.max_width);
        }
    }

    fn flexGrowFactor(child: ChildInfo, is_row: bool) f32 {
        if (is_row and child.layout.width.mode == .fill) {
            return if (child.layout.width.value > 0) child.layout.width.value else 1;
        }
        if (!is_row and child.layout.height.mode == .fill) {
            return if (child.layout.height.value > 0) child.layout.height.value else 1;
        }
        return child.layout.flex_grow;
    }

    fn resolveAlignMode(parent_align: AlignItems, self_align: AlignSelf) AlignItems {
        return switch (self_align) {
            .auto => parent_align,
            .start => .start,
            .end => .end,
            .center => .center,
            .stretch => .stretch,
        };
    }

    fn applyConstraints(value: f32, min_value: ?f32, max_value: ?f32) f32 {
        var result = value;
        if (min_value) |min| result = @max(result, min);
        if (max_value) |max| result = @min(result, max);
        return result;
    }
};

/// Information about a child widget for layout calculation
pub const ChildInfo = struct {
    layout: Layout,
    content_width: f32 = 0,
    content_height: f32 = 0,
};
