#!/usr/bin/env bash
# zo-sshd-autostart.sh — RODAR DENTRO DO ZO.
# Best-effort: tenta deixar o sshd subindo automático, pra sobreviver a restart do
# container. Containers efêmeros podem ignorar (o rootfs é recriado do zero) — nesse
# caso rode zo-sshd-up.sh manualmente após cada boot, ou peça um hook de startup ao Zo.
set -uo pipefail

HOOK="$HOME/.zo-sshd-up.sh"

cat > "$HOOK" <<'EOF'
#!/usr/bin/env bash
sudo mkdir -p /run/sshd
sudo service ssh start 2>/dev/null || sudo /usr/sbin/sshd 2>/dev/null || true
EOF
chmod +x "$HOOK"
echo "==> hook criado em $HOOK"

# 1) tenta habilitar via systemd (se existir)
if command -v systemctl >/dev/null 2>&1; then
  sudo systemctl enable ssh 2>/dev/null && echo "systemd: ssh habilitado no boot" || true
fi

# 2) fallback: chama o hook no login (~/.bashrc e ~/.zshrc)
for RC in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [[ -e "$RC" ]] || continue
  if ! grep -q '.zo-sshd-up.sh' "$RC"; then
    printf '\n# zocomputer-dicas: garante sshd na porta 22\n[ -x "$HOME/.zo-sshd-up.sh" ] && "$HOME/.zo-sshd-up.sh" >/dev/null 2>&1\n' >> "$RC"
    echo "adicionado ao $RC"
  fi
done

echo "Pronto (best-effort). Valide com zo-sshd-up.sh após um restart."
