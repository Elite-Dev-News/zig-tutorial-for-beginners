const std = @import("std");

// `zig build` runs this function. It describes a graph of steps.
pub fn build(b: *std.Build) void {
    // -Dtarget=... and -Doptimize=... come from these two lines.
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "wordcount",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    // `zig build` copies the program to zig-out/bin/.
    b.installArtifact(exe);

    // `zig build run -- sample.txt` builds, then runs it with the arguments.
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
    const run_step = b.step("run", "Run wordcount");
    run_step.dependOn(&run_cmd.step);

    // `zig build test` runs every `test` block in src/main.zig.
    const tests = b.addTest(.{ .root_module = exe.root_module });
    const test_step = b.step("test", "Run the tests");
    test_step.dependOn(&b.addRunArtifact(tests).step);
}
