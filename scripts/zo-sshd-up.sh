#!/usr/bin/env bash
# zo-sshd-up.sh — RODAR DENTRO DO ZO.
# Sobe o sshd na porta 22 do container e confirma que está escutando.
# Necessário porque o container geralmente NÃO inicia o sshd sozinho — sem isso o
# túnel TCP conecta mas cai sem banner ("kex_exchange_identification: Connection closed").
set -uo pipefail

echo "==> preparando /run/sshd"
sudo mkdir -p /run/sshd

echo "==> iniciando sshd (tenta service; fallback binário)"
sudo service ssh start 2>/dev/null || sudo /usr/sbin/sshd 2>/dev/null || true

sleep 1

# porta 22 == 0016 em hex no /proc/net/tcp (ss/netstat podem não existir no container)
if grep -q ':0016 ' /proc/net/tcp 2>/dev/null; then
  echo "OK — porta 22 ESCUTANDO"
  ps aux 2>/dev/null | grep -w '[s]shd' || true
  exit 0
else
  echo "FALHOU — porta 22 ainda VAZIA" >&2
  echo "Cheque: 'sudo /usr/sbin/sshd -t' (testa config) e se o pacote openssh-server está instalado." >&2
  exit 1
fi
