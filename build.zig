const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const package_version = readPackageVersion();
    const build_options = b.addOptions();
    build_options.addOption(std.SemanticVersion, "version", package_version);

    // Create the vigil module
    const vigil_mod = b.addModule("vigil", .{
        .root_source_file = b.path("src/vigil.zig"),
        .target = target,
        .optimize = optimize,
        // compat.zig routes sockets and time through libc (std.c); on
        // Linux/Windows that link must be explicit or the module only
        // builds inside hosts that happen to link libc themselves.
        .link_libc = true,
    });
    vigil_mod.addOptions("vigil_build_options", build_options);

    // Add tests
    const lib_unit_tests = b.addTest(.{
        .root_module = vigil_mod,
    });

    const run_lib_unit_tests = b.addRunArtifact(lib_unit_tests);
    const root_test_step = b.step("test-root", "Run current API unit tests");
    root_test_step.dependOn(&run_lib_unit_tests.step);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_lib_unit_tests.step);
}

fn readPackageVersion() std.SemanticVersion {
    return std.SemanticVersion.parse(@import("build.zig.zon").version) catch |err|
        std.debug.panic("invalid build.zig.zon .version: {}", .{err});
}
