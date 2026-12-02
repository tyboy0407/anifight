// Anifight 自己寫的 pixelfx 特效:芙莉蓮的魔法陣(循環)。
// front 模式:立在法杖前面、正對著前方的小魔法陣,從側面看是一個瘦瘦的橢圓;兩圈符文反方向轉。對齊點在中心。
// sky 模式:展開在天上的巨大元素魔法陣,從下面斜斜往上看是一個扁扁的橢圓;外圈符文慢慢轉,
//   四個方位各有一顆元素的光(火、水、雷、風),中間一顆轉動的四芒星。對齊點在中心。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, wrap, TAU, WHITE, hex } from "../../core/index.js";

const D = 1.2;

export const meta = {
  name: "Spell circle",
  desc: "A casting circle of pale light: rune rings counter-rotating round a star. Front mode stands upright, seen edge-on; sky mode is a vast flat disc carrying four elemental lights.",
  tags: ["magic", "circle", "rune", "cast", "loop"],
  size: [280, 110],
  origin: [140, 55],
  duration: D,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { palette: ["#141a3c", "#2a3a80", "#4c70c8", "#8cb8f4", "#cfe6ff", "#ffffff"], mode: "front", seed: 3 },
};

const ELEMENTS = [hex("#ff8a3c"), hex("#4cb4ff"), hex("#ffe65a"), hex("#7cf0a0")];

// 橢圓上的一圈:rx、ry 是兩個半徑,畫成一顆顆點(dash 是每幾度一段、亮幾成)
function hoop(p, rx, ry, c, steps, phase, duty) {
  for (let i = 0; i < steps; i++) {
    const u = wrap(i / steps * 12 + phase, 1);
    if (u > duty) continue;
    const a = (i / steps) * TAU;
    p.px(Math.cos(a) * rx, Math.sin(a) * ry, c);
  }
}

export function draw(p, time, o) {
  const t = wrap(time, D), ph = t / D, C = fit(o.palette, 6);
  if (o.mode === "sky") {
    const RX = 124, RY = 30;
    p.glow(0, 0, 70, C[2], 0.28 + 0.06 * Math.sin(ph * TAU));
    // 盤面:一層很淡的光,越靠邊越稀
    p.shade(-RX, -RY, RX, RY, (x, y) => {
      const q = (x * x) / (RX * RX) + (y * y) / (RY * RY);
      if (q > 1) return 0;
      const b = ((Math.floor(x) & 1) ^ (Math.floor(y) & 1));
      return q < 0.5 ? (b && ((Math.floor(x) >> 1) & 1) ? C[1] : 0) : 0;
    });
    // 外圈兩道、中圈一道;符文是外圈上轉動的短段
    hoop(p, RX, RY, C[4], 720, 0, 1);
    hoop(p, RX - 3, RY - 1.2, C[3], 700, 0, 1);
    hoop(p, RX - 9, RY - 3, C[5], 600, ph, 0.5);
    hoop(p, RX * 0.62, RY * 0.62, C[3], 420, -ph, 0.62);
    hoop(p, RX * 0.3, RY * 0.3, C[4], 240, 0, 1);
    // 中間的四芒星:轉 90 度剛好循環
    const a0 = ph * (TAU / 4);
    const star = [];
    for (let i = 0; i < 8; i++) {
      const a = a0 + (i * TAU) / 8, r = i % 2 ? 0.2 : 0.6;
      star.push([Math.cos(a) * RX * r, Math.sin(a) * RY * r]);
    }
    for (let i = 0; i < 8; i++) p.line(star[i][0], star[i][1], star[(i + 1) % 8][0], star[(i + 1) % 8][1], C[4]);
    // 四個方位的元素:跟著盤面慢慢轉(一個循環轉 90 度,四顆交換位置,所以顏色照著轉過去的方位取)
    for (let i = 0; i < 4; i++) {
      const a = a0 + (i * TAU) / 4 + TAU / 8, x = Math.cos(a) * RX * 0.8, y = Math.sin(a) * RY * 0.8;
      const c = ELEMENTS[i];
      p.glow(x, y, 15, c, 0.75);
      p.ellipse(x, y, 6, 3, c, 1);
      p.ellipse(x, y, 3, 1.5, WHITE, 1);
      // 連到中心的一道光
      p.line(x * 0.36, y * 0.36, x * 0.8, y * 0.8, c, 0.8);
    }
    p.ellipse(0, 0, 7, 2.4, WHITE, 1);
    return;
  }
  // front:正對前方的小魔法陣,側面看是直立的瘦橢圓
  const RX = 6, RY = 19;
  p.glow(0, 0, 24, C[2], 0.5 + 0.1 * Math.sin(ph * TAU * 2));
  hoop(p, RX, RY, C[5], 150, 0, 1);
  hoop(p, RX - 1.6, RY - 3, C[4], 120, ph, 0.55);
  hoop(p, RX * 0.42, RY * 0.5, C[3], 70, -ph, 0.6);
  // 六芒星壓扁:兩個三角形
  const a0 = ph * (TAU / 3);
  for (let k = 0; k < 2; k++) {
    const pts = [];
    for (let i = 0; i < 3; i++) {
      const a = a0 + k * (TAU / 6) + (i * TAU) / 3;
      pts.push([Math.cos(a) * (RX - 2.2), Math.sin(a) * (RY - 4)]);
    }
    for (let i = 0; i < 3; i++) p.line(pts[i][0], pts[i][1], pts[(i + 1) % 3][0], pts[(i + 1) % 3][1], C[4]);
  }
  p.ellipse(0, 0, 1.6, 3, WHITE, 1);
}
