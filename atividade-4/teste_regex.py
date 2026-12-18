import re

PADRAO = re.compile(r"""
    (?<![A-Za-z0-9])  # lookbehind negativo: não precedido por letra ou dígito ASCII
    CH-               # prefixo literal
    [0-9]{4}          # exatamente 4 algarismos ASCII
    (?![A-Za-z0-9])   # lookahead negativo: não seguido por letra ou dígito ASCII
""", re.VERBOSE)

casos = {
    "Chamado CH-2048 aberto": ["CH-2048"],
    "(CH-0007)": ["CH-0007"],
    "XCH-2048": [],
    "CH-20480": [],
    "CH-20A8": [],
    "CH-٢٠٤٨": [],
    "CH-2048X": [],
    "CH-1234, CH-5678": ["CH-1234", "CH-5678"],
    "CH-9999.": ["CH-9999"],
    "": [],
}

for texto, esperado in casos.items():
    obtido = PADRAO.findall(texto)
    assert obtido == esperado, (
        f"Entrada: {texto!r}; obtido: {obtido}; esperado: {esperado}"
    )

print("Todos os testes passaram.")