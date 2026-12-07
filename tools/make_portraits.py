"""用程式畫出每個角色的點陣半身立繪,輸出到 assets/characters/<id>/portrait.png。

選角畫面的角色資訊視窗左邊會放這張圖(80×96 像素、透明背景,遊戲裡放大 4 倍顯示)。
畫法:每個角色由幾個「部件」疊起來(後髮 → 身體 → 頭 → 前髮 → 配件),
每個部件貼上去時自動描一圈深色的邊;每塊顏色只有三階(底色、暗部、亮部),光從左上方來。

在專案資料夾執行(需要 numpy 與 Pillow):

    python tools/make_portraits.py              # 全部重畫
    python tools/make_portraits.py naruto gojo  # 只重畫這幾個

每次執行都會另外輸出一張總覽圖 build/portraits_contact.png(全部角色放大 4 倍排在一起),方便檢查。
身上的顏色照 tools/generate_placeholder_sprites.gd 裡 STYLES 的設定,和對戰中的小人一致。
想換成自己畫的立繪:用同名的圖檔蓋掉即可(之後不要再對那個角色執行這支工具)。
"""

from __future__ import annotations

import pathlib
import sys
from typing import NamedTuple

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "assets" / "characters"
CONTACT = ROOT / "build" / "portraits_contact.png"

W, H = 80, 96
DROP = 2  # 畫完整張往下挪幾像素:頭頂的尖刺才不會貼著上緣(底下被切掉的本來就是畫面外的胸口)
OUTLINE = (18, 15, 23)
PANEL = (40, 46, 70)  # 角色資訊視窗的底色,總覽圖用它當背景


# ---------------------------------------------------------------- 顏色

class Mat(NamedTuple):
    """一種材質的三階顏色:底色、暗部、亮部。"""
    b: tuple
    d: tuple
    l: tuple


SHADE: dict[tuple, tuple] = {}  # 被影子蓋到時要換成哪個顏色(亮部→底色、底色→暗部)


def c01(r: float, g: float, b: float) -> tuple:
    """把 Godot 的 Color(0..1) 換成 0..255。"""
    return (round(r * 255), round(g * 255), round(b * 255))


def mix(a, b, t: float) -> tuple:
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def mat(color, dark=None, light=None) -> Mat:
    """由底色算出暗部與亮部。接近白色的(白髮、白衣)底色壓暗一點、暗部偏藍灰,亮部才留得出來;
    很暗的顏色亮部要拉開一點才看得出來。"""
    lum = 0.3 * color[0] + 0.59 * color[1] + 0.11 * color[2]
    base = color
    if lum > 215 and max(color) - min(color) < 30:
        base = mix(color, (214, 220, 240), 0.22)
        d = (round(color[0] * 0.70), round(color[1] * 0.74), round(color[2] * 0.86))
        l = mix(color, (255, 255, 255), 0.8)
    elif lum < 70:
        d = mix(color, OUTLINE, 0.45)
        l = mix(color, (150, 160, 215), 0.3)
    else:
        d = mix(tuple(round(v * 0.72) for v in color), (40, 24, 70), 0.14)
        l = mix(color, (255, 250, 235), 0.4)
    m = Mat(base, dark or d, light or l)
    SHADE[m.l] = m.b
    SHADE[m.b] = m.d
    return m


SKIN = mat(c01(0.97, 0.84, 0.74), dark=(222, 166, 146), light=(255, 234, 216))
LASH = (34, 26, 38)
WHITE = (255, 255, 255)
SCLERA = (212, 218, 236)
LIP = (124, 52, 58)
SHADE[WHITE] = SCLERA
STEEL = mat((188, 196, 212))
GOLD = mat((235, 190, 70))
BLACK = mat((30, 30, 40))


# ---------------------------------------------------------------- 形狀(都是 80×96 的布林遮罩)

def _mask(draw_fn) -> np.ndarray:
    im = Image.new("1", (W, H), 0)
    draw_fn(ImageDraw.Draw(im))
    return np.array(im, dtype=bool)


def poly(*pts) -> np.ndarray:
    return _mask(lambda d: d.polygon(list(pts), fill=1))


def box(x0, y0, x1, y1) -> np.ndarray:
    return _mask(lambda d: d.rectangle((x0, y0, x1, y1), fill=1))


def oval(x0, y0, x1, y1) -> np.ndarray:
    return _mask(lambda d: d.ellipse((x0, y0, x1, y1), fill=1))


def line(*pts) -> np.ndarray:
    return _mask(lambda d: d.line(list(pts), fill=1, width=1))


def flip(mask: np.ndarray) -> np.ndarray:
    return mask[:, ::-1]


def both(mask: np.ndarray) -> np.ndarray:
    """左右對稱:把遮罩和它的鏡像合在一起。"""
    return mask | mask[:, ::-1]


def shift(mask: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """整塊遮罩往 (dx, dy) 移;移出畫面底下的部分當作還在(半身像被下緣切掉,不是真的到那裡為止)。"""
    pad = 12
    ext = np.zeros((H + pad * 2, W + pad * 2), dtype=bool)
    ext[pad:pad + H, pad:pad + W] = mask
    ext[pad + H:, pad:pad + W] = mask[-1]
    return ext[pad - dy:pad - dy + H, pad - dx:pad - dx + W]


# ---------------------------------------------------------------- 部件與畫布

class Part:
    """一個部件:一張透明的圖,畫好後整塊貼到畫布上。"""

    def __init__(self) -> None:
        self.a = np.zeros((H, W, 4), dtype=np.uint8)

    def mask(self) -> np.ndarray:
        return self.a[..., 3] > 0

    def flat(self, mask: np.ndarray, color, inside: bool = False) -> "Part":
        """塗單一顏色。inside=True 時只塗在這個部件已經有顏色的地方(畫暗部、花紋用)。"""
        if inside:
            mask = mask & self.mask()
        self.a[mask] = (*color, 255)
        return self

    def solid(self, mask: np.ndarray, m: Mat, sh: int = 2, hi: int = 1) -> "Part":
        """塗一塊有立體感的顏色:右下緣 sh 像素是暗部,左上緣 hi 像素是亮部。"""
        self.a[mask] = (*m.b, 255)
        shadow = np.zeros_like(mask)
        for k in range(1, sh + 1):
            shadow |= mask & ~shift(mask, -k, -k)
        light = np.zeros_like(mask)
        for k in range(1, hi + 1):
            light |= mask & ~shift(mask, k, k)
        self.a[light & ~shadow] = (*m.l, 255)
        self.a[shadow] = (*m.d, 255)
        return self

    def locks(self, m: Mat, *masks, sh: int = 2, hi: int = 1) -> "Part":
        """一綹一綹疊上去的頭髮:每綹各自有亮暗,疊起來才分得出層次。"""
        for one in masks:
            self.solid(one, m, sh, hi)
        return self

    def px(self, x: int, y: int, color, mirror: bool = False) -> "Part":
        self.a[y, x] = (*color, 255)
        if mirror:
            self.a[y, W - 1 - x] = (*color, 255)
        return self

    def stamp(self, x: int, y: int, rows, pal: dict) -> "Part":
        """照字元圖案一格一格畫;'_' 是不畫。"""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != "_" and 0 <= x + i < W and 0 <= y + j < H:
                    self.a[y + j, x + i] = (*pal[ch], 255)
        return self


class Canvas:
    def __init__(self) -> None:
        self.a = np.zeros((H, W, 4), dtype=np.uint8)

    def put(self, part: Part, outline=OUTLINE, cast=None) -> None:
        """把部件貼上來,外圍描一圈邊。cast=(dx, dy) 會先在底下的東西上投一道影子。"""
        m = part.mask()
        if cast:
            self.shadow(shift(m, -cast[0], -cast[1]) & ~m)
        if outline is not None:
            ring = (shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)) & ~m
            self.a[ring] = (*outline, 255)
        self.a[m] = part.a[m]

    def shadow(self, mask: np.ndarray) -> None:
        ys, xs = np.nonzero(mask & (self.a[..., 3] > 0))
        for y, x in zip(ys, xs):
            dark = SHADE.get(tuple(int(v) for v in self.a[y, x, :3]))
            if dark:
                self.a[y, x, :3] = dark

    def image(self) -> Image.Image:
        return Image.fromarray(self.a, "RGBA")


# ---------------------------------------------------------------- 共用:身體

def torso(sx: int = 6, top: int = 58) -> np.ndarray:
    """肩膀到胸口的輪廓。sx 是肩膀外緣的 x(越小肩越寬)。"""
    return both(poly((40, top), (33, top), (29, top + 2), (22, top + 5), (sx + 6, top + 9), (sx + 2, top + 12),
                     (sx, top + 19), (sx - 1, top + 28), (sx - 1, H), (40, H)))


def body(cv: Canvas, cloth: Mat, sx: int = 6, cut: np.ndarray | None = None, seam: bool = True) -> Part:
    """脖子(和領口露出來的胸口)加上衣。cut 是從上衣挖掉的領口形狀。
    脖子直接貼上畫布;上衣部件回傳給呼叫的人(還沒貼,可以再加花樣)。"""
    cv.put(Part().solid(box(34, 46, 45, 66) | poly((30, 60), (49, 60), (47, H), (32, H)), SKIN, sh=2, hi=0))
    shape = torso(sx)
    if cut is not None:
        shape = shape & ~cut
    top = Part().solid(shape, cloth, sh=3, hi=1)
    # 手臂和身體之間的皺褶
    top.flat(both(line((sx + 9, H - 1), (sx + 11, 82), (sx + 10, 74))), cloth.d, inside=True)
    if seam:
        top.flat(box(40, 58, 40, H), cloth.d, inside=True)
    return top


def collar(m: Mat, top: int = 53, dip: int = 5, width: int = 10) -> Part:
    """立領。top 是領子兩側的高度,dip 是正面開口往下凹多少,width 是半邊的寬度。"""
    half = poly((40, top + dip), (36, top + 2), (40 - width + 2, top), (40 - width, top + 3), (40 - width - 1, top + 9),
                (34, top + 12), (40, top + 14))
    p = Part().solid(both(half), m, sh=2, hi=1)
    p.flat(box(40, top + dip, 40, top + 14), m.d, inside=True)
    return p


def button(part: Part, x: int, y: int) -> None:
    """高專制服上那顆圓形的金釦子(中間有漩渦紋)。"""
    part.flat(oval(x, y, x + 4, y + 4), OUTLINE)
    part.flat(oval(x + 1, y + 1, x + 3, y + 3), GOLD.b)
    part.px(x + 1, y + 1, GOLD.l).px(x + 2, y + 2, GOLD.d).px(x + 3, y + 3, GOLD.d)


# ---------------------------------------------------------------- 共用:頭與五官

FACE = both(poly((40, 13), (33, 13), (29, 15), (26, 18), (24, 23), (24, 39), (25, 43), (26, 45), (28, 48), (31, 51),
                 (35, 53), (40, 53)))
EYE_X, EYE_Y = 29, 35  # 畫面左邊那隻眼睛的左上角;右邊那隻是它的鏡像
NOSE_SHADE = (204, 142, 126)

EYES = {
    # 第 0 欄是外眼角。L 睫毛、w 眼白、s 眼白暗部、D 虹膜暗、I 虹膜、i 虹膜亮、P 瞳孔、H 反光、l 下眼瞼
    "normal": ["_LLLLLL", "LwDDDDw", "LwHPPIw", "_wIPPIw", "_wiiiiw", "__lll__"],
    "big": ["_LLLLLL", "LLDDDDw", "LwHPPIw", "LwIPPIw", "_wIiiIw", "_wiiiiw", "__lll__"],
    "tired": ["_LLLLLL", "LsDDDDs", "LwHPPIw", "_wIPPIw", "_wiiiiw", "_cccccc"],
    "six": ["WWW____", "_LLLLLL", "LwDDDDw", "LwHPPIw", "_wIPPIw", "_wiiiiw", "_WWll__"],
    "sharp": ["LLLL___", "LwDDLLL", "LwHPPIw", "_wIPPIw", "__lll__"],
    "small": ["LLLLLLL", "LwHPPIw", "_wIPPIw", "__lll__"],
    "narrow": ["LLLLLL_", "LwIPIwL", "_wIPIw_", "__lll__"],
    "fox": ["L______", "_LLLLLL", "_wwIIww", "__lll__"],
    "half": ["_eeeee_", "LLLLLLL", "_wIPIw_", "_wIPIw_", "__lll__"],
    "sharingan": ["LLLLLLL", "wIIPIIw", "wIICIIw", "wIPIPIw", "_lllll_"],
    "glow": ["LLLLLL_", "LwiIIiL", "LwIWWIw", "_wiIIiw", "__lll__"],  # 發光的眼睛:沒有瞳孔,虹膜中心一團白光
}
BROWS = {
    "flat": ["LLLLLL"],
    "angry": ["LLL___", "__LLLL"],
    "gentle": ["___LLL", "LLLL__"],
    "arch": ["_LLLLL", "L_____"],
}
MOUTHS = {
    "smile": ["L____L", "_LLLL_"],
    "soft": ["LLLL"],
    "flat": ["LLLLL"],
    "smirk": ["_____LL", "LLLLL__"],
    "cocky": ["L______L", "LLLLLLLL", "_LwwwwL_", "__LLLL__"],
    "grin": ["LLLLLLLLLL", "LwwwwwwwwL", "_LwwwwwwL_", "__LLLLLL__"],
    "evil": ["L__________L", "LLwwwwwwwwLL", "_LLwwwwwwLL_", "___LLLLLL___"],
}


def head(ears: bool = True) -> Part:
    p = Part()
    if ears:
        p.solid(both(oval(21, 35, 26, 44)), SKIN, sh=1, hi=0)
        p.flat(both(box(23, 38, 23, 41)), SKIN.d)
    p.solid(FACE, SKIN, sh=2, hi=0)
    return p


def _mirror_rows(rows) -> list:
    """把眼睛圖案左右翻過來;反光那一格留在虹膜的左上角(兩隻眼睛的反光才會在同一側)。"""
    out = []
    for row in rows:
        chars = list(row[::-1])
        if "H" in chars:
            i = chars.index("H")
            j = i
            while j > 0 and chars[j - 1] in "IDiP":
                j -= 1
            chars[i], chars[j] = chars[j], chars[i]
        out.append("".join(chars))
    return out


def eyes(p: Part, kind: str, iris, y: int = EYE_Y, left: bool = True, right: bool = True,
         lash=LASH, sclera=WHITE) -> None:
    rows = EYES[kind]
    colors = {
        "L": lash, "w": sclera, "s": SCLERA, "I": iris, "D": mix(iris, (10, 10, 40), 0.3),
        "i": mix(iris, WHITE, 0.35), "P": (22, 18, 30), "H": WHITE, "l": NOSE_SHADE, "e": SKIN.d,
        "c": (186, 146, 156), "W": WHITE, "C": mix(iris, (10, 0, 10), 0.6),
    }
    if left:
        p.stamp(EYE_X, y, rows, colors)
    if right:
        p.stamp(W - EYE_X - 7, y, _mirror_rows(rows), colors)


def brows(p: Part, kind: str, color, y: int = 31, left: bool = True, right: bool = True) -> None:
    rows = BROWS[kind]
    if left:
        p.stamp(EYE_X, y, rows, {"L": color})
    if right:
        p.stamp(W - EYE_X - 6, y, [r[::-1] for r in rows], {"L": color})


def nose(p: Part) -> None:
    p.px(41, 43, SKIN.d).px(41, 44, SKIN.d).px(40, 45, NOSE_SHADE).px(41, 45, SKIN.d)


def mouth(p: Part, kind: str, y: int = 48, dx: int = 0) -> None:
    rows = MOUTHS[kind]
    p.stamp(40 - len(rows[0]) // 2 + dx, y, rows, {"L": LIP, "w": WHITE})


def spike(a, b, tip) -> np.ndarray:
    """一根尖刺:a、b 是根部的兩端,tip 是尖端。"""
    return poly(a, tip, b)


def cap(top: int = 8, low: int = 34, line_y: int = 21) -> np.ndarray:
    """蓋在頭頂的頭髮。top 頭頂高度、low 兩側往下蓋到哪、line_y 額頭正中央的髮際線高度。"""
    return both(poly((40, top), (32, top), (26, top + 3), (22, top + 8), (20, top + 15), (20, low), (24, low),
                     (24, line_y + 6), (28, line_y + 2), (33, line_y), (40, line_y)))


CROWN = both(poly((40, 9), (32, 9), (26, 12), (22, 17), (21, 21), (40, 21)))  # 護額上方的頭髮


def protector(cloth: Mat, y: int = 19) -> Part:
    """木葉護額:一條布帶,正中央一塊金屬片,上面刻著葉子的漩渦記號。"""
    p = Part().solid(box(21, y, 58, y + 7), cloth, sh=1, hi=1)
    p.solid(box(27, y, 52, y + 7), STEEL, sh=1, hi=1)
    p.flat(both(box(28, y + 1, 28, y + 1) | box(28, y + 6, 28, y + 6)), STEEL.d)  # 鉚釘
    p.stamp(37, y + 1, ["_LLL__", "L___L_", "L_L_L_", "L__LLL", "_LL_L_", "____L_"], {"L": (70, 76, 96)})
    return p


# ---------------------------------------------------------------- 各角色

def gojo(cv: Canvas) -> None:
    navy, hair = mat(c01(0.13, 0.14, 0.24)), mat(c01(0.96, 0.97, 1.0))
    cv.put(body(cv, navy))
    h = head()
    nose(h)
    mouth(h, "smirk")
    cv.put(h)
    cv.put(Part().locks(
        hair,
        both(poly((40, 12), (30, 12), (24, 15), (22, 20), (22, 30), (40, 30))),
        spike((22, 28), (28, 18), (13, 15)), spike((52, 18), (57, 28), (66, 16)),
        spike((22, 21), (33, 13), (18, 5)), spike((46, 12), (57, 21), (62, 7)),
        spike((27, 15), (40, 11), (31, 2)), spike((38, 12), (52, 15), (47, 3)),
        spike((33, 15), (44, 14), (39, 6)),  # 前排較短的一撮
    ))
    band = Part().solid(box(23, 28, 56, 41), BLACK, sh=2, hi=1)
    band.flat(line((26, 34), (38, 35)) | line((44, 37), (53, 36)), BLACK.l, inside=True)
    cv.put(band)
    cv.put(collar(navy, top=50, dip=3, width=12))


def _gojo_hair_down(hair: Mat, long: bool) -> Part:
    """五條悟放下來的頭髮(學生時期、澀谷事變拉下眼罩時)。"""
    tip = 2 if long else 0
    p = Part().locks(hair, cap(8, 37, 21), spike((21, 14), (24, 22), (15, 19)), spike((55, 22), (58, 14), (64, 19)))
    if not long:
        p.locks(hair, spike((29, 10), (37, 8), (30, 4)), spike((41, 8), (50, 10), (49, 4)))
    return p.locks(
        hair,
        poly((20, 18), (26, 16), (26, 32), (23, 42 + tip), (20, 36)), poly((53, 16), (59, 18), (59, 36), (56, 42 + tip), (53, 32)),
        spike((24, 17), (32, 14), (27, 34 + tip)), spike((47, 14), (55, 17), (52, 34 + tip)),
        spike((30, 15), (38, 13), (34, 32)), spike((42, 13), (50, 15), (46, 31 + tip)),
        spike((35, 13), (44, 13), (40, 35 + tip)),
    )


def gojo_young(cv: Canvas) -> None:
    navy, hair = mat(c01(0.16, 0.18, 0.32)), mat(c01(0.96, 0.97, 1.0))
    top = body(cv, navy)
    button(top, 48, 68)
    cv.put(top)
    cv.put(collar(navy, top=53, dip=5))
    h = head()
    brows(h, "arch", (150, 160, 190))
    eyes(h, "six", c01(0.2, 0.62, 1.0), y=EYE_Y - 1, lash=(48, 64, 112))  # 白色的睫毛
    nose(h)
    mouth(h, "cocky", y=47)
    cv.put(h, cast=(0, 3))
    cv.put(_gojo_hair_down(hair, False), cast=(0, 2))


def gojo_shibuya(cv: Canvas) -> None:
    navy, hair = mat(c01(0.12, 0.13, 0.23)), mat(c01(0.96, 0.97, 1.0))
    cv.put(body(cv, navy))
    cv.put(collar(navy, top=54, dip=3, width=12))
    h = head()
    brows(h, "angry", (150, 160, 190))
    eyes(h, "six", c01(0.2, 0.62, 1.0), y=EYE_Y - 1, lash=(48, 64, 112))
    nose(h)
    mouth(h, "flat")
    cv.put(h, cast=(0, 3))
    cv.put(_gojo_hair_down(hair, True), cast=(0, 2))
    # 拉下來掛在脖子上的眼罩
    band = Part().solid(poly((29, 53), (34, 55), (45, 55), (50, 53), (52, 58), (48, 62), (40, 63), (31, 62), (27, 58)), BLACK, sh=2, hi=1)
    band.flat(line((31, 58), (38, 59)) | line((43, 59), (48, 58)), BLACK.l, inside=True)
    cv.put(band)


def sukuna(cv: Canvas) -> None:
    robe, hair, scarf = mat(c01(0.93, 0.91, 0.88)), mat(c01(0.96, 0.58, 0.64)), mat(c01(0.2, 0.18, 0.26))
    ink, red = (52, 40, 58), (214, 36, 44)
    cv.put(body(cv, robe, cut=poly((32, 57), (47, 57), (40, 82)), seam=False))
    # 圍在脖子上的深色領巾
    cv.put(Part().solid(both(poly((40, 60), (34, 57), (30, 56), (24, 60), (20, 66), (28, 70), (40, 74))), scarf, sh=2, hi=1))
    h = head()
    brows(h, "angry", (150, 70, 84))
    eyes(h, "sharp", red)
    for x in (30, 45):  # 第二對眼睛
        h.stamp(x, 42, ["LLLLL", "_wrw_"], {"L": LASH, "w": WHITE, "r": red})
    nose(h)
    mouth(h, "evil", y=47)
    # 刺青:額頭、鼻樑、臉頰、下巴
    h.flat(box(36, 24, 43, 24) | box(38, 26, 41, 26) | box(37, 41, 42, 41), ink)
    h.flat(both(box(26, 45, 29, 45) | box(28, 47, 30, 47) | box(38, 52, 38, 52)), ink)
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        both(poly((40, 9), (32, 9), (26, 12), (22, 17), (21, 25), (23, 33), (25, 26), (28, 22), (31, 24), (34, 20), (37, 23), (40, 20))),
        spike((21, 21), (27, 13), (16, 10)), spike((52, 13), (58, 21), (63, 10)),
        spike((22, 15), (32, 10), (24, 3)), spike((47, 10), (57, 15), (57, 3)),
        spike((28, 11), (39, 9), (33, 2)), spike((41, 9), (52, 11), (49, 2)),
        spike((34, 10), (46, 10), (41, 3)),
    ), cast=(0, 2))


def yuta(cv: Canvas) -> None:
    coat, hair = mat(c01(0.94, 0.94, 0.96)), mat(c01(0.14, 0.14, 0.19))
    # 背在右肩後面的刀柄
    hilt = Part().solid(poly((60, 72), (70, 40), (74, 41), (65, 74)), mat((58, 52, 76)), sh=1, hi=1)
    hilt.flat(line((66, 60), (69, 61)) | line((68, 54), (71, 55)) | line((69, 48), (72, 49)), (200, 190, 150), inside=True)
    hilt.solid(poly((58, 70), (67, 73), (66, 76), (57, 73)), GOLD, sh=1, hi=1)
    cv.put(hilt)
    top = body(cv, coat)
    top.flat(poly((52, 62), (56, 62), (30, H), (25, H)), (70, 62, 84), inside=True)  # 刀袋的背帶
    cv.put(top)
    cv.put(collar(coat, top=53, dip=5))
    h = head()
    brows(h, "gentle", hair.b)
    eyes(h, "tired", (56, 62, 98))
    nose(h)
    mouth(h, "soft")
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        cap(8, 37, 21),
        spike((22, 13), (27, 10), (19, 7)), spike((30, 10), (37, 8), (32, 4)), spike((44, 8), (51, 10), (52, 5)),
        spike((54, 12), (58, 17), (62, 11)), spike((20, 22), (22, 30), (15, 27)), spike((58, 24), (58, 31), (64, 30)),
        poly((20, 20), (26, 17), (26, 33), (22, 43)), poly((53, 17), (59, 20), (57, 43), (53, 33)),
        spike((24, 17), (33, 14), (30, 34)), spike((46, 14), (55, 17), (50, 34)),
        spike((38, 13), (47, 14), (44, 32)), spike((30, 14), (41, 13), (37, 35)),
    ), cast=(0, 2))


def yuji(cv: Canvas) -> None:
    navy, hair, hood = mat(c01(0.14, 0.15, 0.26)), mat(c01(0.98, 0.68, 0.6)), mat(c01(0.85, 0.16, 0.18))
    under = mat((150, 92, 88))
    # 兜帽:脖子後面鼓起來的一圈,再順著領口垂到胸前
    cv.put(Part().solid(both(poly((40, 50), (30, 50), (22, 54), (17, 62), (20, 68), (40, 68))), hood, sh=2, hi=1))
    cv.put(body(cv, navy))
    cv.put(Part().solid(both(poly((33, 56), (27, 58), (22, 64), (27, 70), (35, 76), (38, 70), (34, 63))), hood, sh=2, hi=1))
    cv.put(collar(navy, top=54, dip=5, width=8))
    h = head()
    brows(h, "flat", (150, 92, 88))
    eyes(h, "normal", (156, 96, 54))
    h.flat(both(box(29, 42, 32, 42)), (206, 128, 118))  # 眼睛下面的疤
    nose(h)
    mouth(h, "grin", y=47)
    cv.put(h, cast=(0, 3))
    p = Part().solid(both(poly((21, 22), (25, 22), (25, 36), (23, 38), (21, 34))), under, sh=1, hi=0)  # 兩側剃短的深色頭髮
    p.locks(
        hair,
        both(poly((40, 9), (32, 9), (26, 12), (22, 17), (21, 26), (25, 27), (27, 23), (32, 21), (40, 20))),
        spike((21, 23), (26, 14), (15, 13)), spike((53, 14), (58, 23), (64, 13)),
        spike((22, 16), (31, 10), (22, 4)), spike((48, 10), (57, 16), (58, 4)),
        spike((27, 12), (38, 9), (31, 2)), spike((41, 9), (52, 12), (49, 2)),
        spike((33, 10), (46, 10), (40, 2)),
        spike((26, 19), (33, 18), (29, 27)), spike((32, 18), (40, 18), (37, 25)), spike((40, 18), (48, 18), (44, 26)),
        spike((47, 18), (54, 20), (51, 27)),
    )
    cv.put(p, cast=(0, 2))


def megumi(cv: Canvas) -> None:
    navy, hair = mat(c01(0.15, 0.17, 0.3)), mat(c01(0.1, 0.11, 0.17))
    cv.put(body(cv, navy))
    cv.put(collar(navy, top=52, dip=6, width=12))
    h = head()
    brows(h, "flat", hair.b)
    eyes(h, "normal", (44, 118, 124))
    h.px(28, 35, LASH, mirror=True).px(28, 38, LASH, mirror=True)  # 長睫毛
    nose(h)
    mouth(h, "flat")
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        cap(9, 35, 21),
        spike((20, 27), (23, 35), (12, 34)), spike((57, 35), (59, 27), (67, 34)),
        spike((20, 18), (22, 28), (9, 22)), spike((57, 28), (59, 18), (70, 22)),
        spike((21, 13), (25, 22), (11, 11)), spike((54, 22), (58, 13), (68, 11)),
        spike((24, 10), (32, 14), (19, 3)), spike((47, 14), (55, 10), (60, 3)),
        spike((29, 9), (39, 11), (29, 2)), spike((40, 11), (50, 9), (50, 2)),
        spike((35, 10), (45, 10), (40, 3)),
        spike((23, 18), (30, 16), (26, 33)), spike((49, 16), (56, 18), (53, 33)),
        spike((28, 16), (36, 14), (33, 30)), spike((43, 14), (51, 16), (47, 31)),
        spike((34, 14), (44, 14), (39, 35)),
    ), cast=(0, 2))


def toji(cv: Canvas) -> None:
    shirt, hair = mat(c01(0.1, 0.1, 0.13), light=(64, 66, 88)), mat(c01(0.09, 0.09, 0.12))
    # 寬肩膀:先畫整個上半身的膚色,再套上短袖的黑色緊身衣
    cv.put(Part().solid(torso(3), SKIN, sh=3, hi=1))
    cv.put(Part().solid(box(34, 46, 45, 66), SKIN, sh=2, hi=0))
    top = Part().solid(torso(3) & ~oval(32, 52, 47, 66) & ~both(poly((0, 80), (12, 77), (14, 84), (15, H), (0, H))), shirt, sh=3, hi=1)
    cv.put(top)
    h = head()
    brows(h, "angry", hair.b)
    eyes(h, "sharp", (84, 170, 100))
    nose(h)
    mouth(h, "smirk")
    h.flat(box(35, 46, 35, 51), (156, 76, 80))  # 嘴角的疤
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        both(poly((40, 10), (32, 10), (26, 13), (22, 18), (21, 25), (21, 34), (24, 34), (24, 28), (28, 24), (33, 22), (40, 22))),
        poly((21, 22), (26, 19), (27, 30), (25, 40), (22, 37)), poly((53, 19), (58, 22), (57, 37), (54, 40), (52, 30)),
        spike((24, 19), (31, 15), (28, 35)), spike((29, 16), (35, 14), (33, 33)), spike((33, 14), (38, 14), (37, 29)),
        spike((40, 14), (46, 15), (44, 33)), spike((45, 15), (55, 19), (51, 35)),
    ).flat(line((33, 12), (31, 18)) | line((46, 12), (48, 18)), hair.l, inside=True), cast=(0, 2))


def minato(cv: Canvas) -> None:
    cloak, hair = mat(c01(0.95, 0.95, 0.93)), mat(c01(0.99, 0.84, 0.24))
    blue, vest = mat(c01(0.17, 0.25, 0.5)), mat(c01(0.32, 0.5, 0.33))
    cv.put(body(cv, vest))
    cv.put(collar(blue, top=54, dip=4, width=7))
    cv.put(Part().solid(both(poly((33, 56), (27, 57), (25, 63), (31, 68), (38, 72), (38, 64))), vest, sh=2, hi=1))  # 背心的厚領
    # 白色長袍:披在肩上,領子立起來
    cv.put(Part().solid(both(poly((27, 60), (22, 50), (17, 56), (10, 66), (5, 74), (4, H), (26, H), (24, 78))), cloak, sh=3, hi=1))
    h = head()
    brows(h, "flat", (176, 130, 40))
    eyes(h, "normal", c01(0.25, 0.55, 0.98))
    nose(h)
    mouth(h, "smile")
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(hair, cap(9, 35, 27)))
    cv.put(protector(blue))
    cv.put(Part().locks(
        hair,
        CROWN,
        spike((20, 22), (26, 14), (12, 13)), spike((53, 14), (59, 22), (67, 13)),
        spike((21, 16), (30, 11), (19, 4)), spike((49, 11), (58, 16), (60, 4)),
        spike((26, 12), (37, 10), (29, 2)), spike((42, 10), (53, 12), (50, 2)),
        spike((33, 11), (46, 11), (40, 2)),
        # 蓋在護額上的瀏海與兩側長長的鬢角
        spike((25, 18), (33, 17), (30, 30)), spike((47, 17), (55, 18), (50, 30)),
        poly((20, 19), (26, 18), (26, 32), (25, 46), (22, 56), (20, 46), (19, 32)),
        poly((53, 18), (59, 19), (60, 32), (59, 46), (57, 56), (54, 46), (53, 32)),
    ), cast=(0, 2))


def sasuke(cv: Canvas) -> None:
    shirt, hair, rope = mat(c01(0.84, 0.85, 0.91)), mat(c01(0.1, 0.11, 0.18)), mat(c01(0.5, 0.35, 0.68))
    # 後腦往上翹的頭髮
    cv.put(Part().locks(
        hair,
        both(poly((40, 8), (30, 8), (23, 12), (20, 20), (20, 30), (40, 30))),
        spike((20, 28), (24, 16), (9, 20)), spike((55, 16), (59, 28), (70, 20)),
        spike((21, 18), (30, 10), (13, 7)), spike((49, 10), (58, 18), (66, 7)),
        spike((26, 12), (37, 9), (26, 2)), spike((42, 9), (53, 12), (53, 2)),
    ))
    top = body(cv, shirt, cut=poly((31, 57), (48, 57), (45, H), (35, H)), seam=False)
    top.solid(box(0, 90, W - 1, H - 1) & torso(), rope, sh=1, hi=1)
    cv.put(top)
    cv.put(Part().solid(box(33, 88, 46, H - 1), rope, sh=1, hi=1))
    # 立起來的高領
    cv.put(Part().solid(both(poly((33, 62), (30, 50), (25, 53), (22, 62), (26, 68), (34, 78))), shirt, sh=2, hi=1))
    h = head()
    brows(h, "angry", hair.b)
    eyes(h, "sharingan", c01(0.93, 0.16, 0.16))
    nose(h)
    mouth(h, "flat")
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        both(poly((40, 9), (32, 9), (26, 12), (22, 17), (21, 24), (26, 22), (33, 18), (40, 16))),
        # 中分的瀏海:兩側各一長綹垂到下巴外側,額頭中間再兩小撮
        both(poly((38, 10), (30, 11), (23, 16), (20, 26), (19, 38), (18, 47), (23, 42), (25, 34), (27, 27), (31, 21), (38, 16))),
        both(spike((33, 15), (40, 14), (36, 24))),
    ), cast=(0, 2))


def kaneki(cv: Canvas) -> None:
    suit, hair = mat(c01(0.17, 0.17, 0.22)), mat(c01(0.93, 0.93, 0.96))
    leather = mat((34, 32, 44), light=(84, 84, 110))
    vein = (206, 64, 74)
    cv.put(body(cv, suit))
    h = head()
    brows(h, "angry", (150, 150, 170), left=False)
    eyes(h, "normal", c01(0.92, 0.1, 0.14), left=False, sclera=(26, 20, 30))
    h.px(52, 41, vein).px(53, 42, vein).px(51, 33, vein).px(52, 32, vein)  # 赫眼周圍的血管
    cv.put(h)
    # 面具:蓋住下半張臉與脖子,左邊連著一片眼罩
    m = Part().solid((FACE & box(0, 42, W, H)) | poly((36, 42), (40, 40), (43, 42)) | box(34, 50, 45, 62), leather, sh=2, hi=1)
    m.solid(poly((24, 31), (37, 32), (38, 42), (24, 43)), leather, sh=1, hi=1)
    m.stamp(32, 46, ["LLLLLLLLLLLLLLLL", "LwwLwwLwwLwwLwwL", "LwwLwwLwwLwwLwwL", "LLLLLLLLLLLLLLLL"], {"L": OUTLINE, "w": (236, 232, 222)})
    m.flat(box(33, 45, 46, 45) | box(33, 50, 46, 50), (150, 40, 50))
    m.px(27, 44, STEEL.b, mirror=True).px(30, 34, STEEL.b).px(31, 39, STEEL.b)
    cv.put(m)
    cv.put(collar(suit, top=51, dip=3, width=12))
    cv.put(Part().locks(
        hair,
        cap(8, 38, 21),
        spike((21, 13), (25, 20), (15, 14)), spike((54, 20), (58, 13), (64, 14)),
        spike((27, 10), (35, 8), (28, 4)), spike((36, 8), (44, 8), (41, 3)), spike((45, 8), (53, 11), (53, 5)),
        poly((20, 20), (26, 17), (27, 32), (24, 44), (20, 38)), poly((53, 17), (59, 20), (59, 38), (55, 44), (52, 32)),
        spike((24, 17), (31, 15), (29, 31)), spike((29, 15), (37, 13), (35, 33)),
        spike((41, 13), (48, 14), (47, 31)), spike((47, 14), (55, 17), (52, 30)),
        spike((35, 13), (43, 13), (41, 34)),
    ), cast=(0, 2))


def kakashi(cv: Canvas) -> None:
    hair, vest = mat(c01(0.83, 0.85, 0.91)), mat(c01(0.37, 0.48, 0.36))
    navy, cloth = mat(c01(0.17, 0.21, 0.38)), mat(c01(0.13, 0.16, 0.29))
    cv.put(body(cv, navy, seam=False))
    v = Part().solid(poly((22, 62), (57, 62), (62, 70), (62, H), (17, H), (17, 70)), vest, sh=3, hi=1)
    v.flat(box(40, 62, 40, H), vest.d, inside=True)
    v.flat(box(22, 84, 34, 84) | box(45, 84, 57, 84), vest.d, inside=True)  # 胸前的卷軸袋
    cv.put(v)
    h = head()
    brows(h, "flat", (120, 124, 146), right=False)
    eyes(h, "half", (50, 50, 64), right=False)
    cv.put(h)
    # 面罩:鼻子以下到脖子
    m = Part().solid((FACE & box(0, 42, W, H)) | poly((35, 42), (40, 40), (44, 42)) | box(34, 50, 45, 62), cloth, sh=2, hi=1)
    m.flat(line((40, 42), (42, 45), (40, 46)), cloth.l, inside=True)  # 鼻樑撐起來的皺褶
    cv.put(m)
    cv.put(Part().solid(both(poly((40, 60), (36, 57), (30, 54), (26, 58), (25, 64), (32, 68), (40, 70))), vest, sh=2, hi=1))  # 背心的高領
    cv.put(Part().locks(hair, cap(9, 34, 30)))
    # 斜戴的護額,蓋住左眼(畫面右邊)
    hb = Part().solid(poly((21, 18), (58, 30), (58, 40), (21, 26)) | poly((42, 30), (58, 34), (57, 43), (44, 42)), navy, sh=1, hi=1)
    hb.solid(poly((28, 20), (52, 28), (52, 36), (28, 27)), STEEL, sh=1, hi=1)
    hb.stamp(38, 25, ["_LL_", "L__L", "L_LL", "_L_L"], {"L": (70, 76, 96)})
    cv.put(hb)
    cv.put(Part().locks(
        hair,
        poly((21, 19), (22, 14), (27, 10), (40, 8), (52, 10), (58, 15), (59, 30), (40, 23)),
        spike((21, 20), (26, 13), (16, 8)), spike((54, 18), (59, 30), (71, 20)),
        spike((23, 14), (32, 10), (27, 2)), spike((50, 12), (58, 20), (70, 8)),
        spike((28, 11), (39, 9), (39, 2)), spike((42, 10), (54, 13), (62, 2)),
        spike((35, 10), (47, 10), (51, 2)),
    ))


def naruto(cv: Canvas) -> None:
    hair, orange = mat(c01(0.99, 0.82, 0.2)), mat(c01(0.96, 0.5, 0.12))
    cloth, yoke = mat(c01(0.13, 0.14, 0.2)), mat(c01(0.13, 0.13, 0.17), light=(66, 68, 90))
    top = body(cv, orange)
    # 黑色的肩膀
    top.solid(torso() & poly((0, 56), (W, 56), (W, 76), (62, 72), (50, 66), (40, 70), (29, 66), (17, 72), (0, 76)), yoke, sh=1, hi=1)
    top.flat(box(40, 62, 40, H), OUTLINE, inside=True)  # 拉鍊
    top.flat(box(39, 64, 39, 66), STEEL.b)
    cv.put(top)
    cv.put(collar(yoke, top=52, dip=6, width=11))
    h = head()
    brows(h, "flat", (176, 126, 36))
    eyes(h, "normal", c01(0.25, 0.55, 0.98))
    h.flat(both(line((25, 42), (29, 43)) | line((25, 45), (29, 45)) | line((27, 48), (30, 47))), c01(0.5, 0.32, 0.28))  # 鬍鬚紋
    nose(h)
    mouth(h, "grin", y=47)
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(hair, cap(9, 34, 27), spike((20, 27), (24, 28), (22, 36)), spike((55, 28), (59, 27), (57, 36))))
    cv.put(protector(cloth))
    cv.put(Part().locks(
        hair,
        CROWN,
        spike((20, 23), (26, 14), (11, 17)), spike((53, 14), (59, 23), (68, 17)),
        spike((21, 17), (29, 10), (15, 6)), spike((50, 10), (58, 17), (64, 6)),
        spike((25, 13), (35, 9), (26, 2)), spike((44, 9), (54, 13), (53, 2)),
        spike((32, 10), (47, 10), (40, 2)),
        spike((25, 17), (32, 17), (28, 24)), spike((31, 17), (38, 17), (36, 22)), spike((41, 17), (48, 17), (43, 22)),
        spike((47, 17), (54, 17), (51, 24)),
    ), cast=(0, 1))


def _geto_hair(cv: Canvas, hair: Mat) -> None:
    """夏油傑往後梳的頭髮、頭頂的丸子頭,還有額前垂下來的那一綹瀏海。"""
    cv.put(Part().locks(hair, oval(34, 2, 45, 12)))  # 丸子頭
    p = Part().locks(
        hair,
        both(poly((40, 11), (32, 11), (26, 13), (22, 18), (20, 25), (20, 34), (23, 35), (24, 26), (27, 21), (33, 18), (40, 18))),
        poly((29, 19), (34, 17), (31, 26), (27, 35), (26, 46), (24, 38), (25, 28)),
    )
    p.flat(line((30, 13), (27, 19)) | line((36, 12), (35, 17)) | line((44, 12), (45, 17)) | line((50, 13), (52, 19)), hair.l, inside=True)
    cv.put(p)


def _geto_face(cv: Canvas, hair: Mat, smile: str) -> None:
    h = head()
    h.flat(both(oval(20, 41, 24, 45)), OUTLINE)  # 黑色的大耳擴
    h.px(21, 42, (70, 72, 96)).px(56, 42, (70, 72, 96))
    brows(h, "arch", hair.b, y=33)
    eyes(h, "fox", (58, 42, 44), y=EYE_Y + 1)
    nose(h)
    mouth(h, smile)
    cv.put(h, cast=(0, 3))


def geto(cv: Canvas) -> None:
    hair, robe, kesa = mat(c01(0.09, 0.09, 0.12)), mat(c01(0.14, 0.14, 0.18), light=(70, 70, 92)), mat(c01(0.8, 0.68, 0.3))
    # 披在肩膀後面的長髮
    cv.put(Part().locks(hair, both(poly((24, 16), (19, 26), (17, 44), (15, 60), (14, 76), (30, 76), (34, 40)))))
    cv.put(body(cv, robe, cut=poly((33, 57), (46, 57), (40, 76)), seam=False))
    cv.put(Part().solid(both(poly((34, 56), (31, 58), (39, 80), (41, 78))), mat((236, 232, 224)), sh=1, hi=0))  # 白色的內領
    # 金色的袈裟:從畫面右邊的肩膀斜披到胸前
    k = Part().solid(poly((47, 58), (56, 61), (70, 68), (74, 78), (60, H), (22, H), (38, 80)) & (torso() | box(0, 0, W, 60)), kesa, sh=2, hi=1)
    k.flat(line((52, 62), (30, H)) | line((62, 66), (44, H)) | line((70, 72), (58, H)) | line((44, 74), (66, 84)), kesa.d, inside=True)
    cv.put(k)
    _geto_face(cv, hair, "smile")
    _geto_hair(cv, hair)


def geto_young(cv: Canvas) -> None:
    hair, navy = mat(c01(0.09, 0.09, 0.12)), mat(c01(0.15, 0.16, 0.28))
    cv.put(Part().locks(hair, both(poly((24, 16), (20, 26), (19, 44), (20, 56), (33, 60), (34, 40)))))
    top = body(cv, navy)
    button(top, 48, 68)
    cv.put(top)
    cv.put(collar(navy, top=53, dip=5))
    _geto_face(cv, hair, "smile")
    _geto_hair(cv, hair)


def jiraiya(cv: Canvas) -> None:
    hair, kimono = mat(c01(0.94, 0.94, 0.9)), mat(c01(0.42, 0.5, 0.4))
    plate, haori = mat(c01(0.74, 0.75, 0.8)), mat(c01(0.76, 0.16, 0.14))
    # 背後一大片又長又刺的白髮
    cv.put(Part().locks(
        hair,
        both(poly((40, 8), (26, 9), (17, 16), (13, 30), (11, 50), (9, 70), (30, 70), (40, 40))),
        spike((14, 44), (16, 58), (3, 60)), spike((63, 58), (65, 44), (76, 60)),
        spike((14, 30), (15, 44), (2, 42)), spike((64, 44), (65, 30), (77, 42)),
        spike((16, 18), (15, 32), (3, 24)), spike((64, 32), (63, 18), (76, 24)),
        spike((18, 12), (20, 22), (7, 10)), spike((59, 22), (61, 12), (72, 10)),
        spike((21, 11), (33, 13), (17, 3)), spike((46, 13), (58, 11), (62, 3)),
    ))
    cv.put(body(cv, kimono, cut=poly((33, 57), (46, 57), (40, 78)), seam=False))
    cv.put(Part().solid(both(poly((26, 60), (21, 63), (11, 67), (6, 74), (4, H), (27, H), (25, 78))), haori, sh=3, hi=1))  # 紅色的外衣
    h = head()
    brows(h, "arch", (150, 150, 150), y=32)
    eyes(h, "small", (40, 36, 44), y=EYE_Y + 1)
    h.flat(both(box(32, 41, 32, 50)), (206, 52, 48))  # 從眼睛流到下巴的紅線
    nose(h)
    h.px(43, 44, NOSE_SHADE).px(44, 44, NOSE_SHADE).px(43, 45, NOSE_SHADE)  # 鼻子旁邊的疣
    mouth(h, "grin", y=47)
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        cap(9, 31, 27),
        # 臉兩側一路垂到胸前的長鬢角
        poly((20, 22), (25, 22), (26, 36), (25, 52), (24, 66), (21, 76), (19, 62), (18, 44), (19, 30)),
        poly((54, 22), (59, 22), (60, 30), (61, 44), (60, 62), (58, 76), (55, 66), (54, 52), (53, 36)),
        both(poly((40, 9), (32, 9), (26, 12), (22, 16), (22, 20), (40, 20))),
        spike((21, 20), (26, 13), (14, 10)), spike((53, 13), (58, 20), (65, 10)),
        spike((24, 14), (32, 10), (24, 3)), spike((47, 10), (55, 14), (55, 3)),
        spike((29, 11), (39, 10), (33, 2)), spike((40, 10), (50, 11), (46, 2)),
        spike((35, 10), (45, 10), (40, 3)),
    ), cast=(0, 2))
    # 有兩支角的護額
    hb = Part().solid(box(22, 19, 57, 26) | spike((26, 19), (33, 19), (28, 11)) | spike((46, 19), (53, 19), (51, 11)), plate, sh=1, hi=1)
    hb.stamp(38, 20, ["L_LL", "_LLL", "L_LL", "L_LL", "_LLL"], {"L": (70, 76, 96)})
    cv.put(hb)


def frieren(cv: Canvas) -> None:
    hair, coat = mat(c01(0.93, 0.92, 0.98)), mat(c01(0.97, 0.97, 0.98))
    trim, dark = mat(c01(0.9, 0.74, 0.3)), mat(c01(0.24, 0.24, 0.29))
    cv.put(Part().locks(hair, both(poly((40, 8), (28, 9), (21, 16), (19, 30), (20, 50), (34, 56), (40, 40)))))
    top = body(cv, coat, sx=10, seam=False)
    top.flat(box(38, 62, 41, H), trim.b, inside=True)
    top.flat(box(39, 62, 40, H), coat.b, inside=True)
    for y in (72, 80, 88):
        top.flat(box(39, y, 40, y + 1), dark.b)
    cv.put(top)
    c = collar(dark, top=53, dip=4, width=9)
    c.flat(both(line((31, 57), (38, 60)) | line((31, 61), (38, 64))), coat.b, inside=True)
    cv.put(c)
    # 尖耳朵和耳環
    ear = Part().solid(both(poly((25, 35), (25, 43), (20, 42), (10, 34), (18, 36))), SKIN, sh=1, hi=0)
    ear.flat(both(line((14, 36), (21, 39))), SKIN.d)
    cv.put(ear)
    h = head(ears=False)
    brows(h, "flat", (170, 168, 190), y=30)
    eyes(h, "big", c01(0.16, 0.68, 0.46), y=EYE_Y - 1)
    nose(h)
    mouth(h, "soft")
    cv.put(h, cast=(0, 3))
    cv.put(Part().flat(both(box(21, 44, 22, 45)), trim.b).flat(both(box(21, 46, 22, 48)), (214, 40, 52)))
    # 雙馬尾:從耳後垂到肩膀前面
    tail = poly((20, 45), (25, 47), (27, 58), (26, 72), (28, 86), (27, H), (12, H), (13, 82), (15, 68), (17, 54))
    tp = Part().locks(hair, tail, flip(tail))
    tp.flat(both(line((21, 56), (19, 74), (20, H)) | line((24, 60), (23, 80), (24, H))), hair.d, inside=True)
    tp.solid(both(box(18, 51, 26, 54)), mat((150, 50, 60)), sh=1, hi=1)
    cv.put(tp)
    cv.put(Part().locks(
        hair,
        both(poly((40, 8), (32, 8), (26, 11), (22, 16), (20, 23), (20, 35), (24, 35), (24, 30), (40, 30))) & ~poly((40, 14), (33, 32), (46, 32)),
        poly((40, 9), (40, 15), (36, 23), (32, 29), (27, 33), (24, 38), (21, 35), (21, 20), (28, 11)),
        poly((39, 9), (39, 15), (43, 23), (47, 29), (52, 33), (55, 38), (58, 35), (58, 20), (51, 11)),
    ), cast=(0, 2))


def repaint(a: np.ndarray, old: Mat, new: Mat) -> None:
    """把一塊圖裡的某種材質整個換成另一種(膚色特別白的角色用:先照一般膚色畫,再換掉)。"""
    for src, dst in zip(old, new):
        a[(a[..., :3] == src).all(axis=-1) & (a[..., 3] > 0)] = (*dst, 255)


def jinwoo(cv: Canvas) -> None:
    coat, hair = mat(c01(0.1, 0.1, 0.14), light=(72, 72, 100)), mat(c01(0.08, 0.08, 0.11))
    shirt, trim = mat(c01(0.25, 0.25, 0.34)), c01(0.3, 0.27, 0.46)
    pale = mat((252, 232, 220), dark=(218, 180, 172), light=(255, 244, 236))
    violet, glow = c01(0.47, 0.44, 1.0), (198, 180, 255)
    # 敞開的黑色長大衣,裡面一件深色的上衣
    top = body(cv, coat, cut=poly((31, 57), (48, 57), (44, H), (36, H)), seam=False)
    repaint(cv.a, SKIN, pale)
    cv.put(Part().solid(poly((31, 62), (36, 64), (43, 64), (48, 62), (46, H), (33, H)), shirt, sh=2, hi=0))
    top.flat(line((30, 58), (35, H - 1)) | line((49, 58), (44, H - 1)), trim, inside=True)  # 門襟的暗紫色滾邊
    cv.put(top)
    # 立起來的高領
    c = Part().solid(both(poly((33, 64), (31, 49), (26, 51), (22, 61), (25, 69), (34, 79))), coat, sh=2, hi=1)
    c.flat(both(line((31, 50), (33, 63))), trim, inside=True)
    cv.put(c)
    h = head()
    brows(h, "angry", hair.b)
    eyes(h, "glow", violet, sclera=(226, 218, 255))
    h.flat(both(box(30, 40, 34, 40)), mix(SKIN.b, violet, 0.3))  # 眼睛底下映著一抹淡淡的紫光
    nose(h)
    mouth(h, "flat")
    repaint(h.a, SKIN, pale)
    cv.put(h, cast=(0, 3))
    cv.put(Part().locks(
        hair,
        cap(8, 35, 21),
        # 頭頂與兩側亂翹的短刺
        spike((21, 16), (26, 11), (16, 9)), spike((54, 11), (59, 16), (64, 9)),
        spike((24, 12), (31, 9), (24, 3)), spike((49, 9), (56, 12), (57, 4)),
        spike((29, 10), (38, 8), (33, 2)), spike((41, 8), (50, 10), (47, 2)),
        spike((35, 9), (44, 9), (40, 3)),
        spike((20, 22), (22, 29), (14, 24)), spike((58, 29), (60, 22), (66, 25)),
        spike((20, 28), (23, 34), (16, 33)), spike((57, 34), (60, 28), (64, 33)),
        # 蓋住額頭的瀏海:幾綹垂到眉眼之間
        poly((20, 20), (26, 17), (26, 31), (23, 39)), poly((53, 17), (59, 20), (56, 39), (53, 31)),
        spike((24, 17), (33, 14), (29, 33)), spike((46, 14), (55, 17), (51, 32)),
        spike((30, 15), (38, 13), (35, 31)), spike((42, 13), (50, 15), (46, 30)),
        spike((35, 13), (45, 13), (41, 36)),
    ), cast=(0, 2))
    # 發光的眼睛:眼角往外上方拖出一道光,蓋在頭髮上(不描邊)
    wisp = Part().flat(both(line((28, 36), (25, 33), (22, 32))), glow)
    wisp.flat(both(line((27, 36), (25, 34))), mix(glow, violet, 0.6))
    wisp.px(21, 31, mix(glow, violet, 0.6), mirror=True)
    cv.put(wisp, outline=None)


CHARACTERS = {
    "gojo": gojo, "gojo_young": gojo_young, "gojo_shibuya": gojo_shibuya, "sukuna": sukuna, "yuta": yuta,
    "yuji": yuji, "megumi": megumi, "toji": toji, "minato": minato, "sasuke": sasuke, "kaneki": kaneki,
    "kakashi": kakashi, "naruto": naruto, "geto": geto, "geto_young": geto_young, "jiraiya": jiraiya,
    "frieren": frieren, "jinwoo": jinwoo,
}


# ---------------------------------------------------------------- 輸出

def render(name: str) -> Image.Image:
    cv = Canvas()
    CHARACTERS[name](cv)
    if DROP:
        cv.a = np.roll(cv.a, DROP, axis=0)
        cv.a[:DROP] = 0
    return cv.image()


def contact_sheet(images: dict, scale: int = 4, columns: int = 6) -> Image.Image:
    """全部角色放大排在一起的總覽圖,每張底下印上 id。"""
    pad, label = 12, 22
    rows = -(-len(images) // columns)
    sheet = Image.new("RGB", (columns * (W * scale + pad) + pad, rows * (H * scale + pad + label) + pad), PANEL)
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=16)
    for i, (name, im) in enumerate(images.items()):
        x = pad + (i % columns) * (W * scale + pad)
        y = pad + (i // columns) * (H * scale + pad + label)
        big = im.resize((W * scale, H * scale), Image.NEAREST)
        sheet.paste(big, (x, y), big)
        draw.text((x + 2, y + H * scale + 2), name, fill=(230, 232, 240), font=font)
    return sheet


def main() -> None:
    wanted = sys.argv[1:] or list(CHARACTERS)
    unknown = [name for name in wanted if name not in CHARACTERS]
    if unknown:
        raise SystemExit(f"沒有這個角色:{', '.join(unknown)}(可用的:{', '.join(CHARACTERS)})")
    images = {name: render(name) for name in CHARACTERS}
    for name in wanted:
        path = OUTPUT / name / "portrait.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        images[name].save(path)
        print(f"已輸出 {path.relative_to(ROOT)}")
    CONTACT.parent.mkdir(parents=True, exist_ok=True)
    contact_sheet(images).save(CONTACT)
    print(f"總覽圖 {CONTACT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
