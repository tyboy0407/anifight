// Anifight 自己寫的 pixelfx 特效:自來也的「毛蝟」。白色的頭髮把人整個包成一顆球,
// 一根根硬得像針的髮束往外豎起來、一伸一縮。循環;對齊點在球心。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, wrap, TAU } from "../../core/index.js";
import { Grid } from "../critters/_lib.js";

const D = 0.4;

export const meta = {
  name: "Needle hair guard",
  desc: "A ball of stiff white hair wraps its wearer: a pale shaggy core bristling with long needles that jab out and pull back in waves, a cold glint on the tips.",
  tags: ["guard", "shield", "hair", "spikes", "status", "loop"],
  size: [112, 112],
  origin: [56, 56],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { palette: ["#4c4a58", "#8a8898", "#c4c2cc", "#ecebf0", "#ffffff"], radius: 24, spikes: 20, seed: 2 },
};

const GRID = new Grid(-56, -56, 112, 112);

export function draw(p, time, o) {
  const U = (c) => c >>> 0;
  const C = fit(o.palette, 5).map(U), g = GRID, R = o.radius, N = o.spikes, ph = wrap(time, D) / D;
  g.clear();
  // 往外豎的髮針:一圈兩層,前後交錯著伸縮
  for (let layer = 0; layer < 2; layer++) {
    for (let i = 0; i < N; i++) {
      const a = ((i + layer * 0.5) / N) * TAU + 0.1, wave = Math.sin(ph * TAU + i * 1.9 + layer * 2.1);
      const len = R + (layer ? 16 : 24) + wave * 5, w = layer ? 0.2 : 0.15, r0 = R - 4;
      g.poly([[Math.cos(a - w) * r0, Math.sin(a - w) * r0], [Math.cos(a) * len, Math.sin(a) * len], [Math.cos(a + w) * r0, Math.sin(a + w) * r0]], layer ? C[3] : C[2]);
    }
  }
  // 中間那一團
  g.ellipse(0, 0, R, R, C[3]);
  g.recolor((x, y, c) => {
    if (c !== C[3] && c !== C[2]) return c;
    const d = Math.hypot(x, y);
    if (d < R - 1) return (Math.floor(Math.atan2(y, x) * 9 + d * 0.5) & 1) ? C[2] : (x + y < -6 ? C[4] : C[3]);   // 一綹一綹的髮絲
    return c;
  });
  g.outline(() => C[0]);
  p.glow(0, 0, R + 22, C[3], 0.2);
  g.draw(p, 1, 0, 0);
  // 針尖的冷光
  for (let i = 0; i < N; i += 3) {
    const a = (i / N) * TAU + 0.1, len = R + 24 + Math.sin(ph * TAU + i * 1.9) * 5;
    if (Math.sin(ph * TAU + i * 1.9) > 0.3) p.px(Math.cos(a) * len, Math.sin(a) * len, C[4]);
  }
}
