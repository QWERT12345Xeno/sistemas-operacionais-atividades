const std = @import("std");

const TAM_BUFFER: usize = 3;
const TOTAL_ITENS: usize = 8;

var buffer: [TAM_BUFFER]usize = undefined;
var inicio: usize = 0;
var fim: usize = 0;

var mutex: std.Thread.Mutex = .{};
var sem_vazio: std.Thread.Semaphore = .{ .permits = TAM_BUFFER };
var sem_cheio: std.Thread.Semaphore = .{ .permits = 0 };

fn sleepMs(ms: u64) void {
    std.time.sleep(ms * std.time.ns_per_ms);
}

fn produtor() void {
    for (1..TOTAL_ITENS + 1) |item| {
        sem_vazio.wait(); // espera vaga no buffer

        {
            mutex.lock();
            defer mutex.unlock();
            buffer[fim] = item;
            std.debug.print("[Produtor] Produziu item {d} na posição {d}.\n", .{ item, fim });
            fim = (fim + 1) % TAM_BUFFER;
        }

        sem_cheio.post(); // avisa que há mais 1 item pronto
        sleepMs(250);
    }
}

fn consumidor() void {
    for (0..TOTAL_ITENS) |_| {
        sem_cheio.wait(); // espera ter item no buffer

        var item: usize = undefined;
        var pos: usize = undefined;
        {
            mutex.lock();
            defer mutex.unlock();
            item = buffer[inicio];
            pos = inicio;
            inicio = (inicio + 1) % TAM_BUFFER;
            std.debug.print("[Consumidor] Consumiu item {d} da posição {d}.\n", .{ item, pos });
        }

        sem_vazio.post(); // libera 1 vaga no buffer
        sleepMs(400);
    }
}

pub fn main() !void {
    const t_prod = try std.Thread.spawn(.{}, produtor, .{});
    const t_cons = try std.Thread.spawn(.{}, consumidor, .{});

    t_prod.join();
    t_cons.join();

    std.debug.print("Simulação produtor-consumidor encerrada.\n", .{});
}
