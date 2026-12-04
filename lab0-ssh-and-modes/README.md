# Lab 0 — Local environment scripts

| Script | Where to run it | Purpose |
|---|---|---|
| `create_base_vm.sh` | Host (laptop) | Creates the `ubuntu-base` VM (2 vCPU, 2 GiB, 20 GiB dynamic disk, NIC1 NAT + port forward 2222→22, NIC2 host-only) |
| `post_install.sh` | Inside the VM | Hostname, timezone, updates, tools, checks SSH and unattended-upgrades |
| `harden_ssh.sh` | Inside the VM | Disables SSH password login (keys only), refuses to run if no key is installed |

```bash
# On the host (Linux / macOS / Git Bash / WSL)
ISO=/path/to/ubuntu-24.04.x-live-server-amd64.iso bash create_base_vm.sh

# Inside the VM
sudo bash post_install.sh ubuntu-base
sudo bash harden_ssh.sh
```

Copy the scripts into the VM with: `scp post_install.sh harden_ssh.sh ubuntu@192.168.56.101:~`
(or `scp -P 2222 ... ubuntu@127.0.0.1:~` through the NAT port forwarding).

Settings can be overridden with environment variables, e.g. `VM_NAME`, `CPUS`, `RAM_MB`, `DISK_MB`, `SSH_HOST_PORT`, `TZ_NAME`.
