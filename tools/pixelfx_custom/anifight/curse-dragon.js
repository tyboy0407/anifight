// Anifight 自己寫的 pixelfx 生物:夏油傑(青年)的虹龍。一條又長又白的龍型咒靈,背上一排泛著虹光的鰭,
// 身體像波浪一樣游動,頭朝右、張著滿口牙的大嘴。bite 模式是嘴一開一合地撕咬。原點在頭的中心。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, hex, wrap, clamp, TAU } from "../../core/index.js";
import { Grid } from "../critters/_lib.js";

const D = 0.6;

export const meta = {
  name: "Rainbow dragon",
  desc: "A long pale dragon swims to the right, body rolling in waves, a crest of rainbow fins down its back, antlers, whiskers and a gaping toothy jaw; bite mode snaps it twice a loop.",
  tags: ["critter", "dragon", "serpent", "rainbow", "curse", "summon", "loop"],
  size: [224, 88],
  origin: [184, 44],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: {
    palette: ["#1c1830", "#4a4670", "#8e8cb8", "#c8c8e4", "#eef0fc", "#ffffff"],
    rainbow: ["#ff7a9c", "#ffb46a", "#ffe870", "#8cf0a0", "#70c8ff", "#b890ff"],
    mouth: ["#3a0814", "#981c30", "#e8485a"],
    mode: "fly",
    seed: 1,
  },
};

const GRID = new Grid(-184, -44, 224, 88), LEN = 172, STEP = 3;

// 脊椎上離頭 d 像素那一點的高度與粗細:越往尾巴擺得越大、越細
function spine(d, ph) {
  const u = d / LEN, amp = 10 * clamp(u * 3.2, 0, 1);
  return [-d - 6, Math.sin(d * 0.062 - ph * TAU) * amp, 9 - 6.6 * u * u - 0.6 * u];
}

export function draw(p, time, o) {
  const U = (c) => c >>> 0;
  const C = fit(o.palette, 6).map(U), R = fit(o.rainbow, 6).map(U), M = fit(o.mouth, 3).map(U), g = GRID;
  const ph = wrap(time, D) / D, bite = o.mode === "bite";
  const open = bite ? Math.abs(Math.cos(ph * TAU)) : 0.78 + 0.12 * Math.sin(ph * TAU);
  const shimmer = Math.floor(ph * 6);
  g.clear();
  const SKIN = C[3];
  // 背鰭:沿著背一片一片,顏色順著彩虹排過去,整排隨時間流動
  for (let d = 10, i = 0; d < LEN - 14; d += 9, i++) {
    const [x, y, r] = spine(d, ph), [x2, y2] = spine(d + 5, ph);
    g.poly([[x + 2, y - r + 1], [x - 3, y - r - 5.5], [x2 - 3, y2 - r + 1]], R[(i + shimmer) % 6]);
  }
  // 尾巴尖端的一撮鬃毛
  const [tx, ty] = spine(LEN, ph);
  g.poly([[tx + 4, ty - 2], [tx - 8, ty - 5], [tx - 5, ty], [tx - 9, ty + 4], [tx + 4, ty + 2]], R[(shimmer + 3) % 6]);
  // 身體:從尾巴往頭一節蓋一節
  for (let d = LEN; d >= 0; d -= STEP) {
    const [x, y, r] = spine(d, ph);
    g.ellipse(x, y, r * 0.9 + 1, r, SKIN);
  }
  // 頭:後腦勺圓圓的,往前是長長的上顎
  g.ellipse(-2, -2, 13, 10.5, SKIN);
  const up = open * 5, down = open * 9;
  g.poly([[2, -12], [18, -11 - up * 0.4], [31, -8 - up], [34, -4 - up], [32, 0 - up], [8, 1]], SKIN);
  g.ellipse(30, -7 - up, 3, 2.2, SKIN);
  // 受光:背上亮、肚子暗
  g.recolor((x, y, c) => {
    if (c !== SKIN) return c;
    if (!g.get(x, y - 1) || g.get(x, y - 1) !== SKIN && !g.get(x, y - 2)) return C[5];
    if (!g.get(x, y - 2)) return C[4];
    if (!g.get(x, y + 1)) return C[1];
    if (!g.get(x, y + 2) || !g.get(x, y + 3)) return C[2];
    return c;
  });
  // 身側一條淡淡的虹光
  for (let d = 12, i = 0; d < LEN - 20; d += 4, i++) {
    const [x, y, r] = spine(d, ph);
    if (r > 3.5) g.set(x, y + 1, R[(Math.floor(i / 2) + shimmer) % 6]);
  }
  // 嘴裡:上下顎之間的暗紅,下顎往下張
  g.poly([[6, 1], [32, 0 - up], [30, 4 + down * 0.7], [5, 6]], M[0]);
  g.poly([[8, 2], [26, 1 - up * 0.5], [25, 4 + down * 0.5], [8, 5]], M[1]);
  g.line(10, 4 + down * 0.2, 24, 4 + down * 0.55, M[2]);   // 舌頭
  // 下顎:往下張開
  g.poly([[-2, 4], [10, 5 + down * 0.2], [30, 4 + down * 0.75], [31, 7 + down * 0.8], [27, 9 + down * 0.8], [8, 11 + down * 0.3], [-4, 9]], C[3]);
  g.line(8, 11 + down * 0.3, 27, 9 + down * 0.8, C[2]);
  g.line(-3, 9, 8, 11 + down * 0.3, C[2]);
  // 牙:上顎往下、下顎往上的尖牙,最前面兩顆特別長
  const WHITE_C = hex("#fffdf2") >>> 0;
  for (let k = 0; k < 7; k++) {
    const u = k / 6, ux = 11 + u * 19, uy = 1 - up * (0.3 + 0.7 * u), long = k === 6 || k === 4;
    g.set(ux, uy, WHITE_C); g.set(ux, uy + 1, WHITE_C); if (long) g.set(ux, uy + 2, WHITE_C);
    const lx = 11 + u * 17, ly = 4 + down * (0.2 + 0.52 * u);
    g.set(lx, ly, WHITE_C); if (k % 2 === 1 || k === 6) g.set(lx, ly - 1, WHITE_C);
  }
  // 鼻孔、眼睛(泛虹光,外面一圈深色的眼窩)、眉骨
  g.set(31, -7 - up, C[1]);
  g.ellipse(10.5, -6, 3.2, 2.6, C[0]);
  g.set(9, -7, R[4]); g.set(10, -7, R[4]); g.set(11, -7, hex("#ffffff") >>> 0); g.set(9, -6, R[5]); g.set(10, -6, R[4]); g.set(11, -6, R[4]);
  g.line(5, -10, 14, -10, C[2]);
  // 鹿角:從頭頂往後上方伸,分一個岔
  g.tube([[-3, -11], [-13, -20], [-22, -22]], (u) => 1.3 - 0.6 * u, C[4]);
  g.tube([[-9, -16], [-10, -24]], () => 0.8, C[4]);
  g.tube([[-7, -9], [-18, -14]], (u) => 1.0 - 0.5 * u, C[2]);
  // 鬃毛:後腦勺幾撮虹色的毛往後飄
  for (let k = 0; k < 4; k++) {
    const sway = Math.sin(ph * TAU + k) * 1.5;
    g.line(-9 - k * 2, -6 + k * 3, -19 - k * 2, -5 + k * 4 + sway, R[(k + shimmer) % 6]);
  }
  // 兩條長鬚:從鼻端往後飄
  const w1 = Math.sin(ph * TAU) * 3, w2 = Math.sin(ph * TAU + 1.6) * 3;
  g.tube([[29, -10 - up], [20, -17 + w2 * 0.3 - up * 0.5], [6, -24 + w2], [-4, -28 + w1]], () => 0.6, C[4]);
  g.tube([[26, 9 + down * 0.8], [16, 16 + down * 0.5 + w1 * 0.3], [2, 21 + w1], [-10, 22 + w2]], () => 0.6, C[3]);
  g.outline((x, y, ox, oy) => (oy < 0 ? C[1] : C[0]));
  p.glow(-40, 0, 46, R[4], 0.1);
  g.draw(p, 1, 0, 0);
  p.glow(9, -5, 5, R[4], 0.25);
  if (bite && open < 0.25) p.glow(22, 2, 10, hex("#fff0e0"), 0.35);
}
