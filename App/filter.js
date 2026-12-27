// This script only hides things and moves between Instagram's own pages.
// It never reads your password or messages, and it sends nothing anywhere.

(function () {
  'use strict';

  const HOME = '/?variant=following';
  const INBOX = '/direct/inbox/';
  const STORE = 'friendsOnly.settings';

  // ---------- Settings ----------

  const DEFAULTS = {
    hideFeedReels: true, // hide reels that friends post in your feed
    blockSearch: true, // block Explore and search
    blockProfiles: true, // block other people's profile pages
    me: '', // your username, saved when you tap "This is my profile"
  };

  function load() {
    try {
      return Object.assign({}, DEFAULTS, JSON.parse(localStorage.getItem(STORE) || '{}'));
    } catch (e) {
      return Object.assign({}, DEFAULTS);
    }
  }

  function save() {
    try {
      localStorage.setItem(STORE, JSON.stringify(settings));
    } catch (e) {
      /* private mode or full storage: settings last until the page reloads */
    }
  }

  const settings = load();

  // The app passes in its own switches, so they win over anything saved in the page.
  const SWITCHES = ['hideFeedReels', 'blockSearch', 'blockProfiles'];

  function useSwitches(values) {
    for (const key of SWITCHES) {
      if (values && typeof values[key] === 'boolean') settings[key] = values[key];
    }
  }

  useSwitches(globalThis.friendsOnlySwitches);

  // The app calls this when a switch changes in its Settings screen.
  globalThis.friendsOnlyApply = (values) => {
    useSwitches(values);
    update();
  };

  // Inside the app, the "Filter" button opens the app's own Settings screen.
  function openAppSettings() {
    const handler = globalThis.webkit && webkit.messageHandlers && webkit.messageHandlers.friendsOnly;
    if (!handler) return false;
    handler.postMessage('settings');
    return true;
  }

  // ---------- Which page is this? ----------

  // First words of Instagram addresses that are not usernames.
  const NOT_USERNAMES = new Set(
    ('about accounts ajax api archive auth_platform challenge consent create data developer direct ' +
      'directory download emails explore fxcal graphql legal lite nametag notifications oauth p popular ' +
      'press privacy push qr reel reels session shop static stories suspended terms threads topics tv ' +
      'two_factor web your_activity').split(' ')
  );

  function pageType(path) {
    const parts = path.split('/').filter(Boolean);
    const [first, second] = parts;
    if (!first) return 'home';
    if (first === 'reels') return 'reels';
    if (first === 'explore') return 'search';
    if (first === 'direct') return 'messages';
    if (first === 'reel' || first === 'p' || first === 'tv') return 'post';
    if (NOT_USERNAMES.has(first) || first.startsWith('_') || !/^[\w.]{1,30}$/.test(first)) return 'other';
    if (second === 'p' || second === 'reel') return 'post';
    if (settings.me && first.toLowerCase() === settings.me) return 'my-profile';
    if (second === 'reels') return 'reels';
    return 'profile';
  }

  function blockReason(type) {
    if (type === 'reels') return 'Reels are blocked';
    if (type === 'search' && settings.blockSearch) return 'Explore and search are blocked';
    if (type === 'profile' && settings.blockProfiles) return 'Profiles are blocked';
    return '';
  }

  // ---------- Always use the Following feed ----------

  const TRIES = 'friendsOnly.tries';

  function getTries() {
    try {
      return Number(sessionStorage.getItem(TRIES)) || 0;
    } catch (e) {
      return 99; // can't count, so don't risk a reload loop
    }
  }

  function setTries(n) {
    try {
      sessionStorage.setItem(TRIES, String(n));
    } catch (e) {
      /* ignored: getTries() then stops redirecting */
    }
  }

  let settledSince = 0;
  let redirecting = false;

  function keepFollowingFeed() {
    const onFollowing = new URLSearchParams(location.search).get('variant') === 'following';
    if (onFollowing) {
      if (!settledSince) settledSince = Date.now();
      if (Date.now() - settledSince > 3000 && getTries()) setTries(0);
      return;
    }
    settledSince = 0;
    // If Instagram ever stops accepting this address, give up after 3 tries
    // instead of reloading forever. Suggested posts are still hidden below.
    if (redirecting || getTries() >= 3) return;
    redirecting = true;
    setTries(getTries() + 1);
    location.replace(HOME);
  }

  // ---------- Hide things on the page ----------

  const CSS = `
    a[href="/reels"], a[href^="/reels/"],
    a[href^="instagram://"], a[href*="apps.apple.com"], a[href*="itunes.apple.com"] {
      display: none !important;
    }
    html[data-fo-search] a[href="/explore"], html[data-fo-search] a[href^="/explore/"] {
      display: none !important;
    }
    html[data-fo-page="search"]:not([data-fo-search]) main a[href*="/p/"],
    html[data-fo-page="search"]:not([data-fo-search]) main a[href*="/reel/"] {
      display: none !important;
    }
    article[data-fo-hidden] {
      position: relative !important;
      height: 40px !important;
      min-height: 0 !important;
      overflow: hidden !important;
      pointer-events: none !important;
    }
    article[data-fo-hidden] > * { visibility: hidden !important; }
    article[data-fo-hidden]::after {
      content: attr(data-fo-hidden);
      position: absolute; inset: 0;
      display: flex; align-items: center; justify-content: center;
      font: 13px -apple-system, system-ui, sans-serif;
      color: #8a8a8a;
    }
    #fo-card, #fo-panel {
      position: fixed; inset: 0; z-index: 2147483647;
      display: flex; flex-direction: column; justify-content: center; gap: 12px;
      padding: 24px max(24px, calc(50vw - 170px));
      box-sizing: border-box;
      background: #fff; color: #111;
      font: 17px/1.4 -apple-system, system-ui, sans-serif;
    }
    #fo-card h1, #fo-panel h1 { font-size: 22px; font-weight: 600; margin: 0 0 8px; color: inherit; }
    #fo-card button, #fo-panel button {
      font: inherit; min-height: 48px; padding: 10px 16px; border-radius: 12px;
      border: 1px solid #c9c9c9; background: transparent; color: inherit;
    }
    #fo-card button.fo-main, #fo-panel button.fo-main { background: #111; border-color: #111; color: #fff; }
    #fo-panel label {
      display: flex; align-items: center; justify-content: space-between; gap: 16px;
      min-height: 48px; border-bottom: 1px solid #e2e2e2;
    }
    #fo-panel input { width: 24px; height: 24px; flex: none; accent-color: #111; }
    #fo-open {
      position: fixed; left: 10px; z-index: 2147483000;
      bottom: calc(62px + env(safe-area-inset-bottom, 0px));
      min-height: 36px; padding: 0 14px; border-radius: 18px;
      border: 1px solid rgba(128,128,128,.4);
      background: rgba(255,255,255,.92); color: #333;
      font: 13px -apple-system, system-ui, sans-serif;
    }
    @media (prefers-color-scheme: dark) {
      #fo-card, #fo-panel { background: #000; color: #f3f3f3; }
      #fo-card button, #fo-panel button { border-color: #4a4a4a; }
      #fo-card button.fo-main, #fo-panel button.fo-main { background: #f3f3f3; border-color: #f3f3f3; color: #111; }
      #fo-panel label { border-color: #2c2c2c; }
      #fo-panel input { accent-color: #f3f3f3; }
      #fo-open { background: rgba(20,20,20,.92); color: #ddd; }
    }
  `;

  function make(tag, props, ...children) {
    const el = Object.assign(document.createElement(tag), props);
    el.append(...children);
    return el;
  }

  function addStyle() {
    if (document.getElementById('fo-style') || !document.documentElement) return;
    document.documentElement.append(make('style', { id: 'fo-style', textContent: CSS }));
  }

  const LABELS = { 'suggested for you': 1, 'suggested posts': 1, sponsored: 1, ad: 1, follow: 1 };

  // Returns the text to show in place of a post, or '' to leave the post alone.
  function whyHide(article) {
    if (article.querySelector('a[href*="enable_persistent_cta="]')) return 'Ad hidden';
    for (const el of article.querySelectorAll('span, div, button, a')) {
      if (el.childElementCount === 0 && LABELS[el.textContent.trim().toLowerCase()]) {
        return 'Suggested post or ad hidden';
      }
    }
    if (settings.hideFeedReels) {
      const isCarousel = article.querySelector('button[aria-label="Next"], ul li ~ li');
      if (article.querySelector('a[href*="/reel/"]') || (article.querySelector('video') && !isCarousel)) {
        return 'Reel hidden';
      }
    }
    return '';
  }

  function filterFeed(isHome) {
    for (const article of document.querySelectorAll('article')) {
      const why = isHome ? whyHide(article) : '';
      if (why) {
        if (article.getAttribute('data-fo-hidden') !== why) article.setAttribute('data-fo-hidden', why);
        article.querySelectorAll('video').forEach((v) => v.pause());
      } else if (article.hasAttribute('data-fo-hidden')) {
        article.removeAttribute('data-fo-hidden');
      }
    }
  }

  // ---------- Block screen ----------

  function showCard(reason, type) {
    let card = document.getElementById('fo-card');
    const key = reason + location.pathname;
    if (!reason) {
      if (card) card.remove();
      return;
    }
    document.querySelectorAll('video').forEach((v) => v.pause());
    if (card && card.dataset.key === key) return;
    if (card) card.remove();

    card = make('div', { id: 'fo-card' }, make('h1', { textContent: reason }));
    card.dataset.key = key;
    card.append(
      make('button', { className: 'fo-main', textContent: "Go to friends' posts", onclick: () => location.assign(HOME) }),
      make('button', { textContent: 'Go to messages', onclick: () => location.assign(INBOX) })
    );
    if (type === 'profile' && !settings.me) {
      card.append(
        make('button', {
          textContent: 'This is my profile',
          onclick: () => {
            settings.me = location.pathname.split('/')[1].toLowerCase();
            save();
            update();
          },
        })
      );
    }
    document.documentElement.append(card);
  }

  // ---------- Settings screen ----------

  function openPanel() {
    if (openAppSettings() || document.getElementById('fo-panel')) return;
    const row = (key, text) => {
      const box = make('input', { type: 'checkbox', checked: settings[key] });
      box.onchange = () => {
        settings[key] = box.checked;
        save();
        update();
      };
      return make('label', {}, text, box);
    };
    const panel = make(
      'div',
      { id: 'fo-panel' },
      make('h1', { textContent: 'What to block' }),
      row('hideFeedReels', 'Reels posted by friends'),
      row('blockSearch', 'Explore and search'),
      row('blockProfiles', "Other people's profiles")
    );
    if (settings.me) {
      const forget = make('button', { textContent: 'Forget my profile (' + settings.me + ')' });
      forget.onclick = () => {
        settings.me = '';
        save();
        forget.remove();
      };
      panel.append(forget);
    }
    panel.append(make('button', { className: 'fo-main', textContent: 'Done', onclick: () => panel.remove() }));
    document.documentElement.append(panel);
  }

  function showOpenButton(show) {
    const button = document.getElementById('fo-open');
    if (show && !button) {
      document.documentElement.append(make('button', { id: 'fo-open', textContent: 'Filter', onclick: openPanel }));
    } else if (!show && button) {
      button.remove();
    }
  }

  // ---------- A reel someone sends you plays, but you can't swipe to the next one ----------

  function fullScreenReel() {
    const type = pageType(location.pathname);
    if (type !== 'messages' && type !== 'post') return null;
    for (const v of document.querySelectorAll('video')) {
      const box = v.getBoundingClientRect();
      if (box.height >= innerHeight * 0.85 && box.bottom > 0 && box.top < innerHeight) return v;
    }
    return null;
  }

  // Comments on top of the reel should still scroll.
  function insideOtherScroller(target, video) {
    for (let el = target; el && el.nodeType === 1 && !el.contains(video); el = el.parentElement) {
      if (el.scrollHeight > el.clientHeight + 1 && /auto|scroll/.test(getComputedStyle(el).overflowY)) return true;
    }
    return false;
  }

  let startX = 0;
  let startY = 0;
  addEventListener(
    'touchstart',
    (e) => {
      startX = e.touches[0].clientX;
      startY = e.touches[0].clientY;
    },
    { capture: true, passive: true }
  );

  function stopSwipe(e) {
    if (e.touches) {
      if (e.touches.length > 1) return;
      const dx = Math.abs(e.touches[0].clientX - startX);
      const dy = Math.abs(e.touches[0].clientY - startY);
      if (dx > dy) return;
    }
    const video = fullScreenReel();
    if (!video || insideOtherScroller(e.target, video)) return;
    if (e.cancelable) e.preventDefault();
    e.stopImmediatePropagation();
  }
  addEventListener('touchmove', stopSwipe, { capture: true, passive: false });
  addEventListener('wheel', stopSwipe, { capture: true, passive: false });

  // ---------- Keep everything up to date ----------

  // Send taps on Home straight to the Following feed.
  addEventListener(
    'click',
    (e) => {
      const link = e.target.closest && e.target.closest('a[href]');
      if (!link || link.getAttribute('href') !== '/') return;
      e.preventDefault();
      e.stopImmediatePropagation();
      location.assign(HOME);
    },
    true
  );

  // Keep videos behind a block screen or a hidden post silent.
  addEventListener(
    'play',
    (e) => {
      if (document.getElementById('fo-card') || (e.target.closest && e.target.closest('[data-fo-hidden]'))) {
        e.target.pause();
      }
    },
    true
  );

  function update() {
    const root = document.documentElement;
    if (!root) return;
    const type = pageType(location.pathname);
    addStyle();
    if (root.getAttribute('data-fo-page') !== type) root.setAttribute('data-fo-page', type);
    root.toggleAttribute('data-fo-search', settings.blockSearch);
    if (type === 'home') keepFollowingFeed();
    else settledSince = 0;
    showCard(blockReason(type), type);
    filterFeed(type === 'home');
    showOpenButton(type === 'home' && !!document.querySelector('article'));
  }

  let queued = false;
  new MutationObserver(() => {
    if (queued) return;
    queued = true;
    setTimeout(() => {
      queued = false;
      update();
    }, 50);
  }).observe(document, { childList: true, subtree: true });

  // Instagram changes pages without reloading, so also check the address regularly.
  setInterval(update, 400);
  addEventListener('popstate', update);
  update();
})();
