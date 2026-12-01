// Anifight 自己寫的 pixelfx 生物:夏油傑(青年)的蠕蟲型咒靈。一條粗大的肉色蠕蟲從地面竄出來,
// 往右上方撲過去、張開一圈牙的圓嘴咬下去,再縮回地裡。一次性;原點在竄出來的那一點(地面)。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, hex, clamp } from "../../core/index.js";
import { Grid, curve, toss } from "../critters/_lib.js";

const D = 0.62;
const BITE = 0.16;   // 竄出來之後幾秒咬下去(遊戲裡在這一刻判定)

export const meta = {
  name: "Curse worm",
  desc: "A fat cursed worm bursts out of the ground, arcs up and forward, opens a round mouth ringed with teeth, snaps down and slides back into the hole in a spray of dirt.",
  tags: ["critter", "worm", "curse", "summon", "ground", "bite"],
  size: [128, 112],
  origin: [38, 102],
  duration: D,
  loop: false,
  fps: 20,
  bg: "ground",
  options: {
    palette: ["#2a0c18", "#5a1c2c", "#8e3846", "#c06468", "#e69a94", "#ffd2c4"],
    mouth: ["#1a0408", "#5a0c16", "#b02030"],
    dirt: ["#2c1c12", "#5a3c24", "#8a6238"],
    seed: 4,
  },
};

const GRID = new Grid(-38, -102, 128, 112), N = 13;

function bez(s, a, k, b) {
  const m = 1 - s;
  return [m * m * a[0] + 2 * m * s * k[0] + s * s * b[0], m * m * a[1] + 2 * m * s * k[1] + s * s * b[1]];
}

export function draw(p, time, o) {
  const U = (c) => c >>> 0;
  const C = fit(o.palette, 6).map(U), M = fit(o.mouth, 3).map(U), T = fit(o.dirt, 3), g = GRID;
  const t = clamp(time, 0, D);
  if (t >= D - 0.005) return;
  const ext = curve(t, [[0, 0.08], [0.13, 1], [0.3, 1], [0.48, 0.5], [D, 0]]);
  const open = curve(t, [[0, 0.35], [0.1, 1], [BITE, 1], [BITE + 0.05, 0], [0.4, 0.25], [D, 0.2]]);
  const dip = curve(t, [[0, 0], [0.13, 0], [BITE + 0.05, 13], [0.36, 9], [D, 0]]);
  // 地上的洞:一圈翻起來的土
  const hole = curve(t, [[0, 0.4], [0.08, 1], [0.5, 1], [D, 0.2]]);
  p.ellipse(0, 2, 13 * hole, 3 * hole, T[0]);
  p.ellipse(-1, 1, 9 * hole, 2 * hole, T[1]);
  // 噴起來的土塊
  for (let i = 0; i < 9; i++) {
    const a = -Math.PI / 2 + (i - 4) * 0.27, v = 95 + ((i * 37) % 50);
    const b = toss(0, 0, Math.cos(a) * v, Math.sin(a) * v, t - (i % 3) * 0.015, 520, 2);
    if (t < (i % 3) * 0.015 || (b.landed && t > b.at + 0.08)) continue;
    p.rect(b.x - 1, b.y - 1, i % 2 ? 2 : 3, 2, T[i % 3]);
  }
  if (ext < 0.06) return;
  // 身體:從洞口往右上拱出去的一條弧線,一節一節的
  const base = [0, 4], head = [66 * ext, -52 * ext + dip], knee = [6 * ext, -66 * ext];
  g.clear();
  const SKIN = C[3], RING = C[2];
  let last = base, dir = [1, 0];
  for (let i = 0; i < N; i++) {
    const s = i / (N - 1), q = bez(s, base, knee, head);
    g.ellipse(q[0], q[1], 8.6 - 1.2 * s, 8.6 - 1.2 * s, i % 2 ? RING : SKIN);
    if (i > 0) dir = [q[0] - last[0], q[1] - last[1]];
    last = q;
  }
  const dl = Math.hypot(dir[0], dir[1]) || 1, dx = dir[0] / dl, dy = dir[1] / dl;
  // 頭:比身體大一圈
  const hx = head[0] + dx * 3, hy = head[1] + dy * 3;
  g.ellipse(hx, hy, 10, 10, SKIN);
  // 受光:上緣亮,下緣暗
  g.recolor((x, y, c) => {
    if (c !== SKIN && c !== RING) return c;
    if (!g.get(x, y - 1)) return c === RING ? C[3] : C[5];
    if (!g.get(x, y - 2)) return c === RING ? C[3] : C[4];
    if (!g.get(x, y + 1) || !g.get(x, y + 2)) return C[1];
    return c;
  });
  // 圓嘴:朝著前進的方向,張開時看得到一圈牙和喉嚨
  const mx = hx + dx * 5, my = hy + dy * 5, r = 2.6 + open * 6.2;
  g.ellipse(mx, my, r, r, M[1]);
  g.ellipse(mx + dx, my + dy, r * 0.55, r * 0.55, M[0]);
  if (open > 0.15) {
    g.ellipse(mx + dx * 1.5, my + dy * 1.5, r * 0.25, r * 0.25, M[2]);
    for (let k = 0; k < 8; k++) {
      const a = (k / 8) * Math.PI * 2 + 0.3;
      g.set(mx + Math.cos(a) * (r - 0.6), my + Math.sin(a) * (r - 0.6), hex("#fff4e0") >>> 0);
    }
  } else {
    g.line(mx - dy * 4, my + dx * 4, mx + dy * 4, my - dx * 4, hex("#fff4e0") >>> 0);
  }
  g.outline((x, y, ox, oy) => (oy < 0 ? C[1] : C[0]));
  g.draw(p, 1, 0, 0);
  // 咬下去那一刻嘴邊的一閃
  if (t > BITE && t < BITE + 0.1) p.glow(mx, my, 12, hex("#ffe0d0"), 0.5 * (1 - (t - BITE) / 0.1));
}
