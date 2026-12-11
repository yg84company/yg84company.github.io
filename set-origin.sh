#!/usr/bin/env bash
# 옥돌 공식 사이트의 정식 주소(origin)를 채워 넣습니다.
# 사용법: bash set-origin.sh https://아이디.github.io/okdol-website
#   (끝의 / 는 있어도 없어도 됩니다)
set -euo pipefail
cd "$(dirname "$0")"

if [ $# -lt 1 ]; then
  echo "사용법: bash set-origin.sh https://아이디.github.io/okdol-website" >&2
  exit 1
fi

python3 - "$1" <<'PY'
import re, sys, pathlib

raw = sys.argv[1].strip().rstrip('/')
if not re.match(r'^https?://[A-Za-z0-9.\-]+(:\d+)?(/[A-Za-z0-9._\-~/]*)?$', raw):
    sys.exit(f'주소 형식이 올바르지 않습니다: {raw}')

base = pathlib.Path('.')
origin_file = base / '.site-origin'
previous = origin_file.read_text(encoding='utf-8').strip() if origin_file.exists() else ''

targets = ['index.html', 'robots.txt', 'sitemap.xml']
changed = 0
for name in targets:
    p = base / name
    if not p.exists():
        continue
    text = original = p.read_text(encoding='utf-8')
    text = text.replace('__SITE_ORIGIN__', raw)
    if previous:
        text = text.replace(previous, raw)
    if text != original:
        p.write_text(text, encoding='utf-8')
        changed += 1

origin_file.write_text(raw + '\n', encoding='utf-8')
print(f'적용 주소: {raw}')
print(f'수정한 파일: {changed}개 ({", ".join(targets)})')
left = [n for n in targets if (base / n).exists() and '__SITE_ORIGIN__' in (base / n).read_text(encoding='utf-8')]
print('남은 자리표시자:', ', '.join(left) if left else '없음')
PY
