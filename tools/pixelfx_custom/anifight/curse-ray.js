// Anifight 自己寫的 pixelfx 生物:夏油傑(青年)的魟魚型咒靈。深藍色扁平的身體、兩片上下拍動的大鰭、
// 一條甩動的細長尾巴,頭朝右。人站在牠背上:原點在背的正上方中央。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, wrap, TAU } from "../../core/index.js";
import { Grid } from "../critters/_lib.js";

const D = 0.8;

export const meta = {
  name: "Curse manta ray",
  desc: "A cursed manta ray glides in place facing right: a flat midnight-blue body, two broad wings beating slowly, a whip tail trailing, pale belly, two horn fins and violet eyes.",
  tags: ["critter", "ray", "manta", "curse", "summon", "mount", "loop"],
  size: [112, 56],
  origin: [54, 18],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: {
    palette: ["#070a1c", "#111a3c", "#1e2e62", "#33488e", "#5a74c0", "#c8d6f4"],
    eye: ["#b06cff", "#f0dcff"],
    seed: 2,
  },
};

const GRID = new Grid(-54, -18, 112, 56);

export function draw(p, time, o) {
  const U = (c) => c >>> 0;
  const C = fit(o.palette, 6).map(U), E = fit(o.eye, 2).map(U), g = GRID;
  const ph = wrap(time, D) / D, flap = Math.sin(ph * TAU), lag = Math.sin(ph * TAU - 0.9), bob = Math.sin(ph * TAU + 0.6) * 0.8;
  g.clear();
  const BACK = C[2], y0 = 5 + bob;
  // 尾巴:細細一條,往後甩
  const tail = [];
  for (let i = 0; i <= 6; i++) tail.push([-26 - i * 4, y0 + 1 + Math.sin(ph * TAU - i * 0.7) * (0.4 + i * 0.5)]);
  g.tube(tail, (u) => 1.4 - 1.0 * u, C[1]);
  // 遠側的鰭:在身體後面往上翹
  g.poly([[-16, y0], [8, y0 - 1], [2, y0 - 9 - flap * 5], [-9, y0 - 6 - lag * 4]], C[1]);
  // 身體:扁扁的一片
  g.ellipse(0, y0, 29, 5, BACK);
  // 頭:前端稍微鼓起來,兩支往前伸的頭鰭
  g.ellipse(25, y0 - 0.5, 8, 4.2, BACK);
  g.tube([[30, y0 + 1], [35, y0 + 3], [37, y0 + 6]], (u) => 1.5 - 0.8 * u, C[3]);
  g.tube([[29, y0 - 1], [35, y0 - 1], [38, y0 + 1]], (u) => 1.3 - 0.7 * u, C[1]);
  g.recolor((x, y, c) => {
    if (c !== BACK) return c;
    if (!g.get(x, y - 1)) return C[4];       // 背上的亮邊
    if (!g.get(x, y + 1)) return C[5];       // 淺色的肚子
    if (!g.get(x, y - 2)) return C[3];
    return c;
  });
  // 近側的鰭:朝著我們往下拍,拍到底的時候尖端最低
  const tipY = y0 + 15 + flap * 8, midY = y0 + 12 + lag * 6;
  g.poly([[-18, y0 + 2], [16, y0 + 2], [5, tipY], [-9, midY]], C[3]);
  g.line(16, y0 + 2, 5, tipY, C[4]);
  g.line(-18, y0 + 2, -9, midY, C[2]);
  g.line(-4, y0 + 3, -2, (tipY + midY) / 2 - 2, C[2]);
  // 背上的斑點
  for (const [sx, sy] of [[-14, 0], [-4, -2], [7, -1], [16, 1], [-8, 2]]) g.set(sx, y0 + sy - 1, C[4]);
  // 眼睛
  g.set(28, y0 - 2, E[0]); g.set(29, y0 - 2, E[1]);
  g.outline((x, y, ox, oy) => (oy < 0 ? C[1] : C[0]));
  p.glow(0, y0 + 10, 26, C[4], 0.16);
  g.draw(p, 1, 0, 0);
  p.glow(28, y0 - 2, 4, E[0], 0.2);
}
