#!/usr/bin/env bash
# create_base_vm.sh — Lab 0: create the "ubuntu-base" VM with VBoxManage.
#
# Usage:
#   ISO=/path/to/ubuntu-24.04.x-live-server-amd64.iso bash create_base_vm.sh
#
# Optional overrides (environment variables):
#   VM_NAME=ubuntu-base  CPUS=2  RAM_MB=2048  DISK_MB=20480
#   SSH_HOST_PORT=2222   HOSTONLY_IP=192.168.56.1
#
# What it does: creates and registers the VM, a 20 GiB dynamically
# allocated VDI disk, NIC1 = NAT (+ SSH port forwarding host 2222 -> guest 22),
# NIC2 = host-only, and attaches the Ubuntu ISO. It does NOT start the VM.
set -euo pipefail

VM_NAME="${VM_NAME:-ubuntu-base}"
CPUS="${CPUS:-2}"
RAM_MB="${RAM_MB:-2048}"
DISK_MB="${DISK_MB:-20480}"
SSH_HOST_PORT="${SSH_HOST_PORT:-2222}"
HOSTONLY_IP="${HOSTONLY_IP:-192.168.56.1}"
HOSTONLY_MASK="255.255.255.0"
DHCP_IP="192.168.56.2"
DHCP_LOWER="192.168.56.100"
DHCP_UPPER="192.168.56.254"

say()  { printf '\n==> %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# --- 0. Locate VBoxManage (also handles Git Bash on Windows) ---------------
if ! command -v VBoxManage >/dev/null 2>&1; then
  for d in "/c/Program Files/Oracle/VirtualBox" "/mnt/c/Program Files/Oracle/VirtualBox" \
           "/Applications/VirtualBox.app/Contents/MacOS"; do
    if [ -x "$d/VBoxManage" ] || [ -x "$d/VBoxManage.exe" ]; then PATH="$PATH:$d"; break; fi
  done
fi
command -v VBoxManage >/dev/null 2>&1 || die "VBoxManage not found. Install VirtualBox first (and check it is in your PATH)."

# --- 1. Checks -------------------------------------------------------------
say "Checking prerequisites"
[ -n "${ISO:-}" ] || die "ISO variable is empty. Usage: ISO=/path/to/ubuntu-24.04.x-live-server-amd64.iso bash $0"
[ -f "$ISO" ]     || die "ISO file not found: $ISO"
if VBoxManage list vms | grep -q "\"$VM_NAME\""; then
  die "A VM named '$VM_NAME' already exists. Delete it in VirtualBox (or set VM_NAME=other) and rerun."
fi
echo "VirtualBox version : $(VBoxManage --version)"
echo "ISO                : $ISO"
echo "VM                 : $VM_NAME  (${CPUS} vCPU, ${RAM_MB} MB RAM, ${DISK_MB} MB disk)"

# --- 2. Host-only network (reuse an existing one, otherwise create it) -----
say "Preparing the host-only network"
HOSTONLY_IF="$(VBoxManage list hostonlyifs | sed -n 's/^Name: *//p' | head -n1 | tr -d '\r')"
if [ -z "$HOSTONLY_IF" ]; then
  echo "No host-only interface found: creating one"
  VBoxManage hostonlyif create >/dev/null
  HOSTONLY_IF="$(VBoxManage list hostonlyifs | sed -n 's/^Name: *//p' | head -n1 | tr -d '\r')"
  [ -n "$HOSTONLY_IF" ] || die "Could not create a host-only interface. Create one in File > Tools > Network Manager."
  VBoxManage hostonlyif ipconfig "$HOSTONLY_IF" --ip "$HOSTONLY_IP" --netmask "$HOSTONLY_MASK"
fi
echo "Host-only interface: $HOSTONLY_IF"

# DHCP server on that interface (ignore the error if it already exists)
if ! VBoxManage list dhcpservers | grep -q "$HOSTONLY_IF"; then
  VBoxManage dhcpserver add --ifname "$HOSTONLY_IF" --ip "$DHCP_IP" --netmask "$HOSTONLY_MASK" \
      --lowerip "$DHCP_LOWER" --upperip "$DHCP_UPPER" --enable 2>/dev/null \
  || echo "WARNING: could not add a DHCP server automatically. Enable it in File > Tools > Network Manager."
else
  VBoxManage dhcpserver modify --ifname "$HOSTONLY_IF" --enable 2>/dev/null || true
fi

# --- 3. Create and register the VM ----------------------------------------
say "Creating the VM"
VBoxManage createvm --name "$VM_NAME" --ostype Ubuntu_64 --register >/dev/null

VBoxManage modifyvm "$VM_NAME" \
  --memory "$RAM_MB" --cpus "$CPUS" --vram 16 \
  --ioapic on --rtcuseutc on \
  --boot1 dvd --boot2 disk --boot3 none --boot4 none \
  --nic1 nat \
  --nic2 hostonly --hostonlyadapter2 "$HOSTONLY_IF"

# NAT port forwarding: ssh -p 2222 ubuntu@127.0.0.1
VBoxManage modifyvm "$VM_NAME" --natpf1 "ssh,tcp,127.0.0.1,${SSH_HOST_PORT},,22"

# --- 4. Disk (dynamic = VDI "Standard" variant) and ISO --------------------
say "Creating the ${DISK_MB} MB dynamically allocated disk"
CFG="$(VBoxManage showvminfo "$VM_NAME" --machinereadable | sed -n 's/^CfgFile="\(.*\)"/\1/p' | tr -d '\r')"
CFG="${CFG//\\//}"                       # backslashes -> slashes (Windows)
VM_DIR="$(dirname "$CFG")"
DISK="$VM_DIR/$VM_NAME.vdi"
VBoxManage createmedium disk --filename "$DISK" --size "$DISK_MB" --format VDI --variant Standard >/dev/null

VBoxManage storagectl "$VM_NAME" --name "SATA" --add sata --controller IntelAhci --portcount 2
VBoxManage storageattach "$VM_NAME" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "$DISK"
VBoxManage storageattach "$VM_NAME" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium "$ISO"

# --- 5. Summary ------------------------------------------------------------
say "VM created. Summary:"
VBoxManage showvminfo "$VM_NAME" --machinereadable | grep -E '^(name|memory|cpus|nic1|nic2|hostonlyadapter2|Forwarding\(0\)|CfgFile)=' || true

cat <<MSG

Done. Next steps:
  1. Start the VM:   VBoxManage startvm "$VM_NAME"     (or the Start button)
  2. Install Ubuntu Server (user 'ubuntu', hostname '$VM_NAME', tick OpenSSH server).
  3. When asked, remove the installation medium before pressing Enter.

SSH later:  ssh ubuntu@192.168.56.x   or   ssh -p ${SSH_HOST_PORT} ubuntu@127.0.0.1
MSG
