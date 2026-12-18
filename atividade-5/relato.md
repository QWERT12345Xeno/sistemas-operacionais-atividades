# Relatório de Implementação — Problemas Clássicos de Concorrência em Zig

## Introdução

Este relato faz parte do processo avaliativo da disciplina de Sistemas Operacionais do curso superior de Tecnologia em Análise e Desenvolvimento de Sistemas (TADS), ofertado na Diretoria Acadêmica de Gestão e Tecnologia da Informação (DIATINF) no campus Natal-Central do Instituto Federal de Educação, Ciência e Tecnologia do Rio Grande do Norte (IFRN).

O objetivo é relatar a implementação e execução dos quatro problemas clássicos de concorrência (**Barbeiro Dorminhoco**, **Jantar dos Filósofos**, **Produtor e Consumidor** e **Leitor e Escritor**) utilizando a linguagem **Zig (0.13.0)** em ambiente isolado via **Docker**.

O grupo de trabalho foi formado por **Adriel**.

## Ambiente de Execução (Docker)

Todos os programas foram compilados e executados dentro de um contêiner Docker baseado em `debian:bookworm-slim` com o compilador oficial do Zig `0.13.0` (`x86_64`). Os arquivos-fonte em Zig foram mantidos na pasta `src/` e copiados para `/app` na construção da imagem (`COPY src/*.zig /app/`).

### Construção da imagem

```text
docker build -t zig-concorrencia .
```

Resultado: imagem construída com sucesso em `1.0s` (`[+] Building 1.0s (9/9) FINISHED`).

## Implementação dos Problemas Clássicos de Concorrência

### 1. Problema do Barbeiro Dorminhoco (`src/barbeiro.zig`)

Implementado com 1 thread para o barbeiro (`detach()`, equivalente ao `daemon=True` em Python) e 7 threads para os clientes, com sala de espera de capacidade `N_CADEIRAS = 3`.

- **Sincronização:** `std.Thread.Mutex` protege o contador compartilhado `clientes_esperando`, e dois semáforos (`sem_clientes` e `sem_barbeiro`, ambos iniciados em `0`) coordenam o despertar do barbeiro e a chamada do cliente para o corte. O tempo de corte (`sleepMs`) permanece fora da seção crítica para não bloquear a chegada de novos clientes.

#### Saída obtida no terminal

```text
root@a123dd77158e:/app# zig run barbeiro.zig
[Cliente 1] Sentou na espera. Esperando agora: 1/3
[Barbeiro] Chamou 1 cliente. Vagas livres na espera: 3/3
[Barbeiro] Cortando cabelo...
[Cliente 1] Está tendo o cabelo cortado...
[Cliente 2] Sentou na espera. Esperando agora: 1/3
[Cliente 3] Sentou na espera. Esperando agora: 2/3
[Cliente 4] Sentou na espera. Esperando agora: 3/3
[Cliente 1] Corte finalizado e saiu da barbearia.
[Barbeiro] Terminou um corte.
[Barbeiro] Chamou 1 cliente. Vagas livres na espera: 1/3
[Barbeiro] Cortando cabelo...
[Cliente 2] Está tendo o cabelo cortado...
[Cliente 5] Sentou na espera. Esperando agora: 3/3
[Cliente 6] Sala cheia (3/3). Foi embora!
[Barbeiro] Terminou um corte.
[Barbeiro] Chamou 1 cliente. Vagas livres na espera: 1/3
[Barbeiro] Cortando cabelo...
[Cliente 3] Está tendo o cabelo cortado...
[Cliente 7] Sentou na espera. Esperando agora: 3/3
[Cliente 2] Corte finalizado e saiu da barbearia.
[Barbeiro] Terminou um corte.
[Barbeiro] Chamou 1 cliente. Vagas livres na espera: 1/3
[Barbeiro] Cortando cabelo...
[Cliente 4] Está tendo o cabelo cortado...
[Cliente 3] Corte finalizado e saiu da barbearia.
[Cliente 4] Corte finalizado e saiu da barbearia.
[Barbeiro] Terminou um corte.
[Barbeiro] Chamou 1 cliente. Vagas livres na espera: 2/3
[Barbeiro] Cortando cabelo...
[Cliente 5] Está tendo o cabelo cortado...
[Cliente 5] Corte finalizado e saiu da barbearia.
[Barbeiro] Terminou um corte.
[Barbeiro] Chamou 1 cliente. Vagas livres na espera: 3/3
[Barbeiro] Cortando cabelo...
[Cliente 7] Está tendo o cabelo cortado...
[Cliente 7] Corte finalizado e saiu da barbearia.
[Barbeiro] Terminou um corte.
Simulação encerrada.
```

O comportamento esperado foi confirmado: quando a sala de espera atingiu `3/3`, o `[Cliente 6]` foi embora sem bloquear os demais, e todos os clientes que sentaram foram atendidos.

### 2. Jantar dos Filósofos (`src/filosofos.zig`)

Implementado com 5 threads (filósofos `0` a `4`), cada um realizando `3` refeições, e um array de 5 `std.Thread.Mutex` representando os garfos.

- **Sincronização e prevenção de *deadlock*:** foi aplicada a técnica de hierarquia de recursos — filósofos de índice par pegam primeiro o garfo esquerdo e depois o direito, enquanto os de índice ímpar invertem a ordem. Isso quebra a espera circular e impede que todos fiquem travados segurando apenas um garfo.

#### Saída obtida no terminal

```text
root@a123dd77158e:/app# zig run filosofos.zig
[Filósofo 0] Pensando...
[Filósofo 1] Pensando...
[Filósofo 2] Pensando...
[Filósofo 3] Pensando...
[Filósofo 4] Pensando...
[Filósofo 4] Comendo (refeição 1/3) com garfos 4 e 0.
[Filósofo 2] Comendo (refeição 1/3) com garfos 2 e 3.
...
[Filósofo 1] Terminou de comer e soltou os garfos.
[Filósofo 3] Terminou de comer e soltou os garfos.
Jantar dos filósofos encerrado.
```

Todos os cinco filósofos completaram as 3 refeições (`1/3`, `2/3` e `3/3`) sem ocorrência de *deadlock*.

### 3. Produtor e Consumidor (`src/produtor_consumidor.zig`)

Implementado com um buffer circular limitado de tamanho `TAM_BUFFER = 3` e `TOTAL_ITENS = 8`.

- **Sincronização:** um `std.Thread.Mutex` garante exclusão mútua ao acessar o buffer e os índices `inicio`/`fim`. O semáforo `sem_vazio` (iniciado em `3`) bloqueia o produtor quando o buffer está cheio, e o semáforo `sem_cheio` (iniciado em `0`) bloqueia o consumidor quando o buffer está vazio.

#### Saída obtida no terminal

```text
root@a123dd77158e:/app# zig run produtor_consumidor.zig
[Produtor] Produziu item 1 na posição 0.
[Consumidor] Consumiu item 1 da posição 0.
[Produtor] Produziu item 2 na posição 1.
[Consumidor] Consumiu item 2 da posição 1.
[Produtor] Produziu item 3 na posição 2.
[Produtor] Produziu item 4 na posição 0.
[Consumidor] Consumiu item 3 da posição 2.
[Produtor] Produziu item 5 na posição 1.
[Consumidor] Consumiu item 4 da posição 0.
[Produtor] Produziu item 6 na posição 2.
[Produtor] Produziu item 7 na posição 0.
[Consumidor] Consumiu item 5 da posição 1.
[Produtor] Produziu item 8 na posição 1.
[Consumidor] Consumiu item 6 da posição 2.
[Consumidor] Consumiu item 7 da posição 0.
[Consumidor] Consumiu item 8 da posição 1.
Simulação produtor-consumidor encerrada.
```

A saída confirma o reaproveitamento circular das posições `0`, `1` e `2` sem sobrescrever itens ainda não consumidos.

### 4. Leitor e Escritor (`src/leitor_escritor.zig`)

Implementado com 4 threads leitoras e 2 threads escritoras acessando `dado_compartilhado`.

- **Sincronização:** o `mutex_leitores` protege a contagem `leitores_ativos`. O primeiro leitor a entrar bloqueia o semáforo `sem_recurso` (impedindo escritores), permitindo que múltiplos leitores leiam simultaneamente; o último leitor a sair libera `sem_recurso`. Cada escritor adquire `sem_recurso` para garantir acesso exclusivo ao incrementar o valor em `+10`.

#### Saída obtida no terminal

```text
root@195182d398f2:/app# zig run leitor_escritor.zig
[Leitor 1] Lendo valor = 0 (leitores ativos: 1).
[Leitor 2] Lendo valor = 0 (leitores ativos: 2).
[Leitor 3] Lendo valor = 0 (leitores ativos: 3).
[Leitor 4] Lendo valor = 0 (leitores ativos: 4).
[Escritor 1] Escreveu valor = 10 (escrita 1).
[Escritor 2] Escreveu valor = 20 (escrita 1).
[Leitor 1] Lendo valor = 20 (leitores ativos: 1).
[Leitor 2] Lendo valor = 20 (leitores ativos: 2).
[Leitor 4] Lendo valor = 20 (leitores ativos: 4).
[Leitor 3] Lendo valor = 20 (leitores ativos: 3).
[Escritor 1] Escreveu valor = 30 (escrita 2).
[Escritor 2] Escreveu valor = 40 (escrita 2).
Simulação leitor-escritor encerrada. Valor final = 40.
```

A saída evidencia até 4 leitores simultâneos lendo de forma consistente (`valor = 0` e depois `valor = 20`), além da exclusão mútua nas 4 escritas totais (finalizando em `40`).

## Declaração de Uso de IA

Em conformidade com as orientações da disciplina, declara-se que foi utilizada inteligência artificial generativa (Gemini) como ferramenta de apoio para traduzir a estrutura conceitual dos algoritmos clássicos para Zig `0.13.0`, revisar o uso de primitivas de sincronização (`std.Thread.Mutex` e `std.Thread.Semaphore`), diagnosticar um arquivo salvo vazio durante os testes (`leitor_escritor.zig`) e auxiliar na estruturação deste relatório. Todo o código foi compilado, executado e validado localmente dentro do contêiner Docker.

## Considerações Finais

Os quatro problemas clássicos de concorrência foram implementados em Zig e executados com sucesso via Docker. A experiência reforçou o uso prático de mutexes e semáforos para evitar condições de corrida e impasses (*deadlocks*), além de mostrar como o Zig oferece acesso direto e seguro às primitivas de concorrência nativas do sistema operacional.