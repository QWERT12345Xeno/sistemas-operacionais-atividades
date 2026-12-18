const std = @import("std");

var dados: [100]i32 = undefined;
var pronto: bool = false;
var mutex: std.Thread.Mutex = .{};
var cond: std.Thread.Condition = .{};

fn produzirDados() void {
    std.debug.print("# produzir - iniciado\n", .{});
    var prng = std.Random.DefaultPrng.init(@intCast(std.time.milliTimestamp()));
    const rand = prng.random();

    mutex.lock();
    defer mutex.unlock();

    for (&dados) |*item| {
        item.* = rand.intRangeAtMost(i32, 0, 110);
    }
    pronto = true;
    std.debug.print("# produzir - terminado\n", .{});
    cond.signal();
}

fn consumirDados() void {
    std.debug.print("### consumir - iniciado\n", .{});

    mutex.lock();
    defer mutex.unlock();

    while (!pronto) {
        cond.wait(&mutex);
    }

    var resultado: i32 = 0;
    for (dados) |item| {
        resultado += item;
    }
    std.debug.print("### resultado -> {d}\n", .{resultado});
    std.debug.print("### consumir - terminado\n", .{});
}

pub fn main() !void {
    std.debug.print("iniciou\n", .{});

    const t_produtor = try std.Thread.spawn(.{}, produzirDados, .{});
    const t_consumidor = try std.Thread.spawn(.{}, consumirDados, .{});

    t_produtor.join();
    t_consumidor.join();

    std.debug.print("finalizou\n", .{});
}
