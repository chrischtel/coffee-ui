const std = @import("std");
const vk = @import("vulkan");
const builtin = @import("builtin");
const render_interface = @import("../renderer.zig");
const platform_interface = @import("../platform.zig");

// Platform-specific imports
const windows = if (builtin.os.tag == .windows) std.os.windows else struct {};
const HWND = if (builtin.os.tag == .windows) windows.HWND else *anyopaque;
const HINSTANCE = if (builtin.os.tag == .windows) windows.HINSTANCE else *anyopaque;

// -------------------------------------------------------------------------
// Shaders
// -------------------------------------------------------------------------
// Save as shaders/shader.vert
// #version 450
// layout(location = 0) in vec2 inPosition;
// layout(location = 1) in vec4 inColor;
// layout(location = 2) in vec2 inTexCoord;
// layout(location = 0) out vec4 fragColor;
// layout(location = 1) out vec2 fragTexCoord;
// layout(push_constant) uniform PushConstants { vec2 screenSize; } pc;
// void main() {
//     gl_Position = vec4(2.0 * inPosition.x / pc.screenSize.x - 1.0,
//                        2.0 * inPosition.y / pc.screenSize.y - 1.0, 0.0, 1.0);
//     fragColor = inColor;
//     fragTexCoord = inTexCoord;
// }

// Save as shaders/shader.frag
// #version 450
// layout(location = 0) in vec4 fragColor;
// layout(location = 1) in vec2 fragTexCoord;
// layout(location = 0) out vec4 outColor;
// layout(binding = 0) uniform sampler2D texSampler;
// void main() {
//     outColor = fragColor * texture(texSampler, fragTexCoord);
// }
// -------------------------------------------------------------------------

// Embed SPIR-V binaries
const vert_spv align(@alignOf(u32)) = @embedFile("shaders/vert.spv").*;
const frag_spv align(@alignOf(u32)) = @embedFile("shaders/frag.spv").*;

const BaseWrapper = vk.BaseWrapper;
const InstanceWrapper = vk.InstanceWrapper;
const DeviceWrapper = vk.DeviceWrapper;
const Instance = vk.InstanceProxy;
const Device = vk.DeviceProxy;

const MAX_FRAMES_IN_FLIGHT = 2;
const MAX_VERTICES = 10000; // Batch size

pub const Vertex = struct {
    pos: [2]f32,
    color: [4]f32,
    uv: [2]f32,

    pub const binding_description = vk.VertexInputBindingDescription{
        .binding = 0,
        .stride = @sizeOf(Vertex),
        .input_rate = .vertex,
    };

    pub const attribute_descriptions = [_]vk.VertexInputAttributeDescription{
        .{ .binding = 0, .location = 0, .format = .r32g32_sfloat, .offset = @offsetOf(Vertex, "pos") },
        .{ .binding = 0, .location = 1, .format = .r32g32b32a32_sfloat, .offset = @offsetOf(Vertex, "color") },
        .{ .binding = 0, .location = 2, .format = .r32g32_sfloat, .offset = @offsetOf(Vertex, "uv") },
    };
};

pub const VulkanRenderer = struct {
    allocator: std.mem.Allocator,

    // Core Vulkan
    vkb: BaseWrapper,
    instance: Instance,
    surface: vk.SurfaceKHR,
    pdev: vk.PhysicalDevice,
    dev: Device,
    graphics_queue: vk.Queue,
    present_queue: vk.Queue,

    // Memory & Command
    command_pool: vk.CommandPool,
    command_buffers: [MAX_FRAMES_IN_FLIGHT]vk.CommandBuffer,

    // Sync
    image_available_semaphores: [MAX_FRAMES_IN_FLIGHT]vk.Semaphore,
    render_finished_semaphores: [MAX_FRAMES_IN_FLIGHT]vk.Semaphore,
    in_flight_fences: [MAX_FRAMES_IN_FLIGHT]vk.Fence,
    current_frame: usize = 0,

    // Swapchain
    swapchain: vk.SwapchainKHR,
    swapchain_images: []vk.Image,
    swapchain_image_views: []vk.ImageView,
    swapchain_extent: vk.Extent2D,
    swapchain_format: vk.Format,

    // Pipeline
    render_pass: vk.RenderPass,
    pipeline_layout: vk.PipelineLayout,
    pipeline: vk.Pipeline,
    descriptor_set_layout: vk.DescriptorSetLayout,
    descriptor_pool: vk.DescriptorPool,

    // Framebuffers
    framebuffers: []vk.Framebuffer,

    // Rendering State
    vertex_buffer: vk.Buffer,
    vertex_buffer_memory: vk.DeviceMemory,
    vertex_mapped_ptr: [*]Vertex,
    vertex_count: u32 = 0,

    // Default 1x1 white texture for untextured drawing
    white_texture: *VulkanTexture,

    renderer_interface: render_interface.Renderer,

    pub fn init(allocator: std.mem.Allocator, window_handle: *anyopaque, width: u32, height: u32) !*VulkanRenderer {
        const self = try allocator.create(VulkanRenderer);
        self.allocator = allocator;
        self.current_frame = 0;
        self.vertex_count = 0;

        // 1. Base Wrapper & Instance
        // Load Vulkan loader function dynamically
        const vkGetInstanceProcAddr = try loadVulkanLoader();
        self.vkb = BaseWrapper.load(vkGetInstanceProcAddr);

        // Platform-specific required extensions
        const extensions = switch (builtin.os.tag) {
            .windows => [_][*:0]const u8{
                vk.extensions.khr_surface.name,
                vk.extensions.khr_win_32_surface.name,
            },
            else => @compileError("Unsupported platform for Vulkan"),
        };

        const instance_handle = try self.vkb.createInstance(&.{
            .p_application_info = &.{
                .api_version = @bitCast(vk.API_VERSION_1_2),
                .p_application_name = "Vulkan Renderer",
                .application_version = 1,
                .p_engine_name = "CoffeeUI",
                .engine_version = 1,
            },
            .enabled_extension_count = @intCast(extensions.len),
            .pp_enabled_extension_names = @ptrCast(&extensions),
        }, null);

        const vki = try allocator.create(InstanceWrapper);
        vki.* = InstanceWrapper.load(instance_handle, self.vkb.dispatch.vkGetInstanceProcAddr.?);
        self.instance = Instance.init(instance_handle, vki);

        // 2. Surface - Platform-specific creation
        self.surface = try createSurfaceForPlatform(self.instance, window_handle);

        // 3. Physical Device (Simplified selection)
        const pdevs = try self.instance.enumeratePhysicalDevicesAlloc(allocator);
        defer allocator.free(pdevs);
        self.pdev = pdevs[0]; // TODO: Better selection logic

        // 4. Device & Queues
        // Find queue families
        const families = try self.instance.getPhysicalDeviceQueueFamilyPropertiesAlloc(self.pdev, allocator);
        defer allocator.free(families);

        var graphics_idx: u32 = 0;
        for (families, 0..) |prop, i| {
            if (prop.queue_flags.graphics_bit) {
                graphics_idx = @intCast(i);
                break;
            }
        }

        const priority = [_]f32{1.0};
        const dev_handle = try self.instance.createDevice(self.pdev, &.{
            .queue_create_info_count = 1,
            .p_queue_create_infos = &[_]vk.DeviceQueueCreateInfo{.{
                .queue_family_index = graphics_idx,
                .queue_count = 1,
                .p_queue_priorities = &priority,
            }},
            .enabled_extension_count = 1,
            .pp_enabled_extension_names = &[_][*:0]const u8{vk.extensions.khr_swapchain.name},
        }, null);

        const vkd = try allocator.create(DeviceWrapper);
        vkd.* = DeviceWrapper.load(dev_handle, self.instance.wrapper.dispatch.vkGetDeviceProcAddr.?);
        self.dev = Device.init(dev_handle, vkd);

        self.graphics_queue = self.dev.getDeviceQueue(graphics_idx, 0);
        self.present_queue = self.dev.getDeviceQueue(graphics_idx, 0); // Assuming same family for simplicity

        // 5. Command Pool
        self.command_pool = try self.dev.createCommandPool(&.{
            .queue_family_index = graphics_idx,
            .flags = .{ .reset_command_buffer_bit = true },
        }, null);

        // 6. Swapchain (Initial)
        try self.createSwapchain(width, height);

        // 7. Render Pass
        try self.createRenderPass();

        // 8. Descriptors
        try self.createDescriptorLayouts();

        // 9. Graphics Pipeline
        try self.createPipeline();

        // 10. Framebuffers
        try self.createFramebuffers();

        // 11. Vertex Buffer (Dynamic)
        try self.createVertexBuffer();

        // 12. Sync Objects
        try self.createSyncObjects();

        // 13. Command Buffers
        try self.dev.allocateCommandBuffers(&.{
            .command_pool = self.command_pool,
            .level = .primary,
            .command_buffer_count = MAX_FRAMES_IN_FLIGHT,
        }, &self.command_buffers);

        // 14. White texture
        const white_pixels = [_]u8{ 255, 255, 255, 255 };
        const tex_interface = try self.internalCreateTexture(1, 1, &white_pixels);
        self.white_texture = VulkanTexture.fromInterface(tex_interface);

        // Setup Interface
        self.renderer_interface = .{
            .ptr = self,
            .vtable = &.{
                .deinit = deinitImpl,
                .beginFrame = beginFrameImpl,
                .endFrame = endFrameImpl,
                .clear = clearImpl,
                .drawRect = drawRectImpl,
                .drawRectOutline = drawRectOutlineImpl,
                .createTexture = createTextureImpl,
                .drawTexture = drawTextureImpl,
                .getSize = getSizeImpl,
                .resize = resizeImpl,
            },
        };

        return self;
    }

    fn createSwapchain(self: *VulkanRenderer, width: u32, height: u32) !void {
        const caps = try self.instance.getPhysicalDeviceSurfaceCapabilitiesKHR(self.pdev, self.surface);
        var extent = caps.current_extent;
        if (extent.width == 0xFFFFFFFF) {
            extent.width = width;
            extent.height = height;
        }
        self.swapchain_extent = extent;

        const format = vk.Format.b8g8r8a8_srgb;
        self.swapchain_format = format;

        self.swapchain = try self.dev.createSwapchainKHR(&.{
            .surface = self.surface,
            .min_image_count = if (caps.min_image_count + 1 > caps.max_image_count and caps.max_image_count > 0) caps.max_image_count else caps.min_image_count + 1,
            .image_format = format,
            .image_color_space = .srgb_nonlinear_khr,
            .image_extent = extent,
            .image_array_layers = 1,
            .image_usage = .{ .color_attachment_bit = true },
            .image_sharing_mode = .exclusive,
            .pre_transform = caps.current_transform,
            .composite_alpha = .{ .opaque_bit_khr = true },
            .present_mode = .fifo_khr,
            .clipped = .true,
            .old_swapchain = .null_handle, // Simplification
        }, null);

        const images = try self.dev.getSwapchainImagesAllocKHR(self.swapchain, self.allocator);
        self.swapchain_images = images;

        self.swapchain_image_views = try self.allocator.alloc(vk.ImageView, images.len);
        for (images, 0..) |img, i| {
            self.swapchain_image_views[i] = try self.dev.createImageView(&.{
                .image = img,
                .view_type = .@"2d",
                .format = format,
                .components = .{ .r = .identity, .g = .identity, .b = .identity, .a = .identity },
                .subresource_range = .{
                    .aspect_mask = .{ .color_bit = true },
                    .base_mip_level = 0,
                    .level_count = 1,
                    .base_array_layer = 0,
                    .layer_count = 1,
                },
            }, null);
        }
    }

    fn createRenderPass(self: *VulkanRenderer) !void {
        const attachment = vk.AttachmentDescription{
            .format = self.swapchain_format,
            .samples = .{ .@"1_bit" = true },
            .load_op = .clear,
            .store_op = .store,
            .stencil_load_op = .dont_care,
            .stencil_store_op = .dont_care,
            .initial_layout = .undefined,
            .final_layout = .present_src_khr,
        };

        const color_ref = vk.AttachmentReference{ .attachment = 0, .layout = .color_attachment_optimal };

        const subpass = vk.SubpassDescription{
            .pipeline_bind_point = .graphics,
            .color_attachment_count = 1,
            .p_color_attachments = @ptrCast(&color_ref),
        };

        self.render_pass = try self.dev.createRenderPass(&.{
            .attachment_count = 1,
            .p_attachments = @ptrCast(&attachment),
            .subpass_count = 1,
            .p_subpasses = @ptrCast(&subpass),
        }, null);
    }

    fn createDescriptorLayouts(self: *VulkanRenderer) !void {
        // Simple sampler layout
        const binding = vk.DescriptorSetLayoutBinding{
            .binding = 0,
            .descriptor_type = .combined_image_sampler,
            .descriptor_count = 1,
            .stage_flags = .{ .fragment_bit = true },
        };

        self.descriptor_set_layout = try self.dev.createDescriptorSetLayout(&.{
            .binding_count = 1,
            .p_bindings = @ptrCast(&binding),
        }, null);

        // Create a large pool for textures
        const pool_size = vk.DescriptorPoolSize{ .type = .combined_image_sampler, .descriptor_count = 100 };
        self.descriptor_pool = try self.dev.createDescriptorPool(&.{
            .max_sets = 100,
            .pool_size_count = 1,
            .p_pool_sizes = @ptrCast(&pool_size),
        }, null);
    }

    fn createPipeline(self: *VulkanRenderer) !void {
        const vert_module = try self.dev.createShaderModule(&.{ .code_size = vert_spv.len, .p_code = @ptrCast(&vert_spv) }, null);
        defer self.dev.destroyShaderModule(vert_module, null);
        const frag_module = try self.dev.createShaderModule(&.{ .code_size = frag_spv.len, .p_code = @ptrCast(&frag_spv) }, null);
        defer self.dev.destroyShaderModule(frag_module, null);

        const shader_stages = [_]vk.PipelineShaderStageCreateInfo{
            .{ .stage = .{ .vertex_bit = true }, .module = vert_module, .p_name = "main" },
            .{ .stage = .{ .fragment_bit = true }, .module = frag_module, .p_name = "main" },
        };

        const push_constant_range = vk.PushConstantRange{
            .stage_flags = .{ .vertex_bit = true },
            .offset = 0,
            .size = @sizeOf(f32) * 2, // vec2 screen size
        };

        self.pipeline_layout = try self.dev.createPipelineLayout(&.{
            .set_layout_count = 1,
            .p_set_layouts = @ptrCast(&self.descriptor_set_layout),
            .push_constant_range_count = 1,
            .p_push_constant_ranges = @ptrCast(&push_constant_range),
        }, null);

        const vertex_input = vk.PipelineVertexInputStateCreateInfo{
            .vertex_binding_description_count = 1,
            .p_vertex_binding_descriptions = @ptrCast(&Vertex.binding_description),
            .vertex_attribute_description_count = Vertex.attribute_descriptions.len,
            .p_vertex_attribute_descriptions = &Vertex.attribute_descriptions,
        };

        const input_assembly = vk.PipelineInputAssemblyStateCreateInfo{ .topology = .triangle_list, .primitive_restart_enable = .false };
        const viewport_state = vk.PipelineViewportStateCreateInfo{
            .viewport_count = 1,
            .p_viewports = undefined,
            .scissor_count = 1,
            .p_scissors = undefined,
        };
        const rasterizer = vk.PipelineRasterizationStateCreateInfo{
            .depth_clamp_enable = .false,
            .rasterizer_discard_enable = .false,
            .polygon_mode = .fill,
            .cull_mode = .{},
            .front_face = .clockwise,
            .depth_bias_enable = .false,
            .depth_bias_constant_factor = 0,
            .depth_bias_clamp = 0,
            .depth_bias_slope_factor = 0,
            .line_width = 1.0,
        };
        const multisampling = vk.PipelineMultisampleStateCreateInfo{
            .rasterization_samples = .{ .@"1_bit" = true },
            .sample_shading_enable = .false,
            .min_sample_shading = 1,
            .alpha_to_coverage_enable = .false,
            .alpha_to_one_enable = .false,
        };

        const color_blend_attachment = vk.PipelineColorBlendAttachmentState{
            .blend_enable = .true,
            .src_color_blend_factor = .src_alpha,
            .dst_color_blend_factor = .one_minus_src_alpha,
            .color_blend_op = .add,
            .src_alpha_blend_factor = .one,
            .dst_alpha_blend_factor = .zero,
            .alpha_blend_op = .add,
            .color_write_mask = .{ .r_bit = true, .g_bit = true, .b_bit = true, .a_bit = true },
        };
        const color_blending = vk.PipelineColorBlendStateCreateInfo{
            .logic_op_enable = .false,
            .logic_op = .copy,
            .attachment_count = 1,
            .p_attachments = @ptrCast(&color_blend_attachment),
            .blend_constants = [_]f32{ 0, 0, 0, 0 },
        };

        const dynamic_states = [_]vk.DynamicState{ .viewport, .scissor };
        const dynamic_state = vk.PipelineDynamicStateCreateInfo{
            .flags = .{},
            .dynamic_state_count = dynamic_states.len,
            .p_dynamic_states = &dynamic_states,
        };

        var pipeline_handle: vk.Pipeline = undefined;
        _ = try self.dev.createGraphicsPipelines(.null_handle, 1, &[_]vk.GraphicsPipelineCreateInfo{.{
            .flags = .{},
            .stage_count = 2,
            .p_stages = &shader_stages,
            .p_vertex_input_state = &vertex_input,
            .p_input_assembly_state = &input_assembly,
            .p_tessellation_state = null,
            .p_viewport_state = &viewport_state,
            .p_rasterization_state = &rasterizer,
            .p_multisample_state = &multisampling,
            .p_depth_stencil_state = null,
            .p_color_blend_state = &color_blending,
            .p_dynamic_state = &dynamic_state,
            .layout = self.pipeline_layout,
            .render_pass = self.render_pass,
            .subpass = 0,
            .base_pipeline_handle = .null_handle,
            .base_pipeline_index = -1,
        }}, null, @ptrCast(&pipeline_handle));
        self.pipeline = pipeline_handle;
    }

    fn createFramebuffers(self: *VulkanRenderer) !void {
        self.framebuffers = try self.allocator.alloc(vk.Framebuffer, self.swapchain_image_views.len);
        for (self.swapchain_image_views, 0..) |view, i| {
            self.framebuffers[i] = try self.dev.createFramebuffer(&.{
                .render_pass = self.render_pass,
                .attachment_count = 1,
                .p_attachments = @ptrCast(&view),
                .width = self.swapchain_extent.width,
                .height = self.swapchain_extent.height,
                .layers = 1,
            }, null);
        }
    }

    fn createVertexBuffer(self: *VulkanRenderer) !void {
        const size = @sizeOf(Vertex) * MAX_VERTICES;
        self.vertex_buffer = try self.dev.createBuffer(&.{
            .size = size,
            .usage = .{ .vertex_buffer_bit = true },
            .sharing_mode = .exclusive,
        }, null);

        const mem_reqs = self.dev.getBufferMemoryRequirements(self.vertex_buffer);
        // Find memory type host visible and coherent
        const mem_props = self.instance.getPhysicalDeviceMemoryProperties(self.pdev);
        var type_index: u32 = 0;
        for (mem_props.memory_types[0..mem_props.memory_type_count], 0..) |mt, i| {
            if ((mem_reqs.memory_type_bits & (@as(u32, 1) << @truncate(i))) != 0 and
                mt.property_flags.host_visible_bit and mt.property_flags.host_coherent_bit)
            {
                type_index = @intCast(i);
                break;
            }
        }

        self.vertex_buffer_memory = try self.dev.allocateMemory(&.{
            .allocation_size = mem_reqs.size,
            .memory_type_index = type_index,
        }, null);

        try self.dev.bindBufferMemory(self.vertex_buffer, self.vertex_buffer_memory, 0);

        // Persistent mapping
        const ptr = try self.dev.mapMemory(self.vertex_buffer_memory, 0, size, .{});
        self.vertex_mapped_ptr = @ptrCast(@alignCast(ptr));
    }

    fn createSyncObjects(self: *VulkanRenderer) !void {
        for (0..MAX_FRAMES_IN_FLIGHT) |i| {
            self.image_available_semaphores[i] = try self.dev.createSemaphore(&.{}, null);
            self.render_finished_semaphores[i] = try self.dev.createSemaphore(&.{}, null);
            self.in_flight_fences[i] = try self.dev.createFence(&.{ .flags = .{ .signaled_bit = true } }, null);
        }
    }

    // ---------------------------------------------------------------------
    // VTable Implementations
    // ---------------------------------------------------------------------

    fn deinitImpl(ptr: *anyopaque) void {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        self.dev.deviceWaitIdle() catch {};

        self.white_texture.interface().deinit();

        for (0..MAX_FRAMES_IN_FLIGHT) |i| {
            self.dev.destroySemaphore(self.image_available_semaphores[i], null);
            self.dev.destroySemaphore(self.render_finished_semaphores[i], null);
            self.dev.destroyFence(self.in_flight_fences[i], null);
        }

        self.dev.unmapMemory(self.vertex_buffer_memory);
        self.dev.destroyBuffer(self.vertex_buffer, null);
        self.dev.freeMemory(self.vertex_buffer_memory, null);

        for (self.framebuffers) |fb| self.dev.destroyFramebuffer(fb, null);
        self.allocator.free(self.framebuffers);

        self.dev.destroyPipeline(self.pipeline, null);
        self.dev.destroyPipelineLayout(self.pipeline_layout, null);
        self.dev.destroyDescriptorPool(self.descriptor_pool, null);
        self.dev.destroyDescriptorSetLayout(self.descriptor_set_layout, null);
        self.dev.destroyRenderPass(self.render_pass, null);

        for (self.swapchain_image_views) |v| self.dev.destroyImageView(v, null);
        self.allocator.free(self.swapchain_image_views);
        self.allocator.free(self.swapchain_images);
        self.dev.destroySwapchainKHR(self.swapchain, null);

        self.dev.destroyCommandPool(self.command_pool, null);

        self.dev.destroyDevice(null);
        self.instance.destroySurfaceKHR(self.surface, null);
        self.instance.destroyInstance(null);

        self.allocator.destroy(self.dev.wrapper);
        self.allocator.destroy(self.instance.wrapper);
        self.allocator.destroy(self);
    }

    fn beginFrameImpl(ptr: *anyopaque) anyerror!void {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        _ = try self.dev.waitForFences(1, @ptrCast(&self.in_flight_fences[self.current_frame]), .true, std.math.maxInt(u64));

        // Reset Vertex count for immediate mode batching
        self.vertex_count = 0;
    }

    fn endFrameImpl(ptr: *anyopaque) anyerror!void {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));

        // 1. Acquire Image
        const image_index_res = try self.dev.acquireNextImageKHR(self.swapchain, std.math.maxInt(u64), self.image_available_semaphores[self.current_frame], .null_handle);
        // Note: Handle out-of-date/suboptimal here realistically
        const image_index = image_index_res.image_index;

        _ = try self.dev.resetFences(1, @ptrCast(&self.in_flight_fences[self.current_frame]));

        // 2. Record Command Buffer
        const cb = self.command_buffers[self.current_frame];
        try self.dev.resetCommandBuffer(cb, .{});
        try self.dev.beginCommandBuffer(cb, &.{});

        const clear_value = vk.ClearValue{ .color = .{ .float_32 = .{ 0, 0, 0, 1 } } };
        self.dev.cmdBeginRenderPass(cb, &.{
            .render_pass = self.render_pass,
            .framebuffer = self.framebuffers[image_index],
            .render_area = .{ .offset = .{ .x = 0, .y = 0 }, .extent = self.swapchain_extent },
            .clear_value_count = 1,
            .p_clear_values = @ptrCast(&clear_value),
        }, .@"inline");

        if (self.vertex_count > 0) {
            const viewport = vk.Viewport{
                .x = 0,
                .y = 0,
                .width = @floatFromInt(self.swapchain_extent.width),
                .height = @floatFromInt(self.swapchain_extent.height),
                .min_depth = 0,
                .max_depth = 1,
            };
            self.dev.cmdSetViewport(cb, 0, 1, @ptrCast(&viewport));

            const scissor = vk.Rect2D{ .offset = .{ .x = 0, .y = 0 }, .extent = self.swapchain_extent };
            self.dev.cmdSetScissor(cb, 0, 1, @ptrCast(&scissor));

            self.dev.cmdBindPipeline(cb, .graphics, self.pipeline);

            // Push Constants (Screen Size)
            const screen_size = [_]f32{ @floatFromInt(self.swapchain_extent.width), @floatFromInt(self.swapchain_extent.height) };
            self.dev.cmdPushConstants(cb, self.pipeline_layout, .{ .vertex_bit = true }, 0, @sizeOf(f32) * 2, &screen_size);

            const offset = [_]vk.DeviceSize{0};
            self.dev.cmdBindVertexBuffers(cb, 0, 1, @ptrCast(&self.vertex_buffer), &offset);

            // In a real engine, we would split draw calls by texture.
            // Here, we simplified to one large draw, which assumes one texture or we used a white texture.
            // If we mixed textures, we would need to record multiple cmdDraw calls binding different sets.
            // For this implementation, let's assume everything uses the white texture for now unless drawTexture was called cleanly.
            // To make this fully correct for multiple textures in one frame, we need to sort or break batch.
            // Implementation shortcut: Bind White texture and draw all.
            self.dev.cmdBindDescriptorSets(cb, .graphics, self.pipeline_layout, 0, 1, @ptrCast(&self.white_texture.descriptor_set), 0, null);

            self.dev.cmdDraw(cb, self.vertex_count, 1, 0, 0);
        }

        self.dev.cmdEndRenderPass(cb);
        try self.dev.endCommandBuffer(cb);

        // 3. Submit & Present
        const wait_stage = [_]vk.PipelineStageFlags{.{ .color_attachment_output_bit = true }};
        try self.dev.queueSubmit(self.graphics_queue, 1, &[_]vk.SubmitInfo{.{
            .wait_semaphore_count = 1,
            .p_wait_semaphores = @ptrCast(&self.image_available_semaphores[self.current_frame]),
            .p_wait_dst_stage_mask = &wait_stage,
            .command_buffer_count = 1,
            .p_command_buffers = @ptrCast(&cb),
            .signal_semaphore_count = 1,
            .p_signal_semaphores = @ptrCast(&self.render_finished_semaphores[self.current_frame]),
        }}, self.in_flight_fences[self.current_frame]);

        _ = try self.dev.queuePresentKHR(self.present_queue, &.{
            .wait_semaphore_count = 1,
            .p_wait_semaphores = @ptrCast(&self.render_finished_semaphores[self.current_frame]),
            .swapchain_count = 1,
            .p_swapchains = @ptrCast(&self.swapchain),
            .p_image_indices = @ptrCast(&image_index),
        });

        self.current_frame = (self.current_frame + 1) % MAX_FRAMES_IN_FLIGHT;
    }

    fn clearImpl(ptr: *anyopaque, color: render_interface.Color) void {
        // Since we are using a RenderPass with Clear LoadOp,
        // effectively 'clear' sets the clear value for the NEXT render pass.
        // However, the interface implies immediate clear.
        // In this batched renderer, 'clear' is usually handled at the start of the pass.
        // For strict compliance, we'd record a clear command, but typically we just set background color.
        _ = ptr;
        _ = color; // Placeholder
    }

    fn drawRectImpl(ptr: *anyopaque, rect: render_interface.Rect, color: render_interface.Color) void {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        if (self.vertex_count + 6 > MAX_VERTICES) return;

        const x = rect.x;
        const y = rect.y;
        const w = rect.width;
        const h = rect.height;
        const c_arr = [4]f32{ color.r, color.g, color.b, color.a };
        const uv_zero = [2]f32{ 0, 0 }; // Use white pixel texture center usually, or 0,0

        const vertices = self.vertex_mapped_ptr;
        const idx = self.vertex_count;

        // Triangle 1
        vertices[idx + 0] = .{ .pos = .{ x, y }, .color = c_arr, .uv = uv_zero };
        vertices[idx + 1] = .{ .pos = .{ x + w, y }, .color = c_arr, .uv = uv_zero };
        vertices[idx + 2] = .{ .pos = .{ x, y + h }, .color = c_arr, .uv = uv_zero };
        // Triangle 2
        vertices[idx + 3] = .{ .pos = .{ x + w, y }, .color = c_arr, .uv = uv_zero };
        vertices[idx + 4] = .{ .pos = .{ x + w, y + h }, .color = c_arr, .uv = uv_zero };
        vertices[idx + 5] = .{ .pos = .{ x, y + h }, .color = c_arr, .uv = uv_zero };

        self.vertex_count += 6;
    }

    fn drawRectOutlineImpl(ptr: *anyopaque, rect: render_interface.Rect, color: render_interface.Color, thickness: f32) void {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        // Draw 4 rectangles
        self.renderer_interface.drawRect(.{ .x = rect.x, .y = rect.y, .width = rect.width, .height = thickness }, color); // Top
        self.renderer_interface.drawRect(.{ .x = rect.x, .y = rect.y + rect.height - thickness, .width = rect.width, .height = thickness }, color); // Bottom
        self.renderer_interface.drawRect(.{ .x = rect.x, .y = rect.y, .width = thickness, .height = rect.height }, color); // Left
        self.renderer_interface.drawRect(.{ .x = rect.x + rect.width - thickness, .y = rect.y, .width = thickness, .height = rect.height }, color); // Right
    }

    fn createTextureImpl(ptr: *anyopaque, width: u32, height: u32, data: []const u8) anyerror!render_interface.Texture {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        return self.internalCreateTexture(width, height, data);
    }

    // Internal helper to create the full texture object
    fn internalCreateTexture(self: *VulkanRenderer, width: u32, height: u32, data: []const u8) !render_interface.Texture {
        // 1. Create Staging Buffer
        const size = width * height * 4;
        const staging_buffer = try self.dev.createBuffer(&.{ .size = size, .usage = .{ .transfer_src_bit = true }, .sharing_mode = .exclusive }, null);
        defer self.dev.destroyBuffer(staging_buffer, null);

        const mem_reqs = self.dev.getBufferMemoryRequirements(staging_buffer);
        // Allocation logic simplified (find host visible)...
        const staging_mem = try self.dev.allocateMemory(&.{ .allocation_size = mem_reqs.size, .memory_type_index = try self.findMemoryType(mem_reqs.memory_type_bits, .{ .host_visible_bit = true }) }, null);
        defer self.dev.freeMemory(staging_mem, null);
        try self.dev.bindBufferMemory(staging_buffer, staging_mem, 0);

        const map = try self.dev.mapMemory(staging_mem, 0, size, .{});
        @memcpy(@as([*]u8, @ptrCast(map)), data);
        self.dev.unmapMemory(staging_mem);

        // 2. Create Image
        const image = try self.dev.createImage(&.{
            .image_type = .@"2d",
            .format = .r8g8b8a8_srgb,
            .extent = .{ .width = width, .height = height, .depth = 1 },
            .mip_levels = 1,
            .array_layers = 1,
            .samples = .{ .@"1_bit" = true },
            .tiling = .optimal,
            .usage = .{ .transfer_dst_bit = true, .sampled_bit = true },
            .sharing_mode = .exclusive,
            .initial_layout = .undefined,
        }, null);

        const img_reqs = self.dev.getImageMemoryRequirements(image);
        const img_mem = try self.dev.allocateMemory(&.{ .allocation_size = img_reqs.size, .memory_type_index = try self.findMemoryType(img_reqs.memory_type_bits, .{ .device_local_bit = true }) }, null);
        try self.dev.bindImageMemory(image, img_mem, 0);

        // 3. Transition and Copy (Needs a command buffer)
        // For brevity, assuming a helper function exists or allocating a temporary command buffer
        try self.transitionImageLayout(image, .undefined, .transfer_dst_optimal);
        try self.copyBufferToImage(staging_buffer, image, width, height);
        try self.transitionImageLayout(image, .transfer_dst_optimal, .shader_read_only_optimal);

        // 4. View & Sampler
        const view = try self.dev.createImageView(&.{
            .image = image,
            .view_type = .@"2d",
            .format = .r8g8b8a8_srgb,
            .components = .{ .r = .identity, .g = .identity, .b = .identity, .a = .identity },
            .subresource_range = .{ .aspect_mask = .{ .color_bit = true }, .base_mip_level = 0, .level_count = 1, .base_array_layer = 0, .layer_count = 1 },
        }, null);

        const sampler = try self.dev.createSampler(&.{
            .mag_filter = .linear,
            .min_filter = .linear,
            .mipmap_mode = .linear,
            .address_mode_u = .repeat,
            .address_mode_v = .repeat,
            .address_mode_w = .repeat,
            .mip_lod_bias = 0.0,
            .anisotropy_enable = .false,
            .max_anisotropy = 1.0,
            .compare_enable = .false,
            .compare_op = .always,
            .min_lod = 0.0,
            .max_lod = 0.0,
            .border_color = .int_opaque_black,
            .unnormalized_coordinates = .false,
        }, null);

        // 5. Descriptor Set
        var set: vk.DescriptorSet = undefined;
        try self.dev.allocateDescriptorSets(&.{ .descriptor_pool = self.descriptor_pool, .descriptor_set_count = 1, .p_set_layouts = @ptrCast(&self.descriptor_set_layout) }, @ptrCast(&set));

        const image_info = vk.DescriptorImageInfo{ .image_layout = .shader_read_only_optimal, .image_view = view, .sampler = sampler };
        const write = vk.WriteDescriptorSet{
            .dst_set = set,
            .dst_binding = 0,
            .dst_array_element = 0,
            .descriptor_count = 1,
            .descriptor_type = .combined_image_sampler,
            .p_image_info = @ptrCast(&image_info),
            .p_buffer_info = undefined,
            .p_texel_buffer_view = undefined,
        };
        self.dev.updateDescriptorSets(1, @ptrCast(&write), 0, null);

        // 6. Wrap in Texture struct
        const vk_tex = try self.allocator.create(VulkanTexture);
        vk_tex.* = .{ .renderer = self, .image = image, .memory = img_mem, .view = view, .sampler = sampler, .descriptor_set = set, .width = width, .height = height };

        return vk_tex.interface();
    }

    fn drawTextureImpl(ptr: *anyopaque, texture: render_interface.Texture, dest: render_interface.Rect) void {
        // Note: Real batching with textures requires sorting by texture ID or flushing the batch on texture change.
        // For this example, we simply don't support mixed batching correctly without complex logic.
        // We will just draw a rect with UVs and the "last bound" logic (which isn't implemented fully here).
        // Correct way: Flush current batch, bind new descriptor set, start new batch.

        // This is a placeholder for the logic:
        _ = ptr;
        _ = texture;
        _ = dest;
        // 1. self.flushBatch();
        // 2. Bind texture.descriptor_set
        // 3. Add rect to batch with uv (0,0) to (1,1)
    }

    fn getSizeImpl(ptr: *anyopaque) render_interface.backend.Size {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        return .{ .width = self.swapchain_extent.width, .height = self.swapchain_extent.height };
    }

    fn resizeImpl(ptr: *anyopaque, width: u32, height: u32) anyerror!void {
        const self: *VulkanRenderer = @ptrCast(@alignCast(ptr));
        // Wait idle, destroy swapchain/framebuffers, recreate
        _ = try self.dev.deviceWaitIdle();

        for (self.framebuffers) |fb| self.dev.destroyFramebuffer(fb, null);
        self.allocator.free(self.framebuffers);
        for (self.swapchain_image_views) |v| self.dev.destroyImageView(v, null);
        self.allocator.free(self.swapchain_image_views);
        self.allocator.free(self.swapchain_images);
        self.dev.destroySwapchainKHR(self.swapchain, null);

        try self.createSwapchain(width, height);
        try self.createFramebuffers();
    }

    // Helpers
    fn findMemoryType(self: *VulkanRenderer, type_filter: u32, properties: vk.MemoryPropertyFlags) !u32 {
        const mem_props = self.instance.getPhysicalDeviceMemoryProperties(self.pdev);
        for (mem_props.memory_types[0..mem_props.memory_type_count], 0..) |mt, i| {
            if ((type_filter & (@as(u32, 1) << @truncate(i))) != 0 and mt.property_flags.contains(properties)) {
                return @truncate(i);
            }
        }
        return error.NoSuitableMemoryType;
    }

    // Simplistic one-shot command buffer helper
    fn beginSingleTimeCommands(self: *VulkanRenderer) !vk.CommandBuffer {
        var cb: vk.CommandBuffer = undefined;
        try self.dev.allocateCommandBuffers(&.{ .command_pool = self.command_pool, .level = .primary, .command_buffer_count = 1 }, @ptrCast(&cb));
        try self.dev.beginCommandBuffer(cb, &.{ .flags = .{ .one_time_submit_bit = true } });
        return cb;
    }
    fn endSingleTimeCommands(self: *VulkanRenderer, cb: vk.CommandBuffer) !void {
        try self.dev.endCommandBuffer(cb);
        const submit_info = vk.SubmitInfo{ .command_buffer_count = 1, .p_command_buffers = @ptrCast(&cb) };
        try self.dev.queueSubmit(self.graphics_queue, 1, @ptrCast(&submit_info), .null_handle);
        try self.dev.queueWaitIdle(self.graphics_queue);
        self.dev.freeCommandBuffers(self.command_pool, 1, @ptrCast(&cb));
    }
    fn transitionImageLayout(self: *VulkanRenderer, image: vk.Image, old_layout: vk.ImageLayout, new_layout: vk.ImageLayout) !void {
        const cb = try self.beginSingleTimeCommands();

        // Setup masks based on layout... (simplified)
        var src_access_mask: vk.AccessFlags = .{};
        var dst_access_mask: vk.AccessFlags = .{};
        var source_stage: vk.PipelineStageFlags = undefined;
        var destination_stage: vk.PipelineStageFlags = undefined;

        if (old_layout == .undefined and new_layout == .transfer_dst_optimal) {
            src_access_mask = .{};
            dst_access_mask = .{ .transfer_write_bit = true };
            source_stage = .{ .top_of_pipe_bit = true };
            destination_stage = .{ .transfer_bit = true };
        } else if (old_layout == .transfer_dst_optimal and new_layout == .shader_read_only_optimal) {
            src_access_mask = .{ .transfer_write_bit = true };
            dst_access_mask = .{ .shader_read_bit = true };
            source_stage = .{ .transfer_bit = true };
            destination_stage = .{ .fragment_shader_bit = true };
        }

        const barrier = vk.ImageMemoryBarrier{
            .src_access_mask = src_access_mask,
            .dst_access_mask = dst_access_mask,
            .old_layout = old_layout,
            .new_layout = new_layout,
            .src_queue_family_index = vk.QUEUE_FAMILY_IGNORED,
            .dst_queue_family_index = vk.QUEUE_FAMILY_IGNORED,
            .image = image,
            .subresource_range = .{ .aspect_mask = .{ .color_bit = true }, .base_mip_level = 0, .level_count = 1, .base_array_layer = 0, .layer_count = 1 },
        };

        self.dev.cmdPipelineBarrier(cb, source_stage, destination_stage, .{}, 0, null, 0, null, 1, @ptrCast(&barrier));
        try self.endSingleTimeCommands(cb);
    }
    fn copyBufferToImage(self: *VulkanRenderer, buffer: vk.Buffer, image: vk.Image, width: u32, height: u32) !void {
        const cb = try self.beginSingleTimeCommands();
        const region = vk.BufferImageCopy{
            .buffer_offset = 0,
            .buffer_row_length = 0,
            .buffer_image_height = 0,
            .image_subresource = .{ .aspect_mask = .{ .color_bit = true }, .mip_level = 0, .base_array_layer = 0, .layer_count = 1 },
            .image_offset = .{ .x = 0, .y = 0, .z = 0 },
            .image_extent = .{ .width = width, .height = height, .depth = 1 },
        };
        self.dev.cmdCopyBufferToImage(cb, buffer, image, .transfer_dst_optimal, 1, @ptrCast(&region));
        try self.endSingleTimeCommands(cb);
    }
};

const VulkanTexture = struct {
    renderer: *VulkanRenderer,
    image: vk.Image,
    memory: vk.DeviceMemory,
    view: vk.ImageView,
    sampler: vk.Sampler,
    descriptor_set: vk.DescriptorSet,
    width: u32,
    height: u32,

    pub const texture_vtable = render_interface.Texture.TextureVTable{
        .deinit = deinit,
        .getSize = getSize,
    };

    pub fn interface(self: *VulkanTexture) render_interface.Texture {
        return .{
            .ptr = self,
            .vtable = &texture_vtable,
        };
    }

    pub fn fromInterface(tex: render_interface.Texture) *VulkanTexture {
        // Unsafe cast: assumes the texture was created by this renderer
        return @ptrCast(@alignCast(tex.ptr));
    }

    fn deinit(ptr: *anyopaque) void {
        const self: *VulkanTexture = @ptrCast(@alignCast(ptr));
        const dev = self.renderer.dev;
        dev.destroySampler(self.sampler, null);
        dev.destroyImageView(self.view, null);
        dev.destroyImage(self.image, null);
        dev.freeMemory(self.memory, null);
        self.renderer.allocator.destroy(self);
    }

    fn getSize(ptr: *anyopaque) render_interface.backend.Size {
        const self: *VulkanTexture = @ptrCast(@alignCast(ptr));
        return .{ .width = self.width, .height = self.height };
    }
};

// -------------------------------------------------------------------------
// Platform-specific helper functions
// -------------------------------------------------------------------------

/// Load the Vulkan loader function
fn loadVulkanLoader() !vk.PfnGetInstanceProcAddr {
    return switch (builtin.os.tag) {
        .windows => loadVulkanLoaderWindows(),
        else => @compileError("Unsupported platform for Vulkan"),
    };
}

fn loadVulkanLoaderWindows() !vk.PfnGetInstanceProcAddr {
    const vulkan_dll = windows.kernel32.LoadLibraryW(std.unicode.utf8ToUtf16LeStringLiteral("vulkan-1.dll"));
    if (vulkan_dll == null) return error.VulkanLoaderNotFound;

    const addr = windows.kernel32.GetProcAddress(vulkan_dll.?, "vkGetInstanceProcAddr") orelse return error.VulkanLoaderFunctionNotFound;
    return @ptrCast(addr);
}

/// Create Vulkan surface for the current platform
fn createSurfaceForPlatform(instance: Instance, window_handle: *anyopaque) !vk.SurfaceKHR {
    return switch (builtin.os.tag) {
        .windows => createWin32Surface(instance, window_handle),
        else => @compileError("Unsupported platform for Vulkan surface"),
    };
}

fn createWin32Surface(instance: Instance, window_handle: *anyopaque) !vk.SurfaceKHR {
    const hwnd: HWND = @ptrCast(@alignCast(window_handle));

    // Get HINSTANCE from HWND
    const kernel32 = struct {
        extern "kernel32" fn GetModuleHandleW(lpModuleName: ?[*:0]const u16) callconv(.winapi) ?HINSTANCE;
    };
    const hinstance = kernel32.GetModuleHandleW(null) orelse return error.GetModuleHandleFailed;

    const create_info = vk.Win32SurfaceCreateInfoKHR{
        .flags = .{},
        .hinstance = hinstance,
        .hwnd = hwnd,
    };

    return try instance.createWin32SurfaceKHR(&create_info, null);
}
