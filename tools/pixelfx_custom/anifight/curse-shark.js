// Anifight 自己寫的 pixelfx 特效:夏油傑的鯊魚型咒靈。地上一攤黑水(pool 模式,循環),
// 鯊魚從水裡直直躍起、張嘴咬合、再沉回去(leap 模式,一次性)。原點在水面正中央。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, hex, wrap, clamp, smooth, seg, ease, rng, TAU, WHITE } from "../../core/index.js";
import { Grid, curve, toss } from "../critters/_lib.js";

export const meta = {
  name: "Curse shark",
  desc: "A pool of black water on the floor; in leap mode a cursed shark bursts straight up out of it, jaws wide, snaps them shut and sinks back in a crown of spray.",
  tags: ["critter", "shark", "water", "curse", "summon", "bite"],
  size: [112, 112],
  origin: [56, 98],
  duration: 0.8,
  loop: true,
  fps: 20,
  bg: "ground",
  options: {
    palette: ["#0a1020", "#16233f", "#27406a", "#3f6494", "#6c94c0", "#a8c8e4", "#e6f2fb"],
    water: ["#060a18", "#0f1a36", "#1c3260", "#3a66a8", "#8fc0f0", "#e4f4ff"],
    mouth: ["#3a0610", "#8a1420", "#d83a3a"],
    mode: "leap",
    seed: 2,
  },
};

const D = meta.duration, POOL_D = 0.8, GRID = new Grid(-40, -84, 80, 90);
const RED = hex("#f0303a") >>> 0;
const BITE = 0.34;   // 躍起後幾秒咬合(遊戲裡在這一刻判定)

// 地上的那攤水:扁扁的橢圓,一圈圈水紋往外擴
function pool(p, W, ph, size, stir) {
  const rx = 26 * size, ry = 4.6 * size;
  if (rx < 2) return;
  p.ellipse(0, 0.5, rx, ry, W[0]);
  p.ellipse(0, 0, rx - 2, ry - 1.2, W[1]);
  p.ellipse(-2, -0.6, rx * 0.62, ry * 0.5, W[2]);
  for (let k = 0; k < 3; k++) {
    const u = wrap(ph + k / 3, 1), r = (5 + u * 19) * size;
    for (let a = 0; a < TAU; a += 0.09) {
      if (Math.sin(a * 3 + k) < -0.2) continue;
      p.dot(Math.cos(a) * r, Math.sin(a) * r * 0.17 + 0.2, u < 0.5 ? W[4] : W[3], (1 - u) * (0.6 + stir * 0.4));
    }
  }
  p.dot(-9 * size, -1.6, W[5], 0.9); p.dot(-8 * size, -1.6, W[5], 0.6);
  p.glow(0, -2, 22 * size, W[3], 0.1 + stir * 0.14);
}

// 鯊魚:頭朝上,背在左、白肚在右。rise 是露出水面多高,jaw 是嘴張多開(0 到 1)
function shark(g, C, M, rise, jaw, lean) {
  g.clear();
  const BACK = C[2], BELLY = C[5], top = -rise;
  // 脊線:從水面下一路到鼻尖,稍微往前(右)彎
  const spine = [];
  for (let i = 0; i <= 10; i++) {
    const u = i / 10;
    spine.push([lean * u * u * 8 - 2, 8 + (top - 8) * u]);
  }
  const girth = (u) => (u > 0.8 ? 11 * (1 - (u - 0.8) * 3.7) : 3.4 + 7.6 * Math.sin(Math.PI * Math.min(0.5, 0.12 + u * 0.6)));
  // 背鰭(左)與胸鰭(右)
  if (rise > 30) {
    const [fx, fy] = spine[5];
    g.poly([[fx - 6, fy - 5], [fx - 19, fy + 6], [fx - 7, fy + 9]], C[1]);
    g.poly([[fx + 6, fy + 3], [fx + 18, fy + 14], [fx + 7, fy + 11]], C[3]);
  }
  g.tube(spine, girth, BACK);
  // 白肚:脊線右邊那一半
  g.recolor((x, y, c) => {
    if (c !== BACK) return c;
    const u = clamp((8 - y) / (8 - top || 1));
    return x > lean * u * u * 8 - 2 + 2.5 ? BELLY : c;
  });
  // 受光:背的左緣亮、肚子靠外側暗一階
  g.recolor((x, y, c) => {
    if (c === BACK) return !g.get(x - 1, y) ? C[4] : !g.get(x - 2, y) ? C[3] : c;
    if (c === BELLY) return !g.get(x + 1, y) || !g.get(x + 2, y) ? C[4] : c;
    return c;
  });
  // 嘴:開在吻部下方(右側)。嘴角 K、上顎沿著吻部到 A、下顎繞著嘴角往右下張開到 B
  if (rise > 16) {
    const [kx0, ky0] = spine[7], K = [kx0 + 1.5, ky0 - 1], [tx, ty] = spine[10], A = [tx + 3.5, ty + 3];
    const th = 0.18 + jaw * 0.95, dx = A[0] - K[0], dy = A[1] - K[1];
    const B = [K[0] + (dx * Math.cos(th) - dy * Math.sin(th)) * 0.92, K[1] + (dx * Math.sin(th) + dy * Math.cos(th)) * 0.92];
    // 下顎:白色的一片,從嘴角伸出去
    g.poly([K, B, [B[0] + 1.5, B[1] + 4.5], [K[0] + 3, K[1] + 7], [K[0] - 1, K[1] + 4]], BELLY);
    g.line(B[0] + 1.5, B[1] + 4.5, K[0] + 3, K[1] + 7, C[4]);
    // 口腔:越裡面越暗,張大時看得到喉嚨的紅
    g.poly([K, A, B], M[0]);
    g.poly([[K[0] + 1.5, K[1] - 1], [A[0] - 0.5, A[1] + 2.5], [B[0] - 1, B[1] - 0.5]], M[1]);
    if (jaw > 0.45) g.ellipse((K[0] * 2 + A[0] + B[0]) / 4, (K[1] * 2 + A[1] + B[1]) / 4, 1.8, 1.8, M[2]);
    // 上下兩排尖牙,沿著顎的邊緣交錯
    for (let k = 1; k <= 5; k++) {
      const u = k / 5.5;
      g.set(K[0] + dx * u + 0.8, K[1] + dy * u + 0.6, WHITE);
      if (k % 2) g.set(K[0] + dx * u + 1.6, K[1] + dy * u + 1.4, C[6]);
      g.set(K[0] + (B[0] - K[0]) * u - 0.2, K[1] + (B[1] - K[1]) * u - 0.8, WHITE);
    }
  }
  // 鰓裂
  if (rise > 36) {
    const [gx, gy] = spine[6];
    for (let k = 0; k < 3; k++) g.line(gx - 7 + k * 2.4, gy + 2 + k * 1.5, gx - 4.5 + k * 2.4, gy + 6 + k * 1.5, C[1]);
  }
  // 咒靈的眼睛:背側一顆大的白眼配紅瞳孔,旁邊再兩顆小的
  if (rise > 20) {
    const [ex, ey] = spine[8];
    g.ellipse(ex - 3.5, ey - 1, 2.4, 2.4, C[0]);
    g.set(ex - 4, ey - 2, WHITE); g.set(ex - 3, ey - 2, WHITE); g.set(ex - 4, ey - 1, WHITE); g.set(ex - 3, ey - 1, RED);
    g.set(ex - 6, ey + 5, RED); g.set(ex - 2, ey + 6, RED);
  }
  // 水面以下的部分看不到
  g.recolor((x, y, c) => (y > 0 ? 0 : c));
  g.outline((x, y, ox, oy) => (y > 0 ? 0 : ox > 0 ? C[1] : C[0]));
}

export function draw(p, time, o) {
  const U = (c) => c >>> 0;  // Grid 裡存的顏色是無號整數,比對前先轉成一樣的
  const C = fit(o.palette, 7).map(U), W = fit(o.water, 6).map(U), M = fit(o.mouth, 3).map(U);
  if (o.mode === "pool") {
    pool(p, W, wrap(time, POOL_D) / POOL_D, 1, 0);
    return;
  }
  const t = clamp(time, 0, D);
  // 水面先鼓起來,鯊魚衝出水面、在最高點咬合,再沉回去
  const rise = curve(t, [[0, 0], [0.08, 6], [0.26, 74], [BITE + 0.04, 76], [0.56, 30], [0.68, 0], [D, 0]]);
  const jaw = curve(t, [[0, 0.2], [0.14, 0.9], [BITE - 0.04, 1], [BITE + 0.01, 0], [0.5, 0.1], [D, 0]]);
  const fade = 1 - seg(t, 0.66, D - 0.02);
  if (fade <= 0) return;
  pool(p, W, wrap(t * 2.2, 1), 0.75 + 0.25 * smooth(0, 0.1, t), 1);
  // 破水而出與落回去時濺起的水花:一圈往外拋的水珠(畫在鯊魚後面)
  for (const [t0, n, power] of [[0.07, 26, 1], [0.6, 18, 0.7]]) {
    const age = t - t0;
    if (age < 0 || age > 0.46) continue;
    for (let i = 0; i < n; i++) {
      const r = rng(o.seed, i, t0 * 100), a = -Math.PI / 2 + r.range(-1.3, 1.3), sp = r.range(80, 210) * power;
      const b = toss(r.range(-12, 12), -1, Math.cos(a) * sp * 0.6, Math.sin(a) * sp, age, 620, 0);
      if (b.landed) continue;
      p.px(b.x, b.y, r.chance(0.35) ? W[5] : W[4]);
      p.px(b.x - b.vx * 0.012, b.y - b.vy * 0.012, W[3]);
    }
    // 水面炸開的一圈白沫:先是一道實心的白線,再散成兩段
    const spread = 8 + age * 90;
    if (age < 0.1) p.ellipse(0, -1, spread, 1.6, W[5]);
    else if (age < 0.3) {
      p.line(-spread, -1, -spread * 0.45, -1, W[4]);
      p.line(spread * 0.45, -1, spread, -1, W[4]);
    }
  }
  if (rise > 3) {
    shark(GRID, C, M, rise, jaw, smooth(0.1, 0.3, t));
    GRID.draw(p, 1, 0, 0);
  }
  // 咬合的那一瞬間:一道白光
  if (t > BITE && t < BITE + 0.07) {
    const k = 1 - (t - BITE) / 0.07;
    p.glow(4, -rise + 6, 16, WHITE, 0.7 * k);
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * TAU + 0.3;
      p.line(4 + Math.cos(a) * 5, -rise + 6 + Math.sin(a) * 5, 4 + Math.cos(a) * (9 + 7 * k), -rise + 6 + Math.sin(a) * (9 + 7 * k), WHITE, k);
    }
  }
  p.glow(0, -rise * 0.5, 30, C[3], 0.12 * fade);
}
