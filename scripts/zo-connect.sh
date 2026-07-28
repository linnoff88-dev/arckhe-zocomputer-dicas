#!/usr/bin/env bash
# zo-connect.sh — RODAR NA SUA MÁQUINA (cliente).
# Conecta ao Zo pelo túnel TCP. Aceita HOST/PORT por argumento ou por env
# (ZO_HOST / ZO_PORT). Se você já rodou zo-ssh-config.sh, prefira só  `ssh zo`.
#
# Uso:
#   ./zo-connect.sh <HOST> <PORT> [IDENTITY_FILE]
#   ZO_HOST=tsN.zocomputer.io ZO_PORT=PORT ./zo-connect.sh
set -euo pipefail

HOST="${1:-${ZO_HOST:-}}"
PORT="${2:-${ZO_PORT:-}}"
IDFILE="${3:-${ZO_IDENTITY:-$HOME/.ssh/id_ed25519}}"

if [[ -z "$HOST" || -z "$PORT" ]]; then
  echo "Uso: $0 <HOST> <PORT> [IDENTITY_FILE]"
  echo "  ou: ZO_HOST=tsN.zocomputer.io ZO_PORT=PORT $0"
  exit 1
fi

exec ssh -i "$IDFILE" -o IdentitiesOnly=yes -o ServerAliveInterval=30 \
     -p "$PORT" "root@$HOST"
