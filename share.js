/* =========================================================================
 * 옥돌 누룽지통닭 홍대연남점 — 언어별 현지 메신저 공유 (2026-12-25)
 *  · ko      카카오톡 공유   #FEE500 / #191919
 *            Kakao JS Key 있으면 Kakao.Share.sendDefault → 없으면 navigator.share → 문구+링크 복사 + 안내
 *  · en      WhatsApp        #25D366 / #FFFFFF
 *            https://wa.me/?text=... (공식 무료 웹 공유 · 키 불필요)
 *  · ja      LINE            #06C755 / #FFFFFF
 *            https://social-plugins.line.me/lineit/share?url=...&text=... (공식 무료 웹 공유 · 키 불필요)
 *  · zh-TW   LINE            #06C755 / #FFFFFF
 *            https://social-plugins.line.me/lineit/share?url=...&text=...
 *  · zh-CN   微信分享        #07C160 / #FFFFFF
 *            微信은 외부 웹 직접 실행 불가 → navigator.share 시도 → 미지원 시 문구+링크 복사 + 안내 토스트
 *  · 설정은 share-config.js (OKDOL_SHARE_CONFIG.kakaoJsKey)
 *  · 공유 문구는 매장 추천 문구 하나뿐 — 개인 정보는 담지 않습니다.
 * ========================================================================= */
(function (global) {
  'use strict';

  var MEDIA = {
    ko: {
      key: 'kakao', label: '카카오톡 공유', short: '카톡 공유', aria: '카카오톡으로 공유',
      bg: '#FEE500', fg: '#191919', cta: '옥돌 누룽지통닭 보기',
      toast: '공유 문구와 링크를 복사했어요! 카카오톡에 붙여넣어 보내 보세요.',
      fail: '복사에 실패했어요. 주소창의 링크를 복사해 보내 주세요.'
    },
    en: {
      key: 'whatsapp', label: 'WhatsApp Share', short: 'WhatsApp Share', aria: 'Share on WhatsApp',
      bg: '#25D366', fg: '#FFFFFF', cta: 'Open Okdol Korean Roasted BBQ Chicken',
      toast: 'Share text and link copied! Paste it into WhatsApp to send.',
      fail: 'Copy failed. Please copy the link from the address bar.'
    },
    ja: {
      key: 'line', label: 'LINE 共有', short: 'LINE 共有', aria: 'LINEでシェア',
      bg: '#06C755', fg: '#FFFFFF', cta: 'オクトル・ヌルンジタク 弘大延南店を見る',
      toast: '共有文とリンクをコピーしました！LINEに貼り付けて送ってみてください。',
      fail: 'コピーに失敗しました。アドレスバーのリンクをコピーして送ってください。'
    },
    'zh-TW': {
      key: 'line', label: 'LINE 分享', short: 'LINE 分享', aria: 'LINE 分享',
      bg: '#06C755', fg: '#FFFFFF', cta: '開啟玉石鍋巴烤雞 弘大延南店',
      toast: '分享文案與連結已複製！請開啟 LINE 貼上傳送給好友。',
      fail: '複製失敗，請複製網址列連結傳送。'
    },
    'zh-CN': {
      key: 'wechat', label: '微信分享', short: '微信分享', aria: '微信分享',
      bg: '#07C160', fg: '#FFFFFF', cta: '打开玉石锅巴烤鸡 弘大延南店',
      toast: '已复制，请粘贴至微信分享',
      fail: '复制失败，请复制地址栏链接。'
    }
  };

  /* 매장 추천 공유 문구 (사이트 자체 추천 전용 · 개인 정보 없음) */
  var TEXT = {
    ko: '연남동 옥돌 누룽지통닭 홍대연남점 — 250℃ 전기구이 누룽지통닭. 네이버 4.97 · 구글 5.0 · 배민 5.0 → https://okdolchicken.com/',
    en: 'Okdol Korean Roasted BBQ Chicken (Hongdae-Yeonam) — 250°C oven-roasted whole chicken on crispy nurungji, Yeonnam-dong, Seoul. Naver 4.97 · Google 5.0 · Baemin 5.0 → https://okdolchicken.com/',
    ja: '延南洞のオクトル・ヌルンジタク（弘大延南店）— 250℃の電気オーブンで90分焼き上げたヌルンジチキン。ネイバー 4.97 · Google 5.0 · ペダルミン 5.0 → https://okdolchicken.com/',
    'zh-TW': '首爾延南洞的玉石鍋巴烤雞（弘大延南店）— 250℃電烤箱烤製90分鐘的鍋巴烤雞。Naver 4.97 · Google 5.0 · Baemin 5.0 → https://okdolchicken.com/',
    'zh-CN': '首尔延南洞的玉石锅巴烤鸡（弘大延南店）— 250℃电烤箱烤制90分钟的锅巴烤鸡。Naver 4.97 · Google 5.0 · Baemin 5.0 → https://okdolchicken.com/'
  };
  var TITLE = {
    ko: '옥돌 누룽지통닭 홍대연남점',
    en: 'Okdol Korean Roasted BBQ Chicken — Hongdae-Yeonam, Seoul',
    ja: 'オクトル・ヌルンジタク 弘大延南店',
    'zh-TW': '玉石鍋巴烤雞 弘大延南店',
    'zh-CN': '玉石锅巴烤鸡 弘大延南店'
  };

  function cfg() { return global.OKDOL_SHARE_CONFIG || {}; }

  function normLang(c) {
    if (!c) return 'ko';
    var v = String(c).trim();
    if (MEDIA[v]) return v;
    var low = v.toLowerCase();
    if (low === 'ko' || low === 'ko-kr' || low === 'kr') return 'ko';
    if (low === 'en' || low.indexOf('en-') === 0) return 'en';
    if (low === 'ja' || low === 'jp' || low.indexOf('ja-') === 0) return 'ja';
    if (low === 'zh-tw' || low === 'zh-hant' || low === 'zh-hk' || low === 'zh-mo') return 'zh-TW';
    if (low === 'zh-cn' || low === 'zh-hans' || low === 'zh' || low === 'cn') return 'zh-CN';
    return 'ko';
  }

  function currentLang() {
    var root = document.documentElement;
    return normLang(root.getAttribute('data-lang') || root.getAttribute('lang') || 'ko');
  }
  function mediaFor(code) { return MEDIA[normLang(code || currentLang())] || MEDIA.ko; }
  function siteUrl() { return cfg().siteUrl || 'https://okdolchicken.com/'; }
  function textFor(code) { return TEXT[normLang(code)] || TEXT.ko; }
  function titleFor(code) { return TITLE[normLang(code)] || TITLE.ko; }

  /* ---------------- 안내 토스트 ---------------- */
  var toastTimer = null, toastHideTimer = null;
  function toast(msg) {
    var el = document.getElementById('shareToast');
    if (!el || !msg) return;
    el.textContent = msg;
    el.hidden = false;
    if (toastHideTimer) { clearTimeout(toastHideTimer); toastHideTimer = null; }
    void el.offsetWidth;
    el.classList.add('on');
    if (toastTimer) clearTimeout(toastTimer);
    toastTimer = setTimeout(function () {
      el.classList.remove('on');
      toastHideTimer = setTimeout(function () { el.hidden = true; toastHideTimer = null; }, 260);
    }, 3400);
  }

  /* ---------------- 클립보드 복사 ---------------- */
  function copyText(txt) {
    return new Promise(function (resolve) {
      function fb() {
        try {
          var ta = document.createElement('textarea');
          ta.value = txt; ta.setAttribute('readonly', '');
          ta.style.position = 'fixed'; ta.style.left = '-9999px'; ta.style.top = '0';
          document.body.appendChild(ta); ta.select(); ta.setSelectionRange(0, txt.length);
          var ok = document.execCommand('copy');
          document.body.removeChild(ta); resolve(!!ok);
        } catch (e) { resolve(false); }
      }
      if (global.navigator && navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(txt).then(function () { resolve(true); }, fb);
      } else fb();
    });
  }

  function copyFallback(m, o) {
    return copyText(o.fullText).then(function (ok) {
      toast(ok ? m.toast : (m.fail || m.toast));
      return ok;
    });
  }

  /* ---------------- Kakao 공식 1탭 공유 (JS Key 입력 시 자동 전환) ---------------- */
  var kakaoLoading = null;
  function loadKakaoSdk() {
    if (global.Kakao && global.Kakao.Share) return Promise.resolve(global.Kakao);
    if (kakaoLoading) return kakaoLoading;
    kakaoLoading = new Promise(function (resolve, reject) {
      var s = document.createElement('script');
      s.id = 'kakao-js-sdk';
      s.src = cfg().kakaoSdkUrl || 'https://t1.kakaocdn.net/kakao_js_sdk/2.7.4/kakao.min.js';
      s.async = true;
      s.onload = function () { resolve(global.Kakao); };
      s.onerror = function () { kakaoLoading = null; reject(new Error('kakao sdk load failed')); };
      document.head.appendChild(s);
    });
    return kakaoLoading;
  }

  function kakaoShare(o, m, code) {
    return loadKakaoSdk().then(function (K) {
      if (!K || !K.Share || !K.Share.sendDefault) throw new Error('kakao sdk unavailable');
      var key = cfg().kakaoJsKey;
      if (!key) throw new Error('kakao js key missing');
      if (K.init) { try { K.init(key); } catch (e) {} }
      var link = { mobile: { webUrl: o.url }, web: { webUrl: o.url } };
      var desc = String(o.text || '').replace(/\s*→\s*https?:\/\/okdolchicken\.com\/?\s*$/i, '').replace(/\s+/g, ' ').trim();
      if (desc.length > 110) desc = desc.slice(0, 108) + '…';
      K.Share.sendDefault({
        objectType: 'feed',
        content: {
          title: o.title || titleFor(code),
          description: desc,
          imageUrl: cfg().ogImage || 'https://okdolchicken.com/images/og-image.jpg',
          link: link
        },
        buttons: [{ title: m.cta || '옥돌 누룽지통닭 보기', link: link }]
      });
      return true;
    });
  }

  /* ---------------- navigator.share → 클립보드 복사 ---------------- */
  function webShareOrCopy(m, o) {
    var ns = global.navigator;
    if (ns && typeof ns.share === 'function') {
      try {
        ns.share({ title: o.title, text: o.fullText }).then(function () {}, function (e) {
          if (e && e.name === 'AbortError') return;   // 사용자가 공유 시트를 닫음 → 아무것도 안 함
          copyFallback(m, o);
        });
        return true;
      } catch (e) { /* 클립보드 복사로 폴백 */ }
    }
    copyFallback(m, o);
    return true;
  }

  function openExternal(link, m, o) {
    var w = null;
    try { w = global.open(link, '_blank', 'noopener'); } catch (e) { w = null; }
    if (w) { try { w.opener = null; } catch (e) {} return true; }
    // 팝업 차단 → 링크 복사로 대체 + 안내
    copyFallback(m, { fullText: o.fullText || link });
    return false;
  }

  /* ---------------- 상단 공유 버튼 라벨·색을 현재 언어 메신저로 갱신 ---------------- */
  function refresh() {
    if (typeof document === 'undefined') return;
    var nodes = document.querySelectorAll('[data-okdol-share]');
    if (!nodes.length) return;
    var code = currentLang();
    var m = mediaFor(code);
    for (var i = 0; i < nodes.length; i++) {
      var el = nodes[i];
      el.setAttribute('data-share-media', m.key);
      el.setAttribute('title', m.aria);
      el.setAttribute('aria-label', m.aria);
      el.style.background = m.bg;
      el.style.color = m.fg;
      var lo = el.querySelector('.share-lbl--long'), sh = el.querySelector('.share-lbl--short');
      if (lo) lo.textContent = m.label;
      if (sh) sh.textContent = m.short;
    }
  }

  /* ---------------- 공유 실행 ---------------- */
  function share(lang) {
    var code = normLang(lang || currentLang());
    var m = mediaFor(code);
    var url = siteUrl();
    var text = textFor(code);
    var title = titleFor(code);
    var fullText = text.indexOf('okdolchicken.com') >= 0 ? text : text + '\n' + url;
    var o = { title: title, text: text, fullText: fullText, url: url };

    try {
      if (typeof global.gtag === 'function') global.gtag('event', 'share_click', { method: m.key, site_language: code });
    } catch (e) {}

    if (m.key === 'kakao') {
      if (cfg().kakaoJsKey) {
        kakaoShare(o, m, code).then(function () {}, function () { webShareOrCopy(m, o); });
        return true;
      }
      webShareOrCopy(m, o);
      return true;
    }
    if (m.key === 'line') {
      /* LINE 은 url 파라미터와 text 를 함께 붙이므로 문구 끝의 URL 은 떼고 url 파라미터로만 전달 */
      var lineText = String(text).replace(/\s*→\s*https?:\/\/okdolchicken\.com\/?\s*$/i, '');
      var line = 'https://social-plugins.line.me/lineit/share?url=' + encodeURIComponent(url) +
        '&text=' + encodeURIComponent(lineText || title);
      openExternal(line, m, o);
      return true;
    }
    if (m.key === 'whatsapp') {
      var wa = 'https://wa.me/?text=' + encodeURIComponent(fullText);
      openExternal(wa, m, o);
      return true;
    }
    /* wechat (zh-CN) — 微信은 외부 웹에서 키 없이 직접 실행 불가 → navigator.share → 복사 + 안내 */
    webShareOrCopy(m, o);
    return true;
  }

  global.OKDOL_SHARE = {
    MEDIA: MEDIA,
    TEXT: TEXT,
    TITLE: TITLE,
    mediaFor: mediaFor,
    currentLang: currentLang,
    refresh: refresh,
    share: share,
    copyText: copyText
  };

  /* 버튼 클릭(위임) + 언어 전환(okdol:lang) 동기화 */
  if (typeof document !== 'undefined') {
    document.addEventListener('click', function (ev) {
      var t = ev.target && ev.target.closest ? ev.target.closest('[data-okdol-share]') : null;
      if (!t) return;
      ev.preventDefault();
      share();
    });
    document.addEventListener('okdol:lang', refresh);
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', refresh);
    refresh();
  }
})(window);
