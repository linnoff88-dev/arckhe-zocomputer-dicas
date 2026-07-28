#!/usr/bin/env bash
# zo-add-key.sh — RODAR DENTRO DO ZO.
# Autoriza uma chave pública SSH no ~/.ssh/authorized_keys do Zo (sem apagar as
# existentes). Passe a linha da chave pública como argumento (entre aspas).
#
# Uso:
#   ./zo-add-key.sh 'ssh-ed25519 AAAA... voce@example.com'
set -euo pipefail

KEY="${1:-}"
if [[ -z "$KEY" || "$KEY" == "-h" || "$KEY" == "--help" ]]; then
  echo "Uso: $0 'ssh-ed25519 AAAA... voce@example.com'"
  echo "Cole a linha inteira da sua CHAVE PÚBLICA (o conteúdo de ~/.ssh/id_ed25519.pub)."
  exit 1
fi

if [[ "$KEY" != ssh-* ]]; then
  echo "ERRO: isso não parece uma chave pública (deve começar com 'ssh-')." >&2
  exit 1
fi

mkdir -p ~/.ssh && chmod 700 ~/.ssh
touch ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys

if grep -qF "$KEY" ~/.ssh/authorized_keys; then
  echo "Chave já estava autorizada — nada a fazer."
else
  echo "$KEY" >> ~/.ssh/authorized_keys
  echo "OK — chave adicionada a ~/.ssh/authorized_keys"
fi
echo "Total de chaves autorizadas: $(grep -c . ~/.ssh/authorized_keys)"
