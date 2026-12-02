// Anifight 自己寫的 pixelfx 特效:芙莉蓮的防禦魔法(全自動防禦魔法)。
// icon 模式是介面上的一顆魔法陣:發亮的六角形,裡面一顆六芒星慢慢轉(循環);empty 是還沒有的空位。
// block 模式是擋下攻擊的那一下:身前亮起一片六角形的魔法板,閃白、起一圈漣漪,再一片片熄掉(一次)。
// icon / empty 的對齊點在中心;block 的原點在腳底,板子立在身前(面向右)。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, wrap, clamp, TAU, WHITE } from "../../core/index.js";
import { bayer } from "../arcane/_lib.js";

const D = 1.6;

export const meta = {
  name: "Ward",
  desc: "A hexagonal warding sigil: a bright six-sided frame with a slow six-point star inside. Block mode is a wall of hex plates flashing white as it stops a blow, then blinking out.",
  tags: ["shield", "ward", "hex", "magic", "ui", "block"],
  size: [96, 96],
  origin: [48, 80],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { palette: ["#0c1430", "#1c2f66", "#2f55a8", "#4f8fe0", "#86c8ff", "#c8ecff", "#ffffff"], radius: 7, mode: "icon", seed: 3 },
};

// 尖端朝上的正六邊形:點 (x, y) 離中心的「六角距離」(邊上是 1)
const hexDist = (x, y, r) => {
  const ax = Math.abs(x), ay = Math.abs(y);
  return Math.max(ax * 0.8660254 + ay * 0.5, ay) / r;
};

function plate(p, C, cx, cy, r, k, lit) {
  // k:這片板子多亮(0 到 1);lit:這一格是不是閃白
  if (k <= 0.02) return;
  p.shade(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y) => {
    const d = hexDist(x - cx, y - cy, r);
    if (d > 1) return 0;
    if (d > 0.78) return lit ? WHITE : k > 0.6 ? C[5] : C[4];
    if (lit) return bayer(x, y) < 0.75 ? C[5] : C[4];
    return bayer(x, y) < k * 0.55 ? C[3] : 0;
  });
}

export function draw(p, time, o) {
  const C = fit(o.palette, 7), R = o.radius;
  if (o.mode === "block") {
    // 七片板子拼成的一面牆:中間一片,周圍六片。先閃白,再由外往內熄掉
    // (整段照一半的速度畫,匯出時再加速兩倍:格數才夠)
    const t = time * 0.5, r = 9, flash = t < 0.1, fade = clamp((t - 0.12) / 0.3);
    const cx = 15, cy = -19;
    p.glow(cx, cy, 34, C[4], 0.55 * (1 - fade));
    const cells = [[0, 0, 0]];
    for (let i = 0; i < 6; i++) {
      const a = (i * TAU) / 6 + TAU / 12;
      cells.push([Math.cos(a) * r * 1.74 * 0.55, Math.sin(a) * r * 1.74, 0.12 + 0.06 * ((i * 5) % 6)]);
    }
    for (const [dx, dy, late] of cells) {
      const k = 1 - clamp((fade - late) / 0.5);
      plate(p, C, cx + dx, cy + dy, r * 0.92, k, flash);
    }
    // 命中點的一圈漣漪
    const u = clamp(t / 0.28);
    if (u < 1) p.ellipse(cx, cy, 3 + 9 * u, 6 + 20 * u, WHITE, 0.8 * (1 - u));
    if (t < 0.16) { p.glow(cx, cy, 16, WHITE, 0.8 * (1 - t / 0.16)); }
    return;
  }
  const empty = o.mode === "empty";
  if (empty) {
    p.shade(-R - 1, -R - 1, R + 1, R + 1, (x, y) => {
      const d = hexDist(x, y, R);
      if (d > 1) return 0;
      if (d > 0.74) return C[2];
      return bayer(x, y) > 0.5 ? C[0] : 0;
    });
    return;
  }
  const t = wrap(time, D), ph = t / D;
  p.glow(0, 0, R * 1.9, C[3], 0.4 + 0.1 * Math.sin(ph * TAU));
  // 六角形的框,裡面半透的藍
  p.shade(-R - 1, -R - 1, R + 1, R + 1, (x, y) => {
    const d = hexDist(x, y, R);
    if (d > 1) return 0;
    if (d > 0.74) return x + y < 0 ? C[6] : C[5];
    return bayer(x, y) < 0.6 ? C[2] : C[1];
  });
  // 六芒星:兩個三角形,慢慢轉(一個循環轉 60 度,看起來就是連續的)
  const a0 = ph * (TAU / 6), r1 = R * 0.62;
  for (let k = 0; k < 2; k++) {
    const pts = [];
    for (let i = 0; i < 3; i++) {
      const a = a0 + k * (TAU / 6) + (i * TAU) / 3 - TAU / 4;
      pts.push([Math.cos(a) * r1, Math.sin(a) * r1]);
    }
    for (let i = 0; i < 3; i++) p.line(pts[i][0], pts[i][1], pts[(i + 1) % 3][0], pts[(i + 1) % 3][1], C[5]);
  }
  p.px(0, 0, WHITE);
  // 一道掃過去的反光
  const s = wrap(ph * 2, 1);
  if (s < 0.35) p.px(-R * 0.5 + s * R * 2.4, -R * 0.45, WHITE);
}
