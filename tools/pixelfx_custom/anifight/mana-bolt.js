// Anifight 自己寫的 pixelfx 特效:芙莉蓮的魔力彈(循環)。朝右飛的一顆小光球:白熱的核心、
// 一圈淡藍的殼,後面拖著越來越細的尾巴和幾顆甩出去的光點。對齊點在球心。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, wrap, cycle, TAU, WHITE } from "../../core/index.js";

const D = 0.3;

export const meta = {
  name: "Mana bolt",
  desc: "A small bolt of raw mana flying right: a white-hot core in a pale shell, a tapering tail that wavers behind it, flecks of light shed off the tail.",
  tags: ["projectile", "magic", "orb", "bolt", "directional", "loop"],
  size: [56, 28],
  origin: [40, 14],
  duration: D,
  loop: true,
  fps: 20,
  bg: "dark",
  options: { palette: ["#1c2a6a", "#3c5cc0", "#74a4f0", "#b4dcff", "#e8f6ff"], radius: 4, seed: 3 },
};

export function draw(p, time, o) {
  const t = wrap(time, D), ph = t / D, C = fit(o.palette, 5), R = o.radius;
  p.glow(0, 0, R * 2.6, C[2], 0.6);
  // 尾巴:往後越來越細,上下微微擺動
  for (let d = 0; d < 30; d += 0.5) {
    const u = d / 30, w = R * 0.95 * (1 - u) * (1 - u), y = Math.sin(d * 0.42 - ph * TAU) * 1.3 * u;
    for (let q = -w; q <= w; q += 0.5) p.px(-d, y + q, Math.abs(q) < w * 0.4 ? C[4] : u < 0.45 ? C[3] : C[2]);
  }
  // 甩出去的光點
  cycle(t, D, 5, o.seed * 7 + 1, D, (age, life, r) => {
    const q = age / life;
    p.px(-8 - q * 22, r.sign() * (2 + q * r.range(2, 5)), q < 0.5 ? C[4] : C[2]);
  });
  // 球
  p.circle(0, 0, R + 1, C[2]);
  p.circle(0, 0, R, C[3]);
  p.circle(0, 0, R * 0.62, WHITE);
  p.px(R + 1, 0, C[4]);
}
