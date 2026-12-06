#!/usr/bin/env bash
# Membuat log SIMULASI. Format: TIMESTAMP LEVEL SOURCE PESAN
set -euo pipefail
OUT_DIR="${1:-/data/sample-logs}"
LINES="${2:-40}"
mkdir -p "$OUT_DIR"

LEVELS=(INFO WARN ERROR CRITICAL)
SOURCES=(app auth system)

msg_for() {
  local m
  case "$1" in
    INFO)     m=("Layanan berjalan normal" "Permintaan selesai diproses" "Konfigurasi dimuat") ;;
    WARN)     m=("Penggunaan memori tinggi" "Waktu respons melambat" "Percobaan ulang koneksi") ;;
    ERROR)    m=("Gagal membaca berkas konfigurasi" "Koneksi database terputus" "Permintaan ditolak") ;;
    CRITICAL) m=("Disk hampir penuh" "Layanan utama berhenti" "Kegagalan autentikasi beruntun") ;;
  esac
  echo "${m[RANDOM % ${#m[@]}]}"
}

pick_level() {
  local i=$1 r
  if (( i <= 4 )); then echo "${LEVELS[i-1]}"; return; fi
  r=$((RANDOM % 10))
  if   (( r < 5 )); then echo INFO
  elif (( r < 8 )); then echo WARN
  elif (( r < 9 )); then echo ERROR
  else echo CRITICAL; fi
}

now=$(date +%s)
for src in "${SOURCES[@]}"; do
  file="$OUT_DIR/$src.log"
  : > "$file"
  for ((i=1; i<=LINES; i++)); do
    ts=$(date -d "@$((now - (LINES - i) * 5))" +%Y-%m-%dT%H:%M:%S)
    lvl=$(pick_level "$i")
    echo "$ts $lvl $src $(msg_for "$lvl")" >> "$file"
  done
  echo "Dibuat: $file ($LINES baris)"
done
