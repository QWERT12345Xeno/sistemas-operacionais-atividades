# Relatório sobre implementação de comunicação entre tarefas em Zig

## Introdução

Este relato faz parte do processo avaliativo da disciplina de sistemas operacionais no curso superior em análise e desenvolvimento de sistemas, ofertado na Diretoria acadêmica de gestão e tecnologia da informação no campus natal-central do instituto federal de educação, ciência e tecnologia do rio grande do norte.

Tem como objetivo principal relatar as implementações de comunicação entre tarefas na linguagem Zig.

O grupo de trabalho foi formado por Adriel.

## Comunicação entre tarefas em Zig

### Informações gerais

O objetivo da comunicação entre tarefas (IPC — *Inter-Process Communication*) é permitir que diferentes linhas de execução (threads) ou processos independentes troquem dados e coordenem suas execuções de forma segura, seja compartilhando memória no mesmo processo, usando *pipes* no mesmo computador ou trocando mensagens via rede (*sockets* TCP) entre máquinas diferentes.

O uso do Docker neste trabalho garante um ambiente isolado, leve e reprodutível, evitando conflitos de versão do compilador Zig ou dependências no sistema operacional host. A configuração utilizou a imagem base `debian:bookworm-slim` com o binário oficial do Zig `0.13.0` (`x86_64`), copiando os arquivos `.zig` para `/app` dentro do contêiner.

### Comunicação entre tarefas com linhas de execução no mesmo processo

Para a comunicação entre threads no mesmo processo (baseada no `produtor-consumidor.py`), foi utilizada memória compartilhada (um array global `dados: [100]i32`) sincronizada com `std.Thread.Mutex` e `std.Thread.Condition`. Essa sincronização impede que a thread consumidora leia o array antes que a thread produtora termine de preenchê-lo com valores aleatórios entre 0 e 110.

Também foi implementado o arquivo `sequencial.zig` para comparação direta com a versão sequencial:

#### `sequencial.zig`
```zig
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
```

#### `produtor-consumidor.zig`
```zig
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
```

#### Execução e saída no terminal
Dentro do contêiner Docker, ambos os arquivos foram executados com `zig run`:

```text
root@966ee5fb99e0:/app# zig run sequencial.zig
zig run produtor-consumidor.zig
iniciou
recebeu -> 5798
finalizou
iniciou
# produzir - iniciado
### consumir - iniciado
# produzir - terminado
### resultado -> 5876
### consumir - terminado
finalizou
```

#### Problemas e soluções
Não houve erros de compilação ou execução. O único cuidado necessário em relação ao exemplo original em Python foi o uso explícito de `Mutex` e `Condition` (`cond.wait` / `cond.signal`) para evitar condição de corrida (*race condition*) caso a thread consumidora executasse antes do término da produção.

### Comunicação entre tarefas em processos diferentes no mesmo computador

Para a comunicação entre processos distintos no mesmo computador, foi utilizado o mecanismo de *pipe* do sistema operacional (`|`), conectando a saída padrão (`stdout`) do processo `produtor` diretamente à entrada padrão (`stdin`) do processo `consumidor`.

#### `produtor.zig`
```zig
const std = @import("std");

pub fn main() !void {
    const stdout = std.io.getStdOut().writer();
    try stdout.print("alo mundo\n", .{});
}
```

#### `consumidor.zig`
```zig
const std = @import("std");

pub fn main() !void {
    const stdin = std.io.getStdIn().reader();
    const stdout = std.io.getStdOut().writer();

    var buf: [256]u8 = undefined;
    if (try stdin.readUntilDelimiterOrEof(&buf, '\n')) |linha| {
        try stdout.print("entrada: {s}\n", .{linha});
    }
}
```

#### Execução e saída no terminal
Os dois programas foram compilados previamente com `zig build-exe` para que apenas a saída dos binários passasse pelo *pipe*:

```text
root@966ee5fb99e0:/app# zig build-exe produtor.zig
zig build-exe consumidor.zig
./produtor | ./consumidor
entrada: alo mundo
```

#### Problemas e soluções
Não houve erros na execução. A compilação prévia com `zig build-exe` evitou que eventuais mensagens de compilação do `zig run` interferissem no fluxo de dados do *pipe*.

### Comunicação entre tarefas em processos diferentes em computadores diferentes

Para demonstrar a comunicação entre processos que podem rodar em computadores diferentes (em rede), foram implementados um servidor e um cliente usando *sockets* TCP na porta `8080`. O servidor escuta conexões em `0.0.0.0:8080`, lê a mensagem enviada pelo cliente e devolve uma confirmação. No teste local dentro do contêiner, o cliente conectou em `127.0.0.1:8080`.

#### `servidor.zig`
```zig
const std = @import("std");

pub fn main() !void {
    const address = try std.net.Address.parseIp4("0.0.0.0", 8080);
    var server = try address.listen(.{ .reuse_address = true });
    defer server.deinit();

    std.debug.print("Servidor aguardando conexao na porta 8080...\n", .{});
    const conn = try server.accept();
    defer conn.stream.close();

    var buf: [256]u8 = undefined;
    const bytes_read = try conn.stream.read(&buf);
    std.debug.print("Recebido do cliente: {s}\n", .{buf[0..bytes_read]});

    const resposta = "Mensagem recebida pelo servidor Zig!";
    _ = try conn.stream.write(resposta);
}
```

#### `cliente.zig`
```zig
const std = @import("std");

pub fn main() !void {
    const address = try std.net.Address.parseIp4("127.0.0.1", 8080);
    const stream = try std.net.tcpConnectToAddress(address);
    defer stream.close();

    const mensagem = "Ola via Socket TCP em Zig!";
    _ = try stream.write(mensagem);

    var buf: [256]u8 = undefined;
    const bytes_read = try stream.read(&buf);
    std.debug.print("Resposta do servidor: {s}\n", .{buf[0..bytes_read]});
}
```

#### Execução e saída no terminal
Os binários foram compilados com `zig build-exe`. O servidor foi iniciado em segundo plano (`./servidor &`), seguido de `sleep 1` e da execução do cliente:

```text
root@966ee5fb99e0:/app# zig build-exe servidor.zig
zig build-exe cliente.zig
./servidor &
sleep 1
./cliente
[1] 77
Servidor aguardando conexao na porta 8080...
Recebido do cliente: Ola via Socket TCP em Zig!
Resposta do servidor: Mensagem recebida pelo servidor Zig!
[1]+  Done                    ./servidor
```

#### Problemas e soluções
Não houve erros na compilação ou na troca de mensagens via TCP.

## Considerações finais

Todos os cenários de comunicação entre tarefas foram implementados em Zig e executados com sucesso dentro do contêiner Docker: threads com memória compartilhada sincronizada (`Mutex` e `Condition`), processos no mesmo computador via *pipe* (`stdout`/`stdin`) e processos comunicando via rede com *sockets* TCP.

O principal aprendizado foi perceber na prática como o escopo da comunicação define o mecanismo adequado: threads exigem controle explícito de sincronização para evitar condições de corrida, enquanto processos distintos são isolados pelo sistema operacional e dependem de canais como *pipes* ou *sockets* para trocar dados.

Como recomendação para próximos alunos, vale sempre compilar os programas com `zig build-exe` antes de encadeá-los com *pipes* ou executá-los em segundo plano, além de lembrar de usar `Mutex` e variáveis de condição sempre que mais de uma thread compartilhar estado mutável.