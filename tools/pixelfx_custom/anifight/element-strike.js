// Anifight 自己寫的 pixelfx 特效:芙莉蓮「元素轟炸」從天上打下來的四種元素(各一次,落下後 0.12 秒打到地面):
//   fire    一顆拖著火焰的火球斜斜砸下來,炸成一團火
//   water   一道水柱直直灌下來,在地上濺出一圈水花
//   thunder 一道粗的落雷,電弧沿著地面竄開
//   wind    一股龍捲旋下來,落地後往兩邊捲開
// mark 模式是落點的預告(循環):地上一圈轉動的光環,灰階,由遊戲染成元素的顏色。
// 原點都是落點的地面;元素從上方 height 像素的地方下來。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, clamp, ease, cycle, wrap, TAU, WHITE } from "../../core/index.js";
import { zigzag, bowed, stroke, crackle, frameRng } from "../lightning/_lib.js";
import { bayer } from "../arcane/_lib.js";

const D = 0.55, HIT = 0.12;

export const meta = {
  name: "Element strike",
  desc: "An elemental strike from the sky: a fireball that bursts, a pouring column of water, a thick thunderbolt, or a twisting funnel of wind. Mark mode is the warning ring.",
  tags: ["strike", "fire", "water", "lightning", "wind", "magic", "one-shot"],
  size: [136, 176],
  origin: [68, 158],
  duration: D,
  loop: false,
  fps: 20,
  bg: "dark",
  options: {
    fire: ["#5a1004", "#b82c08", "#f06414", "#ffaa2c", "#ffe27a", "#fffbe0"],
    water: ["#0c2a66", "#1c58b0", "#3c94e8", "#7cc8ff", "#c4ecff", "#ffffff"],
    thunder: ["#33200a", "#784a12", "#c08a1c", "#f0c030", "#ffe058", "#fff09e", "#fffbe4", "#ffffff"],
    wind: ["#0e3a2a", "#1e7a52", "#44c084", "#8cf0b4", "#d4ffe4", "#ffffff"],
    gray: ["#4d4d4d", "#8c8c8c", "#c8c8c8", "#ffffff"],
    mode: "fire",
    height: 138,
    seed: 5,
  },
};

function fire(p, t, o) {
  const C = fit(o.fire, 6), H = o.height, fall = clamp(t / HIT), late = clamp((t - HIT) / (D - HIT));
  if (t < HIT) {
    // 火球從右上斜斜下來,後面拖著一條火
    const x = 26 * (1 - fall), y = -H * (1 - ease.inQuad(fall)) - 8;
    for (let d = 0; d < 46; d += 1) {
      const u = d / 46, w = 7 * (1 - u), tx = x + d * 0.19, ty = y - d;
      if (ty < -H - 12) break;
      p.circle(tx + Math.sin(d * 0.6) * 1.2, ty, w, u < 0.25 ? C[4] : u < 0.55 ? C[3] : C[2], 1);
    }
    p.glow(x, y, 26, C[2], 0.7);
    p.circle(x, y, 9, C[3]); p.circle(x, y, 6.5, C[4]); p.circle(x, y + 1, 4, WHITE);
    return;
  }
  // 炸開:一團火由小變大、由白變紅,邊緣破成一塊塊,火星往上飛
  const r = 14 + 36 * ease.outQuart(late), k = 1 - late;
  p.glow(0, -r * 0.5, r * 1.9, C[2], 0.75 * k);
  p.shade(-r - 2, -r * 1.25, r + 2, 2, (x, y) => {
    const q = Math.hypot(x / r, (y + r * 0.3) / (r * 0.85)), n = Math.sin(x * 0.55 + y * 0.4) * 0.12 + Math.sin(x * 0.21 - y * 0.7 + late * 9) * 0.1;
    const d = q + n + late * 0.5;
    if (d > 1.02) return 0;
    if (late > 0.45 && bayer(x, y) < (late - 0.45) * 1.8) return 0;
    return d < 0.3 ? (late < 0.25 ? WHITE : C[5]) : d < 0.5 ? C[4] : d < 0.7 ? C[3] : d < 0.88 ? C[2] : C[1];
  });
  if (late < 0.3) p.ellipse(0, -1, 18 + 150 * late, 4 + 14 * late, WHITE, 0.9 * (1 - late / 0.3));
  cycle(late * 0.6, 0.6, 16, o.seed * 3 + 2, 0.6, (age, life, rr) => {
    const q = clamp(late * 1.1), a = -Math.PI * rr.range(0.12, 0.88), l = rr.range(22, 62) * ease.outQuad(q);
    if (late < 0.92) p.px(Math.cos(a) * l, Math.sin(a) * l + 12 * q * q, q < 0.5 ? C[4] : C[3]);
  });
}

function water(p, t, o) {
  const C = fit(o.water, 6), H = o.height, fall = clamp(t / HIT), late = clamp((t - HIT) / (D - HIT));
  // 水柱:從上面灌下來,打到地面後由上往下收掉
  const head = -H + H * ease.inQuad(fall), tail = t < HIT ? -H - 20 : -H - 20 + (H + 20) * clamp(late * 1.7);
  const w0 = 11 * (1 - clamp(late * 1.2) * 0.5);
  if (tail < head) {
    p.glow(0, (head + tail) / 2, 30, C[2], 0.35);
    for (let y = Math.max(tail, -H - 14); y <= head; y += 0.5) {
      const w = w0 * (1 + 0.14 * Math.sin(y * 0.2 + t * 40)) * clamp((y - tail) / 16 + 0.25);
      for (let x = -w; x <= w; x += 0.5) {
        const q = Math.abs(x) / w, s = Math.sin(y * 0.33 - t * 60 + x * 0.5);
        p.px(x, y, q < 0.3 ? (s > 0.2 ? WHITE : C[5]) : q < 0.6 ? C[4] : q < 0.86 ? (s > 0.5 ? C[4] : C[3]) : C[2]);
      }
    }
    if (t < HIT) { p.circle(0, head, w0 + 2, C[4]); p.circle(0, head - 1, w0 - 1, WHITE); }
  }
  if (t < HIT) return;
  // 水花:兩邊各一道往外推的浪頭(實心,越推越矮),一圈貼地的浪,水珠拋出去再落下
  const k = 1 - late, r = 16 + 44 * ease.outQuart(late);
  p.glow(0, -8, 44, C[3], 0.6 * k);
  const crest = 30 * ease.outQuad(clamp(late * 3)) * (1 - late) * (1 - late);
  for (let x = -r; x <= r; x += 0.5) {
    const u = Math.abs(x) / r, h = crest * Math.pow(Math.sin(clamp(u * 1.15) * Math.PI), 0.8) + 2.5 * k;
    for (let d = 0; d < h; d += 0.5) {
      const q = d / h;
      if (late > 0.5 && bayer(x, d) < (late - 0.5) * 1.9) continue;
      p.px(x, -d, q > 0.82 ? WHITE : q > 0.55 ? C[4] : q > 0.25 ? C[3] : C[2]);
    }
  }
  if (late < 0.35) p.ellipse(0, 0, 16 + 120 * late, 3 + 8 * late, WHITE, 0.85 * (1 - late / 0.35));
  cycle(late * 0.6, 0.6, 18, o.seed * 5 + 1, 0.6, (age, life, rr) => {
    const q = clamp(late * 1.15), vx = rr.range(-58, 58), vy = rr.range(-80, -34);
    const x = vx * q, y = vy * q + 92 * q * q;
    if (y < 0 && late < 0.92) { p.px(x, y, q < 0.6 ? C[5] : C[3]); p.px(x, y - 1, C[4]); }
  });
}

function thunder(p, t, o) {
  const C = fit(o.thunder, 8), H = o.height, f = Math.floor(t * meta.fps + 1e-6), R = frameRng(o.seed, f);
  const late = clamp((t - HIT) / (D - HIT));
  if (t < HIT) {
    // 先導:一道細細的電從上面探下來
    const reach = -H + H * 0.8 * clamp(t / HIT);
    stroke(p, zigzag(R, R.range(-6, 6), -H - 6, R.range(-5, 5), reach, 0.16, 0.5), 0.8, C, 0.8, { light: 0.25 });
    p.glow(0, -2, 14, C[4], 0.35);
    return;
  }
  const k = 1 - late;
  if (k > 0.08) {
    stroke(p, zigzag(R, R.range(-8, 8), -H - 6, 0, -3, 0.13, 0.9), k, C, 2.6 * (1 - late * 0.55), { core: 2.8 * k, light: 0.55 });
    if (k > 0.35) stroke(p, zigzag(R, R.range(-14, 14), -H - 6, R.range(-3, 3), -3, 0.2, 0.6), k * 0.8, C, 1.1, { light: 0.2 });
  }
  p.glow(0, -6, 50 * (1 - late * 0.5), WHITE, 0.85 * k);
  p.glow(0, -4, 60, C[4], 0.5 * k);
  if (late < 0.4) p.ellipse(0, 0, 16 + 110 * late, 4 + 10 * late, WHITE, 0.9 * (1 - late / 0.4));
  for (const s of [-1, 1])
    for (let i = 0; i < 3; i++) {
      const reach = (22 + 14 * i) * (0.4 + 0.6 * clamp(late * 2.4));
      stroke(p, bowed(R, s * 5, -2, s * reach, -R.range(0, 9), -s * R.range(3, 10), 0.25, 0.5), k * 0.95, C, 0.8, { light: 0.2 });
    }
  for (let i = 0; i < 4; i++) {
    const a = -Math.PI * R.range(0.12, 0.88), l = R.range(14, 42) * (1 - late * 0.5);
    crackle(p, zigzag(R, 0, -4, Math.cos(a) * l, Math.sin(a) * l - 4, 0.3, 0.3), k, C, 0.25);
  }
}

function wind(p, t, o) {
  const C = fit(o.wind, 6), H = o.height, fall = clamp(t / HIT), late = clamp((t - HIT) / (D - HIT)), k = 1 - late;
  // 龍捲:實心的漏斗,上窄下寬,一圈圈斜的風帶繞著它轉;先由上往下長出來,落地後變胖、由上往下散掉
  const bottom = t < HIT ? -H + H * ease.inQuad(fall) : 0;
  const top = t < HIT ? -H - 10 : -H - 10 + (H * 0.9) * clamp((late - 0.25) / 0.7);
  const swell = 1 + late * 0.7, spin = t * 30;
  p.glow(0, (bottom + top) / 2, 40, C[2], 0.3 * k);
  for (let y = top; y <= bottom; y += 0.5) {
    const u = clamp((y + H) / H), w = (4 + 14 * u * u + 2.5 * Math.sin(y * 0.13 + spin * 0.4)) * swell;
    const lean = Math.sin(y * 0.05 + spin * 0.25) * 6 * (1 - u * 0.6);
    const thin = clamp((y - top) / 18);            // 上緣越來越稀
    for (let x = -w; x <= w; x += 0.5) {
      const q = x / w, band = Math.sin(y * 0.42 - spin + q * 2.2);
      if (Math.abs(q) > 0.86 && bayer(x + lean, y) > 0.5) continue;
      if (bayer(x + lean, y) > thin * 1.2 + 0.15) continue;
      if (late > 0.45 && bayer(x + lean + 2, y + 1) < (late - 0.45) * 1.6) continue;
      const col = band > 0.72 ? WHITE : band > 0.3 ? C[4] : band > -0.2 ? C[3] : band > -0.7 ? C[2] : C[1];
      p.px(x + lean, y, col);
    }
  }
  if (t < HIT) return;
  // 落地:貼地往兩邊掃出去的風、被捲起來的碎屑
  p.glow(0, -6, 40, C[3], 0.5 * k);
  const r = 18 + 46 * ease.outQuart(late);
  for (let x = -r; x <= r; x += 0.5) {
    const u = Math.abs(x) / r, h = (7 * Math.pow(u, 1.5) + 1.5) * k * (u > 0.25 ? 1 : 0.4);
    for (let d = 0; d < h; d += 0.5) {
      if (bayer(x, d) < late * 0.9) continue;
      p.px(x, -d, d > h * 0.7 ? WHITE : d > h * 0.35 ? C[4] : C[3]);
    }
  }
  cycle(late * 0.6, 0.6, 14, o.seed * 3 + 7, 0.6, (age, life, rr) => {
    const q = clamp(late * 1.1), a = rr.range(0, TAU) + q * 5, rad = rr.range(12, 46) * ease.outQuad(q);
    const x = Math.cos(a) * rad, y = -rr.range(6, 70) * q;
    if (late < 0.9) { p.px(x, y, C[4]); p.px(x + 1, y - 1, C[5]); }
  });
}

function mark(p, t, o) {
  const C = fit(o.gray, 4), ph = wrap(t, D) / D, RX = 26, RY = 6;
  p.glow(0, 0, 24, C[1], 0.3 + 0.12 * Math.sin(ph * TAU * 2));
  // 外圈:一格格轉動的短段;內圈往中心收的一圈光
  for (let i = 0; i < 180; i++) {
    const a = (i / 180) * TAU, u = wrap((i / 180) * 8 + ph * 2, 1);
    if (u < 0.6) p.px(Math.cos(a) * RX, Math.sin(a) * RY, u < 0.2 ? C[3] : C[2]);
  }
  const s = 1 - wrap(ph * 2, 1);
  for (let i = 0; i < 120; i++) {
    const a = (i / 120) * TAU;
    p.px(Math.cos(a) * RX * s, Math.sin(a) * RY * s, s > 0.5 ? C[1] : C[2]);
  }
  p.line(-5, 0, 5, 0, C[3]); p.line(0, -2, 0, 2, C[3]);
}

export function draw(p, t, o) {
  if (o.mode === "mark") mark(p, t, o);
  else if (o.mode === "water") water(p, t, o);
  else if (o.mode === "thunder") thunder(p, t, o);
  else if (o.mode === "wind") wind(p, t, o);
  else fire(p, t, o);
}
