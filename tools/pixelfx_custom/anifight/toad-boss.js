// Anifight 自己寫的 pixelfx 生物:自來也斬殺用的蛤蟆文太。一陣煙裡冒出一隻披著藍色外衣的巨大紅褐色蛤蟆,
// 蹲低、拔刀,由下往上一刀斬向右上方的半空,再化成煙消失。一次性;原點在牠腳下的地面,面朝右。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, hex, clamp, WHITE } from "../../core/index.js";
import { Grid, curve } from "../critters/_lib.js";

const D = 1.3;
const STRIKE = 0.75;   // 出現之後幾秒砍中(遊戲裡在這一刻判定,見 scripts/wall_break.gd 的 FINISH_STRIKE)

export const meta = {
  name: "Toad boss slash",
  desc: "A giant rust-red toad in a blue coat bursts out of a cloud of smoke, crouches, draws a long blade and cuts upward in a white crescent, then vanishes in smoke again.",
  tags: ["critter", "toad", "summon", "slash", "boss", "smoke"],
  size: [236, 184],
  origin: [92, 170],
  duration: D,
  loop: false,
  fps: 15,
  bg: "ground",
  options: {
    palette: ["#2a0e0c", "#5e2218", "#93391f", "#c25a2c", "#e08a4a", "#f6c890"],
    coat: ["#101c44", "#1f3a86", "#3c62c4", "#e8eefc"],
    steel: ["#5a6478", "#aab6cc", "#f4f8ff"],
    eye: ["#f6d23c", "#1a0c08", "#c8281e"],
    seed: 6,
  },
};

const GRID = new Grid(-92, -170, 236, 184);

export function draw(p, time, o) {
  const U = (c) => c >>> 0;
  const C = fit(o.palette, 6).map(U), K = fit(o.coat, 4).map(U), S = fit(o.steel, 3).map(U), E = fit(o.eye, 3).map(U), g = GRID;
  const t = clamp(time, 0, D);
  if (t >= D - 0.005) return;
  // 出現與消失的煙
  const smoke = (age, big) => {
    if (age < 0 || age > 0.4) return;
    const u = age / 0.4;
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2 + 0.4, r = (18 + u * 46) * big;
      p.disc(Math.cos(a) * r * 1.2, -46 + Math.sin(a) * r * 0.8, (20 - u * 10) * big, i % 2 ? hex("#e8e4ee") : hex("#b8b2c8"), 0.75 * (1 - u));
    }
    p.disc(0, -46, (30 - u * 20) * big, hex("#f4f2f8"), 0.8 * (1 - u));
  };
  smoke(t, 1);
  smoke(t - 1.02, 0.9);
  if (t < 0.12 || t > 1.16) return;
  const c = curve(t, [[0.12, -6], [0.3, 0], [0.5, 5], [0.66, 7], [STRIKE, -4], [0.95, 0], [1.16, 0]]);   // 蹲低(正的)與挺身
  const swing = clamp((t - 0.62) / (STRIKE - 0.62), 0, 1), drawn = t >= 0.6;
  g.clear();
  const SKIN = C[3];
  // 後腿與腳掌
  g.ellipse(-30, -16, 24, 15, C[2]);
  g.ellipse(-14, -5, 18, 5.5, C[2]);
  g.ellipse(22, -5, 14, 5, C[2]);
  // 身體與肚子
  g.ellipse(-6, -44 + c, 46, 37, SKIN);
  g.ellipse(8, -33 + c, 29, 25, C[5]);
  // 藍色的外衣披在背上,白色的滾邊
  g.poly([[-50, -52 + c], [-26, -82 + c], [2, -74 + c], [-8, -30 + c], [-44, -20 + c]], K[1]);
  g.poly([[-44, -50 + c], [-26, -74 + c], [-12, -70 + c], [-18, -36 + c], [-40, -28 + c]], K[2]);
  g.line(2, -74 + c, -8, -30 + c, K[3]);
  // 頭:又寬又扁,頭頂兩顆凸出來的眼睛
  g.ellipse(27, -76 + c, 31, 22, SKIN);
  g.ellipse(17, -97 + c, 10, 9, SKIN);
  g.ellipse(38, -95 + c, 9, 8, SKIN);
  // 受光:上緣亮、下緣暗
  g.recolor((x, y, col) => {
    if (col !== SKIN) return col;
    if (!g.get(x, y - 1) || !g.get(x, y - 2)) return C[4];
    if (!g.get(x, y + 1) || !g.get(x, y + 2)) return C[2];
    return col;
  });
  // 背上的疙瘩
  for (const [bx, by] of [[-30, -58], [-20, -44], [-36, -38], [4, -60], [40, -84]]) g.ellipse(bx, by + c, 2.2, 1.8, C[2]);
  // 大嘴、嘴角叼著的菸管
  g.line(6, -68 + c, 56, -72 + c, C[0]);
  g.line(6, -67 + c, 30, -65 + c, C[1]);
  g.line(54, -72 + c, 66, -68 + c, C[0]); g.ellipse(68, -69 + c, 2.5, 2, C[1]);
  // 眼睛:黃色,橫的瞳孔;近側那隻有一道紅疤
  g.ellipse(18, -98 + c, 5.5, 5, E[0]); g.line(15, -98 + c, 21, -98 + c, E[1]);
  g.ellipse(39, -96 + c, 4.5, 4, E[0]); g.line(37, -96 + c, 41, -96 + c, E[1]);
  g.line(13, -106 + c, 22, -89 + c, E[2]);
  // 手臂與刀:拔刀前手按在腰間的刀柄上;拔刀後由下往上揮
  const sx = 14, sy = -54 + c;
  const ang = drawn ? 0.55 - swing * 1.85 : 3.7;   // 刀指的方向(弧度,0 是正前方,負的是往上)
  const hx = drawn ? 34 + swing * 8 : 20, hy = drawn ? -40 - swing * 40 + c : -30 + c;
  g.tube([[sx, sy], [(sx + hx) / 2 + 6, (sy + hy) / 2 + 4], [hx, hy]], (u) => 6 - 1.5 * u, C[3]);
  g.ellipse(hx, hy, 5.5, 5, C[4]);
  const L = 66, tx = hx + Math.cos(ang) * L, ty = hy + Math.sin(ang) * L;
  g.tube([[hx - Math.cos(ang) * 10, hy - Math.sin(ang) * 10], [hx, hy]], () => 2.2, C[0]);   // 刀柄
  g.tube([[hx, hy], [tx, ty]], (u) => 2.4 - 1.2 * u, drawn ? S[1] : C[1]);                    // 刀身(沒拔出來時是刀鞘)
  if (drawn) g.line(hx, hy - 1, tx, ty - 1, S[2]);
  g.outline((x, y, ox, oy) => (oy < 0 ? C[1] : C[0]));
  g.draw(p, 1, 0, 0);
  // 刀光:一道白色的弧,砍中之後慢慢淡掉
  if (t >= 0.62 && t < STRIKE + 0.22) {
    const fade = t < STRIKE ? 1 : 1 - (t - STRIKE) / 0.22, a0 = 0.55 - swing * 1.85, a1 = 0.55;
    for (let k = 0; k <= 26; k++) {
      const a = a0 + ((a1 - a0) * k) / 26, w = 4.5 * (1 - k / 26) * fade;
      for (let r = L - 2 - w; r <= L + 2; r += 1) p.dot(hx + Math.cos(a) * r, hy + Math.sin(a) * r, r > L ? S[2] : WHITE, fade);
    }
    p.glow(tx, ty, 16, hex("#dfeaff"), 0.45 * fade);
  }
  if (t >= STRIKE && t < STRIKE + 0.12) p.glow(tx, ty, 30, WHITE, 0.6 * (1 - (t - STRIKE) / 0.12));
}
