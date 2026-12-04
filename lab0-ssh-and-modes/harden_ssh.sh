#!/usr/bin/env bash
# harden_ssh.sh — Lab 0: disable SSH password login (keys only).
#
# Usage (inside the VM):
#   sudo bash harden_ssh.sh
#
# IMPORTANT: keep your current SSH session open, then test from a NEW terminal.
# The script refuses to run if no public key is installed for your user,
# otherwise you would lock yourself out.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "ERROR: run with sudo: sudo bash $0" >&2; exit 1; }

TARGET_USER="${SUDO_USER:-ubuntu}"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
AUTH_KEYS="$HOME_DIR/.ssh/authorized_keys"
# 00- prefix: sshd keeps the FIRST value it reads, so this file wins over later drop-ins.
DROPIN="/etc/ssh/sshd_config.d/00-hardening.conf"
BACKUP=""

# --- Safety check: a key must already be installed --------------------------
if [ ! -s "$AUTH_KEYS" ] || ! grep -qE '^(ssh-|ecdsa-|sk-)' "$AUTH_KEYS"; then
  echo "ERROR: no public key found in $AUTH_KEYS" >&2
  echo "Run ssh-copy-id from your laptop first (Lab 0, part c, step a), then rerun this script." >&2
  exit 1
fi
echo "Public key(s) found for $TARGET_USER: $(grep -cE '^(ssh-|ecdsa-|sk-)' "$AUTH_KEYS")"

# --- Write the drop-in (with backup) ---------------------------------------
mkdir -p /etc/ssh/sshd_config.d
if [ -f "$DROPIN" ]; then BACKUP="$(mktemp)"; cp "$DROPIN" "$BACKUP"; fi

cat > "$DROPIN" <<'CONF'
# Lab 0 hardening — managed by harden_ssh.sh
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
PermitRootLogin no
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
CONF
chmod 644 "$DROPIN"

# --- Validate before applying; roll back on error --------------------------
if ! sshd -t; then
  echo "ERROR: invalid sshd configuration, rolling back." >&2
  if [ -n "$BACKUP" ]; then cp "$BACKUP" "$DROPIN"; else rm -f "$DROPIN"; fi
  exit 1
fi

systemctl reload ssh 2>/dev/null || systemctl restart ssh

echo
echo "Effective settings:"
sshd -T | grep -E '^(passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication|permitrootlogin|maxauthtries) '

cat <<'MSG'

Hardening applied. DO NOT close your current session yet.
From a NEW terminal on your laptop, check that:
  1. key login works:       ssh ubuntu@192.168.56.101
  2. password is refused:   ssh -o PubkeyAuthentication=no -o PreferredAuthentications=password ubuntu@192.168.56.101
                            -> expected: Permission denied (publickey).
MSG
