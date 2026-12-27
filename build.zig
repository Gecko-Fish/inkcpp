const std = @import("std");
const build_zon = @import("build.zig.zon"); // TODO may need to manually add version to zon on update

fn addUpstreamCSource(mod: *std.Build.Module, upstream: *std.Build.Dependency, flags: []const []const u8) void {
    // inkcpp/CMakeLists.txt
    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp"),
        .flags = flags,
        .files = &.{
            "choice.cpp",
            "functional.cpp",
            "functions.cpp",
            "globals_impl.cpp",
            "output.cpp",
            "runner_impl.cpp",
            "stack.cpp",
            "story_impl.cpp",
            "snapshot_impl.cpp",
            "story_ptr.cpp",
            "system.cpp",
            "value.cpp",
            "string_table.cpp",
            "list_table.cpp",
            "list_impl.cpp",
            "list_operations.cpp",
            "container_operations.cpp",
            "numeric_operations.cpp",
            "string_operations.cpp",
            "string_operations.cpp",
            "numeric_operations.cpp",
            "hungarian_solver.cpp",
            "header.cpp",
        },
        .language = .cpp,
    });
    mod.addIncludePath(upstream.path("inkcpp/include"));
    mod.addIncludePath(upstream.path("shared/public"));
    mod.addIncludePath(upstream.path("shared/private"));

    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp/collections"),
        .flags = flags,
        .files = &.{"restorable.cpp"},
        .language = .cpp,
    });
}

fn addCompilerCSource(mod: *std.Build.Module, upstream: *std.Build.Dependency, flags: []const []const u8) void {
    addUpstreamCSource(mod, upstream, flags);
    // inkcpp_compiler/CmakeLists.txt
    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp_compiler"),
        .flags = flags,
        .files = &.{
            "compiler.cpp",
            "binary_stream.cpp",
            "json_compiler.cpp",
            "emitter.cpp",
            "reporter.cpp",
            "binary_emitter.cpp",
            "list_data.cpp",
            "command.cpp",
        },
        .language = .cpp,
    });
    mod.addIncludePath(upstream.path("inkcpp_compiler/include"));
}

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const upstream = b.dependency("inkcpp", .{});
    const linkage = std.builtin.LinkMode.static;

    // CMakeLists.txt project(inkcpp VERSION 0.1.12)
    const upstream_version = try comptime std.SemanticVersion.parse(build_zon.dependencies.inkcpp.version);

    const lib = b.addLibrary(.{
        .name = "inkcpp",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = true,
            .sanitize_c = .off,
        }),
        .linkage = linkage,
        .version = upstream_version,
    });

    // cpp flags
    var c_flags_arr: std.ArrayList([]const u8) = .empty;
    // TOOD fix or decide if cleaning up is important
    // defer c_flags_arr.deinit(b.allocator);
    // defer for (c_flags_arr.items) |flag| b.allocator.free(flag);

    // CMakeLists.txt CMAKE_CXX_STANDARD 17
    try c_flags_arr.append(b.allocator, "-std=c++17");

    // inkcpp_c/CMakeLists.txt
    try c_flags_arr.appendSlice(b.allocator, &.{ "-DINKCPP_BUILD_CLIB", "-DINKCPP_NO_EXCEPTIONS", "-DINKCPP_NO_RTTI" });

    // CMakeLists.txt
    const INK_NO_STD = b.option(bool, "INK_NO_STD", "Disables the use of C(++) std libs.") orelse false;
    if (INK_NO_STD) {
        try c_flags_arr.append(b.allocator, "-DINKCPP_NO_STD");
    }
    const INK_ENABLE_STL = b.option(bool, "INK_ENABLE_STL", "If `INK_ENABLE_STL` is defined then STL extensions are added such as stream operators and `std::string` support.") orelse false;
    if (INK_ENABLE_STL) {
        try c_flags_arr.append(b.allocator, "-DINK_ENABLE_STL");
    }
    const INK_ENABLE_UNREAL = b.option(bool, "INK_ENABLE_UNREAL", "If `INK_ENABLE_UNREAL`, then FStrings, Delegates and other Unreal classes will be supported.") orelse false;
    if (INK_ENABLE_UNREAL) {
        try c_flags_arr.append(b.allocator, "-DINK_ENABLE_UNREAL");
    }
    const INK_ENABLE_CSTD = b.option(bool, "INK_ENABLE_CSTD", "Guarding lingering C standard library calls in the runtime") orelse false;
    if (INK_ENABLE_CSTD) {
        try c_flags_arr.append(b.allocator, "-DINK_ENABLE_CSTD");
    }

    // // inkcpp_c/include/inkcpp.h
    // try c_flags.append(b.allocator, "-D__cplusplus");
    const c_flags = try c_flags_arr.toOwnedSlice(b.allocator); // stash basic flags
    defer b.allocator.free(c_flags);
    try c_flags_arr.appendSlice(b.allocator, c_flags);

    addUpstreamCSource(lib.root_module, upstream, c_flags);

    b.installArtifact(lib);
    lib.installHeadersDirectory(upstream.path("inkcpp/include"), "inkcpp", .{});
    lib.installHeadersDirectory(upstream.path("shared/public"), "public", .{});
    lib.installHeadersDirectory(upstream.path("shared/private"), "private", .{});

    // ---

    // Compiler
    if (b.option(bool, "INKCPP_COMPILER", "Build inkcpp compiler") orelse false) {
        // reset and fill with basic flags
        c_flags_arr.clearAndFree(b.allocator);
        try c_flags_arr.appendSlice(b.allocator, c_flags);

        const lib_compiler = b.addLibrary(.{
            .name = "inkcpp_compiler",
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libcpp = true,
                .sanitize_c = .off,
            }),
            .linkage = linkage,
            .version = upstream_version,
        });

        // inkcpp_compiler/CmakeLists.txt
        // try c_flags_arr.append(b.allocator, "-DINK_EXPOSE_JSON");

        // Add source to the compiler
        // //https://stackoverflow.com/questions/58324230/undefined-reference-to-winmain-when-trying-to-use-wwinmain-c-mingw
        // try c_flags_arr.append(b.allocator, "-municode");

        addCompilerCSource(lib_compiler.root_module, upstream, c_flags_arr.items);

        b.installArtifact(lib_compiler);
        lib_compiler.installHeadersDirectory(upstream.path("inkcpp_compiler/include"), "inkcpp_compiler", .{});
    }
    // ---

    // Comandline
    if (b.option(bool, "INKCPP_CL", "Build inkcpp cl") orelse false) {
        // reset and fill with basic flags
        c_flags_arr.clearAndFree(b.allocator);
        try c_flags_arr.appendSlice(b.allocator, c_flags);

        const inkcpp_cl_exe = b.addExecutable(.{
            .name = "inkcpp_cl",
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libcpp = true,
                .sanitize_c = .off,
            }),
            .linkage = linkage,
            .version = upstream_version,
        });

        try c_flags_arr.append(b.allocator, "-DINK_ENABLE_STL");
        const c_flags_cl = c_flags_arr.items;

        addCompilerCSource(inkcpp_cl_exe.root_module, upstream, c_flags_cl);

        inkcpp_cl_exe.root_module.addCSourceFiles(.{
            .root = upstream.path("inkcpp_cl"),
            .flags = c_flags_cl,
            .files = &.{ "inkcpp_cl.cpp", "test.cpp" },
        });

        b.installArtifact(inkcpp_cl_exe);

        const inkcpp_cl_run = b.addRunArtifact(inkcpp_cl_exe);
        const inkcpp_cl_step = b.step("inkpp_cl", "Compile ink files. See");
        inkcpp_cl_step.dependOn(&inkcpp_cl_run.step);

        // `zig build inkpp_cl -- arg1 arg2 etc`
        inkcpp_cl_run.addPassthruArgs();
    }

    // ---

    // C bindings
    if (b.option(bool, "INKCPP_C", "Build the inkcpp c bindings") orelse false) {
        // reset and fill with basic flags
        c_flags_arr.clearAndFree(b.allocator);
        try c_flags_arr.appendSlice(b.allocator, c_flags);

        const lib_c_bindings = b.addLibrary(.{
            .name = "inkcpp_c",
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libcpp = true,
                .sanitize_c = .off,
            }),
            .linkage = linkage,
            .version = upstream_version,
        });

        // // inkcpp_c/include/inkcpp.h
        // try c_flags_arr.append(b.allocator, "-D__cplusplus");

        // inkcpp_c/CMakeLists.txt
        const MSVC = b.option(bool, "MSVC", "This archive is built with MSVC's default dynamic CRT (/MD in Release).") orelse false;
        if (MSVC) {
            try c_flags_arr.appendSlice(b.allocator, &.{ "-fms-runtime-lib=dll", "-lmsvcrt", "-lvcruntime", "-lucrt", "-loldnames" });
        }

        const c_flags_c = c_flags_arr.items;

        addUpstreamCSource(lib_c_bindings.root_module, upstream, c_flags_c);
        lib_c_bindings.root_module.addCSourceFiles(.{
            .root = upstream.path("inkcpp_c"),
            .flags = c_flags_c,
            .files = &.{"inkcpp.cpp"},
        });
        lib_c_bindings.root_module.addIncludePath(upstream.path("inkcpp_c/include"));

        b.installArtifact(lib_c_bindings);
        lib_c_bindings.installHeadersDirectory(upstream.path("inkcpp_c/include"), "inkcpp_c", .{});
    }

    // ---

    // Python
    if (b.option(bool, "INKCPP_PY", "Build python bindings") orelse false) {
        const inkcpp_python = b.addLibrary(.{
            .name = "inkcpp_python",
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libcpp = true,
                .sanitize_c = .off,
            }),
            .linkage = linkage,
            .version = upstream_version,
        });

        const py_include =
            b.option([]const u8, "python-include-dir", "Python headers dir (else autodetected)") orelse
            pythonValue(b, "import sysconfig;print(sysconfig.get_path('include'),end='')");

        if (py_include) |include_path| {
            // pybind11/include/pybind11/conduit/README.txt
            // STRONG REQUIREMENT:
            //   This header is a wrapper around `#include <Python.h>`, therefore it
            //   MUST BE INCLUDED BEFORE ANY STANDARD HEADERS are included.
            // See also:
            //   https://docs.python.org/3/c-api/intro.html#include-files
            // Quoting from there:
            //   Note: Since Python may define some pre-processor definitions which affect
            //   the standard headers on some systems, you must include Python.h before
            //   any standard headers are included.

            // Add Python.h first
            inkcpp_python.root_module.addIncludePath(.{
                .src_path = .{
                    .owner = b,
                    .sub_path = include_path,
                },
            });

            const pybind11 = try b.dependencyLazy("pybind11", .{});
            const pybind11_headers = pybind11.path("include");
            inkcpp_python.root_module.addIncludePath(pybind11_headers);

            try c_flags_arr.append(b.allocator, "-DINK_ENABLE_STL");

            const c_flags_py = c_flags_arr.items;

            addCompilerCSource(inkcpp_python.root_module, upstream, c_flags_py);

            inkcpp_python.root_module.addCSourceFiles(.{
                .root = upstream.path("inkcpp_python"),
                .flags = c_flags_py,
                .files = &.{"src/module.cpp"},
            });

            b.installArtifact(inkcpp_python);
            // TODO this creates zig-out/lib/inkcpp_python.lib but the examples expect a module called inkcpp_py
            // https://github.com/BratishkaErik/zig-python/blob/main/build.zig
        }
    }
}

// https://ziggit.dev/t/packaging-zig-as-python-packages/7084/10
// https://github.com/arrufat/zignal/blob/master/bindings/python/build.zig
/// Run `python -c <snippet>` (honoring `$PYTHON`) and return its trimmed stdout, or null on failure.
fn pythonValue(b: *std.Build, snippet: []const u8) ?[]const u8 {
    const exe = b.graph.environ_map.get("PYTHON") orelse "python";
    var code: u8 = undefined;
    const out = b.runAllowFail(&.{ exe, "-c", snippet }, &code, .ignore) catch return null;
    const trimmed = std.mem.trim(u8, out, " \r\n");
    return if (trimmed.len == 0) null else trimmed;
}
