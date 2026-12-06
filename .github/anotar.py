"""Transforma linhas de erro de um log em uma anotação do GitHub Actions."""
import re
import sys

arquivo, titulo, padrao = sys.argv[1], sys.argv[2], sys.argv[3]
linhas = [l.rstrip() for l in open(arquivo, encoding="utf-8", errors="replace") if re.search(padrao, l)]
if linhas:
    msg = "\n".join(linhas[-80:])
    msg = msg.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    print(f"::error title={titulo}::{msg}")
