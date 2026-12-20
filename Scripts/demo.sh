#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
Scripts/build.sh debug
rm -f .build/screen.png
demo="$(mktemp -d)"
trap 'rm -rf "$demo"' EXIT
mkdir -p "$demo/"{Desktop,Documents,Downloads} "$demo/Documents/"{프로젝트,발주서,자료실}
for item in 'Downloads/Café Montréal.pdf' 'Desktop/Café 2026.xlsx' 'Documents/Đặng — Cà phê.docx' 'Desktop/서울숲 스튜디오 견적서.pdf' 'Documents/프로젝트/앱 개발 견적서.xlsx' 'Documents/발주서/견적서_인쇄_최종.pdf' 'Downloads/공사 견 적 서.pdf' 'Downloads/촬영 견적서 02.pdf' 'Documents/프로젝트/견적서 양식.docx' 'Desktop/겨울 사진.jpg' 'Documents/자료실/기준서.txt' 'Downloads/샘플.png'; do
  mkfile -n "$((RANDOM % 2240 + 50))k" "$demo/$item"
done
if [[ "${CHAJDA_PROBE:-}" == "1" ]]; then
  echo "Chajda Quick Look" > "$demo/Documents/preview.txt"
  CHAJDA_DEMO_ROOT="$demo" CHAJDA_DEMO_QUERY="preview" dist/Debug/Chajda.app/Contents/MacOS/Chajda
  exit $?
fi
CHAJDA_DEMO_ROOT="$demo" CHAJDA_DEMO_QUERY="${1:-}" CHAJDA_DEMO_SHOT="$PWD/.build/screen.png" dist/Debug/Chajda.app/Contents/MacOS/Chajda -AppleLanguages "(${2:-ko})"
sips -Z 950 .build/screen.png --out .build/check.png >/dev/null
