// Anifight 自己寫的 pixelfx 特效:自來也的蛤蟆油。地上一長條黏稠發亮的油(oil 模式),
// 點著之後整條燒起來(fire 模式)。兩種都是循環,圖寬 120 像素,遊戲裡橫向拉到油的長度;原點在地面的正中央。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, wrap, cycle, TAU } from "../../core/index.js";

const D = 0.8, HALF = 60;

export const meta = {
  name: "Toad oil",
  desc: "A long slick of amber oil on the floor, highlights sliding over it and bubbles popping; in fire mode the whole strip burns, tongues of flame leaning and embers lifting off.",
  tags: ["ground", "oil", "fire", "hazard", "zone", "loop"],
  size: [136, 60],
  origin: [68, 52],
  duration: D,
  loop: true,
  fps: 10,
  bg: "ground",
  options: {
    oil: ["#2c2006", "#5e4610", "#a07a1c", "#d8b040", "#fff0a8"],
    flame: ["#5a1004", "#b82c08", "#f06414", "#ffaa2c", "#ffe27a", "#fffbe0"],
    mode: "oil",
    seed: 3,
  },
};

export function draw(p, time, o) {
  const t = wrap(time, D), ph = t / D, O = fit(o.oil, 5), F = fit(o.flame, 6);
  // 油:扁扁的一長條,邊緣不規則
  p.shade(-HALF - 2, -6, HALF + 2, 3, (x, y) => {
    const u = x / HALF, edge = 3.6 * Math.sqrt(Math.max(0, 1 - u * u)) + 0.7 * Math.sin(x * 0.45) * (1 - Math.abs(u));
    if (Math.abs(y + 1) > edge) return 0;
    if (o.mode === "fire") return y < -1 ? F[1] : F[0];
    if (y + 1 < -edge + 1.2) return O[2];
    return Math.sin(x * 0.3 - ph * TAU) > 0.86 && y < 0 ? O[3] : O[1];
  });
  if (o.mode !== "fire") {
    // 滑過去的反光、冒起來又破掉的泡泡
    for (let k = 0; k < 3; k++) {
      const x = -HALF + 14 + wrap(ph + k / 3, 1) * (HALF * 2 - 28);
      p.px(x, -2, O[4]); p.px(x + 1, -2, O[3]);
    }
    for (let k = 0; k < 5; k++) {
      const u = wrap(ph * 2 + k * 0.37, 1), x = -44 + k * 22;
      if (u < 0.7) p.ring(x, -3 - u * 1.5, 1 + u * 1.6, 1, O[3]);
      else p.px(x, -5, O[4]);
    }
    p.glow(0, -2, 40, O[3], 0.08);
    return;
  }
  // 火:一排火舌,高高低低地搖
  p.glow(0, -10, 70, F[2], 0.3);
  for (let i = 0; i < 17; i++) {
    const x = -HALF + 4 + i * 7, h = 15 + 8 * Math.sin(ph * TAU + i * 1.7) + 5 * Math.sin(ph * TAU * 2 + i * 0.9);
    const lean = Math.sin(ph * TAU + i * 0.6) * 3;
    p.tri(x - 5, -1, x + 5, -1, x + lean, -h, i % 2 ? F[2] : F[1]);
  }
  for (let i = 0; i < 17; i++) {
    const x = -HALF + 4 + i * 7, h = 9 + 6 * Math.sin(ph * TAU + i * 1.7 + 0.6) + 3 * Math.sin(ph * TAU * 2 + i * 1.3);
    const lean = Math.sin(ph * TAU + i * 0.6 + 0.4) * 2;
    p.tri(x - 3, -1, x + 3, -1, x + lean, -h, F[3]);
    if (h > 10) p.tri(x - 1.5, -1, x + 1.5, -1, x + lean * 0.5, -h * 0.55, F[4]);
  }
  p.rect(-HALF + 2, -2, HALF * 2 - 4, 2, F[4]);
  // 飄起來的火星
  cycle(t, D, 14, o.seed * 3 + 1, 0.7, (age, life, r) => {
    const q = age / life, x = r.range(-HALF + 6, HALF - 6) + Math.sin(q * 5 + r.range(0, TAU)) * 2;
    p.px(x, -14 - q * 26, q < 0.4 ? F[4] : q < 0.75 ? F[3] : F[2]);
  });
}
