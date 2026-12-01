// Anifight 自己寫的 pixelfx 特效:夏油傑的咒靈球。被咒靈操術壓成一顆的咒靈:漆黑發亮的球,
// 表面有墨色的紋路繞著斜斜的軸慢慢轉,右下一道紫色的邊光,上面冒著幾縷瘴氣。
// empty 模式是還沒有球的空位(介面上用)。對齊點在球心。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, cycle, wrap, clamp, TAU, WHITE } from "../../core/index.js";
import { bayer, mote } from "../arcane/_lib.js";

const D = 1.6;

export const meta = {
  name: "Curse orb",
  desc: "A cursed spirit pressed into a glossy black ball: thin ink streaks crawl round a tilted axis, a violet rim light, one hard highlight, wisps of miasma. Empty mode is the socket.",
  tags: ["orb", "curse", "shadow", "ui", "pickup", "loop"],
  size: [32, 32],
  origin: [16, 17],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { palette: ["#040308", "#0d0a1a", "#1a1434", "#2f2362", "#5b40aa", "#9c7ae8", "#e8dcff"], radius: 8, mode: "full", seed: 3 },
};

// 斜的轉軸(往右上倒),和打光的方向(左上前方)
const AX = 0.34, AY = Math.sqrt(1 - AX * AX);
const LX = -0.5, LY = -0.62, LZ = 0.6;

export function draw(p, time, o) {
  const t = wrap(time, D), ph = t / D, C = fit(o.palette, 7), R = o.radius, S = o.seed;
  if (o.mode === "empty") {
    // 空位:一圈暗紫的凹槽,裡面是半透的黑
    p.shade(-R - 1, -R - 1, R + 1, R + 1, (x, y) => {
      const r = Math.hypot(x, y);
      if (r > R - 0.4) return 0;
      if (r > R - 1.7) return x + y < 0 ? C[3] : C[4];
      return bayer(x, y) > 0.45 ? C[1] : 0;
    });
    return;
  }
  // 球外一圈暗紫的咒力
  p.glow(0, 0, R * 1.75, C[4], 0.42 + 0.08 * Math.sin(ph * TAU));
  // 冒出來的瘴氣:從球的上半冒出,邊飄邊散
  cycle(t, D, 5, S * 5 + 2, 0.95, (age, life, r) => {
    const q = age / life, x = r.range(-R * 0.75, R * 0.75) + Math.sin(q * 4 + r.range(0, TAU)) * 1.4;
    mote(p, x, -R * 0.55 - q * 6.5, 0, -22, q < 0.5 ? C[4] : C[3], 0.9, 1 - q, 0.22);
  });
  // 球本體
  p.shade(-R - 1, -R - 1, R + 1, R + 1, (x, y) => {
    const nx = x / R, ny = y / R, q2 = nx * nx + ny * ny;
    if (q2 > 1) return 0;
    const nz = Math.sqrt(1 - q2), q = Math.sqrt(q2);
    // 換到轉軸的座標:緯度是沿著軸的分量,經度繞著軸轉(一圈剛好循環一次)
    const lat = nx * AX - ny * AY;
    const ux = nx * AY + ny * AX;
    const lon = Math.atan2(ux, nz) + ph * TAU;
    const s = Math.sin(lat * 5.4 + lon * 2 + 1.3 * Math.sin(lon + lat * 2));
    // 球是黑的:只有細細幾道紋路帶一點紫
    let lv = s > 0.86 ? 2 : s > 0.45 ? 1 : 0;
    // 打光:亮面提一階,背光面壓一階
    const d = nx * LX + ny * LY + nz * LZ;
    if (d > 0.78) lv += 1; else if (d < 0) lv -= 1;
    lv = clamp(lv, 0, 3);
    // 邊緣:右下一道紫色的邊光,其餘是一圈暗紫的輪廓(在暗的場景裡才看得出球的形狀)
    if (q > 0.86) lv = nx + ny > 0.62 ? 5 : nx + ny > 0.15 ? 4 : 3;
    return C[lv];
  });
  // 高光:一小塊亮斑和一顆白點
  p.px(-R * 0.42, -R * 0.5, C[5]); p.px(-R * 0.42 + 1, -R * 0.5, C[6]); p.px(-R * 0.42, -R * 0.5 + 1, C[5]);
  p.px(-R * 0.42 + 1, -R * 0.5 - 1, WHITE);
  p.px(R * 0.3, R * 0.52, C[4]);
}
