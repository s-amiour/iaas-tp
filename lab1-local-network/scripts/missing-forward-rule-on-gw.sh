#!/usr/bin/env bash
# Break and fix: missing web -> db:5432 forward rule on gw

echo "== BEFORE: forward chain with handles"
ssh -t lab-gw "sudo nft -a list chain inet filter forward"

echo "== BREAK: delete the web -> db:5432 rule"
ssh -t lab-gw 'H=$(sudo nft -a list chain inet filter forward | sed -n "/dport 5432/s/.*handle \([0-9]*\).*/\1/p"); echo "deleting handle $H"; sudo nft delete rule inet filter forward handle $H'

echo "== SYMPTOM: web -> db:5432 (expected: timeout)"
ssh lab-web "nc -vz -w 3 10.10.2.10 5432"

echo "== DIAGNOSIS: forward chain (expected: 5432 rule missing, drop counter rising)"
ssh -t lab-gw "sudo nft list chain inet filter forward"

read -p "Diagnose now, then press Enter to apply the fix..."

echo "== FIX: reload /etc/nftables.conf"
ssh -t lab-gw "sudo nft -f /etc/nftables.conf"

echo "== RE-TEST (expected: succeeded)"
ssh lab-web "nc -vz -w 3 10.10.2.10 5432"