#!/usr/bin/env bash
# zo-ssh-config.sh — RODAR NA SUA MÁQUINA (cliente).
# Grava o atalho "Host zo" no seu ~/.ssh/config, apontando pro túnel TCP do Zo.
#
# Uso:
#   ./zo-ssh-config.sh <HOST> <PORT> [IDENTITY_FILE]
# Ex.:
#   ./zo-ssh-config.sh tsN.zocomputer.io PORT
#   ./zo-ssh-config.sh tsN.zocomputer.io PORT ~/.ssh/id_ed25519
set -euo pipefail

HOST="${1:-}"; PORT="${2:-}"; IDFILE="${3:-$HOME/.ssh/id_ed25519}"

if [[ -z "$HOST" || -z "$PORT" ]]; then
  echo "Uso: $0 <HOST> <PORT> [IDENTITY_FILE]"
  echo "Ex.: $0 tsN.zocomputer.io PORT"
  exit 1
fi

CFG="$HOME/.ssh/config"
mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
touch "$CFG"; chmod 600 "$CFG"

if grep -qE '^Host zo$' "$CFG"; then
  echo "Já existe um bloco 'Host zo' em $CFG — não vou sobrescrever."
  echo "Edite à mão HostName/Port se precisar, ou remova o bloco e rode de novo."
  exit 0
fi

cat >> "$CFG" <<EOF

Host zo
   HostName $HOST
   Port $PORT
   User root
   ServerAliveInterval 30
   ServerAliveCountMax 3
   IdentityFile $IDFILE
   IdentitiesOnly yes
EOF

echo "OK — atalho 'zo' gravado em $CFG"
echo "Agora conecte com:  ssh zo"
