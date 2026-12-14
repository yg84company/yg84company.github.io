# 옥돌 누룽지통닭 홍대연남점 — 공식 소개 사이트

ChatGPT 검색·Bing·구글 AI 검색에서 매장 정보(주소·영업시간·메뉴·가격·특징·FAQ)를 정확히 읽고 인용할 수 있도록 만든 정적 소개 페이지입니다. 프레임워크나 빌드 과정 없이 `index.html` + `lang/*.js` 로 동작합니다.

- **라이브 주소: <https://okdolchicken.com/>** (`https://www.okdolchicken.com/` 은 apex로 301). 2026-12-14 가비아에서 `okdolchicken.com` 등록 후 GitHub Pages 커스텀 도메인으로 연결했습니다(가비아 DNS: `@` A 4개 = GitHub Pages IP, `www` CNAME = `yg84company.github.io.`, TTL 600).
- 옛 주소 `https://okdolchicken.mooo.com/` (FreeDNS 무료 서브도메인)은 같은 날 `https://okdolchicken.com` 으로 **URL 리다이렉트**로 돌려 두었습니다. ChatGPT 비즈니스 허브 소유확인 TXT(`openai-business-profile.okdolchicken.mooo.com`)는 그대로 두어야 하므로 그 레코드는 삭제하지 마세요.
- 사이트 안의 정식 주소는 `set-origin.sh` 로 관리합니다: `bash set-origin.sh https://새주소` → `index.html`·`robots.txt`·`sitemap.xml` 의 canonical·hreflang·og·JSON-LD·사이트맵 주소가 한 번에 바뀝니다(`hongdae/index.html` 리다이렉트는 손으로).

## 다국어 전환 (한국어 · English · 日本語 · 简体中文 · 繁體中文)

맨 위 언어 바에서 하나를 누르면 **본문 전체**(히어로·예약 안내·메뉴·이용 안내·오시는 길·갤러리·FAQ·프랜차이즈·푸터·모바일 하단 바)가 그 언어로 바뀝니다.

- 한국어 원문은 `index.html`에 그대로 있고, 다른 언어는 `lang/*.js` 사전에서 `data-i18n` 키로 찾아 바꿉니다. 번역을 고칠 때는 해당 `lang/` 파일의 문자열만 수정하면 됩니다.
- `?lang=en`(en·ja·zh-CN·zh-TW) 주소, 예전 `#english`·`#japanese`·`#chinese-simplified`·`#chinese-traditional` 링크, 브라우저 언어, 마지막 선택(`localStorage`)을 모두 존중합니다. 한국어 브라우저는 한국어로 뜹니다.
- 언어를 바꾸면 네이버 예약 링크의 `lang=` 값과 예약 안내 패널, `<html lang>`, 문서 제목·설명도 함께 바뀝니다.
- **길찾기 버튼은 모두 네이버 지도입니다**(히어로 `hero.cta3`·오시는 길 `visit.l2`·모바일 하단 바 `dock.dir`, 모두 `data-naver-map`). 언어를 바꾸면 `index.html` 의 `NAVERMAP` 표에서 그 언어의 링크를 찾아 `href` 를 갈아끼웁니다(2026-12-14 영근님 지시: "각자 언어의 네이버 지도로").
  - `ko` → `https://map.naver.com/p/entry/place/2029685982`, `en` → `...?lang=en`, `ja` → `...?lang=ja`, `zh-CN` → `...?lang=zh-CN`, `zh-TW` → `...?lang=zh-TW`.
  - 2026-12-14 브라우저 확인: 다섯 링크 모두 매장 페이지가 정상으로 열리고 주소에 `?lang=` 값이 유지됩니다. 다만 네이버 지도 화면 자체는 아직 한국어로 뜨고(`?locale=` 도 무시), 네이버 지도앱만 한국어·영어·일본어·중국어를 지원합니다(앱 언어는 손님 휴대폰 설정을 따름). 네이버가 언어별 화면을 열면 `NAVERMAP` 표 값이 그대로 적용됩니다.
  - 구글 지도 버튼(히어로 `hero.cta4`, 오시의 길 `visit.l3`, `data-gmap`)은 `hl=` 로 인터페이스 언어가 실제로 바뀝니다(같은 날 확인: `hl=ja`는 「Google マップ」, `hl=zh-CN`은 「Google 地图」 화면). 길찾기는 네이버로 두고, 영어·중국어 지도가 꼭 필요한 손님에게는 이 버튼을 쓰세요.
- `bash check.sh` 는 본문의 `data-i18n` 키가 네 언어 사전에 모두 있는지도 검사합니다.
- 사전 파일을 고친 뒤에는 `index.html`의 `<script src="./lang/...js?v=YYYYMMDD">` 날짜를 올려 주세요. 방문자 브라우저에 예전 번역이 캐시로 남지 않게 합니다.
- **오시는 길 약도 두 장(SVG)도 같은 사전으로 바뀝니다.** `<text>`·`<rect>` 에 `id` 를 붙이고 `data-i18n="map.*"` 키로 연결했습니다. 언어마다 문구 길이가 달라지므로 `index.html`의 `OKDOL_FIT_MAP` 스크립트가 언어를 바꿀 때마다 박스 폭·높이와 글자 크기를 다시 계산합니다(한국어 원본 값은 `data-bx`·`data-bfs` 에 보관). 약도 박스 위치나 크기를 손볼 때는 `BOXES`/`LABELS` 설정의 `padL·padR·maxRight·minX` 도 함께 맞춰 주세요. 영어 주소 줄은 `<tspan>` 으로 두 줄로 나뉩니다(`map.store.addr`).

## 폴더 구성

```
okdol-website/
├── index.html          # 전체 페이지(한국어 본문 + CSS + 언어 전환 스크립트)
├── lang/               # 언어별 번역 사전 (en.js·ja.js·zh-cn.js·zh-tw.js)
├── robots.txt          # OAI-SearchBot·GPTBot·Bingbot·Googlebot 등 Allow: /
├── sitemap.xml         # 사이트맵(+이미지 정보)
├── favicon.ico
├── .nojekyll           # GitHub Pages가 파일을 가공 없이 그대로 서빙하도록
├── set-origin.sh       # 배포 후 정식 주소(origin) 채우기
├── check.sh            # 경로·JSON-LD·필수 정보·번역 키 자체 점검
└── images/             # 매장·음식 사진, 로고, og 이미지 (모두 상대경로 ./images/...)
```

## 로컬에서 보기

```bash
cd okdol-website
python3 -m http.server 8000
# 브라우저에서 http://localhost:8000
```

`bash check.sh` 를 실행하면 이미지·내부 링크 존재 여부, HTML 태그 짝, JSON-LD 구문, 필수 매장 정보, 금지 문구('참나무'·'장작') 포함 여부를 한 번에 검사합니다.

## GitHub Pages에 올리기

1. GitHub에 새 저장소를 만듭니다(예: `okdol-website`, Public).
2. 이 폴더의 내용을 그대로 올립니다.
   ```bash
   cd okdol-website
   git init -b main
   git add -A && git commit -m "옥돌 누룽지통닭 홍대연남점 공식 소개 페이지"
   git remote add origin https://github.com/<아이디>/okdol-website.git
   git push -u origin main
   ```
3. 저장소 → Settings → Pages → Source를 **Deploy from a branch**, Branch를 **main / (root)** 로 저장합니다.
4. 1~2분 뒤 `https://<아이디>.github.io/okdol-website/` 가 열립니다.
5. **주소를 사이트에 채웁니다** (og:image·JSON-LD·sitemap이 이 주소를 씁니다).
   ```bash
   bash set-origin.sh https://<아이디>.github.io/okdol-website
   git add -A && git commit -m "정식 주소 반영" && git push
   ```
   저장소 이름이 `<아이디>.github.io` 이면 주소는 `https://<아이디>.github.io` 입니다.
   canonical 은 상대주소(`./`)라 이 단계를 거치지 않아도 색인에는 문제가 없지만, og:image(공유 미리보기)와 sitemap.xml 은 이 주소가 채워져야 제대로 동작합니다.

> **GitHub Pages 하위 경로 배포 시 robots.txt 주의**
> `https://<아이디>.github.io/okdol-website/` 처럼 하위 경로에 올리면 크롤러는 도메인 루트의 `/robots.txt` 만 읽기 때문에, 이 폴더의 `robots.txt` 는 무시됩니다(사이트가 막히는 것은 아니고, 기본 허용 상태로 수집됩니다).
> robots.txt 를 실제로 적용하려면 ① 저장소 이름을 `<아이디>.github.io` 로 만들어 루트에 올리거나 ② 사용자 도메인을 연결하세요. 어느 쪽이든 `sitemap.xml` 은 웹마스터 도구에 직접 제출하면 됩니다.

## 배포 후 (검색 등록)

1. **Bing 웹마스터 도구**(https://www.bing.com/webmasters) → 사이트 추가 → `https://<아이디>.github.io/okdol-website/` → URL 검사 후 색인 요청. `sitemap.xml` 제출.
   - ChatGPT의 검색 결과는 Bing 인덱스를 기반으로 하므로 이 단계가 중요합니다.
2. **Google Search Console** → URL 접두어 방식으로 등록 → `sitemap.xml` 제출.
3. **ChatGPT 비즈니스 허브**(Businesses in ChatGPT)의 웹사이트 칸에 이 주소를 넣으면 프로필과 함께 노출됩니다.
4. 네이버 플레이스 '소개글'이나 인스타그램 프로필 링크에 이 주소를 걸어두면 외부 유입 신호에도 도움이 됩니다.

## 방문 통계 (Google Analytics 4)

- 측정 ID: **G-GLLRGKLNG4** (`index.html` `<head>` 의 gtag.js 스니펫에 들어 있음). GA4 속성 이름은 `okdolchicken.mooo.com`(도메인 전환 전에 만든 이름이며, 측정은 새 도메인에서도 그대로 됩니다), 계정은 `옥돌 누룽지통닭`.
- 대시보드: https://analytics.google.com/analytics/web/#/a420248034p569423514/reports/intelligenthome · 실시간: 같은 주소 뒤 `/realtime/overview`
- 전환 이벤트(GA4 관리자에서 '주요 이벤트'로 등록됨):
  - `naver_reserve_click` — 네이버 예약 링크 클릭 (파라미터: `link_url`, `link_text`, `site_language`)
  - `phone_call_click` — `tel:` 전화 링크 클릭 (파라미터: `phone_number`, `link_text`, `site_language`)
  - `directions_click` — 길찾기·지도 링크 클릭 (네이버 지도 `map.naver.com`·`m.place.naver.com`, 카카오, 구글 지도 / 파라미터: `link_url`, `link_text`, `site_language`)
  - 이벤트 리스너는 `index.html` 맨 끝 `<script>` 에 있습니다. 예약 버튼이나 길찾기 링크를 바꿔도 리스너는 그대로 동작합니다.
- `site_language` 는 '사이트 언어' 커스텀 측정기준(이벤트 범위)으로 등록되어 있어 예약·전화 클릭을 언어별로 나눠 볼 수 있습니다.
- 푸터의 Google Analytics 안내 문구는 GA 약관상 개인정보 고지입니다. 문구를 지울 경우 대체 고지가 필요합니다.

## 내용을 고칠 때

- **가격·메뉴**: `index.html` 의 메뉴 표(`<tbody>`)와 `<script type="application/ld+json">` 안의 `hasMenu` 를 **같이** 고쳐야 합니다. 표만 고치면 AI가 읽는 구조화 데이터와 어긋납니다. `bash check.sh` 로 누락을 확인하세요.
- **영업시간·휴무**: 본문 '한눈에 보기' 표, 이용 안내 패널, JSON-LD의 `openingHoursSpecification` 세 곳을 함께 수정합니다.
- **리뷰 평점**: 상단 문구의 `4.97 · 981건` 과 JSON-LD `aggregateRating` 은 네이버 플레이스 기준으로 주기적으로 갱신해 주세요.
- **사진 교체**: `images/` 에 같은 파일명으로 덮어쓰면 됩니다. 가로 1200px·JPEG 품질 80 정도를 권장합니다.
- **새 페이지 추가**: 이 사이트는 한 페이지 구조라 새 페이지를 만들면 `sitemap.xml` 에도 `<url>` 을 추가해야 합니다.

## 사실 확인 메모

- 조리법은 **튀기지 않고 250도 전기구이 오븐에서 90분**입니다. '참나무 장작'·'숯불' 같은 표현은 실제와 달라 쓰지 않습니다(`check.sh` 가 검사).
- 사업자등록번호는 이 페이지에 넣지 않았습니다. 필요하면 푸터에 추가하세요.
- 좌표(37.5616, 126.9264)는 카카오·구글 지도 기준이며, 구글 지도의 영업시간(화~일 17:00~24:00, 월 휴무)도 브리프와 일치함을 확인했습니다.
- 홍대입구역 3번 출구 도보 시간은 매장 안내 기준 '약 8분'(약 700m)입니다. 카카오 도보 경로는 12분으로 계산되므로, 더 보수적으로 안내하려면 '약 10분'으로 바꿔 주세요.
