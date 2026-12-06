# Trail Grupo

App Android para grupos de amigos treinarem juntos para uma trilha ou prova (trail ou rua).
**Custo zero e offline:** os dados ficam no celular (SQLite) e o grupo sincroniza por QR code na mesma rede.

## O que o app faz

- **Perfil esportivo:** nível, longão e km atuais, dias disponíveis, dia do longão, lesão.
- **Objetivo + plano:** gera o plano por regras (fases, progressão de volume e D+, recuperação, polimento)
  ou usa o **plano modelo** de 17 semanas (trail 21 km / 1.000 m D+) vindo da planilha original.
- **Plano do grupo (opção C):** o organizador cria o plano-base; cada membro recebe o volume ajustado ao
  nível (70% / 100% / 115%, ajustável pelo organizador). Treinos personalizados ficam marcados e, se o
  organizador mudar o treino, a pessoa escolhe entre a versão do grupo e a dela.
- **Registro manual** do realizado: status, km, tempo, D+/D−, FC, RPE, calorias, cadência, dor, observação.
- **Planejado x realizado** por treino, por semana e no ciclo (o planejado nunca é sobrescrito).
- **Grupo:** membros com % de execução, feed de treinos com reações, papéis (organizador, co-organizador, membro).
- **Sincronização por QR:** um celular mostra o QR (anfitrião, com um mini servidor local); os outros leem.
  Funciona no Wi-Fi ou no roteador do celular, sem internet.
- **Backup** em arquivo JSON (exportar/restaurar).

## Estrutura

```
lib/
  main.dart              inicialização
  estado.dart            estado global + regras (efetiva, resumo, ações)
  backup.dart            exportar/restaurar
  dados/                 modelos e banco SQLite
  gerador/               gerador de plano, plano modelo, biblioteca de treinos
  sincronia/             protocolo de sincronização, servidor local e cliente HTTP
  telas/                 hoje, calendário, sessão, registrar, progresso, grupo, QR, objetivo, mais
  visual/                tema (paleta Neighbor) e componentes
assets/
  plano_modelo_21k.json  plano da planilha (datas relativas à prova)
  biblioteca.json        tipos de treino, escala RPE e dicas
.github/workflows/build-apk.yml   gera o APK e publica em Releases
```

## Como gerar o APK

Cada `git push` na branch `main` dispara o GitHub Actions, que:
1. instala o Flutter 3.29.3 e gera a pasta `android/`;
2. compila o APK;
3. publica em **Releases** (`TrailGrupo-v0.1.N.apk`).

### Assinatura fixa (recomendado)

Para conseguir **atualizar** o app sem desinstalar, configure o segredo `DEBUG_KEYSTORE_BASE64`
(Settings → Secrets and variables → Actions) com um keystore em base64
(senha `android`, alias `androiddebugkey`). Sem ele, cada versão sai com uma assinatura diferente.

## Limites conhecidos (v0.1)

- Só Android. Sem leitura de foto (o registro é manual).
- A sincronização exige os celulares na mesma rede e a tela do QR aberta no anfitrião.
- Redes de empresa/hotel podem bloquear a conexão entre aparelhos: use o roteador do celular.
