#!/usr/bin/env bash
# Testa o casamento do grupo do socket Docker do `endurance-init` (extraido do Dockerfile da
# base) dentro de uma imagem base ja' existente, sem buildar. Socket simulado com gid ausente.
#   tools/endurance-init.test.sh [<imagem base>]       # script da arvore de trabalho
#   INIT_REV=<rev> tools/endurance-init.test.sh         # script de outro commit (prova do vermelho)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
IMG="${1:-ghcr.io/huldlabs/endurance/base@sha256:d4790d09906b609583829f3e768d5ee7d5a40fb6ed31e04de1ffe4ce59926fdb}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
if [ -n "${INIT_REV:-}" ]; then
  git -C "$root" show "$INIT_REV:images/base/Dockerfile" > "$tmp/Dockerfile"
else
  cp "$root/images/base/Dockerfile" "$tmp/Dockerfile"
fi
sed -n "/^COPY --chmod=0755 <<'INIT'/,/^INIT\$/p" "$tmp/Dockerfile" | sed '1d;$d' > "$tmp/endurance-init"
[ -s "$tmp/endurance-init" ] || { echo "FALHA: heredoc INIT nao achado no Dockerfile" >&2; exit 1; }
chmod 0755 "$tmp/endurance-init"

# Roda como root so' para preparar o cenario; o init roda como `dev`, como no postCreate.
docker run --rm -i --user root -v "$tmp:/t:ro" --entrypoint bash "$IMG" -s <<'IN'
set -u
fail=0
ok()  { echo "ok   - $1"; }
bad() { echo "FAIL - $1"; fail=1; }
run() { su dev -c "ENDURANCE_DOCKER_SOCK=$1 /t/endurance-init /tmp" ; }

# 1. socket com gid 977 inexistente no container (o caso medido no Kerr, 29/11)
python3 -c 'import socket; socket.socket(socket.AF_UNIX).bind("/tmp/d1.sock")'
chgrp 977 /tmp/d1.sock
getent group 977 >/dev/null && bad "pre: gid 977 ja' existe na imagem"
out="$(run /tmp/d1.sock 2>&1)"; rc=$?
g="$(getent group 977 | cut -d: -f1)"
if [ $rc = 0 ] && [ -n "$g" ] && id -nG dev | tr ' ' '\n' | grep -qx "$g"; then ok "gid ausente: grupo $g criado e dev membro"
else bad "gid ausente: rc=$rc grupo='$g' grupos_dev='$(id -nG dev)' saida: $out"; fi
# acesso real numa sessao nova (o que o docker CLI precisa)
chmod 0660 /tmp/d1.sock
su dev -c 'test -r /tmp/d1.sock -a -w /tmp/d1.sock' && ok "sessao nova: dev le/escreve o socket" || bad "sessao nova sem acesso ao socket"

# 2. idempotente
out="$(run /tmp/d1.sock 2>&1)"; rc=$?
[ $rc = 0 ] && echo "$out" | grep -q "ja' no grupo" && [ "$(getent group | awk -F: '$3==977' | wc -l)" = 1 ] \
  && ok "segunda execucao nao muda nada" || bad "segunda execucao: rc=$rc $out"

# 3. gid ja' existe com outro nome: reusa
groupadd -g 978 hostdock
python3 -c 'import socket; socket.socket(socket.AF_UNIX).bind("/tmp/d2.sock")'; chgrp 978 /tmp/d2.sock
out="$(run /tmp/d2.sock 2>&1)"; rc=$?
[ $rc = 0 ] && id -nG dev | tr ' ' '\n' | grep -qx hostdock && ok "gid existente: reusa hostdock" || bad "gid existente: rc=$rc $out"

# 4. sem socket (D10): nao age, nao falha
out="$(run /tmp/nao-existe.sock 2>&1)"; rc=$?
[ $rc = 0 ] && echo "$out" | grep -q "nao montado" && ok "sem socket: avisa e segue" || bad "sem socket: rc=$rc $out"

# 5. caminho que nao e' socket: falha alto
touch /tmp/arquivo.sock
out="$(run /tmp/arquivo.sock 2>&1)"; rc=$?
[ $rc != 0 ] && echo "$out" | grep -q "nao e' socket" && ok "nao-socket: falha nomeando a causa" || bad "nao-socket: rc=$rc $out"

# 6. socket do root (gid 0): recusa
python3 -c 'import socket; socket.socket(socket.AF_UNIX).bind("/tmp/d0.sock")'
out="$(run /tmp/d0.sock 2>&1)"; rc=$?
[ $rc != 0 ] && echo "$out" | grep -q "gid 0" && ok "gid 0: recusa" || bad "gid 0: rc=$rc $out"
exit $fail
IN
