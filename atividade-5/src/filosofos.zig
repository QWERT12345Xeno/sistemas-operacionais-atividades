const std = @import("std");

const N_FILOSOFOS: usize = 5;
const REFEICOES: usize = 3;

var garfos: [N_FILOSOFOS]std.Thread.Mutex = [_]std.Thread.Mutex{.{}} ** N_FILOSOFOS;

fn sleepMs(ms: u64) void {
    std.time.sleep(ms * std.time.ns_per_ms);
}

fn randMs(prng: *std.Random.DefaultPrng, min_ms: u64, max_ms: u64) u64 {
    return prng.random().intRangeAtMost(u64, min_ms, max_ms);
}

fn filosofo(id: usize) void {
    var prng = std.Random.DefaultPrng.init(@intCast(std.time.nanoTimestamp() +% id));
    const esq = id;
    const dir = (id + 1) % N_FILOSOFOS;

    // Inverte a ordem para um dos lados (evita deadlock circular)
    const primeiro = if (id % 2 == 0) esq else dir;
    const segundo = if (id % 2 == 0) dir else esq;

    for (1..REFEICOES + 1) |r| {
        std.debug.print("[Filósofo {d}] Pensando...\n", .{id});
        sleepMs(randMs(&prng, 200, 600));

        garfos[primeiro].lock();
        defer garfos[primeiro].unlock();
        garfos[segundo].lock();
        defer garfos[segundo].unlock();

        std.debug.print("[Filósofo {d}] Comendo (refeição {d}/{d}) com garfos {d} e {d}.\n", .{ id, r, REFEICOES, esq, dir });
        sleepMs(randMs(&prng, 300, 700));
        std.debug.print("[Filósofo {d}] Terminou de comer e soltou os garfos.\n", .{id});
    }
}

pub fn main() !void {
    var threads: [N_FILOSOFOS]std.Thread = undefined;

    for (&threads, 0..) |*t, i| {
        t.* = try std.Thread.spawn(.{}, filosofo, .{i});
    }

    for (threads) |t| {
        t.join();
    }

    std.debug.print("Jantar dos filósofos encerrado.\n", .{});
}