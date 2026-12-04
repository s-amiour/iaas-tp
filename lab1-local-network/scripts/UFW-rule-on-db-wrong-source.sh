#!/usr/bin/env bash
# Break and fix: UFW rule on db with a wrong source

echo "== BREAK: replace source 10.10.1.10 with 10.10.1.11"
ssh -t lab-db "sudo ufw delete allow from 10.10.1.10 to any port 5432 proto tcp && sudo ufw allow from 10.10.1.11 to any port 5432 proto tcp comment WRONG"

echo "== SYMPTOM: web -> db:5432 (expected: timeout)"
ssh lab-web "nc -vz -w 3 10.10.2.10 5432"

echo "== DIAGNOSIS: db's UFW rules (expected: 5432 from 10.10.1.11)"
ssh -t lab-db "sudo ufw status numbered"

read -p "Diagnose now, then press Enter to apply the fix..."

echo "== FIX: restore source 10.10.1.10"
ssh -t lab-db "sudo ufw delete allow from 10.10.1.11 to any port 5432 proto tcp && sudo ufw allow from 10.10.1.10 to any port 5432 proto tcp comment 'PostgreSQL from web only'"

echo "== RE-TEST (expected: succeeded)"
ssh lab-web "nc -vz -w 3 10.10.2.10 5432"