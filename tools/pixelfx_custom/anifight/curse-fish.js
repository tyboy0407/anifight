// Anifight 自己寫的 pixelfx 生物:夏油傑(青年)的飛魚型咒靈。藍灰色的魚身、一對像翅膀的大胸鰭、發紅的眼睛,側面朝右。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, hex, wrap, TAU } from "../../core/index.js";
import { Grid } from "../critters/_lib.js";

const D = 0.4;

export const meta = {
  name: "Curse flying fish",
  desc: "A cursed flying fish darts to the right: steel-blue body, pale belly, two violet wing fins beating, a forked tail wagging, one red eye and a streak of spray behind it.",
  tags: ["critter", "fish", "projectile", "curse", "summon", "loop"],
  size: [48, 32],
  origin: [26, 16],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: {
    palette: ["#0a1428", "#1c3660", "#34629e", "#6c9fd6", "#c2e0f6", "#ffffff"],
    fin: ["#2c2068", "#6a4cc4", "#b49cf8", "#e6dcff"],
    eye: ["#ff3c44", "#ffd2d2"],
    seed: 1,
  },
};

const GRID = new Grid(-26, -16, 48, 32);

export function draw(p, time, o) {
  const U = (c) => c >>> 0;
  const C = fit(o.palette, 6).map(U), F = fit(o.fin, 4).map(U), E = fit(o.eye, 2).map(U), g = GRID;
  const ph = wrap(time, D) / D, flap = Math.sin(ph * TAU), wag = Math.sin(ph * TAU + 1.2);
  g.clear();
  const BODY = C[3];
  // 遠側的胸鰭:在身體後面,往下後方張開
  g.poly([[4, 1], [-1, 8 - flap * 3], [-8, 6 - flap * 2], [-2, 1]], F[0]);
  // 分岔的尾鰭,跟著尾巴擺
  g.poly([[-9, wag * 1.2], [-16, -5 + wag * 2.6], [-13, wag * 2], [-16, 4 + wag * 2.6]], C[2]);
  // 魚身:中段最粗,頭尖尾細
  g.tube([[-10, wag * 1.2], [-3, 0.2], [5, -0.2], [11, 0.4]], (u) => 1.1 + 2.7 * Math.sin(Math.PI * Math.min(1, u * 1.1 + 0.1)), BODY);
  g.recolor((x, y, c) => {
    if (c !== BODY) return c;
    if (!g.get(x, y - 1)) return C[2];   // 背是深色
    if (!g.get(x, y + 1)) return C[4];   // 肚子是淺色
    return c;
  });
  // 背鰭
  g.poly([[1, -3], [-3, -6], [-6, -3]], C[2]);
  // 近側的胸鰭:像翅膀一樣往上後方張開,前緣一道亮邊
  const tip = -11 + flap * 3.5;
  g.poly([[5, -1], [1, tip], [-9, tip + 2 + flap], [-3, 0]], F[1]);
  g.line(5, -1, 1, tip, F[3]);
  g.line(-1, -2, -6, tip + 3 + flap, F[2]);
  // 發紅的眼睛、一張小嘴
  g.set(8, -1, E[0]); g.set(9, -1, E[1]);
  g.set(11, 1, hex("#2a0810") >>> 0);
  g.outline(() => C[0]);
  g.draw(p, 1, 0, 0);
  // 身後甩出來的水珠
  for (let k = 0; k < 3; k++) {
    const u = wrap(ph + k / 3, 1);
    p.px(-17 - u * 7, (k - 1) * 3 + Math.sin((u + k) * TAU) * 1.2, u < 0.5 ? C[4] : C[3]);
  }
  p.glow(8, -1, 3.5, E[0], 0.22);
}
