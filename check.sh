#!/usr/bin/env bash
# 사이트 자체 점검: 내부 링크·이미지 경로, JSON-LD 구문, 필수 요소, 금지 문구.
set -euo pipefail
cd "$(dirname "$0")"
python3 - <<'PY'
import glob, json, pathlib, re, sys
from html.parser import HTMLParser

root = pathlib.Path('.')
html_path = root / 'index.html'
html = html_path.read_text(encoding='utf-8')
errors, warns, oks = [], [], []

# 1) 참조된 로컬 파일 존재 확인
refs = sorted(set(re.findall(r'(?:src|href)="(\./[^"#?]+)"', html)))
refs += sorted(set(re.findall(r'__(?:SITE_ORIGIN__)?/?images/[A-Za-z0-9._\-]+', html)))
missing = []
for r in refs:
    rel = r.split('__SITE_ORIGIN__/')[-1] if r.startswith('__SITE_ORIGIN__') else r[2:]
    if not (root / rel).exists():
        missing.append(rel)
if missing:
    errors.append('없는 파일 참조: ' + ', '.join(missing))
else:
    oks.append(f'로컬 참조 {len(refs)}개 모두 존재')

# 2) HTML 태그 짝 검사
VOID = {'area','base','br','col','embed','hr','img','input','link','meta','param','source','track','wbr'}
class P(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True); self.stack=[]; self.bad=[]
    def handle_starttag(self, tag, attrs):
        if tag not in VOID: self.stack.append(tag)
    def handle_endtag(self, tag):
        if tag in VOID: return
        if not self.stack or self.stack[-1] != tag:
            self.bad.append((tag, list(self.stack[-3:])))
            if tag in self.stack:
                while self.stack and self.stack.pop() != tag: pass
        else:
            self.stack.pop()
p = P(); p.feed(html)
if p.bad:
    errors.append(f'태그 짝 이상 {len(p.bad)}건: {p.bad[:3]}')
elif p.stack:
    errors.append(f'닫히지 않은 태그: {p.stack}')
else:
    oks.append('HTML 태그 짝 정상')

# 3) JSON-LD
blocks = re.findall(r'<script type="application/ld\+json">(.*?)</script>', html, re.S)
if not blocks:
    errors.append('JSON-LD 없음')
else:
    for i, b in enumerate(blocks):
        try:
            data = json.loads(b)
        except Exception as e:
            errors.append(f'JSON-LD {i+1} 구문 오류: {e}')
            continue
    graph = json.loads(blocks[0]).get('@graph', [])
    types = [n.get('@type') for n in graph]
    for need in ('Restaurant', 'FAQPage'):
        (oks if need in types else errors).append(
            f'JSON-LD {need} 포함' if need in types else f'JSON-LD {need} 누락')
    rest = next((n for n in graph if n.get('@type') == 'Restaurant'), {})
    menu_items = [m for s in rest.get('hasMenu', {}).get('hasMenuSection', []) for m in s.get('hasMenuItem', [])]
    oks.append(f'구조화 메뉴 {len(menu_items)}개')
    faq = next((n for n in graph if n.get('@type') == 'FAQPage'), {})
    oks.append(f'구조화 FAQ {len(faq.get("mainEntity", []))}문항')

# 4) 필수 요소
checks = {
    'title 태그': r'<title>[^<]{10,}</title>',
    'meta description': r'<meta name="description" content="[^"]{50,}"',
    'canonical': r'<link rel="canonical"',
    'og:image': r'<meta property="og:image"',
    'h1 1개': None,
}
for name, pat in checks.items():
    if pat:
        (oks if re.search(pat, html) else errors).append(f'{name} ' + ('있음' if re.search(pat, html) else '없음'))
h1s = len(re.findall(r'<h1[\s>]', html))
(oks if h1s == 1 else errors).append(f'h1 {h1s}개')

# 5) 필수 매장 정보
must = ['옥돌 누룽지통닭 홍대연남점', '연희로1길 59-2', '070-4012-1670',
        '17:00', '매주 월요일', '2029685982', 'okdolchicken',
        '250도 전기구이', '24시간 숙성', '90분', '30마리', '8테이블']
for m in must:
    if m not in html:
        errors.append(f'본문에 "{m}" 없음')

# 6) 금지 문구
for bad in ['참나무', '장작']:
    if bad in html:
        errors.append(f'금지 문구 포함: {bad}')

# 7) 메뉴 11종
for dish in ['오리지널', '더블치즈듬뿍', '치폴레나초', '아라비아따', '치즈크림로제',
             '크리미어니언치즈', '마크니 치즈카레', '콘·치즈폭탄', '핵치즈불닭',
             '달콤양념', '매콤양념']:
    if dish not in html:
        errors.append(f'메뉴 누락: {dish}')
else:
    oks.append('시그니처 메뉴 11종 확인')
# 7-1) 더블치즈듬뿍 확정 표기(2026-12-22): 옛 '더블치즈폭탄'·'Double Cheese Bomb' 잔존 금지
if '더블치즈폭탄' in html:
    errors.append('옛 메뉴명 잔존: 더블치즈폭탄')
else:
    oks.append('한국어 더블치즈듬뿍 표기 확인')
for path in ('lang/en.js', 'lang/ja.js', 'lang/zh-cn.js', 'lang/zh-tw.js'):
    src_i = pathlib.Path(path).read_text(encoding='utf-8')
    if 'Double Cheese Bomb' in src_i or '双重芝士炸弹' in src_i or '雙重起司炸彈' in src_i:
        errors.append(f'{path} 옛 더블치즈 메뉴명 잔존')
    if 'menu.m2.n' not in src_i:
        errors.append(f'{path} menu.m2.n 누락')
else:
    oks.append('4개 외국어 더블치즈 메뉴명 갱신 확인')

# 8) 배달 직링크(매장 공유 링크) 반영 확인
links = {'배달의민족 직링크': 'https://s.baemin.com/Tl000y8Rqnvjd',
         '쿠팡이츠 직링크': 'https://web.coupangeats.com/share?storeId=962581'}
for name, url in links.items():
    n = html.count(url)
    if n == 0:
        errors.append(f'{name} 없음: {url}')
    else:
        oks.append(f'{name} {n}회 반영')
for old in ['https://www.baemin.com/', 'https://www.coupangeats.com/']:
    if old in html:
        errors.append(f'임시 플랫폼 홈 URL 잔존: {old}')

# 10) 다국어 통합 전환 구조
if 'place.naver.com/restaurant/2029685982/booking' in html:
    errors.append('구 예약 링크(place.naver.com/.../booking) 잔존')
if re.search(r'items/7376415[^"\']*lang=zh-CN', html):
    errors.append('예약 직링크에 lang=zh-CN 사용(네이버에서 영어로 폴백됨): lang=zh 로 바꿔야 함')
# 예약 버튼은 data-book 으로 표시해 두고, 현재 언어에 맞는 lang= 링크로 JS가 바꿉니다.
nbook = html.count('data-book')
if nbook < 8:
    errors.append(f'예약 버튼 data-book {nbook}개(최소 8개 필요)')
else:
    oks.append(f'예약 버튼 data-book {nbook}개')
for lang in ('ko', 'en', 'ja', 'zh'):
    n = html.count('items/7376415?area=ple&amp;theme=place&amp;lang=' + lang)
    n += html.count('items/7376415?area=ple&theme=place&lang=' + lang)
    if n < 1:
        errors.append(f'예약 직링크 lang={lang} 없음')
    else:
        oks.append(f'예약 직링크 lang={lang} {n}회')
missing_panes = [p for p in ('ko', 'en', 'ja', 'zh-CN', 'zh-TW') if f'data-pane="{p}"' not in html]
if missing_panes:
    errors.append('예약 안내 패널 누락: ' + ', '.join(missing_panes))
else:
    oks.append('예약 안내 5개 언어 패널 확인')
# 언어 사전(lang/*.js)이 본문의 모든 data-i18n 키를 갖고 있는지
keys = []
for m in re.finditer(r'data-i18n="([^"]+)"', html):
    if m.group(1) not in keys:
        keys.append(m.group(1))
for path in sorted(glob.glob('lang/*.js')):
    src = pathlib.Path(path).read_text(encoding='utf-8')
    body = src[src.rindex('= {') + 2:].rstrip()
    if body.endswith(';'):
        body = body[:-1]
    try:
        data = json.loads(body)
    except Exception as e:
        errors.append(f'{path} 구문 오류: {e}')
        continue
    missing = [k for k in keys if k not in data]
    if missing:
        errors.append(f'{path} 번역 누락 {len(missing)}개: {missing[:5]}')
    else:
        oks.append(f'{path} 키 {len(keys)}개 번역 완료')
pol = {'5명 이상': 2, '예약 없이': 1, 'Walk-ins are always welcome': 1,
       'ウォークイン歓迎': 1, '欢迎Walk-in': 1, '歡迎Walk-in': 1}
for phrase, minimum in pol.items():
    n = html.lower().count(phrase.lower())
    if n < minimum:
        errors.append(f'예약 안내 문구 누락: "{phrase}" {n}회')
    else:
        oks.append(f'예약 안내 "{phrase}" {n}회')

# 9) 길찾기 = 네이버 지도, 언어별 링크(2026-12-14 카카오맵→네이버, 2026-12-14 영근님 지시로 언어별 ?lang=)
# 다섯 언어 모두 네이버 지도로 가되, 언어마다 그 언어의 네이버 지도 링크를 겁니다.
NMAP = 'https://map.naver.com/p/entry/place/2029685982'
if 'place.map.kakao.com' in html:
    errors.append('카카오맵 길찾기 링크 잔존: place.map.kakao.com')
else:
    oks.append('카카오맵 링크 없음')
nmap = html.count('data-naver-map')
if nmap < 4:
    errors.append(f'길찾기 data-naver-map {nmap}개(히트로·오시는 길·하단 바 3곳 이상 필요)')
else:
    oks.append(f'길찾기 data-naver-map {nmap}개')
if 'data-gmap' not in html or html.count('data-gmap') < 2:
    errors.append(f'구글 지도 버튼 data-gmap {html.count("data-gmap")}개(히트로·오시는 길 2곳 필요)')
else:
    oks.append(f'구글 지도 버튼 data-gmap {html.count("data-gmap")}개')
nurl = html.count(NMAP)
if nurl < 5:
    errors.append(f'네이버 지도 매장 링크 {nurl}회(링크 3곳 + 언어 표 + 구조화 데이터 필요)')
else:
    oks.append(f'네이버 지도 매장 링크 {nurl}회')
if nmap and 'map.naver.com' not in html.split('data-naver-map')[0][-80:]:
    errors.append('data-naver-map 첫 링크가 네이버 지도가 아님')
for lang in ('en', 'ja', 'zh-CN', 'zh-TW'):
    if NMAP + '?lang=' + lang not in html:
        errors.append(f'네이버 지도 언어별 링크 없음: {NMAP}?lang={lang}')
    else:
        oks.append(f'네이버 지도 언어별 링크 ?lang={lang} 있음')
for lang, hl in (('en', 'hl=en'), ('ja', 'hl=ja'), ('zh-CN', 'hl=zh-CN'), ('zh-TW', 'hl=zh-TW')):
    if 'cid=4190936502020843&' + hl not in html:
        errors.append(f'구글 지도 언어 링크 없음: cid=4190936502020843&{hl}')
    else:
        oks.append(f'구글 지도 언어 링크 {hl} 있음')
if NMAP not in html.split('hasMap')[1][:120]:
    errors.append('구조화 데이터 hasMap 이 네이버 지도가 아님')
else:
    oks.append('구조화 데이터 hasMap = 네이버 지도')
for path in ('lang/en.js', 'lang/ja.js', 'lang/zh-cn.js', 'lang/zh-tw.js'):
    if 'NAVER' not in pathlib.Path(path).read_text(encoding='utf-8'):
        errors.append(f'{path} 네이버 지도 표기(NAVER) 없음')
    else:
        oks.append(f'{path} 네이버 지도 표기 확인')

# 9-1) 리뷰 수 최신화 — 네이버 플레이스 997건(2026-12-14 확인), 합계 1,454건(=997+65+392)
for need in ('997건', '1,454건'):
    if need not in html:
        errors.append(f'리뷰 수 미반영: "{need}" 없음')
    else:
        oks.append(f'리뷰 수 "{need}" 반영')
for old in ('리뷰 994', '"reviewCount": "994"', '1,451'):
    if old in html:
        errors.append(f'옛 리뷰 수 잔존: {old}')
for path in ('lang/en.js', 'lang/ja.js', 'lang/zh-cn.js', 'lang/zh-tw.js'):
    src = pathlib.Path(path).read_text(encoding='utf-8')
    if '994' in src or '1,451' in src:
        errors.append(f'{path} 옛 리뷰 수 잔존')
    elif '1,454' not in src or '997' not in src:
        errors.append(f'{path} 리뷰 수 미반영')
    else:
        oks.append(f'{path} 리뷰 수 997/1,454 확인')

# 9-2) 예약 섹션 하단 배달 주문 버튼 — 5개 언어 모두 체크리스트 아래에 2개씩(2026-12-14 추가)
chunks = html.split('<div class="reserve-pane"')[1:]
if len(chunks) != 5:
    errors.append(f'예약 패널 {len(chunks)}개(5개 언어 필요)')
else:
    for chunk in chunks:
        m = re.match(r' data-pane="([^"]+)"', chunk)
        code = m.group(1) if m else '?'
        body = chunk.split('<div class="reserve-pane"')[0]
        if body.count('class="reserve-btn rd-btn baemin"') != 1 or body.count('class="reserve-btn rd-btn coupang"') != 1:
            errors.append(f'예약 패널 {code} 배달 버튼 2개 없음')
        elif body.find('reserve-facts') > body.find('reserve-delivery'):
            errors.append(f'예약 패널 {code} 배달 버튼이 체크리스트보다 위에 있음')
        else:
            oks.append(f'예약 패널 {code} 체크리스트 아래 배달 버튼 2개')
for phrase in ('배달의민족 배달주문', '쿠팡이츠 배달주문', 'Order on Baemin', 'Order on Coupang Eats',
               '配達の民族で注文', 'Coupang Eatsで注文', '外卖的民族点餐', 'Coupang Eats 点餐',
               '外送的民族點餐', 'Coupang Eats 點餐'):
    n = html.count(phrase)
    if n != 1:
        errors.append(f'배달 버튼 문구 "{phrase}" {n}회(언어별 1회 필요)')
if not any('배달 버튼 문구' in e for e in errors):
    oks.append('배달 버튼 문구 10개(5개 언어 × 2) 확인')

# 9-3) 두 번째 약도(mapB) — ㄷ자 점선·레이어 순서·라벨 좌표(2026-12-14 영근님 컨펌)
ROUTE = 'M506.5 70.9 L493.9 141.8 L383.6 278.2 L332 335 L443 444 L330 522 L250 442 L262.7 430.5'
if html.count(ROUTE) != 2:
    errors.append(f'mapB ㄷ자 점선 경로 {html.count(ROUTE)}개(받침·점선 2개 필요)')
else:
    oks.append('mapB ㄷ자 점선 경로 2개(받침·점선)')
roads = [m.start() for m in re.finditer(r'stroke="#6a5b41"', html)]
di = html.find(ROUTE)
if roads and di < max(roads):
    errors.append('mapB 점선이 갈색 도로보다 먼저 그려져 도로에 가림')
elif di > html.find('id="mapB-yeongyo"') or di > html.find('<circle cx="262.7" cy="430.5"'):
    errors.append('mapB 점선이 매장 원·글자 라벨보다 늦게 그려져 글자를 가림')
else:
    oks.append('mapB 레이어 순서: 갈색 도로 → 점선 → 매장 원·글자')
for frag, name in (('id="mapB-yeongyo" data-i18n="map.b.yeongyo" x="396.0" y="494.0"', '연교 본점 x396 y494'),
                   ('id="mapB-nakasu" data-i18n="map.b.nakasu" x="265.9" y="582.0"', '나카스하이볼 y582')):
    if frag not in html:
        errors.append(f'mapB 라벨 좌표 미반영: {name}')
    else:
        oks.append(f'mapB 라벨 좌표 {name}')

# 11) 상단 로고 영문 브랜드명(2026-12-14 영근님 요청: 모바일에서도 숨기지 않고 한 줄로)
BRAND_EN = 'OKDOL NURUNGJI ROASTED CHICKEN'
m_brand = re.search(r'<a class="brand".*?</a>', html, re.S)
if not m_brand:
    errors.append('상단 로고(.brand) 없음')
elif BRAND_EN not in m_brand.group(0):
    errors.append(f'상단 로고에 영문 브랜드명 없음: {BRAND_EN}')
else:
    oks.append('상단 로고 영문 브랜드명 확인')
if f'<small class="brand-en-row">{BRAND_EN}</small>' not in html:
    errors.append('모바일용 영문 브랜드명 줄(.brand-en-row) 없음')
else:
    oks.append('모바일 영문 브랜드명 줄 확인')
if not re.search(r'\.brand-en-row\{[^}]*display:block', html):
    errors.append('좁은 화면에서 .brand-en-row 가 보이지 않음(display:block 없음)')
else:
    oks.append('좁은 화면 .brand-en-row 표시')
if not any('white-space:nowrap' in b for b in re.findall(r'\.brand-en-row\{[^}]*\}', html)):
    errors.append('.brand-en-row 에 white-space:nowrap 없음(두 줄로 깨질 수 있음)')
else:
    oks.append('영문 브랜드명 한 줄 고정(nowrap)')

# 11-1) 상단 로고 크기 — 2026-12-14 영근님 확정(모바일 닭 40px·한글 19.5px / 넓은 화면 닭 40px·한글 19px)
def css_block(selector):
    i = html.find(selector)
    if i < 0:
        return ''
    j = html.find('{', i)
    if j < 0:
        return ''
    depth, k = 0, j
    while k < len(html):
        if html[k] == '{':
            depth += 1
        elif html[k] == '}':
            depth -= 1
            if depth == 0:
                return html[j + 1:k]
        k += 1
    return ''

desk_img = re.search(r'\.brand img\{[^}]*\}', html)
desk_span = re.search(r'\.brand span\{[^}]*\}', html)
if not desk_img or 'width:40px' not in desk_img.group(0) or 'height:40px' not in desk_img.group(0):
    errors.append('넓은 화면 .brand img 가 40px 아님')
else:
    oks.append('넓은 화면 .brand img 40px')
desk_span_size = re.search(r'font-size:(1[89](?:\.\d+)?)px', desk_span.group(0)) if desk_span else None
if not desk_span_size:
    errors.append('넓은 화면 .brand span 이 18~19px 아님')
else:
    oks.append(f'넓은 화면 .brand span {desk_span_size.group(1)}px')

blk520 = css_block('@media (max-width:520px)')
for frag, name in (
    ('.site-top .wrap{padding:0 16px}', '좌우 여백 16px'),
    ('.brand img{width:40px;height:40px;border-radius:9px;flex-shrink:0}', '닭 로고 40px'),
    ('.brand span{font-size:19.5px;font-weight:700;letter-spacing:-.01em;line-height:1.15;white-space:nowrap}', '한글 19.5px 한 줄'),
    ('.brand small{display:none}', '데스크톱 영문 줄 숨김'),
    ('padding-left:50px', '영문 줄 들여쓰기 50px'),
    ('font-size:9.3px', '영문 줄 9.3px'),
):
    if frag not in blk520:
        errors.append(f'모바일(520px 이하) 헤더 {name} 미반영')
    else:
        oks.append(f'모바일(520px 이하) 헤더 {name}')

blk430 = css_block('@media (max-width:430px)')
if '.brand span' in blk430 or '.brand img' in blk430:
    errors.append('430px 이하에서 로고가 다시 작아짐(확정 시안 수치 유지 필요)')
else:
    oks.append('430px 이하도 닭 40px·한글 19.5px 유지')

# 11-2) 한글 브랜드명과 영문 브랜드명 사이 간격(2026-12-14 영근님 지적: 영문이 너무 떨어져 보임)
#      영문 줄은 오른쪽 '네이버 예약' 버튼(글로우 포함) 아래로 3px 이상 띄워야 하므로 그보다 더 당기지 않습니다.
if '.brand span{position:relative;top:2px}' not in blk520:
    errors.append('모바일(520px 이하) 한글 브랜드명 2px 내림 미반영')
else:
    oks.append('모바일(520px 이하) 한글 브랜드명 2px 내림')
if 'position:relative;top:-10.5px' not in blk520:
    errors.append('모바일(520px 이하) 영문 브랜드명 줄 당김(-10.5px) 미반영')
else:
    oks.append('모바일(520px 이하) 영문 브랜드명 줄 -10.5px 당김')
blk374 = css_block('@media (max-width:374px)')
if 'top:-10px' not in blk374:
    errors.append('374px 이하 영문 브랜드명 줄 당김(-10px) 미반영')
else:
    oks.append('374px 이하 영문 브랜드명 줄 -10px 당김')

# 예약 버튼 모바일 크기 — 기본 .header-book 규칙보다 뒤에 있어야 실제로 적용됩니다(2026-12-14 발견)
book_mobile = '.header-book{padding:7px 11px;font-size:12.2px}'
book_base = html.find('.header-book{')
book_later = html.find(book_mobile, book_base + 1 if book_base >= 0 else 0)
if book_later < 0:
    errors.append('모바일 예약 버튼 12.2px 규칙이 기본 .header-book 규칙 뒤에 없음(나중 규칙에 덮여 적용 안 됨)')
else:
    oks.append('모바일 예약 버튼 12.2px가 기본 규칙 뒤에서 적용')

# 11-3) 다국어 줄바꿈 — body의 keep-all 이 중국어·일본어 문장을 가로로 넘치게 하지 않는지 (2026-12-15 영근님 신고: zh-CN/zh-TW 전환 시 모바일 화면 축소)
#      body{word-break:keep-all} 보다 우선하려면 html[lang=...] body 에서 normal 로 덮어써야 합니다.
_styles = re.findall(r'<style[^>]*>(.*?)</style>', html, flags=re.S)
css = re.sub(r'/\*.*?\*/', '', '\n'.join(_styles) if _styles else html, flags=re.S)
rules = [(r[0], r[1]) for r in re.findall(r'([^{}]+)\{([^{}]*)\}', css)]
for cjk in ('ja', 'zh-Hans', 'zh-Hant'):
    sel = f'html[lang="{cjk}"] body'
    if any(re.search(r'(^|,)\s*' + re.escape(sel) + r'\s*(,|$)', sels) and 'word-break:normal' in decl
           for sels, decl in rules):
        oks.append(f'{sel} word-break:normal (CJK 줄바꿈 정상)')
    else:
        errors.append(f'{sel} 에 word-break:normal 없음 — 띄어쓰기 없는 중국어·일본어가 body의 keep-all 때문에 가로로 넘치고 모바일 화면이 축소됨')

# 12) 푸터 방문자 카운터 (2026-12-15 영근님 컨펌 시안)
for frag, name in (
    ('class="f-visitors"', '방문자 카운터 블록'),
    ('data-i18n="foot.visitors"', 'VISITORS 라벨'),
    ('data-i18n="foot.today"', 'TODAY 라벨'),
    ('data-i18n="foot.total"', 'TOTAL 라벨'),
    ('data-i18n="foot.unit"', '단위 라벨'),
    ('id="fvToday"', 'TODAY 숫자 자리'),
    ('id="fvTotal"', 'TOTAL 숫자 자리'),
    ('border-left:1px solid rgba(227,205,148,0.28)', '카운터 왼쪽 구분선'),
    ('abacus.jasoncameron.dev', '방문자 카운터 API'),
    ('okdol_v_', '하루 중복 방지 localStorage 키'),
    ('/today-', '오늘 카운터 키'),
    ('/total-v1', '누적 카운터 키'),
    ('BASE=58', '누적 시작값 58'),
):
    if frag not in html:
        errors.append(f'방문자 카운터 미반영: {name}')
    else:
        oks.append(f'방문자 카운터 {name}')
if html.count('data-i18n="foot.unit"') != 2:
    errors.append(f'단위 라벨 {html.count("data-i18n=foot.unit")}개(오늘·누적 2개 필요)')
else:
    oks.append('단위 라벨 2개(오늘·누적)')
if "var verb=seen?'get':'hit';" in html and "get(API+'/'+verb+'/'+NS+'/today-'+day)" in html:
    oks.append('방문자 카운터 hit/get 경로 확인')
else:
    errors.append('방문자 카운터 hit/get 경로 없음')

# 13) 연말·크리스마스 상단 리본 (2026-12-15 영근님 컨펌 시안)
if 'class="xmas-ribbon" id="xmasRibbon"' not in html:
    errors.append('크리스마스 리본(.xmas-ribbon) 없음')
else:
    oks.append('크리스마스 리본 블록 확인')
if not re.search(r'<div class="xmas-ribbon" id="xmasRibbon" hidden>', html):
    errors.append('리본이 기본 숨김(hidden)이 아님 — 기간 밖에서 먼저 보일 수 있음')
else:
    oks.append('리본 기본 숨김(hidden) 확인')
if html.find('class="xmas-ribbon"') > html.find('<div class="site-top">'):
    errors.append('리본이 헤더(.site-top) 안/뒤에 있음 — 헤더 바로 위에 있어야 함')
else:
    oks.append('리본 위치: 헤더 바로 위')
for frag, name in (
    ('html.xmas-on .xmas-ribbon{display:block}', '기간 내 표시 규칙'),
    ('pointer-events:none', '장식 레이어 클릭 통과'),
    ('@keyframes xmasBlink', '전구 반짝임 애니메이션'),
    ('@keyframes xmasTwinkle', '별·눈송이 반짝임 애니메이션'),
    ('@media (prefers-reduced-motion:reduce)', '동작 줄이기 대응'),
):
    if frag not in html:
        errors.append(f'리본 스타일 미반영: {name}')
    else:
        oks.append(f'리본 스타일 {name}')
if html.count('class="xmas-tree"') != 2:
    errors.append(f'미니 트리 {html.count("class=xmas-tree")}개(좌우 2개 필요)')
else:
    oks.append('미니 트리 좌우 2개')
for cls, color in (('lg r', '#ff5a52'), ('lg y', '#ffd34d'), ('lg g', '#5ee08a')):
    if '.' + cls.replace(' ', '.') + '{fill:' + color not in html:
        errors.append(f'트리 전구 색상 누락: {cls} = {color}')
    else:
        oks.append(f'트리 전구 {cls} {color}')
if 'Merry Christmas &amp; Happy New Year' not in html:
    errors.append('리본 1줄 문구(Merry Christmas & Happy New Year) 없음')
else:
    oks.append('리본 1줄 문구 확인')
if 'data-i18n="xmas.hours"' not in html:
    errors.append('리본 2줄 문구(data-i18n="xmas.hours") 없음')
else:
    oks.append('리본 2줄 문구 i18n 연결 확인')
for frag, name in (('12월 연말 · 크리스마스 이브 &amp; 당일 · 1월 1일 정상영업', '한국어 2줄 문구'),
                   ("'Asia/Seoul'", 'KST 기준 날짜'),
                   ("'2026-12-31'", '노출 종료일 2026-12-31'),
                   ("2027-01-01", '숨김 시작일 2027-01-01'),
                   ('xmas-on', '기간 내 표시 클래스'),
                   ("document.getElementById('xmasRibbon')", '리본 기간 판정 스크립트')):
    if frag not in html:
        errors.append(f'리본 기간 처리 미반영: {name}')
    else:
        oks.append(f'리본 기간 처리 {name}')
XMAS = {
    'en.js': 'Open as usual · Year-end, Christmas Eve & Day, and Jan 1',
    'ja.js': '12月年末・クリスマスイブ＆当日・1月1日 通常営業',
    'zh-cn.js': '12月年末 · 平安夜与圣诞节 · 1月1日 正常营业',
    'zh-tw.js': '12月年末 · 平安夜與聖誕節 · 1月1日 正常營業',
}
for path, want in XMAS.items():
    src = pathlib.Path('lang', path).read_text(encoding='utf-8')
    if '"xmas.hours": "' + want + '"' not in src:
        errors.append(f'{path} 크리스마스 영업 문구 불일치(기대: {want})')
    else:
        oks.append(f'{path} 크리스마스 영업 문구 확인')
blk520x = html[html.find('.xmas-ribbon{'):html.find('/* hero */')]
for frag, name in (('.xmas-title{font-size:12.6px', '모바일 제목 12.6px'),
                   ('.xmas-sub{font-size:11.2px', '모바일 2줄 11.2px'),
                   ('.xmas-tree{width:15px;height:20px}', '모바일 트리 15px')):
    if frag not in blk520x:
        errors.append(f'모바일(520px 이하) 리본 {name} 미반영')
    else:
        oks.append(f'모바일(520px 이하) 리본 {name}')


# 13) 외국인 자체 예약 시스템 + 관리자 페이지 (2026-12-20)
RSV_API = 'https://script.google.com/macros/s/AKfycbwFN4H_r-Yx0Qtu8ugCAIaINaYWbtnjfXNgL0EBTpcsFLoxsa-0BbuNFubYcXjGtO1r/exec'
if RSV_API not in html:
    errors.append('예약 API 주소(Apps Script 웹 앱)가 index.html에 없음')
else:
    oks.append('예약 API 주소 반영')
for frag, name in (('id="rsvHolder"', '예약 폼 보관소'), ('id="rsvForm"', '예약 폼'),
                   ('id="rsvDone"', '예약 완료 카드'), ('id="rsvDays"', '날짜 선택'),
                   ('id="rsvTimes"', '시간 선택'), ('id="rsvGuests"', '인원 선택'),
                   ("action:'reserve'", '예약 접수 호출'), ("action:'availability'", '가용 시간 조회'),
                   ('LEAD_MS=120*60*1000', '최소 2시간 전 규칙'), ('MAX_DAYS=90', '90일 예약 한도'),
                   ("var SLOTS=['17:00','17:30','18:00','18:30','19:00','19:30','20:00','20:30','21:00','21:30','22:00']", '30분 간격 11개 시간대')):
    if frag not in html:
        errors.append(f'자체 예약 시스템 누락: {name}')
    else:
        oks.append(f'자체 예약 시스템 {name}')
for code in ('en', 'ja', 'zh-CN', 'zh-TW'):
    if f'data-rsv-host="{code}"' not in html:
        errors.append(f'외국어 예약 폼 자리(.rsv-host) 누락: {code}')
if all(f'data-rsv-host="{c}"' in html for c in ('en', 'ja', 'zh-CN', 'zh-TW')):
    oks.append('외국어 4개 언어 예약 폼 자리 확인')
chunks = html.split('<div class="reserve-pane"')[1:]
for chunk in chunks:
    m = re.match(r' data-pane="([^"]+)"', chunk)
    code = m.group(1) if m else '?'
    body = chunk.split('<div class="reserve-pane"')[0].split('<!-- FACTS -->')[0]
    if code == 'ko':
        if 'm.booking.naver.com/booking/6/bizes/1579743/items/7376415' not in body or 'data-book' not in body:
            errors.append('한국어 패널의 기존 네이버 예약 버튼이 사라짐')
        else:
            oks.append('한국어 패널 네이버 예약 버튼 유지')
    else:
        if 'booking.naver.com' in body:
            errors.append(f'외국어({code}) 패널에 네이버 예약 직링크가 남아 있음 — 자체 예약 폼으로 전환 필요')
        else:
            oks.append(f'외국어({code}) 패널 네이버 직링크 제거(자체 예약 폼 사용)')
        if f'data-rsv-host="{code}"' not in body:
            errors.append(f'외국어({code}) 패널 예약 폼 연결 자리(.rsv-host) 없음')
for path in ('lang/en.js', 'lang/ja.js', 'lang/zh-cn.js', 'lang/zh-tw.js'):
    src = pathlib.Path(path).read_text(encoding='utf-8')
    need = ['rsv.live', 'rsv.date', 'rsv.time', 'rsv.guests', 'rsv.details', 'rsv.name', 'rsv.email',
            'rsv.phone', 'rsv.requests', 'rsv.submit', 'rsv.note', 'rsv.done.kicker', 'rsv.done.no',
            'rsv.done.again', 'rsv.wd', 'rsv.mon', 'rsv.closed', 'rsv.err.TOO_SOON', 'rsv.err.CLOSED_MONDAY',
            'rsv.err.DUPLICATE', 'rsv.err.BLOCKED', 'rsv.err.NETWORK']
    miss = [k for k in need if f'"{k}"' not in src]
    if miss:
        errors.append(f'{path} 자체 예약 번역 누락: {miss[:5]}')
    else:
        oks.append(f'{path} 자체 예약 번역 키 확인')
admin = root / 'admin.html'
if not admin.exists():
    errors.append('admin.html 없음')
else:
    ah = admin.read_text(encoding='utf-8')
    for frag, name in ((RSV_API, 'API 주소'), ("action:'adminList'", '예약 목록 조회'),
                       ("action:'adminSetStatus'", '확정/취소 처리'), ("action:'adminBlock'", '수동 마감 추가'),
                       ("action:'adminUnblock'", '수동 마감 해제'), ('type="password"', '비밀번호 입력'),
                       ('name="robots" content="noindex,nofollow"', '검색 노출 차단')):
        if frag not in ah:
            errors.append(f'admin.html 누락: {name}')
        else:
            oks.append(f'admin.html {name}')

# 14) 외국어 4개 "7명 이상 전화 문의" 문구 통일 (2026-12-20) — 한국어는 네이버 예약(2~4인)이라 "5명 이상" 그대로 유지
SEVEN = {
    'en.js': ('For 7 or more guests, please call ahead', 'For 7 or more guests, please call the restaurant', '5 or more'),
    'ja.js': ('7名様以上のご予約は', '7名様以上はご来店前にお電話ください', '5名以上'),
    'zh-cn.js': ('7位及以上预订请致电', '7位及以上请提前致电', '5人以上'),
    'zh-tw.js': ('7位以上預訂請致電', '7位以上請提前致電', '5人以上'),
}
for fn, (p1, p2, old5) in SEVEN.items():
    src = pathlib.Path('lang', fn).read_text(encoding='utf-8')
    if p1 not in src or p2 not in src:
        errors.append(f'{fn} "7명 이상" 전화 문의 문구 누락')
    elif old5 in src:
        errors.append(f'{fn} 옛 "5명 이상" 문의 문구 잔존: {old5}')
    else:
        oks.append(f'{fn} 7명 이상 전화 문의 문구 통일 확인')
pane7 = {'en': ('For <b>7 or more guests</b>, please call the restaurant', 'For <b>5 or more guests</b>'),
         'ja': ('<b>7名様以上</b>のご予約は店舗', '<b>5名以上</b>'),
         'zh-CN': ('<b>7位及以上</b>预订请致电本店', '<b>5人以上</b>'),
         'zh-TW': ('<b>7位以上</b>預訂請致電本店', '<b>5人以上</b>')}
for chunk in html.split('<div class="reserve-pane"')[1:]:
    m = re.match(r' data-pane="([^"]+)"', chunk)
    code = m.group(1) if m else '?'
    body = chunk.split('<div class="reserve-pane"')[0]
    if code in pane7:
        good, bad = pane7[code]
        if good not in body or bad in body:
            errors.append(f'외국어({code}) 예약 안내 "7명 이상" 문구 미반영')
        else:
            oks.append(f'외국어({code}) 예약 안내 7명 이상 문구 확인')
    if code == 'ko' and '5명 이상' not in body:
        errors.append('한국어 예약 안내 "5명 이상" 문구가 바뀜(네이버 예약은 4명까지라 5명 이상 유지 필요)')
if 'For 5 or more guests' in html:
    errors.append('JSON-LD 영문 FAQ에 옛 "For 5 or more guests" 잔존')
elif 'For 7 or more guests' not in html:
    errors.append('JSON-LD 영문 FAQ "For 7 or more guests" 없음')
else:
    oks.append('JSON-LD 영문 FAQ 7명 이상 문구 확인')
if '5명 이상' not in html:
    errors.append('한국어 "5명 이상" 문구 없음')
else:
    oks.append('한국어 "5명 이상" 문구 유지 확인')

# 15) 손님용 예약 조회·수정·취소 UI (2026-12-20)
for frag, name in (
    ('id="rsvTabBook"', '예약하기 탭'), ('id="rsvTabManage"', '예약 확인·수정·취소 탭'),
    ('id="rsvPaneManage"', '조회·수정 패널'), ('id="rsvLookupForm"', '예약 조회 폼'),
    ('id="rsvResult"', '조회 결과 영역'), ('id="rsvModifyForm"', '예약 수정 폼'),
    ('id="rsvCancelZone"', '예약 취소 영역'), ('id="rsvCancelAsk"', '예약 취소 버튼'),
    ('id="rsvCancelConfirm"', '예약 취소 확인'), ('id="rsvCancelYes"', '예약 취소 확인 버튼'),
    ('id="rsvManageDone"', '수정·취소 완료 카드'), ('id="rsvDoneManage"', '예약 완료 카드의 조회·수정 버튼'),
    ("action:'guestLookup'", '예약 조회 호출'), ("action:'guestModify'", '예약 수정 호출'), ("action:'guestCancel'", '예약 취소 호출'),
    ('data-i18n="rsv.tab.manage"', '탭 번역 연결'), ('data-i18n="rsv.manage.cancelConfirm"', '취소 확인 문구 번역 연결'),
):
    if frag not in html:
        errors.append(f'예약 조회·수정·취소 UI 누락: {name}')
    else:
        oks.append(f'예약 조회·수정·취소 {name}')
for path in ('lang/en.js', 'lang/ja.js', 'lang/zh-cn.js', 'lang/zh-tw.js'):
    src = pathlib.Path(path).read_text(encoding='utf-8')
    need = ['rsv.tab.book', 'rsv.tab.manage', 'rsv.manage.id', 'rsv.manage.email', 'rsv.manage.lookup',
            'rsv.manage.save', 'rsv.manage.savedTitle', 'rsv.manage.cancelledTitle', 'rsv.manage.cancelAsk',
            'rsv.manage.cancelConfirm', 'rsv.manage.cancelYes', 'rsv.manage.cancelNo', 'rsv.manage.doneAgain',
            'rsv.status.confirmed', 'rsv.status.cancelled', 'rsv.status.noshow',
            'rsv.err.NOT_FOUND', 'rsv.err.NOT_MODIFIABLE']
    miss = [k for k in need if f'"{k}"' not in src]
    if miss:
        errors.append(f'{path} 예약 조회·수정·취소 번역 누락: {miss[:5]}')
    else:
        oks.append(f'{path} 예약 조회·수정·취소 번역 키 확인')
gs = root.parent / 'okdol-reservation-backend' / 'Code.gs'
if gs.exists():
    g = gs.read_text(encoding='utf-8')
    for frag, name in (("case 'guestLookup'", 'guestLookup'), ("case 'guestModify'", 'guestModify'),
                       ("case 'guestCancel'", 'guestCancel'), ('function guestLookup_', 'guestLookup_'),
                       ('function guestModify_', 'guestModify_'), ('function guestCancel_', 'guestCancel_'),
                       ('function sendOwnerEventMail_', '사장님 변경·취소 메일'),
                       ("'[예약 변경]'", '[예약 변경] 메일'), ("'[예약 취소]'", '[예약 취소] 메일'),
                       ('sendGuestMail_(updated,', '손님 변경·취소 확인 메일')):
        if frag not in g:
            errors.append(f'Code.gs 누락: {name}')
        else:
            oks.append(f'Code.gs {name}')
vers = re.findall(r'\./lang/[a-z\-]+\.js\?v=(\d+)', html)
if len(vers) != 4 or len(set(vers)) != 1:
    errors.append(f'lang/*.js 캐시버스팅 버전 불일치: {vers}')
elif vers[0] < '2026122002':
    errors.append(f'lang/*.js?v={vers[0]} — 2026122002 이상으로 올려야 함')
else:
    oks.append(f'lang/*.js?v={vers[0]} 캐시버스팅 확인')

# 16) 언어별 현지 메신저 공유 버튼 (2026-12-25) — 언어 바 오른쪽 · 5개 언어 자동 분기
for fn in ('share-config.js', 'share.js'):
    if not (root / fn).exists():
        errors.append(f'{fn} 없음')
    else:
        oks.append(f'{fn} 존재')
for frag, name in (
    ('id="shareBtn"', '공유 버튼'),
    ('data-okdol-share', '공유 버튼 데이터 속성'),
    ('data-share-media="kakao"', '기본 미디어 속성'),
    ('class="lang-share"', '언어 바 공유 버튼 그룹'),
    ('id="shareToast"', '공유 안내 토스트'),
    ('role="status" aria-live="polite"', '토스트 접근성'),
    ('./share-config.js?v=2026122502', 'share-config.js 캐시버스팅'),
    ('./share.js?v=2026122502', 'share.js 캐시버스팅'),
    ('.lang-strip .share-btn', '공유 버튼 CSS'),
    ('.share-toast', '토스트 CSS'),
):
    if frag not in html:
        errors.append(f'공유 버튼 누락: {name}')
    else:
        oks.append(f'공유 버튼 {name}')
share_src = (root / 'share.js').read_text(encoding='utf-8') if (root / 'share.js').exists() else ''
cfg_src = (root / 'share-config.js').read_text(encoding='utf-8') if (root / 'share-config.js').exists() else ''
for frag, name in (
    ('#FEE500', '카카오톡 배경색'), ('#191919', '카카오톡 글자색'),
    ('#25D366', 'WhatsApp 배경색'), ('#06C755', 'LINE 배경색'), ('#07C160', '微信 배경색'),
    ('https://wa.me/?text=', 'WhatsApp 공식 웹 공유'),
    ('https://social-plugins.line.me/lineit/share?url=', 'LINE 공식 웹 공유'),
    ('Okdol Korean Roasted BBQ Chicken', '영문 상호'),
    ('https://okdolchicken.com/', '사이트 URL'),
    ('카카오톡 공유', 'ko 라벨'), ('카톡 공유', 'ko 컴팩트 라벨'),
    ("label: 'WhatsApp Share', short: 'WhatsApp Share'", 'en 라벨 WhatsApp Share'),
    ("label: 'LINE 共有', short: 'LINE 共有'", 'ja 라벨 LINE 共有'),
    ("label: 'LINE 分享', short: 'LINE 分享'", 'zh-TW 라벨 LINE 分享'),
    ('微信分享', 'zh-CN 라벨'),
    ('已复制，请粘贴至微信分享', 'zh-CN 안내 토스트'),
    ('kakaoShare', 'Kakao JS 키 전환 자리'),
):
    if frag not in share_src:
        errors.append(f'share.js 누락: {name}')
    else:
        oks.append(f'share.js {name}')
if "kakaoJsKey: ''" not in cfg_src:
    errors.append("share-config.js: kakaoJsKey 자리(빈 값) 없음")
else:
    oks.append('share-config.js kakaoJsKey 빈 값 자리 확인')
# 영문 상호 통일(2026-12-25) — 옥돌 사이트 전체 파일에 옛 표기 잔존 금지(검출어는 조합으로 만듦)
_old_en = 'tong' + 'dak'
_scan = sorted(set(
    list(root.glob('*.html')) + list(root.glob('*.js')) + list(root.glob('lang/*.js'))
    + list(root.glob('sitemap.xml')) + list(root.glob('_build/*.html')) + list(root.glob('_build/*.js'))
))
bad_old = [p.name for p in _scan if _old_en in p.read_text(encoding='utf-8', errors='ignore').lower()]
if bad_old:
    errors.append(f'영문 옛 상호 표기 잔존({_old_en.title()}): ' + ', '.join(sorted(set(bad_old))))
else:
    oks.append(f'영문 상호 Okdol Korean Roasted BBQ Chicken 통일 ({_old_en.title()} 0건: html·js·lang·sitemap)')
en_src = (root / 'lang/en.js').read_text(encoding='utf-8')
if 'Okdol Korean Roasted BBQ Chicken' not in en_src:
    errors.append('lang/en.js 에 영문 상호 Okdol Korean Roasted BBQ Chicken 없음')
else:
    oks.append('lang/en.js 영문 상호 Okdol Korean Roasted BBQ Chicken 확인')
# 사업 분리 — 옥돌 사이트 전체 파일에 타 온라인 사업 명칭 문자열 0건(금지어는 조합으로 만듦)
_ban = ('rich' + 'saju', '리치' + '사주')
bad_share = []
for path in sorted(list(root.glob('*.html')) + list(root.glob('*.js')) + list(root.glob('lang/*.js'))):
    body_t = path.read_text(encoding='utf-8', errors='ignore').lower()
    if any(b in body_t for b in _ban):
        bad_share.append(path.name)
if bad_share:
    errors.append('옥돌 사이트에 타 사업 명칭 문자열: ' + ', '.join(bad_share))
else:
    oks.append('타 사업 명칭 문자열 0건(옥돌 사이트 분리 확인)')

# 17) 맨 위로(↑) 플로팅 버튼 (2026-12-27) — 리치사주와 같은 느낌의 원형 버튼, 옥돌 다크·골드 톤
for frag, name in (
    ('class="to-top" id="toTop"', '버튼 요소'),
    ('aria-label="맨 위로 이동" title="맨 위로 이동" aria-hidden="true"', '기본 aria-label·title·숨김'),
    ('data-i18n="top.label"', '버튼 라벨 번역 연결'),
    ('M12 19V5M5.5 11.5 12 5l6.5 6.5', '위쪽 화살표 SVG'),
    ('.to-top{', '.to-top CSS'),
    ('position:fixed;z-index:70;', '고정 위치·z-index 70(하단 바 60 위 · 라이트박스 200 아래)'),
    ('border-radius:50%;border:1px solid rgba(200,164,77,.62);', '원형·골드 테두리'),
    ('radial-gradient(circle at 32% 24%, #2a2622 0%, #1b1917 55%, #0b0a0a 100%)', '다크 배경'),
    ('color:var(--gold-soft);', '골드 화살표 색'),
    ('.to-top.is-visible{opacity:1;visibility:visible;transform:translateY(0) scale(1);pointer-events:auto}', '스크롤 시 페이드 인'),
    ('transition:opacity .25s ease, transform .25s ease, visibility .25s;', '부드러운 전환'),
    ('bottom:calc(98px + env(safe-area-inset-bottom, 0px))', '모바일 하단 바 위(+safe-area)'),
    ('@media (min-width:821px){', '데스크톱 분기(821px 이상)'),
    ('bottom:calc(24px + env(safe-area-inset-bottom, 0px));width:50px;height:50px', '데스크톱 오른쪽 아래 모서리'),
    ('@media (max-width:360px){', '360px 이하 분기'),
    ('bottom:calc(72px + env(safe-area-inset-bottom, 0px))', '360px 이하 하단 바 높이 보정'),
    ('body:has(.share-toast.on) .to-top{opacity:0;visibility:hidden;pointer-events:none}', '공유 토스트와 겹침 방지'),
    ('@media (prefers-reduced-motion:reduce){.to-top{transition:none}', '동작 줄이기 대응'),
    ('footer{padding-bottom:calc(92px + env(safe-area-inset-bottom, 0px))}', '푸터 여유(데스크톱)'),
    ('@media (max-width:820px){footer{padding-bottom:calc(158px + env(safe-area-inset-bottom, 0px))}}', '푸터 여유(모바일)'),
    ('@media (max-width:360px){footer{padding-bottom:calc(136px + env(safe-area-inset-bottom, 0px))}}', '푸터 여유(360px 이하)'),
    ('var THRESHOLD=300;', '스크롤 노출 기준 300px'),
    ("window.addEventListener('scroll', sync, {passive:true});", '스크롤 감지'),
    ("btn.classList.toggle('is-visible', on);", '노출 클래스 토글'),
    ("window.scrollTo({top:0, behavior: reduce ? 'auto' : 'smooth'})", '최상단 부드러운 이동'),
    ("document.addEventListener('okdol:lang', syncLabel);", '언어 전환 시 라벨 갱신'),
    ("var FALLBACK={ko:'맨 위로 이동', en:'Back to top', ja:'トップへ戻る', 'zh-CN':'返回顶部', 'zh-TW':'返回頂部'};", '5개 언어 라벨 표'),
):
    if frag not in html:
        errors.append(f'맨 위로 버튼 누락: {name}')
    else:
        oks.append(f'맨 위로 버튼 {name}')
TOP = {'en.js': 'Back to top', 'ja.js': 'トップへ戻る', 'zh-cn.js': '返回顶部', 'zh-tw.js': '返回頂部'}
for fn, want in TOP.items():
    src = pathlib.Path('lang', fn).read_text(encoding='utf-8')
    if '"top.label": "' + want + '"' not in src:
        errors.append(f'{fn} 맨 위로 라벨 불일치(기대: {want})')
    else:
        oks.append(f'{fn} 맨 위로 라벨 확인')

# 10) 이미지 파일 크기 경고
for f in sorted((root / 'images').glob('*')):
    kb = f.stat().st_size / 1024
    if kb > 500:
        warns.append(f'{f.name} {kb:.0f}KB — 최적화 권장')

print('\n[OK]')
for o in oks: print('  ✓', o)
if warns:
    print('\n[WARN]')
    for w in warns: print('  !', w)
if errors:
    print('\n[ERROR]')
    for e in errors: print('  ✗', e)
    sys.exit(1)
print('\n모든 점검 통과')
PY
