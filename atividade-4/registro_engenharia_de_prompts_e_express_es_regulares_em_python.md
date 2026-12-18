# Registro — Engenharia de Prompts e Expressões Regulares em Python

## Contexto do Estudante

Já utilizo expressões regulares em Python há cerca de 2 anos em projetos pessoais, principalmente na construção de scripts de análise sintática simplificada (*AST simulado*), como no processamento de scripts de *visual novels* (Ren'Py). Essa experiência prévia ajuda a perceber mais rápido onde a regex resolve bem o problema (padrões locais e previsíveis) e onde ela começa a ficar frágil (estruturas aninhadas ou dependentes de contexto).

## 1. Requisito e exemplos

**Requisito:** Extrair códigos de chamados no formato `CH-` seguido de exatamente quatro algarismos ASCII (`0`–`9`), sem aceitar correspondências parciais quando houver letras, algarismos ou outros caracteres alfanuméricos imediatamente antes ou depois do código.

- **Exemplos positivos:** `CH-2048`, `(CH-0007)`, `CH-1234 e CH-5678`, `CH-9999.`
- **Exemplos negativos:** `XCH-2048`, `CH-20480`, `CH-20A8`, `CH-123`, `CH-2048_1`, `éCH-2048`, `""` (texto vazio)

## 2. Prompt inicial e hipótese sugerida

**Prompt inicial:**
> Você é um assistente de programação que explica suas decisões. Em Python, proponha uma expressão regular para localizar códigos no formato `CH-` seguido de exatamente quatro algarismos ASCII. Não aceite correspondências parciais quando houver letras ou algarismos imediatamente antes ou depois do código. Considere estes exemplos: positivos `CH-2048`, `(CH-0007)`; negativos `XCH-2048`, `CH-20480`, `CH-20A8`. Explique cada parte da regex, apresente uma versão legível com `re.VERBOSE` e sugira pelo menos três casos de borda. Não afirme que a solução está correta sem testá-la.

**Hipótese inicial da IA (usando `\b` — *word boundary*):**
```python
import re

PADRAO_V1 = re.compile(r"\bCH-\d{4}\b")
```
*Observação:* `\b` considera o caractere `_` e letras acentuadas como parte de palavra, e `\d` em Python 3 aceita algarismos Unicode (como algarismos árabes-índicos `٢٠٤٨`), não apenas ASCII.

## 3. Testes executados e contraexemplos

```python
import re

PADRAO_V1 = re.compile(r"\bCH-\d{4}\b")

casos_v1 = {
    "Chamado CH-2048 aberto": ["CH-2048"],
    "(CH-0007)": ["CH-0007"],
    "XCH-2048": [],
    "CH-20480": [],
    "CH-20A8": [],
    "": [],
    # Contraexemplos de borda:
    "CH-٢٠٤٨": [],          # algarismos Unicode (não ASCII) -> FALHA na V1
    "chamado_CH-2048": [],  # com '_' antes -> comportamento dependente da regra de \b
    "éCH-2048": [],         # letra acentuada antes
    "CH-2048X": [],         # letra logo depois
    "CH-1234, CH-5678": ["CH-1234", "CH-5678"],
}

for texto, esperado in casos_v1.items():
    obtido = PADRAO_V1.findall(texto)
    print(f"Entrada: {texto!r} | obtido: {obtido} | esperado: {esperado}")
```

**Contraexemplo que falhou na V1:**
- Entrada: `"CH-٢٠٤٨"` (algarismos Unicode)
- Obtido: `["CH-٢٠٤٨"]`
- Esperado: `[]` (o requisito exige exatamente quatro algarismos **ASCII**).

## 4. Diagnóstico e prompt de refinamento

**Diagnóstico:** O metacaractere `\d` no módulo `re` do Python 3 corresponde a qualquer dígito Unicode, não apenas aos algarismos ASCII `0-9`. Além disso, `\b` depende da definição de caractere de palavra (`\w`), que inclui `_` e caracteres Unicode.

**Prompt de refinamento:**
> A regex anterior foi `r"\bCH-\d{4}\b"` e o código de teste foi `PADRAO_V1.findall(texto)`. Para a entrada `"CH-٢٠٤٨"`, obtive `["CH-٢٠٤٨"]`, mas esperava `[]`. O requisito é aceitar apenas quatro algarismos ASCII (`0` a `9`) e não aceitar correspondências parciais com letras ou algarismos imediatamente antes ou depois. Explique a causa provável, proponha a menor alteração necessária usando `re.VERBOSE` e atualize a lista de testes, incluindo casos que confirmem que o comportamento anterior não foi quebrado.

## 5. Versão final, explicação e limitações

```python
import re

PADRAO = re.compile(r"""
    (?<![A-Za-z0-9])  # lookbehind negativo: não precedido por letra ou dígito ASCII
    CH-               # prefixo literal
    [0-9]{4}          # exatamente 4 algarismos ASCII
    (?![A-Za-z0-9])   # lookahead negativo: não seguido por letra ou dígito ASCII
""", re.VERBOSE)
```

- **Explicação:** `(?<![A-Za-z0-9])` e `(?![A-Za-z0-9])` verificam as bordas sem consumir caracteres; `[0-9]{4}` restringe estritamente aos algarismos ASCII; `re.VERBOSE` permite comentar cada parte para facilitar a leitura e manutenção.
- **Limitação / alternativa:** Essa regex ainda pode aceitar `éCH-2048` porque `é` não está na faixa ASCII `A-Za-z`. Para lidar com qualquer letra Unicode como fronteira ou para validações simples de formato exato (uma string inteira), métodos nativos como `str.startswith("CH-")`, `len(s) == 7` e `s[3:].isascii() and s[3:].isdigit()` são mais claros. Além disso — algo que já fica evidente ao trabalhar com *AST simulado* para scripts como Ren'Py — regex não é a ferramenta adequada para analisar estruturas aninhadas arbitrárias (blocos, indentação complexa, árvores sintáticas reais) nem validações semânticas; nesses casos, o ideal é usar um *parser* próprio.

## 6. Declaração de uso de IA

Em conformidade com as orientações da disciplina, declara-se que foi utilizada inteligência artificial generativa (Gemini) como apoio para estruturar a hipótese inicial da expressão regular, revisar casos de borda, organizar o script de testes (`teste_regex.py`) e auxiliar na redação deste registro. Os códigos e casos de teste devem ser executados e conferidos localmente em Python antes da entrega.