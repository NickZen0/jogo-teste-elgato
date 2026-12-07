"""Gera os sprites provisórios do jogo (pixel art) em assets/sprites/.

Usa só a biblioteca padrão do Python (sem Pillow). Seed fixa: rodar de novo
gera exatamente as mesmas imagens.

    python tools/gen_sprites.py
"""
import os
import random
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")

# --- Paleta (escura e dessaturada, nada de roxo) ------------------------------
CLEAR = (0, 0, 0, 0)
INK = (22, 17, 16)            # contorno
VOID = (20, 16, 15)

WOOD_0 = (30, 21, 17)         # fresta / sombra
WOOD_1 = (46, 32, 25)
WOOD_2 = (62, 44, 33)
WOOD_3 = (76, 54, 39)
WOOD_4 = (94, 68, 48)

WINE_0 = (58, 20, 26)
WINE_1 = (84, 28, 36)
WINE_2 = (108, 40, 46)

MOSS_0 = (40, 48, 32)
MOSS_1 = (60, 70, 46)
MOSS_2 = (84, 94, 60)

BEIGE_0 = (110, 98, 76)
BEIGE_1 = (150, 136, 106)
BEIGE_2 = (184, 170, 138)
PAPER = (190, 180, 152)

PAPER_WALL = (80, 69, 54)     # papel de parede
PAPER_WALL_D = (67, 57, 45)
STAIN = (54, 45, 34)

COLD_0 = (34, 42, 52)
COLD_1 = (60, 74, 88)
COLD_2 = (98, 114, 126)
COLD_3 = (136, 150, 156)

BRASS = (138, 112, 66)
TERRA_0 = (78, 44, 32)
TERRA_1 = (106, 62, 44)
TERRA_2 = (128, 80, 56)

rng = random.Random(1987)


# --- PNG mínimo ----------------------------------------------------------------
def write_png(path, canvas):
    w, h = canvas.w, canvas.h
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            c = canvas.px[y * w + x]
            raw.extend(c if len(c) == 4 else (*c, 255))

    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    data = b"\x89PNG\r\n\x1a\n"
    data += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    data += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)
    print("ok", os.path.relpath(path, ROOT))


class Canvas:
    def __init__(self, w, h, fill=CLEAR):
        self.w, self.h = w, h
        self.px = [fill] * (w * h)

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y * self.w + x] = c

    def get(self, x, y):
        return self.px[y * self.w + x]

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def box(self, x, y, w, h, c):
        """Só o contorno do retângulo."""
        for xx in range(x, x + w):
            self.set(xx, y, c)
            self.set(xx, y + h - 1, c)
        for yy in range(y, y + h):
            self.set(x, yy, c)
            self.set(x + w - 1, yy, c)

    def blit(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                c = other.get(x, y)
                if len(c) == 3 or c[3] > 0:
                    self.set(ox + x, oy + y, c)

    def template(self, rows, colors, ox=0, oy=0):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    self.set(ox + x, oy + y, colors[ch])


def jitter(c, amount=4):
    d = rng.randint(-amount, amount)
    return tuple(max(0, min(255, v + d)) for v in c[:3])


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def darken(c, k):
    return tuple(int(v * k) for v in c[:3])


# --- Tiles ---------------------------------------------------------------------
# Ordem no atlas (deve bater com bedroom.gd):
# 0..2 chão, 3..4 chão com sombra da parede, 5..7 papel de parede,
# 8..9 papel de parede com rodapé, 10 topo da parede, 11 escuro, 12 tapete.
def tile_floor(stain=False):
    t = Canvas(16, 16)
    for plank in range(4):
        base = rng.choice([WOOD_2, WOOD_2, WOOD_3, WOOD_1])
        end = rng.randint(3, 12) if rng.random() < 0.6 else -1
        for yy in range(4):
            y = plank * 4 + yy
            for x in range(16):
                c = jitter(base, 3)
                if yy == 0:
                    c = mix(c, WOOD_4, 0.25)
                if yy == 3:
                    c = WOOD_0
                if x == end and yy < 3:
                    c = WOOD_0
                t.set(x, y, c)
        # veios da madeira
        for _ in range(3):
            gx, gy = rng.randint(0, 15), plank * 4 + rng.randint(0, 2)
            for k in range(rng.randint(2, 5)):
                t.set((gx + k) % 16, gy, darken(base, 0.82))
    if stain:
        cx, cy = rng.randint(5, 10), rng.randint(5, 10)
        for y in range(16):
            for x in range(16):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d < 4.5 + rng.random():
                    t.set(x, y, darken(t.get(x, y), 0.7))
    return t


def tile_floor_shadow(src):
    t = Canvas(16, 16)
    t.blit(src, 0, 0)
    for y, k in enumerate([0.45, 0.6, 0.75, 0.88]):
        for x in range(16):
            t.set(x, y, darken(t.get(x, y), k))
    return t


def wallpaper_pattern(t, rows):
    for y in range(rows):
        for x in range(16):
            c = PAPER_WALL
            if x % 8 in (0, 1):
                c = PAPER_WALL_D
            # motivo pequeno (losango) em verde-musgo apagado
            mx, my = x % 8, y % 8
            if (mx, my) in ((4, 2), (3, 3), (5, 3), (4, 4)):
                c = mix(PAPER_WALL, MOSS_1, 0.55)
            t.set(x, y, jitter(c, 3))


def add_stain(t, rows, drip=False):
    cx, cy = rng.randint(3, 12), rng.randint(2, rows - 4)
    r = rng.uniform(3, 5)
    for y in range(rows):
        for x in range(16):
            d = ((x - cx) ** 2 + ((y - cy) * 1.3) ** 2) ** 0.5
            if d < r + rng.random() * 1.5:
                t.set(x, y, mix(t.get(x, y), STAIN, 0.6))
    if drip:
        for _ in range(2):
            dx = cx + rng.randint(-2, 2)
            for y in range(cy, min(rows, cy + rng.randint(4, 9))):
                t.set(dx, y, mix(t.get(dx, y), STAIN, 0.8))


def tile_wall(stain=False, drip=False):
    t = Canvas(16, 16)
    wallpaper_pattern(t, 16)
    if stain or drip:
        add_stain(t, 16, drip)
    return t


def tile_wall_base(stain=False):
    t = Canvas(16, 16)
    wallpaper_pattern(t, 11)
    if stain:
        add_stain(t, 11, True)
    for x in range(16):
        t.set(x, 11, WOOD_4)
        t.set(x, 12, jitter(WOOD_2, 2))
        t.set(x, 13, jitter(WOOD_2, 2))
        t.set(x, 14, WOOD_1)
        t.set(x, 15, WOOD_0)
    return t


def tile_top():
    t = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            t.set(x, y, jitter((28, 22, 20), 2))
    for x in range(16):
        t.set(x, 12, WOOD_1)
        t.set(x, 13, WOOD_3)
        t.set(x, 14, WOOD_2)
        t.set(x, 15, WOOD_0)
    return t


def tile_dark():
    t = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            t.set(x, y, jitter(VOID, 2))
    return t


def tile_rug():
    """Chão com uma passadeira vinho comprida (emenda na horizontal)."""
    t = tile_floor()
    for y in range(2, 14):
        for x in range(16):
            col = WINE_0 if y in (2, 13) else WINE_1
            if y in (3, 12):
                col = BEIGE_0
            elif 4 <= y <= 11 and (x + y) % 4 == 0:
                col = mix(WINE_1, WINE_2, 0.6)
            t.set(x, y, jitter(darken(col, 0.85), 3))
    return t


def make_tiles():
    f0, f1, f2 = tile_floor(), tile_floor(), tile_floor(stain=True)
    tiles = [
        f0, f1, f2,
        tile_floor_shadow(f0), tile_floor_shadow(f1),
        tile_wall(), tile_wall(stain=True), tile_wall(drip=True),
        tile_wall_base(), tile_wall_base(stain=True),
        tile_top(), tile_dark(),
        tile_rug(),
    ]
    sheet = Canvas(16 * len(tiles), 16)
    for i, t in enumerate(tiles):
        sheet.blit(t, i * 16, 0)
    write_png(os.path.join(OUT, "tiles.png"), sheet)


# --- Menina (16x24, 3 quadros x 4 direções) -----------------------------------
# Visual de terror: cabeça grande, corpo curto e magro, pele acinzentada com
# olheiras, olhos pequenos sem brilho, cabelo comprido e desgrenhado caindo no
# rosto, vestido desbotado e descalça. Contorno escuro, sombra dura.
GIRL_COLORS = {
    "o": (16, 12, 13),        # contorno
    "h": (24, 19, 20),        # cabelo
    "H": (44, 37, 38),        # mecha mais clara
    "s": (176, 172, 164),     # pele acinzentada
    "S": (128, 122, 118),     # sombra da pele
    "u": (86, 76, 80),        # olheira
    "e": (12, 9, 10),         # olho (sem brilho)
    "d": (132, 124, 108),     # vestido desbotado
    "D": (100, 94, 82),       # sombra do vestido
    "m": (84, 74, 58),        # mancha no vestido
}

DOWN_BODY = [
    "................",
    "....oooooooo....",
    "...ohhhhhhhho...",
    "..ohhhHHhhhhho..",
    "..ohhhhhhhhhho..",
    ".ohhhhhhhhhhho..",
    "..ohhshhssshho..",
    "..ohhehsseshho..",
    "..ohhuhssushho..",
    "..ohhshsSsshho..",
    "..ohhhSsssShho..",
    "..ohhhossohhho..",
    "..ohhddddddhho..",
    "..ohsddddddsho..",
    "..ohsdDddDdsho..",
    "..ohsddmdddsho..",
    "...ohDddddDho...",
    "...oddddddddo...",
    "...oDddddddDo...",
    "....oooooooo....",
]

UP_BODY = [
    "................",
    "....oooooooo....",
    "...ohhhhhhhho...",
    "..ohhhHHhhhhho..",
    "..ohhhhhhhhhho..",
    "..ohhhhhHhhhho..",
    "..ohhHhhhhhhho..",
    "..ohhhhhhhHhho..",
    "..ohhhhhhhhhho..",
    "..ohhhhHhhhhho..",
    "..ohhhhhhhhhho..",
    "..ohhhhhhhhhho..",
    "..ohhhhhhhhhho..",
    "..ohshhhhhhsho..",
    "..ohshhhhhhsho..",
    "...osdhhhhdso...",
    "...ohdhdhhdho...",
    "...oddddddddo...",
    "...oDddddddDo...",
    "....oooooooo....",
]

RIGHT_BODY = [
    "................",
    "....ooooooo.....",
    "...ohhhhhhhho...",
    "..ohhhhhHHhhho..",
    "..ohhhhhhhhhhho.",
    "..ohhhhhhhhssho.",
    "..ohhhhhhhsssso.",
    "..ohhhhhhhsseso.",
    "..ohhhhhhhssusso",
    "..ohhhhhhhsssso.",
    "..ohhhhhhhsSSo..",
    "..ohhhhhhhoSo...",
    "..ohhhhhhoddo...",
    "..ohhhhhhddso...",
    "..ohhhhhdddso...",
    "...ohhhddmso....",
    "...ohhDdddso....",
    "....oddddddo....",
    "....oDddddDo....",
    ".....oooooo.....",
]

# Pernas finas e pés descalços. Passo B = espelho do passo A.
_FRONT_IDLE = [
    ".....os..so.....",
    ".....os..so.....",
    "....oss..sso....",
    "....ooo..ooo....",
]
_FRONT_STEP = [
    ".....os..so.....",
    ".....os..sso....",
    "....oss..ooo....",
    "....ooo.........",
]
LEGS_FRONT = [_FRONT_IDLE, _FRONT_STEP, [r[::-1] for r in _FRONT_STEP]]

LEGS_SIDE = [
    [
        ".......oso......",
        ".......oso......",
        ".......osso.....",
        ".......oooo.....",
    ],
    [
        "......os.so.....",
        ".....os...so....",
        ".....oss..sso...",
        ".....ooo..ooo...",
    ],
    [
        ".......oso......",
        "......os.so.....",
        "......oss.sso...",
        "......ooo.ooo...",
    ],
]


def make_girl():
    for rows in (DOWN_BODY, UP_BODY, RIGHT_BODY, *LEGS_FRONT, *LEGS_SIDE):
        for r in rows:
            assert len(r) == 16, r
    sheet = Canvas(48, 96)
    # linhas: 0 baixo, 1 esquerda, 2 direita, 3 cima
    for frame in range(3):
        bob = 1 if frame else 0  # o corpo desce 1 px nos passos
        bodies = (DOWN_BODY, [r[::-1] for r in RIGHT_BODY], RIGHT_BODY, UP_BODY)
        legs = (LEGS_FRONT[frame], [r[::-1] for r in LEGS_SIDE[frame]], LEGS_SIDE[frame], LEGS_FRONT[frame])
        for row in range(4):
            ox, oy = frame * 16, row * 24
            sheet.template(bodies[row], GIRL_COLORS, ox, oy + bob)
            sheet.template(legs[row], GIRL_COLORS, ox, oy + 20)
    write_png(os.path.join(OUT, "girl.png"), sheet)


# --- Móveis --------------------------------------------------------------------
def make_bed():
    c = Canvas(16, 40)
    # cabeceira
    c.rect(0, 1, 16, 13, WOOD_2)
    c.rect(1, 0, 14, 1, WOOD_2)
    c.rect(3, 3, 10, 8, WOOD_1)
    c.box(3, 3, 10, 8, WOOD_0)
    for x in (5, 8, 11):
        c.rect(x, 4, 1, 6, WOOD_3)
    c.box(0, 0, 16, 14, INK)
    # colchão / travesseiro
    c.rect(1, 13, 14, 26, BEIGE_0)
    c.rect(2, 13, 12, 6, BEIGE_2)
    c.rect(2, 18, 12, 1, BEIGE_1)
    c.set(2, 13, BEIGE_1)
    c.set(13, 13, BEIGE_1)
    # lençol dobrado
    c.rect(1, 20, 14, 2, BEIGE_1)
    # cobertor vinho xadrez
    for y in range(22, 36):
        for x in range(1, 15):
            col = WINE_1 if ((x // 3) + (y // 3)) % 2 == 0 else WINE_0
            if x in (1, 14):
                col = darken(col, 0.75)
            c.set(x, y, jitter(col, 2))
    c.rect(1, 22, 14, 1, WINE_2)
    # pé da cama
    c.rect(0, 35, 16, 5, WOOD_2)
    c.rect(0, 35, 16, 1, WOOD_4)
    c.box(0, 13, 16, 27, INK)
    write_png(os.path.join(OUT, "bed.png"), c)


def make_workbench():
    c = Canvas(32, 32)
    # tampo
    c.rect(0, 14, 32, 2, WOOD_4)
    c.rect(0, 16, 32, 2, WOOD_2)
    c.box(0, 13, 32, 6, INK)
    # corpo com duas gavetas
    c.rect(1, 19, 30, 9, WOOD_1)
    for gx in (3, 17):
        c.rect(gx, 20, 12, 6, WOOD_2)
        c.box(gx, 20, 12, 6, WOOD_0)
        c.rect(gx + 5, 22, 2, 1, BRASS)
    c.box(0, 18, 32, 10, INK)
    # pernas
    c.rect(1, 28, 3, 4, WOOD_1)
    c.rect(28, 28, 3, 4, WOOD_1)
    c.box(1, 27, 3, 5, INK)
    c.box(28, 27, 3, 5, INK)
    # abajur
    c.rect(4, 11, 7, 2, BRASS)
    c.box(4, 11, 7, 3, INK)
    c.rect(7, 6, 1, 5, BRASS)
    shade = [(5, 3, 5), (4, 4, 7), (4, 5, 7), (3, 6, 9)]
    for sx, sy, sw in [(5, 2, 5)] + shade:
        c.rect(sx, sy, sw, 1, (196, 168, 104))
    c.rect(3, 6, 9, 1, (150, 120, 70))
    for y, (sx, sw) in enumerate([(4, 7), (3, 9), (3, 9), (3, 9), (2, 11)], start=1):
        c.set(sx, y + 1, INK)
        c.set(sx + sw - 1, y + 1, INK)
    c.rect(5, 1, 5, 1, INK)
    c.rect(2, 7, 11, 1, INK)
    # relógio de madeira
    c.rect(17, 1, 13, 13, WOOD_2)
    c.box(17, 1, 13, 13, INK)
    c.rect(19, 13, 2, 1, INK)
    c.rect(26, 13, 2, 1, INK)
    cx, cy = 23, 7
    for y in range(cy - 5, cy + 6):
        for x in range(cx - 5, cx + 6):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d <= 4.4:
                c.set(x, y, BEIGE_2 if d < 3.6 else BEIGE_0)
    for x, y in ((23, 3), (27, 7), (23, 11), (19, 7)):
        c.set(x, y, WOOD_1)
    # 9:47 — ponteiro das horas para ~10h, minutos para ~47min
    for x, y in ((22, 6), (21, 6)):
        c.set(x, y, INK)
    for x, y in ((22, 7), (21, 7), (20, 7), (21, 8)):
        c.set(x, y, INK)
    c.set(23, 7, WINE_0)
    write_png(os.path.join(OUT, "workbench.png"), c)


BOOK_COLORS = [WINE_1, WINE_0, MOSS_1, MOSS_0, WOOD_3, BEIGE_0, COLD_1, (92, 60, 40)]


def draw_book(c, x, y_bottom, w, h, col, lean=0):
    for i in range(h):
        y = y_bottom - i
        shift = (i * lean) // 4
        for k in range(w):
            cc = col if k > 0 else darken(col, 0.75)
            if i == h - 1:
                cc = mix(col, BEIGE_2, 0.25)
            c.set(x + k + shift, y, cc)
    # faixa na lombada
    if h > 5:
        for k in range(w):
            c.set(x + k + (3 * lean) // 4, y_bottom - 3, mix(col, BEIGE_2, 0.35))


def make_bookshelf(messy):
    r = random.Random(42)
    c = Canvas(32, 44)
    c.rect(0, 0, 32, 44, WOOD_2)
    c.rect(2, 3, 28, 39, (32, 24, 20))
    c.rect(0, 0, 32, 3, WOOD_3)
    shelves = [(14, 3), (27, 16), (40, 29)]  # (y da prateleira, topo do nicho)
    for sy, _ in shelves:
        c.rect(1, sy, 30, 2, WOOD_3)
        c.rect(1, sy, 30, 1, WOOD_4)
    for niche, (sy, top) in enumerate(shelves):
        bottom = sy - 1
        x = 2
        if messy:
            while x < 29:
                roll = r.random()
                if roll < 0.18:
                    x += r.randint(2, 4)  # buraco
                    continue
                col = r.choice(BOOK_COLORS)
                if roll < 0.32 and x < 22:
                    # pilha deitada
                    for k in range(r.randint(2, 3)):
                        bw = r.randint(6, 8)
                        c.rect(x, bottom - k * 2 - 1, bw, 2, r.choice(BOOK_COLORS))
                        c.rect(x, bottom - k * 2 - 1, bw, 1, mix(col, BEIGE_2, 0.3))
                    x += 9
                    continue
                w, h = r.randint(2, 3), r.randint(6, 10)
                lean = r.choice([0, 0, 1, 2, -1]) if x > 4 else 0
                draw_book(c, x, bottom, w, h, col, lean)
                x += w + (1 if lean else 0)
        else:
            while x < 29:
                w = 2 if x > 26 else r.randint(2, 3)
                draw_book(c, x, bottom, w, r.randint(8, 10), r.choice(BOOK_COLORS))
                x += w
    c.box(0, 0, 32, 44, INK)
    c.rect(2, 41, 28, 1, WOOD_1)
    if messy:
        # um livro caído na frente, aberto
        c.rect(19, 40, 9, 3, BEIGE_1)
        c.rect(23, 40, 1, 3, BEIGE_0)
        c.box(19, 40, 9, 4, INK)
    write_png(os.path.join(OUT, "bookshelf_%s.png" % ("messy" if messy else "tidy")), c)


def make_plant(watered):
    c = Canvas(16, 24)
    # vaso
    for i, y in enumerate(range(16, 24)):
        inset = i // 3
        for x in range(3 + inset, 13 - inset):
            col = TERRA_1 if x < 10 - inset else TERRA_0
            c.set(x, y, jitter(col, 2))
    c.rect(2, 15, 12, 2, TERRA_2)
    c.box(2, 15, 12, 2, INK)
    for i, y in enumerate(range(17, 24)):
        inset = i // 3
        c.set(2 + inset + (1 if i else 1), y, INK)
        c.set(13 - inset - 1, y, INK)
    c.rect(5, 23, 6, 1, INK)
    soil = (40, 30, 24) if watered else (78, 62, 46)
    c.rect(3, 15, 10, 1, soil)
    # caule torto
    stem = (80, 70, 42)
    for x, y in ((8, 14), (8, 13), (7, 12), (7, 11), (7, 10), (8, 9), (8, 8), (8, 7)):
        c.set(x, y, stem)
    # folhas secas, largas e caídas (de cima para baixo, saindo do caule)
    leaf_dark = (70, 52, 32)
    leaf_a = (112, 84, 46)
    leaf_b = (90, 88, 50)
    leaves = [
        # (pontos do miolo da folha, cor)
        ([(9, 7), (10, 7), (11, 8), (12, 9), (13, 10), (13, 11)], leaf_a),
        ([(7, 7), (6, 7), (5, 8), (4, 9), (3, 10), (3, 11)], leaf_b),
        ([(8, 6), (9, 5), (10, 5), (11, 6)], leaf_b),
        ([(8, 6), (7, 5), (6, 5), (5, 6)], leaf_a),
        ([(8, 10), (9, 10), (10, 11), (11, 12), (11, 13)], leaf_b),
        ([(7, 11), (6, 11), (5, 12), (4, 13)], leaf_a),
    ]
    for pts, col in leaves:
        for x, y in pts:
            c.set(x, y + 1, leaf_dark)
        for x, y in pts:
            c.set(x, y, col)
    c.set(13, 12, leaf_dark)
    c.set(3, 12, leaf_dark)
    c.set(4, 15, leaf_a)  # folha caída na borda do vaso
    if watered:
        c.set(12, 12, COLD_3)
        c.set(5, 14, COLD_2)
    write_png(os.path.join(OUT, "plant_%s.png" % ("watered" if watered else "dry")), c)


def make_window():
    c = Canvas(32, 24)
    c.rect(0, 0, 32, 22, WOOD_2)
    for y in range(2, 20):
        t = (y - 2) / 17
        for x in range(2, 30):
            col = mix(COLD_0, COLD_2, t * 0.8)
            if rng.random() < 0.12:
                col = mix(col, COLD_3, 0.35)  # neblina
            c.set(x, y, col)
    # caixilho em cruz
    c.rect(15, 2, 2, 18, WOOD_2)
    c.rect(2, 10, 28, 1, WOOD_2)
    # grades
    for x in (5, 9, 13, 18, 22, 26):
        c.rect(x, 1, 1, 20, (26, 24, 24))
    c.rect(2, 3, 28, 1, (26, 24, 24))
    c.rect(2, 17, 28, 1, (26, 24, 24))
    c.box(0, 0, 32, 22, INK)
    c.box(1, 1, 30, 20, WOOD_1)
    # parapeito
    c.rect(0, 21, 32, 3, BEIGE_0)
    c.rect(0, 21, 32, 1, BEIGE_1)
    c.box(0, 21, 32, 3, INK)
    write_png(os.path.join(OUT, "window.png"), c)


def make_painting():
    w, h = 28, 16
    # imagem em "alta" que depois é borrada: fundo, uma figura de pé
    img = [[None] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            img[y][x] = list(mix(MOSS_0, BEIGE_0, y / h * 0.6))
    def blob(cx, cy, rx, ry, col):
        for y in range(h):
            for x in range(w):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                    img[y][x] = list(col)
    # duas pessoas lado a lado (impossível dizer quem são)
    blob(10, 11, 3.5, 6, WINE_1)
    blob(10, 4, 2.2, 2.5, BEIGE_2)
    blob(10, 3, 2.8, 1.8, (40, 28, 26))
    blob(18, 10, 3.5, 7, (52, 46, 44))
    blob(18, 3, 2.2, 2.5, BEIGE_1)
    blob(3, 5, 2.5, 3, MOSS_2)
    blob(25, 13, 3, 3, MOSS_1)
    # borrar várias vezes
    for _ in range(4):
        new = [[None] * w for _ in range(h)]
        for y in range(h):
            for x in range(w):
                acc = [0, 0, 0]
                n = 0
                for dy in (-1, 0, 1):
                    for dx in (-2, -1, 0, 1, 2):
                        yy, xx = y + dy, x + dx
                        if 0 <= yy < h and 0 <= xx < w:
                            for i in range(3):
                                acc[i] += img[yy][xx][i]
                            n += 1
                new[y][x] = [v / n for v in acc]
        img = new
    c = Canvas(32, 20)
    frame_a, frame_b = (120, 96, 58), (78, 60, 38)
    c.rect(0, 0, 32, 20, frame_b)
    c.rect(1, 1, 30, 1, frame_a)
    c.rect(1, 1, 1, 18, frame_a)
    for y in range(h):
        for x in range(w):
            col = tuple(int(v) for v in img[y][x])
            c.set(x + 2, y + 2, jitter(col, 3))
    c.box(0, 0, 32, 20, INK)
    for x, y in ((0, 0), (31, 0), (0, 19), (31, 19)):
        c.set(x, y, frame_a)
    write_png(os.path.join(OUT, "painting_blur.png"), c)


def make_drawings():
    c = Canvas(48, 16)
    black, gray, brown = (30, 26, 26), (120, 116, 110), (96, 62, 40)
    green, terra, blue = (70, 96, 56), (140, 76, 50), (60, 72, 104)

    def paper(x, y, w, h):
        c.rect(x, y, w, h, PAPER)
        c.rect(x, y + h - 1, w, 1, BEIGE_1)
        c.set(x + w - 1, y, BEIGE_1)
        c.set(x + w // 2, y, WINE_2)  # tachinha

    def pts(lst, col):
        for x, y in lst:
            c.set(x, y, col)

    # 1: eu, sozinha (cabelo preto comprido, vestido cinza)
    paper(1, 3, 10, 11)
    pts([(5, 5), (6, 5), (7, 5), (4, 6), (8, 6), (4, 7), (8, 7), (4, 8), (8, 8)], black)
    pts([(5, 6), (7, 6), (6, 7)], (200, 196, 188))
    pts([(5, 7), (7, 7)], black)  # olhos
    pts([(5, 9), (6, 9), (7, 9), (4, 10), (5, 10), (6, 10), (7, 10), (8, 10)], gray)
    pts([(5, 11), (7, 11)], black)
    # 2: a casa (uma janela só)
    paper(13, 2, 10, 11)
    pts([(17, 4), (18, 4), (16, 5), (19, 5), (15, 6), (20, 6)], brown)
    for x in range(15, 21):
        c.set(x, 7, brown)
        c.set(x, 11, brown)
    for y in range(7, 12):
        c.set(15, y, brown)
        c.set(20, y, brown)
    pts([(17, 8), (18, 8), (17, 9), (18, 9)], blue)
    # 3: a planta
    paper(25, 4, 9, 10)
    pts([(28, 10), (29, 10), (30, 10), (28, 11), (29, 11), (30, 11), (29, 12)], terra)
    pts([(29, 9), (29, 8), (29, 7), (28, 6), (30, 6), (27, 7), (31, 7), (29, 6)], green)
    # 4: o papai (alto, com o rosto rabiscado)
    paper(36, 1, 11, 14)
    pts([(40, 2), (41, 2), (42, 2), (39, 3), (40, 3), (41, 3), (42, 3), (43, 3),
         (39, 4), (40, 4), (42, 4), (43, 4), (40, 5), (41, 5), (42, 5), (41, 4)], black)
    pts([(40, 3), (42, 4)], (70, 64, 62))  # riscos por cima
    for y in range(6, 12):
        c.set(41, y, brown)
    pts([(39, 7), (40, 7), (42, 7), (43, 7), (38, 8), (44, 8)], brown)
    pts([(40, 12), (42, 12), (40, 13), (42, 13)], brown)
    write_png(os.path.join(OUT, "drawings.png"), c)


def make_door():
    c = Canvas(16, 32)
    c.rect(0, 0, 16, 32, WOOD_1)
    c.rect(2, 2, 12, 30, WOOD_2)
    for py, ph in ((4, 10), (17, 12)):
        c.rect(4, py, 8, ph, WOOD_1)
        c.box(4, py, 8, ph, WOOD_0)
        c.rect(5, py + 1, 6, 1, WOOD_3)
    c.rect(11, 15, 2, 2, BRASS)
    c.set(12, 18, INK)
    c.set(12, 19, INK)
    c.rect(2, 31, 12, 1, WOOD_0)
    c.box(0, 0, 16, 32, INK)
    c.box(1, 1, 14, 31, WOOD_0)
    write_png(os.path.join(OUT, "door.png"), c)


# --- Corredor --------------------------------------------------------------------
def make_note():
    c = Canvas(16, 16)
    c.rect(3, 4, 10, 11, PAPER)
    c.rect(4, 14, 9, 1, BEIGE_1)
    c.set(12, 4, BEIGE_1)
    for y in (7, 9, 11):
        for x in range(5, 11 if y != 11 else 8):
            if (x + y) % 5:
                c.set(x, y, (92, 84, 74))
    c.box(3, 4, 10, 11, (120, 108, 86))
    c.set(7, 3, (150, 150, 146))   # alfinete
    c.set(7, 4, (60, 58, 58))
    write_png(os.path.join(OUT, "note.png"), c)


def make_clock_pendulum():
    """Relógio de pêndulo em pé, 2 quadros lado a lado (16x40 cada)."""
    sheet = Canvas(32, 40)
    for frame in range(2):
        c = Canvas(16, 40)
        c.rect(1, 2, 14, 34, WOOD_2)
        c.rect(2, 0, 12, 2, WOOD_3)
        c.rect(0, 35, 16, 5, WOOD_1)
        # mostrador
        cx, cy = 7.5, 7.5
        for y in range(2, 14):
            for x in range(2, 14):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d <= 4.6:
                    c.set(x, y, BEIGE_2 if d < 3.8 else BRASS)
        for x, y in ((6, 6), (5, 6), (7, 7), (6, 7), (5, 7), (4, 7)):  # 9:47
            c.set(x, y, INK)
        # vidro do pêndulo
        c.rect(4, 15, 8, 18, (30, 26, 24))
        c.box(4, 15, 8, 18, WOOD_1)
        bx = 6 if frame == 0 else 9
        for y in range(16, 27):
            t = (y - 16) / 10
            c.set(round(7.5 + (bx - 7.5) * t), y, BRASS)
        c.rect(bx - 1, 27, 3, 3, BRASS)
        c.set(bx - 1, 27, (170, 140, 84))
        c.box(1, 0, 14, 36, INK)
        c.box(0, 35, 16, 5, INK)
        sheet.blit(c, frame * 16, 0)
    write_png(os.path.join(OUT, "clock_pendulum.png"), sheet)


def make_frames():
    """Quadros pequenos do corredor, desenhados retos (o jogo inclina no Godot)."""
    for i, kind in enumerate(("paisagem", "cadeira", "janela")):
        c = Canvas(18, 14)
        c.rect(0, 0, 18, 14, (84, 64, 40))
        c.rect(2, 2, 14, 10, MOSS_0)
        if kind == "paisagem":
            c.rect(2, 2, 14, 5, mix(COLD_0, BEIGE_0, 0.3))
            c.rect(2, 7, 14, 5, MOSS_1)
            c.rect(10, 5, 1, 3, WOOD_1)  # árvore seca
            c.set(9, 5, WOOD_1)
        elif kind == "cadeira":
            c.rect(2, 2, 14, 10, (60, 52, 44))
            c.rect(7, 4, 1, 7, WOOD_3)
            c.rect(7, 8, 4, 1, WOOD_3)
            c.rect(10, 8, 1, 3, WOOD_3)
        else:
            c.rect(2, 2, 14, 10, (34, 30, 30))
            c.rect(6, 3, 6, 7, COLD_1)
            c.rect(8, 3, 1, 7, (34, 30, 30))
            c.rect(6, 6, 6, 1, (34, 30, 30))
        c.box(0, 0, 18, 14, INK)
        c.rect(1, 1, 16, 1, (120, 96, 58))
        write_png(os.path.join(OUT, "frame_%d.png" % (i + 1)), c)


def outline(c, color=INK):
    """Contorno escuro em volta de tudo que não é transparente."""
    solid = [[len(c.get(x, y)) == 3 or c.get(x, y)[3] > 0 for x in range(c.w)] for y in range(c.h)]
    for y in range(c.h):
        for x in range(c.w):
            if solid[y][x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < c.w and 0 <= yy < c.h and solid[yy][xx]:
                    c.set(x, y, color)
                    break


def make_portrait():
    """Busto 48x48 para o menu: mesmo estilo do sprite."""
    skin, skin_s, bags = GIRL_COLORS["s"], GIRL_COLORS["S"], GIRL_COLORS["u"]
    hair, hair_h, eye = GIRL_COLORS["h"], GIRL_COLORS["H"], GIRL_COLORS["e"]
    dress, dress_s = GIRL_COLORS["d"], GIRL_COLORS["D"]
    c = Canvas(48, 48)

    def ellipse(cx, cy, rx, ry, col):
        for y in range(48):
            for x in range(48):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                    c.set(x, y, col)

    # ombros e vestido
    for y in range(40, 48):
        half = 12 + (y - 40)
        for x in range(24 - half, 24 + half):
            c.set(x, y, dress if x < 30 else dress_s)
    c.rect(19, 40, 10, 2, mix(dress, BEIGE_2, 0.3))  # gola
    c.rect(18, 45, 2, 2, GIRL_COLORS["m"])            # mancha
    # cabelo por trás, comprido, caindo nos ombros
    ellipse(24, 21, 17, 18, hair)
    c.rect(7, 22, 8, 26, hair)
    c.rect(33, 22, 8, 26, hair)
    for x, h in ((7, 3), (9, 1), (11, 4), (34, 2), (37, 4), (39, 1)):
        c.rect(x, 48 - h, 2, h, CLEAR)  # pontas desiguais
    # pescoço e rosto
    c.rect(21, 34, 7, 7, skin_s)
    ellipse(24, 25, 10, 12.5, skin)
    for y in range(14, 38):
        for x in range(30, 35):
            if c.get(x, y) == skin:
                c.set(x, y, skin_s)  # sombra dura do lado direito
    # franja desgrenhada caindo no rosto
    fringe = [(14, 22), (16, 19), (18, 21), (20, 17), (22, 19), (24, 16), (26, 18), (28, 20),
              (30, 17), (32, 21), (34, 23)]
    for x, bottom in fringe:
        c.rect(x - 1, 8, 3, bottom - 8, hair)
    for y in range(17, 31):  # mecha fina caindo sobre o olho esquerdo
        c.set(19 + (y - 17) // 5, y, hair)
    for x, y in ((20, 10), (21, 11), (27, 9), (28, 10), (16, 14)):
        c.set(x, y, hair_h)
    # olhos pequenos e vazios, olheiras fundas
    for ex in (20, 28):
        c.rect(ex - 1, 24, 4, 1, skin_s)   # pálpebra pesada
        c.rect(ex, 25, 2, 2, eye)
        c.rect(ex - 1, 27, 4, 1, bags)
        c.rect(ex, 28, 2, 1, mix(bags, skin, 0.5))
    c.set(25, 31, skin_s)                  # nariz
    c.rect(22, 34, 4, 1, (110, 100, 98))   # boca reta
    outline(c)
    write_png(os.path.join(OUT, "portrait.png"), c)


def make_icons():
    # faca de cozinha
    c = Canvas(16, 16)
    for i in range(8):
        x, y = 5 + i, 10 - i
        c.set(x, y, (150, 150, 146))
        c.set(x, y + 1, (112, 112, 110))
        c.set(x + 1, y + 1, (96, 96, 94))
    c.set(13, 2, (180, 180, 176))
    for i in range(3):
        c.rect(2 + i, 12 - i, 2, 2, WOOD_2)
    c.set(5, 10, BRASS)
    outline(c)
    write_png(os.path.join(OUT, "icon_knife.png"), c)
    # vestido velho
    c = Canvas(16, 16)
    widths = {2: 6, 3: 6, 4: 4, 5: 4, 6: 4, 7: 6, 8: 6, 9: 8, 10: 8, 11: 10, 12: 10, 13: 10}
    for y, wd in widths.items():
        for x in range(8 - wd // 2, 8 + wd // 2):
            c.set(x, y, GIRL_COLORS["d"] if x < 9 else GIRL_COLORS["D"])
    c.rect(7, 2, 2, 1, CLEAR)  # decote
    c.set(6, 10, GIRL_COLORS["m"])
    outline(c)
    write_png(os.path.join(OUT, "icon_dress.png"), c)
    # bilhete
    c = Canvas(16, 16)
    c.rect(3, 3, 10, 11, PAPER)
    for y in (6, 8, 10):
        c.rect(5, y, 6 if y != 10 else 3, 1, (92, 84, 74))
    c.set(7, 2, (150, 150, 146))
    c.set(7, 3, (60, 58, 58))
    outline(c)
    write_png(os.path.join(OUT, "icon_note.png"), c)
    # brilho de item no chão
    c = Canvas(16, 16)
    glow = (236, 226, 190, 255)
    soft = (236, 226, 190, 120)
    c.set(8, 8, glow)
    for d in (1, 2):
        for x, y in ((8 + d, 8), (8 - d, 8), (8, 8 + d), (8, 8 - d)):
            c.set(x, y, glow if d == 1 else soft)
    for x, y in ((7, 7), (9, 7), (7, 9), (9, 9)):
        c.set(x, y, soft)
    write_png(os.path.join(OUT, "sparkle.png"), c)


def make_exit_dark():
    """Escuridão em degradê para as pontas do corredor (3x3 tiles)."""
    c = Canvas(48, 48)
    for y in range(48):
        for x in range(48):
            a = max(0.0, 1.0 - x / 44.0) ** 1.3
            a = min(1.0, a + rng.uniform(-0.04, 0.04)) if a > 0.05 else a
            c.set(x, y, (6, 5, 5, int(255 * max(0.0, a))))
    write_png(os.path.join(OUT, "exit_dark.png"), c)


def main():
    os.makedirs(OUT, exist_ok=True)
    make_tiles()
    make_girl()
    make_bed()
    make_workbench()
    make_bookshelf(messy=True)
    make_bookshelf(messy=False)
    make_plant(watered=False)
    make_plant(watered=True)
    make_window()
    make_painting()
    make_drawings()
    make_door()
    make_note()
    make_clock_pendulum()
    make_frames()
    make_portrait()
    make_icons()
    make_exit_dark()


if __name__ == "__main__":
    main()
