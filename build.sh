#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
gzip -n -9c assets/liblz4.so | base64 -w 76 > "$tmp"
awk -v b64="$tmp" '/^__LIBLZ4_B64__$/{while((getline line < b64)>0) print line; next} {print}' \
  src/termux-beautify.template.sh > termux-beautify.sh
bash -n termux-beautify.sh
chmod +x termux-beautify.sh
echo "已生成 termux-beautify.sh"
