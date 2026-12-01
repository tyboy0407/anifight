// Anifight 自己寫的 pixelfx 生物:夏油傑的蜈蚣型咒靈。一節一節的暗紅甲殼、琥珀色的腳、兩支大顎,側面朝右。
// 用 pixelfx(https://github.com/patch-gg/pixelfx,MIT)的繪圖工具寫成,由 tools/import_pixelfx.py 算圖。
import { fit, hex, wrap, clamp, smooth, TAU } from "../../core/index.js";
import { Grid, curve } from "../critters/_lib.js";

export const meta = {
  name: "Curse centipede",
  desc: "A cursed centipede crawls in place, armoured plates rippling, amber legs stepping in pairs; in bite mode its front rears up, lunges and snaps its jaws.",
  tags: ["critter", "centipede", "insect", "curse", "summon", "loop"],
  size: [112, 60],
  origin: [50, 52],
  duration: 0.6,
  loop: true,
  fps: 12,
  bg: "ground",
  options: {
    palette: ["#1a0810", "#3a0f1c", "#6a1a28", "#a02c36", "#cc4a48", "#ec8068", "#ffd0a8"],
    legs: ["#5a2a10", "#b8621c", "#f0a03c", "#ffd98a"],
    eye: ["#ffe45a", "#fff6c8"],
    mode: "crawl",
    seed: 1,
  },
};

const D = meta.duration, BITE = 0.5, GRID = new Grid(-50, -50, 108, 56);
const N = 12, STEP = 5.4;   // 幾節、每一節多長

// 這一刻的姿勢:rear 前半身抬多高、reach 頭往前伸多少、jaw 大顎張多開、crawl 身體的波動走到哪裡
function pose(time, mode) {
  if (mode !== "bite") return { rear: 0, reach: 0, jaw: 0.45 + 0.25 * Math.sin((time / D) * TAU * 2), crawl: wrap(time, D) / D, dip: 0 };
  const t = clamp(time, 0, BITE);
  return {
    rear: curve(t, [[0, 0], [0.16, 1], [0.24, 0.55], [0.34, 0.15], [BITE, 0]]),
    reach: curve(t, [[0, 0], [0.16, -3], [0.25, 9], [0.36, 4], [BITE, 0]]),
    jaw: curve(t, [[0, 0.5], [0.16, 1], [0.22, 1], [0.27, 0], [0.4, 0.3], [BITE, 0.45]]),
    crawl: 0.15, dip: curve(t, [[0, 0], [0.2, 0], [0.27, 5], [0.38, 1], [BITE, 0]]),
  };
}

// 第 i 節的中心(0 是尾巴,N - 1 最靠近頭)
function joint(i, S) {
  const u = i / (N - 1), front = smooth(0.45, 1, u);
  return [
    -30 + i * STEP + S.reach * front,
    -7 + Math.sin((S.crawl + i * 0.16) * TAU) * 1.3 * (1 - front * S.rear) - S.rear * 17 * front * front + S.dip * front * front,
  ];
}

function centipede(g, C, L, E, S) {
  g.clear();
  const SHELL = C[3], DARK = C[2], pts = [];
  for (let i = 0; i < N; i++) pts.push(joint(i, S));
  // 腳:每一節一對,前後交錯著踩;抬起來的那幾節腳懸在半空往前抓
  const legs = (near) => {
    for (let i = 1; i < N; i++) {
      const [x, y] = pts[i], lift = S.rear * smooth(0.45, 1, i / (N - 1));
      const sw = Math.sin((S.crawl * 2 + i * 0.5 + (near ? 0 : 0.5)) * TAU), up = Math.max(0, Math.cos((S.crawl * 2 + i * 0.5 + (near ? 0 : 0.5)) * TAU));
      const fx = x + sw * 2.6 + (near ? 0 : 1.5) + lift * 3, fy = lift > 0.25 ? y + 6 - lift * 2 : -up * 1.6;
      const kx = x + sw * 1.2 + (near ? -1 : 1), ky = y + 2.5 + (near ? 1 : 0);
      g.line(x, y + 1, kx, ky, near ? L[1] : L[0]);
      g.line(kx, ky, fx, fy, near ? L[2] : L[0]);
      if (near) g.set(fx, fy, L[3]);
    }
  };
  legs(false);
  // 尾巴的兩根長刺
  const [tx, ty] = pts[0];
  g.line(tx - 1, ty - 1, tx - 8, ty - 5 + Math.sin(S.crawl * TAU) * 1.5, L[2]);
  g.line(tx - 1, ty + 1, tx - 8, ty + 3 - Math.sin(S.crawl * TAU) * 1.5, L[1]);
  // 甲殼:從尾巴往頭一節蓋一節,越往前越粗
  for (let i = 0; i < N; i++) {
    const [x, y] = pts[i], r = 2.5 + 1.1 * Math.sin(Math.PI * Math.min(1, (i + 1.5) / N));
    g.ellipse(x, y, 3.3, r, i % 2 ? SHELL : DARK);
  }
  legs(true);
  // 頭:比身體大一圈
  const [nx, ny] = pts[N - 1], hx = nx + 5.5, hy = ny - 0.5 - S.rear * 1.5;
  g.ellipse(hx, hy, 4.8, 4.2, C[4]);
  // 受光:每一節的頂端最亮,腹側轉暗
  g.recolor((x, y, c) => {
    if (c !== SHELL && c !== DARK && c !== C[4]) return c;
    if (!g.get(x, y - 1)) return c === DARK ? C[4] : C[5];
    if (!g.get(x, y - 2) && c !== DARK) return C[4];
    if (!g.get(x, y + 1)) return C[1];
    return c;
  });
  // 大顎:張開時上下分開,咬下去合成一線
  const open = 1 + S.jaw * 3.4;
  g.tube([[hx + 3, hy - 1], [hx + 7, hy - open], [hx + 10, hy - open + 1.6]], (u) => 1.3 - 0.7 * u, L[3]);
  g.tube([[hx + 3, hy + 2], [hx + 7, hy + 1 + open], [hx + 10, hy + open - 0.4]], (u) => 1.3 - 0.7 * u, L[2]);
  // 觸角:往前探,跟著身體的波動擺
  const sway = Math.sin(S.crawl * TAU * 2) * 1.6;
  g.line(hx + 1, hy - 4, hx + 7, hy - 9 + sway, L[2]);
  g.line(hx + 7, hy - 9 + sway, hx + 11, hy - 8 + sway * 1.5, L[1]);
  g.line(hx - 1, hy - 4, hx + 3, hy - 11 - sway, L[1]);
  // 咒靈的眼睛:一大兩小,發著黃光
  g.set(hx + 1, hy - 1, E[0]); g.set(hx + 2, hy - 1, E[1]); g.set(hx + 1, hy, E[0]); g.set(hx + 2, hy, hex("#2a0808"));
  g.set(hx - 2, hy - 2, E[0]); g.set(hx - 1, hy + 2, E[0]);
  g.outline((x, y, ox, oy) => (oy < 0 ? C[1] : C[0]));
}

export function draw(p, time, o) {
  const U = (c) => c >>> 0;  // Grid 裡存的顏色是無號整數,比對前先轉成一樣的
  const C = fit(o.palette, 7).map(U), L = fit(o.legs, 4).map(U), E = fit(o.eye, 2).map(U), g = GRID, S = pose(time, o.mode);
  centipede(g, C, L, E, S);
  g.draw(p, 1, 0, 0);
  // 眼睛的一點光
  const [nx, ny] = joint(N - 1, S);
  p.glow(nx + 6, ny - 1 - S.rear * 1.5, 4, E[0], 0.12);
}
