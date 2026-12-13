# HANDOFF — Endurance

Estado vivo para quem retoma. Decisões e fila: `BACKLOG.md`. Uma entrada por frente; incremento da mesma frente edita
a entrada no lugar.

## Endurance — 13/12/2026 (COORD Kerr assumiu o corte, por ordem do dono)

**Onde estamos:** `main` em `5ce2e12` (PR #54). **Publicada: dev.8** (tag assinada pela Daneel; base
`sha256:3bfc4e75b4ec…`; features diag, playwright, python-uv 1.3.1, sqlite-client; Release
https://github.com/HuldLabs/endurance/releases/tag/v0.0.1-dev.8). A dev.8 leva sops 3.13.3 + age 1.3.2 (destinatário
age pós-quântico), Tars dev.32 e o conteúdo da dev.7, cuja tag (29/11) nunca virou imagem nem Release.
PR #48 e #50 entraram na dev.8; #49 fechado como superado. Sem PR aberto.

**Merge:** só por `task ship PR=<n>` no HOST (Taskfile.yml): roda os passos do `test.yml` e só então mescla; o guard
dos agentes barra o merge solto pelo gh.

**Próximo passo:**
- Avisar os consumidores (Kerr, seo-brain, homelab, segtools, Bulq) para trocar a base pelo digest da dev.8.
- Avaliar age 1.4.0 (01/12: chave pq por padrão, formato de plugin de hardware muda) para a dev.9.
- Pendências antigas ainda válidas: `[signing] AVISO` citar a linha do `verify`; E8 no BACKLOG do Tars; rotação da
  chave OpenSSH do homelab exposta em transcript (decisão do dono).

**Limites conhecidos:**
- CI proibido pelo dono; corte à mão (README, "Release").
- Git do agente só no container `segtools-dev` (usuário node, `bash -l`, `/projects/endurance`), inclusive leitura. O
  docker de lá não tem BuildKit: a base se constrói no host.
- Token dos devcontainers: o da máquina (D23), com 11 cofres medidos; somente-leitura não medido.
- Base só amd64. Guia do consumidor: `docs/adocao.md`.
- O guard `block-secret-dump` barra comando com texto citando token ou `src/secrets/`; use Read/Edit/Write.
