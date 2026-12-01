// Anifight 自己寫的 pixelfx 特效:夏油傑的極之番「漩渦」射出去的咒靈衝擊波。
// 一道由無數咒靈擠成的洪流往右沖,一張張臉在裡面翻滾,最前端是張開的大口。對齊點在洪流的起點。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
// 橫向分階的光束本體與沿途甩出去的光點,做法參考 pixelfx 的 arcane beam,
// 它改寫自 Sprite Fusion 開源的 energy beam (https://www.spritefusion.com/pixel-art-vfx/energy),
// MIT License, Copyright (c) 2026 Hugo Duprez.
import { fit, cycle, wrap, clamp, TAU, WHITE } from "../../core/index.js";
import { bayer, mote } from "../arcane/_lib.js";

const D = 0.4;

export const meta = {
  name: "Curse wave",
  desc: "A torrent of cursed spirits pours right: a violet flood with a pale current down its middle, wailing faces tumbling in it, a great fanged maw at its head.",
  tags: ["beam", "wave", "curse", "shadow", "torrent", "directional", "loop"],
  size: [480, 96],
  origin: [24, 48],
  duration: D,
  loop: true,
  fps: 20,
  bg: "dark",
  options: { palette: ["#0c0518", "#1f0d3a", "#3a1a66", "#5c2c98", "#8a4cc8", "#b884ee", "#e2c4ff", "#ffffff"], length: 424, width: 19, seed: 4 },
};

export function draw(p, time, o) {
  const t = wrap(time, D), C = fit(o.palette, 8), ph = t / D, S = o.seed, L = o.length, W = o.width;
  const HEAD = 30;                       // 最前端那顆頭佔多長
  const SPACING = 55;                    // 每隔多遠一張臉;一個循環剛好往前流一格
  // 洪流的半寬:起點細、往前變粗,邊緣上下起伏著往前滾
  const half = (d, side) => W * Math.min(1, 0.35 + d / 60) * (1 + 0.13 * Math.sin(d * 0.085 - ph * TAU * 2 + side * 1.7) + 0.06 * Math.sin(d * 0.21 - ph * TAU * 3 + side));
  for (let d = 0; d <= L - HEAD + 6; d += 0.5) {
    const x = d, up = half(d, 0), down = half(d, 1);
    for (let y = -up * 1.2; y <= down * 1.2; y += 0.5) {
      const w = y < 0 ? up : down, q = Math.abs(y) / w;
      // 中間一道偏亮的急流,往外一階一階變暗,最外緣抖色散開
      let lv = q < 0.18 ? 5 : q < 0.42 ? 4 : q < 0.7 ? 3 : q < 0.95 ? 2 : 1;
      // 順著流向的條紋:亮暗交錯地往前跑
      const streak = Math.sin(d * 0.16 - ph * TAU * 3 + Math.sin(y * 0.4) * 1.6);
      if (streak > 0.88 && q < 0.7) lv += 1; else if (streak < -0.9 && q > 0.3) lv -= 1;
      if (lv === 1 && bayer(x, y) > (1.2 - q) / 0.25) continue;
      p.px(x, y, C[clamp(lv, 1, 6)]);
    }
    if ((Math.round(d * 2) % 44) === 0) p.glow(x, 0, W * 1.8, C[3], 0.2);
  }
  // 在洪流裡翻滾的咒靈:一張張臉往前流,上下錯開,邊轉邊哀號
  const count = Math.ceil((L - HEAD) / SPACING);
  for (let i = 0; i < count; i++) {
    const x = (i + ph) * SPACING, row = (i % 3) - 1;
    if (x < 14 || x > L - HEAD - 6) continue;
    const y = row * W * 0.48 + Math.sin((i * 1.9 + ph) * TAU) * 2, r = 6.4 - Math.abs(row) * 1.2;
    p.ellipse(x, y, r, r + 0.6, row === 0 ? C[6] : C[5]);
    p.ellipse(x - 1, y - 1.5, r * 0.5, r * 0.4, row === 0 ? C[7] : C[6]);
    // 空洞的眼窩(直的兩格)與張大哀號的嘴
    p.px(x - 2, y - 2, C[0]); p.px(x - 2, y - 1, C[0]); p.px(x + 1.5, y - 2, C[0]); p.px(x + 1.5, y - 1, C[0]);
    p.ellipse(x, y + 2.6, 1.4, 2, C[0]);
    // 拖在後面的殘影
    p.line(x - r - 1, y, x - r - 7, y + row, C[4], (u) => 1 - u);
  }
  // 外圍翻滾的一團團咒靈:比洪流暗一階的身體,各有一隻發亮的眼
  cycle(t, D, 16, S * 11 + 3, D, (age, life, r) => {
    const q = age / life, d = r.range(26, L - HEAD - 24) + q * 30, side = r.sign(), w = half(d, side > 0 ? 1 : 0);
    const y = side * w * r.range(0.55, 0.9), rr = r.range(3.2, 5.6) * Math.sin(Math.PI * Math.min(1, q * 1.6 + 0.2));
    if (rr < 1.5) return;
    p.ellipse(d, y, rr + 1.4, rr, C[2]);
    p.ellipse(d - 0.6, y - 0.6, rr * 0.6, rr * 0.5, C[3]);
    p.px(d + 1, y - 0.5, C[7]);
  });
  // 邊緣伸出去亂抓的手:一段段往外翹的細絲,跟著往前流
  cycle(t, D, 22, S * 5 + 2, D, (age, life, r) => {
    const q = age / life, d = r.range(30, L - HEAD - 20) + q * 26, side = r.sign(), w = half(d, side > 0 ? 1 : 0);
    const reach = Math.sin(Math.PI * q) * r.range(5, 11);
    p.line(d, side * w * 0.95, d - 5, side * (w + reach), C[4], 1 - q * 0.5);
    p.px(d - 5, side * (w + reach), C[6]);
  });
  // 最前端:一顆張著大口的頭,上下兩排獠牙
  const hx = L - HEAD, gape = 9 + 2.5 * Math.sin(ph * TAU * 2);
  p.ellipse(hx + 6, 0, 24, W * 1.22, C[3]);
  p.ellipse(hx + 4, -1, 20, W * 1.02, C[4]);
  p.ellipse(hx + 2, -3, 14, W * 0.62, C[5]);
  p.ellipse(hx + 15, 1, 12, gape, C[0]);
  p.ellipse(hx + 13, 1, 7, gape * 0.6, C[1]);
  for (let k = 0; k < 6; k++) {
    const u = k / 5, tx = hx + 6 + u * 17, edge = gape * Math.sqrt(Math.max(0, 1 - ((tx - hx - 15) / 12) ** 2));
    p.line(tx, 1 - edge, tx + 0.6, 1 - edge + 3.2, WHITE); p.line(tx + 1.5, 1 + edge, tx + 1, 1 + edge - 3.2, C[7]);
  }
  // 眼睛:頭頂一對發紅的小眼
  for (const [ex, ey] of [[hx - 4, -W * 0.62], [hx + 5, -W * 0.84]]) {
    p.rect(ex, ey, 3, 2, WHITE); p.px(ex + 2, ey, 0xff3a30f0); p.px(ex + 2, ey + 1, 0xff3a30f0);
    p.line(ex - 1, ey - 2, ex + 3, ey - 1, C[1]);
  }
  p.glow(hx + 12, 0, W * 2.2, C[5], 0.4);
  // 起點:從漩渦裡湧出來的一團
  p.circle(0, 0, W * 0.62 + Math.sin(ph * TAU * 2) * 1.2, C[4]);
  p.circle(0, 0, W * 0.4, C[6]);
  p.glow(0, 0, W * 1.6, C[5], 0.45);
  // 沿途甩出去的光點
  cycle(t, D, 34, S * 3 + 4, D, (age, life, r) => {
    const q = age / life, x = r.range(20, L - 40) + q * 34, y = r.sign() * (W * 1.2 + 2 + q * r.range(4, 12));
    mote(p, x, y, 70, y * 1.1, r.chance(0.5) ? C[6] : C[5], 0.7, 1 - q, 0.25);
  });
}
