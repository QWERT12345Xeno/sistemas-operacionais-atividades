const std = @import("std");

const N_LEITORES: usize = 4;
const N_ESCRITORES: usize = 2;

var dado_compartilhado: usize = 0;
var leitores_ativos: usize = 0;

var mutex_leitores: std.Thread.Mutex = .{};
var sem_recurso: std.Thread.Semaphore = .{ .permits = 1 };

fn sleepMs(ms: u64) void {
    std.time.sleep(ms * std.time.ns_per_ms);
}

fn leitor(id: usize) void {
    for (0..2) |_| {
        // Entrada da seção de leitura
        {
            mutex_leitores.lock();
            defer mutex_leitores.unlock();
            leitores_ativos += 1;
            if (leitores_ativos == 1) {
                sem_recurso.wait(); // primeiro leitor bloqueia escritores
            }
        }

        std.debug.print("[Leitor {d}] Lendo valor = {d} (leitores ativos: {d}).\n", .{ id, dado_compartilhado, leitores_ativos });
        sleepMs(300);

        // Saída da seção de leitura
        {
            mutex_leitores.lock();
            defer mutex_leitores.unlock();
            leitores_ativos -= 1;
            if (leitores_ativos == 0) {
                sem_recurso.post(); // último leitor libera escritores
            }
        }

        sleepMs(200);
    }
}

fn escritor(id: usize) void {
    for (1..3) |iter| {
        sem_recurso.wait(); // acesso exclusivo
        dado_compartilhado += 10;
        std.debug.print("[Escritor {d}] Escreveu valor = {d} (escrita {d}).\n", .{ id, dado_compartilhado, iter });
        sleepMs(400);
        sem_recurso.post();

        sleepMs(350);
    }
}

pub fn main() !void {
    var t_leitores: [N_LEITORES]std.Thread = undefined;
    var t_escritores: [N_ESCRITORES]std.Thread = undefined;

    for (&t_leitores, 0..) |*t, i| {
        t.* = try std.Thread.spawn(.{}, leitor, .{i + 1});
    }
    for (&t_escritores, 0..) |*t, i| {
        t.* = try std.Thread.spawn(.{}, escritor, .{i + 1});
    }

    for (t_leitores) |t| t.join();
    for (t_escritores) |t| t.join();

    std.debug.print("Simulação leitor-escritor encerrada. Valor final = {d}.\n", .{dado_compartilhado});
}
