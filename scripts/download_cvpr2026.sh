#!/usr/bin/env bash
set -uo pipefail
OUT="output/CVPR2026_world_model_4D_all_papers"
mkdir -p "$OUT"
STATUS="$OUT/download_status.csv"
printf 'id,status,bytes,url\n' > "$STATUS"

download_one() {
  id="$1"
  url="$2"
  base="$(basename "${url%%\?*}")"
  file="$OUT/${id}_${base}"
  tmp="${file}.part"
  status="failed"
  bytes=0
  if curl -L --fail --silent --show-error \
      --retry 4 --retry-delay 3 --connect-timeout 30 --max-time 1200 \
      -A 'Mozilla/5.0' "$url" -o "$tmp"; then
    if [ "$(head -c 4 "$tmp" 2>/dev/null)" = "%PDF" ] && [ "$(stat -c%s "$tmp")" -gt 50000 ]; then
      mv "$tmp" "$file"
      status="success"
      bytes="$(stat -c%s "$file")"
    else
      rm -f "$tmp"
      status="invalid_pdf"
    fi
  else
    rm -f "$tmp"
  fi
  printf '%s,%s,%s,"%s"\n' "$id" "$status" "$bytes" "$url" >> "$STATUS"
  echo "[$id] $status $url"
}
export OUT STATUS
export -f download_one

xargs -P 4 -n 2 bash -c 'download_one "$0" "$1"' < scripts/cvpr2026_urls.tsv

total="$(tail -n +2 "$STATUS" | wc -l)"
ok="$(grep -c ',success,' "$STATUS" || true)"
failed=$((total-ok))
printf 'CVPR 2026 world model and 4D paper archive\nTotal: %s\nSuccess: %s\nFailed: %s\nSee download_status.csv for details.\n' \
  "$total" "$ok" "$failed" > "$OUT/README.txt"

(cd output && zip -q -r CVPR2026_world_model_4D_all_papers.zip CVPR2026_world_model_4D_all_papers)
ls -lh output/CVPR2026_world_model_4D_all_papers.zip
