# Atividades de Sistemas Operacionais — 2026.2

Repositório reunindo todas as entregas da disciplina de **Sistemas Operacionais** do curso superior em Tecnologia em Análise e Desenvolvimento de Sistemas (**TADS**) — **DIATINF / IFRN (Campus Natal-Central)**.

- **Aluno:** Adriel Lucas Vasconcelos do Nascimento
- **Matrícula:** 20261014040025
- - **Tecnologias principais:** Zig (`0.13.0`), Docker (`debian:bookworm-slim`) e Python

---

## Estrutura do Repositório

| Pasta | Atividade | Bimestre | Descrição |
| :--- | :--- | :---: | :--- |
| `atividade-1/` | Atividade 1 | 1º | Introdução a Docker (`Dockerfile` e prints em `resultados/`). |
| `atividade-2/` | Atividade 2 | 1º | Implementação de múltiplas linhas de execução (threads) em **Zig** (`src/thread-1.zig` a `thread-3.zig`, `Dockerfile` e `relato.md`). |
| `atividade-3/` | Atividade 3 | 1º | Comunicação entre tarefas / IPC em **Zig**: memória compartilhada com `Mutex`/`Condition`, *pipes* e *sockets* TCP (`src/`, `Dockerfile` e `relato.md`). |
| `atividade-4/` | **Atividade 2.1** | 2º | Engenharia de prompts e expressões regulares em **Python** (`registro-regex.md` e `teste_regex.py`). |
| `atividade-5/` | **Atividade 2.2** | 2º | Os 4 problemas clássicos de concorrência em **Zig**: Barbeiro Dorminhoco, Jantar dos Filósofos, Produtor-Consumidor e Leitor-Escritor (`src/`, `Dockerfile` e `relato.md`). |

---

## Como executar as atividades em Zig no Docker

Nas pastas `atividade-2/`, `atividade-3/` e `atividade-5/`, basta entrar na pasta desejada e construir e rodar o contêiner:

```bash
docker build -t so-zig .
docker run --rm -it so-zig
```

Dentro do contêiner (`/app`), os arquivos `.zig` já estarão copiados e prontos para execução com `zig run <arquivo>.zig` (Porem com `zig build-exe` na Atividade 3 para os testes com *pipe* e *socket* TCP).

---

## Observações

- As atividades **2**, **3** e **5** também foram enviadas nos seus respectivos *forks* com Pull Requests abertos para atualização das tabelas nos repositórios da disciplina.
- Todos os relatórios incluem a descrição das implementações, as saídas reais obtidas no terminal e a declaração de uso de IA, conforme orientação do professor. Além de alguns prints comprobátorios.
