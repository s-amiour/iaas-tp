#!/usr/bin/env bash
# Break and fix: wrong default gateway on web

echo "== BREAK: set web's default gateway to 10.10.1.99"
ssh -t lab-web "sudo ip route replace default via 10.10.1.99"

echo "== SYMPTOM: web -> db:5432 (expected: timeout)"
ssh lab-web "nc -vz -w 3 10.10.2.10 5432"

echo "== DIAGNOSIS: route used to reach db (expected: via 10.10.1.99)"
ssh lab-web "ip route get 10.10.2.10"

read -p "Diagnose now, then press Enter to apply the fix..."

echo "== FIX: restore default gateway 10.10.1.1"
ssh -t lab-web "sudo ip route replace default via 10.10.1.1"

echo "== RE-TEST (expected: succeeded)"
ssh lab-web "nc -vz -w 3 10.10.2.10 5432"