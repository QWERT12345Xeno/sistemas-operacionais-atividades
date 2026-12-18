const std = @import("std");

pub fn produzirDados(dados: *[100]i32) void {
    var prng = std.Random.DefaultPrng.init(@intCast(std.time.milliTimestamp()));
    const rand = prng.random();
    for (dados) |*item| {
        item.* = rand.intRangeAtMost(i32, 0, 110);
    }
}

fn consumirDados(dados: *const [100]i32) void {
    var resultado: i32 = 0;
    for (dados) |item| {
        resultado += item;
    }
    std.debug.print("recebeu -> {d}\n", .{resultado});
}

pub fn main() void {
    std.debug.print("iniciou\n", .{});
    var dados: [100]i32 = undefined;
    produzirDados(&dados);
    consumirDados(&dados);
    std.debug.print("finalizou\n", .{});
}
