const std = @import("std");

pub fn main() !void {
    const stdin = std.io.getStdIn().reader();
    const stdout = std.io.getStdOut().writer();

    var buf: [256]u8 = undefined;
    if (try stdin.readUntilDelimiterOrEof(&buf, '\n')) |linha| {
        try stdout.print("entrada: {s}\n", .{linha});
    }
}
