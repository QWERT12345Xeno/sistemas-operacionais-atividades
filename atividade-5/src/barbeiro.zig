const std = @import("std");

const N_CADEIRAS: usize = 3;
const TOTAL_CLIENTES: usize = 7;

var clientes_esperando: usize = 0;
var mutex: std.Thread.Mutex = .{};
var sem_clientes: std.Thread.Semaphore = .{ .permits = 0 };
var sem_barbeiro: std.Thread.Semaphore = .{ .permits = 0 };

fn sleepMs(ms: u64) void {
    std.time.sleep(ms * std.time.ns_per_ms);
}

fn randMs(prng: *std.Random.DefaultPrng, min_ms: u64, max_ms: u64) u64 {
    return prng.random().intRangeAtMost(u64, min_ms, max_ms);
}

fn cliente(id_cliente: usize) void {
    var prng = std.Random.DefaultPrng.init(@intCast(std.time.nanoTimestamp() +% id_cliente));

    // 1. Entra na seção crítica para olhar a sala de espera com segurança
    {
        mutex.lock();
        defer mutex.unlock();

        if (clientes_esperando < N_CADEIRAS) {
            clientes_esperando += 1;
            std.debug.print(
                "[Cliente {d}] Sentou na espera. Esperando agora: {d}/{d}\n",
                .{ id_cliente, clientes_esperando, N_CADEIRAS },
            );
            // Avisa que há mais um cliente (e acorda o barbeiro se estiver dormindo)
            sem_clientes.post();
        } else {
            std.debug.print(
                "[Cliente {d}] Sala cheia ({d}/{d}). Foi embora!\n",
                .{ id_cliente, N_CADEIRAS, N_CADEIRAS },
            );
            return;
        }
    }

    // 2. Espera o barbeiro chamar para a cadeira de corte
    sem_barbeiro.wait();

    // 3. Recebe o corte (fora do mutex para não travar outros clientes)
    std.debug.print("[Cliente {d}] Está tendo o cabelo cortado...\n", .{id_cliente});
    sleepMs(randMs(&prng, 1000, 2000));
    std.debug.print("[Cliente {d}] Corte finalizado e saiu da barbearia.\n", .{id_cliente});
}

fn barbeiro() void {
    var prng = std.Random.DefaultPrng.init(@intCast(std.time.nanoTimestamp()));

    while (true) {
        // 1. Dorme se não houver clientes esperando
        sem_clientes.wait();

        // 2. Atualiza o contador da sala de espera com exclusão mútua
        {
            mutex.lock();
            defer mutex.unlock();

            clientes_esperando -= 1;
            std.debug.print(
                "[Barbeiro] Chamou 1 cliente. Vagas livres na espera: {d}/{d}\n",
                .{ N_CADEIRAS - clientes_esperando, N_CADEIRAS },
            );
            // Sinaliza ao cliente que ele pode ir para a cadeira de corte
            sem_barbeiro.post();
        }

        // 3. Corta o cabelo (fora do mutex para não bloquear chegadas/saídas)
        std.debug.print("[Barbeiro] Cortando cabelo...\n", .{});
        sleepMs(randMs(&prng, 1200, 2200));
        std.debug.print("[Barbeiro] Terminou um corte.\n", .{});
    }
}

pub fn main() !void {
    var prng = std.Random.DefaultPrng.init(@intCast(std.time.milliTimestamp()));

    // Cria e inicia a thread do barbeiro e faz detach (equivalente a daemon=True)
    const t_barbeiro = try std.Thread.spawn(.{}, barbeiro, .{});
    t_barbeiro.detach();

    // Simula clientes chegando em intervalos variados
    var threads_clientes: [TOTAL_CLIENTES]std.Thread = undefined;
    for (&threads_clientes, 1..) |*t, i| {
        t.* = try std.Thread.spawn(.{}, cliente, .{i});
        sleepMs(randMs(&prng, 200, 800));
    }

    // Espera todos os clientes terminarem seu fluxo
    for (threads_clientes) |t| {
        t.join();
    }

    sleepMs(2500);
    std.debug.print("Simulação encerrada.\n", .{});
}
