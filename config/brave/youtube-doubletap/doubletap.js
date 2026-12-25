// Double-tap on the left / right part of a YouTube video: 10 s back / forward,
// like the phone app. More taps right after go on: 20, 30, ... The middle
// keeps YouTube's own double-tap (full screen). YouTube itself does this only
// in full screen; there this replaces it, so it never counts twice. Fingers only; the mouse is
// left alone. Reads nothing but the tap and the player, sends nothing.
const STEP = 10, SIDE = 0.35, NEXT = 350;      // seconds, part of the width, ms between taps
const BUTTONS = "button, a, input, .ytp-chrome-bottom, .ytp-chrome-top, .ytp-popup, .ytp-ce-element, .ytp-cards-teaser";
let start = null, last = null, total = 0, label, fade;

function sideOf(touch) {
  const player = touch.target.closest?.("#movie_player");
  const video = player?.querySelector("video");
  if (!video || touch.target.closest(BUTTONS) || player.classList.contains("ad-showing")) return null;
  const box = player.getBoundingClientRect(), x = (touch.clientX - box.left) / box.width;
  const dir = x < SIDE ? -1 : x > 1 - SIDE ? 1 : 0;
  return dir ? { player, video, dir } : null;
}

function show(player, dir) {
  if (!label) {
    label = document.createElement("div");
    label.style.cssText = "position:absolute;top:50%;z-index:99;transform:translate(-50%,-50%);padding:14px 18px;"
      + "background:rgba(0,0,0,.6);color:#fff;font:500 18px sans-serif;pointer-events:none;transition:opacity .2s";
  }
  player.append(label);
  label.style.left = dir < 0 ? "18%" : "82%";
  label.textContent = dir < 0 ? `« ${total} s` : `${total} s »`;
  label.style.opacity = 1;
  clearTimeout(fade);
  fade = setTimeout(() => { label.style.opacity = 0; }, 600);
}

function again(s) { return last && last.dir === s.dir && last.video === s.video && s.at - last.at <= NEXT; }

addEventListener("touchstart", e => {
  const t = e.changedTouches[0], hit = e.touches.length === 1 ? sideOf(t) : null;
  start = hit && { ...hit, x: t.clientX, y: t.clientY, at: e.timeStamp, paused: hit.video.paused };
  if (!hit) last = null;
  else if (again(start)) e.stopImmediatePropagation();     // the second tap is ours alone
}, { capture: true, passive: true });

addEventListener("touchend", e => {
  const s = start, t = e.changedTouches[0];
  start = null;
  if (!s) return;
  // A swipe or a long press is not a tap.
  if (Math.hypot(t.clientX - s.x, t.clientY - s.y) > 30 || e.timeStamp - s.at > 400) { last = null; return; }
  if (!again(s)) {
    last = { ...s, at: e.timeStamp };          // the first tap: YouTube gets it as usual
    total = 0;
    return;
  }
  last.at = e.timeStamp;
  e.preventDefault();                          // no click, so no full screen
  e.stopImmediatePropagation();
  const v = s.video;
  v.currentTime = Math.max(0, Math.min(v.duration || Infinity, v.currentTime + s.dir * STEP));
  total += STEP;
  show(s.player, s.dir);
  // The first tap may have paused or started the video: as before.
  if (v.paused !== last.paused) { if (last.paused) v.pause(); else v.play().catch(() => {}); }
}, { capture: true, passive: false });
