// Anifight 自己寫的 pixelfx 特效:夏油傑的極之番「漩渦」。無數咒靈被捲成一團旋轉的漩渦,
// 一張張臉順著旋臂被吸進中心的黑洞。對齊點在正中央。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, cycle, wrap, clamp, TAU, WHITE } from "../../core/index.js";
import { bayer, mote } from "../arcane/_lib.js";

const D = 1.2;

export const meta = {
  name: "Curse vortex",
  desc: "A maelstrom of cursed spirits: spiral arms of violet wind into a black eye, pale faces riding them down, a bright rim crawling round the edge, wisps torn off and dragged back in.",
  tags: ["vortex", "curse", "shadow", "portal", "swirl", "loop"],
  size: [112, 112],
  origin: [56, 56],
  duration: D,
  loop: true,
  fps: 15,
  bg: "dark",
  options: { palette: ["#0c0518", "#1f0d3a", "#3a1a66", "#5c2c98", "#8a4cc8", "#b884ee", "#e2c4ff", "#ffffff"], radius: 34, arms: 3, seed: 5 },
};

export function draw(p, time, o) {
  const t = wrap(time, D), ph = t / D, C = fit(o.palette, 8), R = o.radius, ARMS = o.arms, S = o.seed;
  // 身後一大片暗紫的光
  p.glow(0, 0, R * 1.9, C[3], 0.3);
  // 漩渦本體:極座標上的螺旋條紋,越靠中心越暗,邊緣用抖色散開
  p.shade(-R - 6, -R - 6, R + 6, R + 6, (x, y, out) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x);
    const edge = R + 2.2 * Math.sin(a * 5 - ph * TAU * 2) + 1.4 * Math.sin(a * 9 + ph * TAU * 3);
    if (r > edge) return 0;
    const q = r / R;
    if (q < 0.17) return C[0];
    // 往裡捲的旋臂:角度加上半徑的對數,整個隨時間轉一圈
    const s = Math.sin(a * ARMS + Math.log(q + 0.08) * 5.2 + ph * TAU);
    let lv = s > 0.55 ? 5 : s > 0.1 ? 4 : s > -0.35 ? 3 : 2;
    if (q < 0.34) lv -= 2; else if (q < 0.5) lv -= 1;
    if (q > 0.86 && bayer(x, y) > (1.05 - q) / 0.19) lv = Math.max(lv - 1, 1);
    return C[clamp(lv, 1, 6)];
  });
  // 邊緣一道會爬的亮邊,以及中心黑洞外圍的一圈光
  for (let k = 0; k < 2; k++) {
    const a0 = ph * TAU * (k ? -1 : 1) + k * 2.4;
    p.arc(0, 0, R + 1, (u) => 2.2 * Math.sin(Math.PI * u), a0, a0 + 1.5, C[6]);
  }
  p.ring(0, 0, R * 0.19, 1.2, C[5]);
  p.glow(0, 0, R * 0.5, C[5], 0.35);
  // 被捲進去的咒靈:順著旋臂一張接一張滑向中心,越裡面越小。每一張剛好在一圈內補上前一張的位置
  const FACES = 7;
  for (let i = 0; i < FACES; i++) {
    const u = (i + ph) / FACES, q = 0.94 - u * 0.68, r = R * q;
    const a = -(Math.log(q + 0.08) * 5.2 + ph * TAU) / ARMS + ((i % ARMS) * TAU) / ARMS + i * 0.9;
    const x = Math.cos(a) * r, y = Math.sin(a) * r, size = 1.4 + q * 4.6;
    p.ellipse(x, y, size, size * 0.85, i % 2 ? C[6] : C[5]);
    // 兩個黑眼窩、一張哀號的嘴
    if (size > 3.4) {
      p.px(x - 2, y - 1.5, C[0]); p.px(x - 2, y - 0.5, C[0]); p.px(x + 1.5, y - 1.5, C[0]); p.px(x + 1.5, y - 0.5, C[0]);
      p.ellipse(x, y + 2, 1.2, 1.6, C[0]);
    } else if (size > 2.4) {
      p.px(x - 1.5, y - 1, C[0]); p.px(x + 1.5, y - 1, C[0]); p.px(x, y + 1.4, C[0]);
    } else p.px(x, y, C[1]);
    p.glow(x, y, size + 2, C[6], 0.18);
  }
  // 被扯下來又吸回去的碎片
  cycle(t, D, 26, S * 7 + 1, 0.55, (age, life, r) => {
    const q = age / life, a = r.range(0, TAU) + q * 2.6, rr = R * (1.5 - q * 0.75);
    mote(p, Math.cos(a) * rr, Math.sin(a) * rr, -Math.sin(a) * 90 - Math.cos(a) * 40, Math.cos(a) * 90 - Math.sin(a) * 40, r.chance(0.4) ? C[6] : C[5], 0.8, 1 - q, 0.25);
  });
  p.px(-R * 0.55, -R * 0.62, WHITE); p.px(R * 0.7, R * 0.4, C[7]);
}
