#!/usr/bin/env bash
# Penggunaan: log-collector.sh -s DIR_SUMBER -o DIR_OUTPUT
set -euo pipefail

SRC=""; OUT=""
usage() { echo "Penggunaan: $0 -s DIR_SUMBER -o DIR_OUTPUT" >&2; }
while getopts ":s:o:" opt; do
  case $opt in s) SRC=$OPTARG ;; o) OUT=$OPTARG ;; *) usage; exit 2 ;; esac
done
[[ -n $SRC && -n $OUT ]] || { usage; exit 2; }
[[ -d $SRC ]] || { echo "ERROR: folder sumber tidak ditemukan: $SRC" >&2; exit 1; }

mapfile -t FILES < <(find "$SRC" -maxdepth 1 -type f -name '*.log' | sort)
(( ${#FILES[@]} > 0 )) || { echo "ERROR: tidak ada file .log di $SRC" >&2; exit 1; }

PATTERN='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2} (INFO|WARN|ERROR|CRITICAL) [^ ]+ .+$'
bad=0
for f in "${FILES[@]}"; do
  n=0
  while IFS= read -r line || [[ -n $line ]]; do
    n=$((n+1))
    if ! [[ $line =~ $PATTERN ]]; then
      echo "ERROR: format tidak valid di $f baris $n: $line" >&2
      bad=$((bad+1))
    fi
  done < "$f"
done
(( bad == 0 )) || { echo "ERROR: $bad baris tidak valid; collector dibatalkan" >&2; exit 1; }

mkdir -p "$OUT"
LOG="$OUT/collector.log"
log() { echo "$(date +%Y-%m-%dT%H:%M:%S) $*" | tee -a "$LOG"; }
log "START collector sumber=$SRC output=$OUT file=${#FILES[@]}"

LEVELS=(INFO WARN ERROR CRITICAL)
for L in "${LEVELS[@]}"; do
  rm -rf "${OUT:?}/$L"; mkdir -p "$OUT/$L"; : > "$OUT/$L/$L.log"
done
awk -v out="$OUT" '{ print $0 >> (out "/" $2 "/" $2 ".log") }' "${FILES[@]}"

TOTAL=$(awk 'END{print NR}' "${FILES[@]}")
SUM=0; declare -A CNT
for L in "${LEVELS[@]}"; do
  CNT[$L]=$(wc -l < "$OUT/$L/$L.log"); SUM=$((SUM + CNT[$L]))
done
(( SUM == TOTAL )) || { log "ERROR jumlah tidak cocok total=$TOTAL hasil=$SUM"; exit 1; }

read -r FIRST LAST < <(awk 'NR==1{mn=mx=$1} $1<mn{mn=$1} $1>mx{mx=$1} END{print mn, mx}' "${FILES[@]}")

cat > "$OUT/summary.txt" <<EOF
Total baris      : $TOTAL
INFO             : ${CNT[INFO]}
WARN             : ${CNT[WARN]}
ERROR            : ${CNT[ERROR]}
CRITICAL         : ${CNT[CRITICAL]}
Timestamp awal   : $FIRST
Timestamp akhir  : $LAST
Jumlah file sumber: ${#FILES[@]}
EOF
log "SELESAI total=$TOTAL INFO=${CNT[INFO]} WARN=${CNT[WARN]} ERROR=${CNT[ERROR]} CRITICAL=${CNT[CRITICAL]}"
