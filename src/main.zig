//! wordcount: a tiny `wc` that also tells you the most common word.
//! Usage: wordcount <file>
const std = @import("std");

/// What we count in a piece of text.
pub const Stats = struct {
    lines: usize = 0,
    words: usize = 0,
    bytes: usize = 0,
};

/// A word and how many times it appears.
pub const Top = struct {
    word: []const u8,
    count: usize,
};

/// Words are separated by spaces, tabs and line breaks.
const separators = " \t\r\n";

/// Count lines, words and bytes. This needs no memory at all.
pub fn count(text: []const u8) Stats {
    var stats: Stats = .{ .bytes = text.len };
    for (text) |c| {
        if (c == '\n') stats.lines += 1;
    }
    var words = std.mem.tokenizeAny(u8, text, separators);
    while (words.next()) |_| stats.words += 1;
    return stats;
}

/// Find the most common word. Returns null when there are no words.
/// On a tie, the word that reached the count first wins.
/// The word is a slice of `text`, not a copy.
pub fn topWord(gpa: std.mem.Allocator, text: []const u8) !?Top {
    var counts: std.StringHashMapUnmanaged(usize) = .empty;
    defer counts.deinit(gpa);

    var best: ?Top = null;
    var words = std.mem.tokenizeAny(u8, text, separators);
    while (words.next()) |word| {
        const entry = try counts.getOrPut(gpa, word);
        if (!entry.found_existing) entry.value_ptr.* = 0;
        entry.value_ptr.* += 1;

        const seen = entry.value_ptr.*;
        const best_so_far = if (best) |b| b.count else 0;
        if (seen > best_so_far) best = .{ .word = word, .count = seen };
    }
    return best;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa; // leak-checked in Debug builds
    const io = init.io; // every file and terminal call goes through io

    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len != 2) {
        std.debug.print("usage: wordcount <file>\n", .{});
        std.process.exit(2);
    }
    const path = args[1];

    const max_size = 10 * 1024 * 1024; // 10 MiB is plenty for a text file
    const text = std.Io.Dir.cwd().readFileAlloc(
        io,
        path,
        gpa,
        .limited(max_size),
    ) catch |err| {
        std.debug.print("wordcount: cannot read {s}: {t}\n", .{ path, err });
        std.process.exit(1);
    };
    defer gpa.free(text);

    const stats = count(text);
    const top = try topWord(gpa, text);

    var buffer: [1024]u8 = undefined;
    var stdout: std.Io.File.Writer = .init(.stdout(), io, &buffer);
    const out = &stdout.interface;

    try out.print("{d} lines, {d} words, {d} bytes\n", .{
        stats.lines, stats.words, stats.bytes,
    });
    if (top) |t| {
        try out.print("most common word: {s} ({d} times)\n", .{
            t.word, t.count,
        });
    } else {
        try out.print("most common word: (none)\n", .{});
    }
    try out.flush(); // the buffer only reaches the terminal here
}

const testing = std.testing;

test "count lines, words and bytes" {
    const stats = count("the cat\nthe dog\n");
    try testing.expectEqual(2, stats.lines);
    try testing.expectEqual(4, stats.words);
    try testing.expectEqual(16, stats.bytes);
}

test "extra spaces do not make extra words" {
    const stats = count("  one   two\t\tthree  ");
    try testing.expectEqual(0, stats.lines);
    try testing.expectEqual(3, stats.words);
}

test "the most common word wins" {
    const top = (try topWord(testing.allocator, "a b a c a b")).?;
    try testing.expectEqualStrings("a", top.word);
    try testing.expectEqual(3, top.count);
}

test "on a tie, the first word to get there wins" {
    const top = (try topWord(testing.allocator, "red blue blue red")).?;
    try testing.expectEqualStrings("blue", top.word);
    try testing.expectEqual(2, top.count);
}

test "empty text has no top word" {
    try testing.expectEqual(0, count("").words);
    try testing.expectEqual(null, try topWord(testing.allocator, ""));
}
