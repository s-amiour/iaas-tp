#!/usr/bin/env bash
# post_install.sh — Lab 0: first configuration of the Ubuntu Server VM.
#
# Usage (inside the VM):
#   sudo bash post_install.sh ubuntu-base
#
# Optional: TZ_NAME=Europe/Paris (default). Safe to run several times.
set -euo pipefail

HOSTNAME_NEW="${1:-ubuntu-base}"
TZ_NAME="${TZ_NAME:-Europe/Paris}"
export DEBIAN_FRONTEND=noninteractive

[ "$(id -u)" -eq 0 ] || { echo "ERROR: run with sudo: sudo bash $0 $HOSTNAME_NEW" >&2; exit 1; }
say() { printf '\n==> %s\n' "$*"; }

say "Hostname -> $HOSTNAME_NEW"
hostnamectl set-hostname "$HOSTNAME_NEW"
if grep -q '^127\.0\.1\.1' /etc/hosts; then
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1 $HOSTNAME_NEW/" /etc/hosts
else
  echo "127.0.1.1 $HOSTNAME_NEW" >> /etc/hosts
fi

say "Timezone -> $TZ_NAME"
timedatectl set-timezone "$TZ_NAME"

say "Updating the system (this can take a few minutes)"
apt-get update
apt-get -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" full-upgrade

say "Installing common tools"
apt-get install -y curl wget git vim nano htop tree net-tools dnsutils unattended-upgrades
apt-get -y autoremove

say "Making sure SSH and automatic security updates are enabled"
systemctl enable --now ssh 2>/dev/null || systemctl enable --now ssh.socket 2>/dev/null || true
systemctl enable --now unattended-upgrades

say "Summary"
echo "Hostname : $(hostname)"
echo "Timezone : $(timedatectl show -p Timezone --value)"
echo "Kernel   : $(uname -r)"
echo "SSH      : $(systemctl is-active ssh 2>/dev/null || echo unknown)"
echo "Auto-upd : $(systemctl is-enabled unattended-upgrades)"
echo
ip -br addr

if [ -f /var/run/reboot-required ]; then
  echo
  echo "A reboot is required to finish the updates:  sudo reboot"
fi
echo
echo "post_install.sh finished."
