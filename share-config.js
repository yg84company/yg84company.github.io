/* =========================================================================
 * 옥돌 누룽지통닭 홍대연남점 — 공유 설정 (2026-12-25)
 *  · kakaoJsKey 가 비어 있으면 ko(한국어) 화면의 「카카오톡 공유」 버튼은
 *    navigator.share(텍스트+URL) → 미지원/PC 시 문구+링크 복사 + 안내 토스트 순으로 동작합니다.
 *  · 카카오톡 공식 1탭 공유(Kakao.Share.sendDefault)로 전환하려면:
 *      1) https://developers.kakao.com → 내 애플리케이션 → 앱 생성
 *      2) [앱 키] JavaScript 키를 복사해 아래 kakaoJsKey 에 붙여넣기
 *      3) [플랫폼 > Web] 사이트 도메인에 https://okdolchicken.com 등록
 *      4) 저장 후 재배포 → 별도 코드 수정 없이 ko 버튼이 즉시 Kakao.Share.sendDefault 로 전환
 *  · ja / zh-TW = LINE 공식 웹 공유 URL, en = WhatsApp 공식 웹 공유 URL (키 불필요)
 *  · zh-CN = 微信 (외부 웹 직접 실행 불가 → navigator.share → 문구+링크 복사 + 안내 토스트)
 * ========================================================================= */
(function (global) {
  'use strict';

  global.OKDOL_SHARE_CONFIG = {
    siteUrl: 'https://okdolchicken.com/',
    ogImage: 'https://okdolchicken.com/images/og-image.jpg',
    kakaoJsKey: '',   // ← Kakao Developers JavaScript 키 (미발급 시 빈 값 유지)
    kakaoSdkUrl: 'https://t1.kakaocdn.net/kakao_js_sdk/2.7.4/kakao.min.js'
  };
})(window);
