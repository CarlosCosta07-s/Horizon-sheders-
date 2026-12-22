"""Gera o pacote da interface "Janela de Verão" e o céu do End.
Desenho próprio; só os tamanhos e as posições seguem o jogo."""
import io, json, math, random, zipfile
from PIL import Image, ImageDraw

def rgb(h, a=255):
    return ((h >> 16) & 255, (h >> 8) & 255, h & 255, a)

# Paleta: moldura índigo, corpo de nuvem, céu de entardecer no alto.
TINTA = rgb(0x1B2147); MOLDURA = rgb(0x34407A); MOLDURA_L = rgb(0x6C7CC4)
NUVEM = rgb(0xE9EDF8); NUVEM_L = rgb(0xFBFCFF); NUVEM_S = rgb(0xC3CBE6); NUVEM_E = rgb(0x9AA5CF)
SLOT = rgb(0x9CA6CE); SLOT_S = rgb(0x566093); SLOT_M = rgb(0x7E89B8); SLOT_L = rgb(0xF4F7FF)
SOL = rgb(0xFFC45C); SOL_L = rgb(0xFFE7A8); CORAL = rgb(0xFF8A5C); ROSA = rgb(0xF07BA8); LILAS = rgb(0x9C7BE0)
NOITE = rgb(0x171C3E); NOITE2 = rgb(0x262E62); MENTA = rgb(0x6FE0B4); ERRO = rgb(0xE5484D)
BRANCO = rgb(0xFFFFFF); ALTO = [rgb(0xFFDDB8), rgb(0xFFCBD6), rgb(0xDCCBF7), rgb(0xC9DBFA)]
POENTE = [rgb(0xFFC45C), rgb(0xFF8A5C), rgb(0xF07BA8), rgb(0x9C7BE0)]

def mistura(cores, t):
    t = max(0.0, min(1.0, t)) * (len(cores) - 1)
    a = int(min(t, len(cores) - 2)); f = t - a
    return tuple(int(cores[a][k] * (1 - f) + cores[a + 1][k] * f) for k in range(4))

def nova(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def redondo(d, x, y, w, h, cor, r=2):
    """Retângulo com cantos em degraus de pixel."""
    for i in range(h):
        de_borda = min(i, h - 1 - i)
        corte = max(0, r - de_borda)
        if r >= 3 and de_borda == 0:
            corte = r
        d.line((x + corte, y + i, x + w - 1 - corte, y + i), fill=cor)

def nuvenzinha(d, x, y, cor, s=1):
    for dx, dy, w in [(4, 0, 4), (2, 1, 8), (9, 2, 3), (1, 2, 8), (0, 3, 14)]:
        d.rectangle((x + dx * s, y + dy * s, x + (dx + w) * s - 1, y + (dy + 1) * s - 1), fill=cor)

def estrelinhas(d, x, y, w, h, n, semente):
    r = random.Random(semente)
    for _ in range(n):
        px, py = x + r.randrange(w), y + r.randrange(h)
        d.point((px, py), fill=r.choice([rgb(0xFFFFFF, 210), rgb(0xBFD0FF, 160), rgb(0xFFE2B0, 190)]))

def moldura(d, x, y, w, h):
    redondo(d, x, y, w, h, TINTA, 3)
    redondo(d, x + 1, y + 1, w - 2, h - 2, MOLDURA, 3)
    d.line((x + 4, y + 1, x + w - 5, y + 1), fill=MOLDURA_L)
    redondo(d, x + 3, y + 3, w - 6, h - 6, NUVEM, 2)
    d.line((x + 5, y + h - 4, x + w - 6, y + h - 4), fill=NUVEM_S)

def cabecalho(d, x, y, w, alto=13):
    """Faixa de céu claro atrás do título (o texto do jogo é escuro)."""
    for i in range(w - 6):
        c = mistura(ALTO, i / max(w - 7, 1))
        d.line((x + 3 + i, y + 3, x + 3 + i, y + 3 + alto - 1), fill=c)
    d.line((x + 3, y + 3 + alto, x + w - 4, y + 3 + alto), fill=NUVEM_L)
    nuvenzinha(d, x + w - 24, y + 3 + alto - 4, NUVEM_L)
    nuvenzinha(d, x + w - 40, y + 3 + alto - 3, rgb(0xFFFFFF, 190) if False else NUVEM_L)
    d.rectangle((x + w - 10, y + 5, x + w - 7, y + 8), fill=SOL)
    d.rectangle((x + w - 9, y + 6, x + w - 8, y + 7), fill=SOL_L)

def slot(d, ix, iy, tam=18, destaque=False):
    """(ix, iy) é o canto do item de 16x16, como no jogo."""
    x, y = ix - (tam - 16) // 2, iy - (tam - 16) // 2
    if destaque:
        redondo(d, x - 2, y - 2, tam + 4, tam + 4, rgb(0xFFC45C, 110), 3)
        redondo(d, x - 1, y - 1, tam + 2, tam + 2, CORAL, 2)
    redondo(d, x, y, tam, tam, SLOT, 1)
    d.line((x + 1, y, x + tam - 2, y), fill=SLOT_S); d.line((x, y + 1, x, y + tam - 2), fill=SLOT_S)
    d.line((x + 1, y + 1, x + tam - 2, y + 1), fill=SLOT_M)
    d.line((x + 1, y + tam - 1, x + tam - 2, y + tam - 1), fill=SLOT_L)
    d.line((x + tam - 1, y + 1, x + tam - 1, y + tam - 2), fill=SLOT_L)

def grade(d, ix, iy, col, lin):
    for r in range(lin):
        for c in range(col):
            slot(d, ix + c * 18, iy + r * 18)

def mochila(d, y=84, x=8, separador=True):
    if separador:
        for i in range(9 * 18 - 2):
            d.point((x + i, y - 2), fill=mistura(POENTE, i / 159) if 0 <= i < 160 else NUVEM_S)
    grade(d, x, y, 9, 3)
    grade(d, x, y + 58, 9, 1)

def seta(d, x, y, cores=None, ate=24, w=24):
    """Seta de 24x16; com cores é o progresso aceso."""
    for i in range(min(ate, w)):
        cor = mistura(cores, i / (w - 1)) if cores else NUVEM_S
        if i < w - 9:
            d.line((x + i, y + 6, x + i, y + 9), fill=cor)
        else:
            m = w - 1 - i
            d.line((x + i, y + 8 - m - 1, x + i, y + 7 + m + 1), fill=cor)

def chama(d, x, y, aceso):
    perfil = [(6, 7), (6, 8), (5, 8), (5, 9), (4, 9), (3, 9), (3, 10), (2, 11), (1, 11), (1, 12), (1, 12), (2, 11), (3, 10), (4, 9)]
    for i, (a, b) in enumerate(perfil):
        cor = mistura([ROSA, CORAL, SOL], i / 13) if aceso else NUVEM_S
        d.line((x + a, y + i, x + b, y + i), fill=cor)
    if aceso:
        for i, (a, b) in enumerate([(6, 7), (5, 8), (5, 8), (4, 9), (5, 8)]):
            d.line((x + a, y + 8 + i, x + b, y + 8 + i), fill=SOL_L)

def mais(d, x, y):
    redondo(d, x + 5, y, 4, 14, NUVEM_E, 1)
    redondo(d, x, y + 5, 14, 4, NUVEM_E, 1)

def noite(d, x, y, w, h, semente, estrelas=True):
    redondo(d, x - 1, y - 1, w + 2, h + 2, SLOT_L, 2)
    redondo(d, x, y, w, h, NOITE, 1)
    for i in range(h // 2):
        d.line((x + 1, y + h - 2 - i, x + w - 2, y + h - 2 - i), fill=mistura([NOITE2, NOITE], i / max(h // 2 - 1, 1)))
    if estrelas:
        estrelinhas(d, x + 1, y + 1, w - 2, h - 2, max(4, w * h // 260), semente)

# ---------------- telas ----------------
telas = {}

def tela(nome, fn, w=176, h=166, tam=(256, 256), topo=13):
    im, d = nova(*tam)
    moldura(d, 0, 0, w, h)
    cabecalho(d, 0, 0, w, topo)
    fn(d)
    telas[nome] = (im, w, h)

def inventario(d):
    for i in range(4):
        slot(d, 8, 8 + i * 18)
    # Janela com o entardecer atrás do seu boneco.
    redondo(d, 25, 6, 53, 74, SLOT_L, 3)
    for i in range(72):
        d.line((26, 7 + i, 76, 7 + i), fill=mistura([NOITE2, LILAS, ROSA, CORAL, SOL], i / 66))
    estrelinhas(d, 27, 8, 48, 18, 14, 3)
    d.rectangle((58, 56, 65, 63), fill=SOL_L)
    nuvenzinha(d, 29, 30, rgb(0xFFD9E6)); nuvenzinha(d, 56, 44, rgb(0xFFE3CC))
    for i in range(50):
        alt = 7 + int(3 * math.sin(i * 0.23) + 2 * math.sin(i * 0.61))
        alt -= alt % 2
        d.line((26 + i, 78 - alt, 26 + i, 78), fill=TINTA)
    slot(d, 77, 62)
    grade(d, 98, 18, 2, 2)
    seta(d, 135, 28, w=17, ate=17)
    slot(d, 154, 28, 18, True)
    mochila(d)

tela('inventory', inventario)

def bancada(d):
    redondo(d, 26, 16, 60, 56, NUVEM_S, 3)
    grade(d, 30, 17, 3, 3)
    seta(d, 90, 35)
    slot(d, 124, 35, 26, True)
    mochila(d)

tela('crafting_table', bancada)

def fornalha(d):
    slot(d, 56, 17); chama(d, 56, 36, False); slot(d, 56, 53)
    seta(d, 79, 34); slot(d, 116, 35, 26, True); mochila(d)

for n in ['furnace', 'blast_furnace', 'smoker']:
    tela(n, fornalha)

def bau6(d):
    grade(d, 8, 18, 9, 6)
    mochila(d, 140, separador=False)
    for i in range(160):
        d.point((8 + i, 127), fill=mistura(POENTE, i / 159))

tela('generic_54', bau6, 176, 222)
tela('shulker_box', lambda d: (grade(d, 8, 18, 9, 3), mochila(d)))
tela('dispenser', lambda d: (redondo(d, 58, 15, 60, 58, NUVEM_S, 3), grade(d, 62, 17, 3, 3), mochila(d)))
tela('hopper', lambda d: (grade(d, 44, 20, 5, 1), mochila(d, 51)), 176, 133)
tela('crafter', lambda d: (grade(d, 26, 17, 3, 3), slot(d, 134, 35, 26, True), mochila(d)))

def pocao(d):
    for x, y in [(56, 51), (79, 58), (102, 51), (79, 17), (17, 17)]:
        slot(d, x, y)
    for x, y, w, h in [(86, 35, 2, 21), (63, 42, 25, 2), (86, 42, 25, 2)]:
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=NUVEM_S)
    d.rectangle((60, 44, 77, 47), fill=NUVEM_S)
    mochila(d)

tela('brewing_stand', pocao)
tela('anvil', lambda d: (slot(d, 27, 47), mais(d, 53, 48), slot(d, 76, 47), seta(d, 101, 47), slot(d, 134, 47, 18, True), mochila(d)))
tela('enchanting_table', lambda d: (slot(d, 15, 47), slot(d, 35, 47), noite(d, 60, 14, 108, 57, 11), mochila(d)))
tela('grindstone', lambda d: (slot(d, 49, 19), slot(d, 49, 40), seta(d, 92, 33), slot(d, 129, 34, 18, True), mochila(d)))
tela('smithing', lambda d: (slot(d, 8, 48), slot(d, 26, 48), slot(d, 44, 48), seta(d, 68, 48), slot(d, 98, 48, 18, True), mochila(d)))
tela('stonecutter', lambda d: (slot(d, 20, 33), noite(d, 52, 14, 64, 54, 5), noite(d, 119, 15, 12, 54, 6, False), slot(d, 143, 33, 26, True), mochila(d)))
tela('cartography_table', lambda d: (slot(d, 15, 15), mais(d, 16, 34), slot(d, 15, 52), noite(d, 66, 13, 66, 66, 8), slot(d, 145, 39, 26, True), mochila(d)))
tela('loom', lambda d: (slot(d, 13, 26), slot(d, 33, 26), slot(d, 23, 45), noite(d, 60, 13, 56, 56, 9), noite(d, 119, 13, 12, 56, 10, False), noite(d, 140, 7, 22, 42, 12), slot(d, 143, 58, 18, True), mochila(d)))

# Cavalo: a grade do baú vem do sprite container/horse/chest_slots.
def cavalo(d):
    slot(d, 8, 18); slot(d, 8, 36); noite(d, 26, 18, 52, 52, 14); noite(d, 80, 18, 90, 52, 15, False); mochila(d)

tela('horse', cavalo)
tela('nautilus', cavalo)

def aldeao(d):
    d.line((100, 4, 100, 161), fill=NUVEM_S)
    noite(d, 5, 18, 88, 140, 21, False)
    noite(d, 94, 18, 6, 140, 22, False)
    slot(d, 136, 37); slot(d, 162, 37); seta(d, 186, 36); slot(d, 220, 37, 18, True)
    mochila(d, 84, 108)

tela('villager', aldeao, 276, 166, (512, 256))

def farol(d):
    noite(d, 6, 6, 218, 122, 31)
    d.line((110, 12, 110, 120), fill=MOLDURA)
    redondo(d, 6, 129, 218, 1, NUVEM_S, 0)
    slot(d, 136, 110)
    mochila(d, 137, 36, False)

tela('beacon', farol, 230, 219)

def criativo(nome, fn):
    im, d = nova(256, 256)
    moldura(d, 0, 0, 195, 136)
    cabecalho(d, 0, 0, 195, 13)
    fn(d)
    telas['creative_inventory/' + nome] = (im, 195, 136)

criativo('tab_items', lambda d: (grade(d, 9, 18, 9, 5), noite(d, 175, 18, 12, 110, 41, False), grade(d, 9, 112, 9, 1)))
criativo('tab_item_search', lambda d: (noite(d, 81, 5, 88, 10, 42, False), grade(d, 9, 18, 9, 5), noite(d, 175, 18, 12, 110, 43, False), grade(d, 9, 112, 9, 1)))

def mochila_criativa(d):
    for x, y in [(54, 6), (54, 33), (108, 6), (108, 33), (35, 20)]:
        slot(d, x, y)
    noite(d, 73, 6, 32, 43, 44)
    grade(d, 9, 54, 9, 3)
    grade(d, 9, 112, 9, 1)
    slot(d, 173, 112)
    for i in range(10):
        d.point((176 + i, 115 + i), fill=ERRO); d.point((185 - i, 115 + i), fill=ERRO)

criativo('tab_inventory', mochila_criativa)

# Livro de receitas: céu de fim de tarde, porque o texto dele é claro.
def livro():
    im, d = nova(256, 256)
    x, y, w, h = 1, 1, 147, 166
    redondo(d, x, y, w, h, TINTA, 3)
    redondo(d, x + 1, y + 1, w - 2, h - 2, MOLDURA, 3)
    d.line((x + 4, y + 1, x + w - 5, y + 1), fill=MOLDURA_L)
    for i in range(h - 8):
        d.line((x + 4, y + 4 + i, x + w - 5, y + 4 + i), fill=mistura([NOITE, NOITE2, rgb(0x3B3A78), rgb(0x6A4A88)], i / (h - 9)))
    estrelinhas(d, x + 6, y + 5, w - 12, 60, 40, 7)
    redondo(d, x + 22, y + 11, 87, 18, NOITE, 2)
    for i in range(w - 16):
        d.point((x + 8 + i, y + h - 7), fill=mistura(POENTE, i / (w - 17)))
    return im

# ---------------- sprites ----------------
sprites = {}
metas = {}

def sprite(nome, w, h, fn=None, nine=None, esticar=False):
    im, d = nova(w, h)
    if fn:
        fn(d)
    sprites[nome] = im
    if nine is not None:
        s = {"type": "nine_slice", "width": w, "height": h, "border": nine}
        if esticar:
            s["stretch_inner"] = True
        metas[nome] = {"gui": {"scaling": s}}

def pilula(w, h, borda, corpo, brilho, sombra=None):
    def f(d):
        redondo(d, 0, 0, w, h, borda, 2)
        redondo(d, 1, 1, w - 2, h - 2, corpo, 2)
        d.line((3, 1, w - 4, 1), fill=brilho)
        if sombra:
            d.line((3, h - 2, w - 4, h - 2), fill=sombra)
    return f

# Botões, campos e controles (aparecem em todos os menus).
sprite('widget/button', 200, 20, pilula(200, 20, TINTA, rgb(0x46528F), rgb(0x8592D0), rgb(0x2E3766)), 3)
sprite('widget/button_highlighted', 200, 20, pilula(200, 20, SOL_L, rgb(0x6B5CA8), rgb(0xFFB28A), rgb(0x4A3F80)), 3)
sprite('widget/button_disabled', 200, 20, pilula(200, 20, TINTA, rgb(0x2A2F4E), rgb(0x3C4266)), 3)
sprite('widget/slider', 200, 20, pilula(200, 20, TINTA, rgb(0x222850), rgb(0x343C70)), 3)
sprite('widget/slider_highlighted', 200, 20, pilula(200, 20, SOL_L, rgb(0x222850), rgb(0x343C70)), 3)
sprite('widget/slider_handle', 8, 20, pilula(8, 20, TINTA, rgb(0x9AA8E8), BRANCO), 2)
sprite('widget/slider_handle_highlighted', 8, 20, pilula(8, 20, SOL_L, CORAL, SOL), 2)
sprite('widget/text_field', 200, 20, pilula(200, 20, rgb(0x7E89B8), NOITE, NOITE), 1)
sprite('widget/text_field_highlighted', 200, 20, pilula(200, 20, SOL, NOITE, NOITE), 1)
sprite('widget/scroller', 6, 32, pilula(6, 32, TINTA, rgb(0x9AA8E8), BRANCO), 1)
sprite('widget/scroller_background', 6, 32, lambda d: d.rectangle((0, 0, 5, 31), fill=rgb(0x10142E, 200)), 1)

# Caixas de dica.
sprite('tooltip/background', 100, 100, lambda d: redondo(d, 7, 7, 86, 86, rgb(0x141A3C, 242), 2), 9, True)

def aro(d):
    for i in range(84):
        c = mistura(POENTE, i / 83)
        d.point((8, 8 + i), fill=c); d.point((91, 8 + i), fill=c)
    d.line((9, 8, 90, 8), fill=POENTE[0]); d.line((9, 91, 90, 91), fill=POENTE[-1])

sprite('tooltip/frame', 100, 100, aro, 10, True)
sprite('container/inventory/effect_background', 32, 32, pilula(32, 32, TINTA, NUVEM, NUVEM_L, NUVEM_S), 4)
sprite('container/inventory/effect_background_ambient', 32, 32, pilula(32, 32, MENTA, NUVEM, NUVEM_L, NUVEM_S), 4)

# Espaço sob o cursor: brilho suave atrás e aro por cima.
sprite('container/slot_highlight_back', 24, 24, lambda d: redondo(d, 3, 3, 18, 18, rgb(0xFFE7A8, 150), 2))

def aro_slot(d):
    d.line((5, 3, 18, 3), fill=SOL_L); d.line((5, 20, 18, 20), fill=CORAL)
    d.line((3, 5, 3, 18), fill=SOL); d.line((20, 5, 20, 18), fill=SOL)
    for p in [(4, 4), (19, 4), (4, 19), (19, 19)]:
        d.point(p, fill=SOL)

sprite('container/slot_highlight_front', 24, 24, aro_slot)

# Progressos.
for f in ['furnace', 'blast_furnace', 'smoker']:
    sprite(f'container/{f}/burn_progress', 24, 16, lambda d: seta(d, 0, 0, [SOL, CORAL, ROSA]))
    sprite(f'container/{f}/lit_progress', 14, 14, lambda d: chama(d, 0, 0, True))

def descida(d):
    for i in range(28):
        d.line((2, i, 6, i), fill=mistura([LILAS, ROSA, CORAL, SOL], i / 27))
    for i in range(4):
        d.line((1 + i, 23 + i, 7 - i, 23 + i), fill=SOL)

sprite('container/brewing_stand/brew_progress', 9, 28, descida)

def bolhas(d):
    for x, y, s in [(2, 23, 4), (6, 18, 3), (3, 13, 4), (5, 7, 3), (2, 2, 3)]:
        redondo(d, x, y, s + 1, s + 1, rgb(0x8FD8F0), 1); d.point((x + 1, y + 1), fill=BRANCO)

sprite('container/brewing_stand/bubbles', 12, 29, bolhas)
sprite('container/brewing_stand/fuel_length', 18, 4, lambda d: [d.line((i, 0, i, 3), fill=mistura([CORAL, SOL], i / 17)) for i in range(18)])

def xis(d):
    for i in range(13):
        d.rectangle((7 + i, 4 + i, 8 + i, 5 + i), fill=ERRO); d.rectangle((19 - i, 4 + i, 20 - i, 5 + i), fill=ERRO)

for f in ['anvil', 'smithing', 'grindstone', 'cartography_table', 'loom']:
    sprite(f'container/{f}/error', 28, 21, xis)
sprite('container/anvil/text_field', 110, 16, pilula(110, 16, SOL, NOITE, NOITE))
sprite('container/anvil/text_field_disabled', 110, 16, pilula(110, 16, NUVEM_E, rgb(0x4A5178), rgb(0x4A5178)))

# Encantamento.
sprite('container/enchanting_table/enchantment_slot', 108, 19, pilula(108, 19, TINTA, rgb(0xD9D0F2), BRANCO, rgb(0xAFA0DA)))
sprite('container/enchanting_table/enchantment_slot_highlighted', 108, 19, pilula(108, 19, SOL, rgb(0x6B5CA8), rgb(0xA893E0), rgb(0x4A3F80)))
sprite('container/enchanting_table/enchantment_slot_disabled', 108, 19, pilula(108, 19, TINTA, rgb(0x4B5076), rgb(0x61678F), rgb(0x3A3E60)))
for nivel in (1, 2, 3):
    for apagado in (False, True):
        def gema(d, nivel=nivel, apagado=apagado):
            cor = rgb(0x6A7096) if apagado else [MENTA, rgb(0x8FD8F0), LILAS][nivel - 1]
            for i in range(6):
                d.line((7 - i, 2 + i, 8 + i, 2 + i), fill=cor); d.line((7 - i, 13 - i, 8 + i, 13 - i), fill=cor)
            for k in range(nivel):
                x = 8 - nivel * 2 + k * 4 + 0
                d.rectangle((x, 7, x + 1, 8), fill=TINTA)
        sprite(f'container/enchanting_table/level_{nivel}' + ('_disabled' if apagado else ''), 16, 16, gema)

# Cortador, tear, aldeão e inventário criativo: botões e barras de rolagem.
for nome, corpo, borda in [('recipe', NUVEM, NUVEM_E), ('recipe_selected', SOL_L, CORAL), ('recipe_highlighted', rgb(0xDCCBF7), LILAS)]:
    sprite(f'container/stonecutter/{nome}', 16, 18, pilula(16, 18, borda, corpo, BRANCO))
for nome, corpo, borda in [('pattern', NUVEM, NUVEM_E), ('pattern_selected', SOL_L, CORAL), ('pattern_highlighted', rgb(0xDCCBF7), LILAS)]:
    sprite(f'container/loom/{nome}', 14, 14, pilula(14, 14, borda, corpo, BRANCO))
for pasta in ['stonecutter', 'loom', 'creative_inventory']:
    sprite(f'container/{pasta}/scroller', 12, 15, pilula(12, 15, TINTA, CORAL, SOL, ROSA))
    sprite(f'container/{pasta}/scroller_disabled', 12, 15, pilula(12, 15, TINTA, rgb(0x555B85), rgb(0x6E749E)))
sprite('container/villager/scroller', 6, 27, pilula(6, 27, TINTA, CORAL, SOL))
sprite('container/villager/scroller_disabled', 6, 27, pilula(6, 27, TINTA, rgb(0x555B85), rgb(0x6E749E)))

def setinha(cor, cortada=False):
    def f(d):
        d.rectangle((0, 3, 5, 5), fill=cor)
        for i in range(5):
            d.line((5 + i, i, 5 + i, 8 - i), fill=cor)
        if cortada:
            for i in range(9):
                d.point((i, 8 - i), fill=ERRO)
    return f

sprite('container/villager/trade_arrow', 10, 9, setinha(SOL))
sprite('container/villager/trade_arrow_out_of_stock', 10, 9, setinha(NUVEM_E, True))
sprite('container/villager/out_of_stock', 28, 21, xis)
sprite('container/villager/discount_strikethrough', 9, 2, lambda d: d.rectangle((0, 0, 8, 1), fill=ERRO))

def barra(cores):
    def f(d):
        for i in range(102):
            d.line((i, 0, i, 4), fill=mistura(cores, i / 101))
        d.line((0, 4, 101, 4), fill=rgb(0x000000, 70))
    return f

sprite('container/villager/experience_bar_background', 102, 5, barra([SLOT_S, SLOT_S]))
sprite('container/villager/experience_bar_current', 102, 5, barra([MENTA, rgb(0x8FD8F0)]))
sprite('container/villager/experience_bar_result', 102, 5, barra([SOL, SOL_L]))

# Farol.
for nome, corpo, borda in [('button', rgb(0x46528F), MOLDURA_L), ('button_selected', CORAL, SOL_L),
                           ('button_highlighted', rgb(0x6B5CA8), SOL), ('button_disabled', rgb(0x2A2F4E), rgb(0x3C4266))]:
    sprite(f'container/beacon/{nome}', 22, 22, pilula(22, 22, borda, corpo, borda))

def certo(d):
    for i in range(4):
        d.rectangle((4 + i, 8 + i, 5 + i, 9 + i), fill=MENTA)
    for i in range(7):
        d.rectangle((7 + i, 11 - i, 8 + i, 12 - i), fill=MENTA)

sprite('container/beacon/confirm', 18, 18, certo)

def cancela(d):
    for i in range(9):
        d.rectangle((4 + i, 4 + i, 5 + i, 5 + i), fill=ERRO); d.rectangle((12 - i, 4 + i, 13 - i, 5 + i), fill=ERRO)

sprite('container/beacon/cancel', 18, 18, cancela)

# Fabricador.
sprite('container/crafter/disabled_slot', 18, 18, lambda d: (redondo(d, 0, 0, 18, 18, rgb(0x3A4068), 1), [d.point((3 + i, 3 + i), fill=CORAL) or d.point((14 - i, 3 + i), fill=CORAL) for i in range(12)]))
for nome, cor in [('powered_redstone', ERRO), ('unpowered_redstone', NUVEM_E)]:
    sprite(f'container/crafter/{nome}', 16, 16, lambda d, cor=cor: seta(d, 0, 0, [cor, cor], w=16, ate=16))

sprite('container/horse/chest_slots', 90, 54, lambda d: grade(d, 1, 1, 5, 3))

# Abas do criativo: a de cima encaixa na moldura por baixo, e vice-versa.
def aba(cima, marcada):
    def f(d):
        im_w, im_h = 26, 32
        corpo = NUVEM if marcada else NUVEM_E
        y0 = 0 if marcada else (2 if cima else 0)
        h = 32 if marcada else 30
        if cima:
            redondo(d, 0, y0, 26, h + 4, TINTA, 3); redondo(d, 1, y0 + 1, 24, h + 4, MOLDURA, 3)
            redondo(d, 3, y0 + 3, 20, h + 4, corpo, 2)
            if marcada:
                d.rectangle((3, 28, 22, 31), fill=corpo)
                d.line((5, y0 + 3, 20, y0 + 3), fill=CORAL)
        else:
            redondo(d, 0, -4, 26, h + 4 - (0 if marcada else 0), TINTA, 3); redondo(d, 1, -4, 24, h + 3, MOLDURA, 3)
            redondo(d, 3, -4, 20, h + 1, corpo, 2)
            if marcada:
                d.rectangle((3, 0, 22, 3), fill=corpo)
                d.line((5, h - 4, 20, h - 4), fill=CORAL)
    return f

for cima in (True, False):
    for marcada in (True, False):
        for i in range(1, 8):
            sprite(f"container/creative_inventory/tab_{'top' if cima else 'bottom'}_{'selected' if marcada else 'unselected'}_{i}", 26, 32, aba(cima, marcada))

# Livro de receitas.
for nome, corpo, borda in [('slot_craftable', rgb(0xD9E2FF), rgb(0x8592D0)), ('slot_uncraftable', rgb(0x8A5A78), rgb(0xE5727A)),
                           ('slot_many_craftable', rgb(0xD9E2FF), SOL), ('slot_many_uncraftable', rgb(0x8A5A78), CORAL)]:
    def celula(d, corpo=corpo, borda=borda, muitos='many' in nome):
        if muitos:
            redondo(d, 3, 3, 22, 22, borda, 2)
        redondo(d, 0, 0, 23 if muitos else 24, 23 if muitos else 24, borda, 3)
        redondo(d, 1, 1, 21 if muitos else 22, 21 if muitos else 22, corpo, 2)
    sprite(f'recipe_book/{nome}', 25, 25, celula)
sprite('recipe_book/slot_highlight_back', 25, 25, lambda d: redondo(d, 1, 1, 22, 22, rgb(0xFFE7A8, 160), 2))

def aro_receita(d):
    d.line((3, 0, 20, 0), fill=SOL_L); d.line((3, 23, 20, 23), fill=SOL)
    d.line((0, 3, 0, 20), fill=SOL_L); d.line((23, 3, 23, 20), fill=SOL)
    for p in [(1, 1), (2, 1), (1, 2), (22, 1), (21, 1), (22, 2), (1, 22), (2, 22), (1, 21), (22, 22), (21, 22), (22, 21)]:
        d.point(p, fill=SOL)

sprite('recipe_book/slot_highlight_front', 25, 25, aro_receita)
sprite('recipe_book/tab', 35, 27, pilula(35, 27, TINTA, rgb(0x46528F), rgb(0x8592D0), rgb(0x2E3766)))

def aba_marcada(d):
    pilula(35, 27, TINTA, rgb(0xE9EDF8), BRANCO, NUVEM_S)(d)
    d.rectangle((2, 4, 3, 22), fill=CORAL)

sprite('recipe_book/tab_selected', 35, 27, aba_marcada)
for prefixo in ['', 'furnace_']:
    for ligado in (True, False):
        for hl in (False, True):
            def filtro(d, ligado=ligado, hl=hl, fornalha=bool(prefixo)):
                pilula(26, 16, SOL_L if hl else TINTA, MENTA if ligado else rgb(0x46528F), BRANCO if ligado else rgb(0x8592D0))(d)
                cor = TINTA if ligado else NUVEM
                if fornalha:
                    for i, (a, b) in enumerate([(12, 13), (11, 14), (10, 14), (9, 15), (9, 16), (10, 15), (11, 14)]):
                        d.line((a, 4 + i, b, 4 + i), fill=cor)
                else:
                    for gx in range(3):
                        for gy in range(3):
                            d.rectangle((9 + gx * 3, 4 + gy * 3, 10 + gx * 3, 5 + gy * 3), fill=cor)
            sprite(f"recipe_book/{prefixo}filter_{'enabled' if ligado else 'disabled'}{'_highlighted' if hl else ''}", 26, 16, filtro)

def pagina(dir_, hl):
    def f(d):
        cor = SOL if hl else NUVEM
        for i in range(7):
            x = 3 + i if dir_ > 0 else 8 - i
            d.line((x, 2 + i, x, 14 - i), fill=cor)
    return f

for nome, dir_ in [('page_forward', 1), ('page_backward', -1)]:
    sprite(f'recipe_book/{nome}', 12, 17, pagina(dir_, False))
    sprite(f'recipe_book/{nome}_highlighted', 12, 17, pagina(dir_, True))

def livrinho(hl):
    def f(d):
        pilula(20, 18, SOL_L if hl else TINTA, CORAL if hl else rgb(0x46528F), SOL if hl else rgb(0x8592D0))(d)
        d.rectangle((5, 4, 14, 13), fill=NUVEM_L); d.line((9, 4, 9, 13), fill=NUVEM_E)
        for y in (6, 8, 10):
            d.line((6, y, 8, y), fill=LILAS); d.line((11, y, 13, y), fill=LILAS)
    return f

sprite('recipe_book/button', 20, 18, livrinho(False))
sprite('recipe_book/button_highlighted', 20, 18, livrinho(True))
sprite('recipe_book/overlay_recipe', 32, 32, pilula(32, 32, SOL, NOITE2, rgb(0x46528F)), 4)
for fam in ['crafting', 'furnace']:
    for desl in (False, True):
        for hl in (False, True):
            corpo = rgb(0x8A5A78) if desl else rgb(0xD9E2FF)
            sprite(f"recipe_book/{fam}_overlay{'_disabled' if desl else ''}{'_highlighted' if hl else ''}", 24, 24,
                   pilula(24, 24, SOL if hl else SLOT_S, corpo, BRANCO if not desl else rgb(0xB07A96)))

# Barra de itens: vidro escuro com um fio de entardecer.
def hotbar(d):
    redondo(d, 0, 0, 182, 22, rgb(0x141A3C, 215), 3)
    for i in range(9):
        redondo(d, 2 + i * 20, 2, 18, 18, rgb(0x5A689E, 120), 2)
        d.line((4 + i * 20, 2, 17 + i * 20, 2), fill=rgb(0xC9DBFA, 120))
    for i in range(176):
        d.point((3 + i, 21), fill=mistura(POENTE, i / 175))

sprite('hud/hotbar', 182, 22, hotbar)

def escolhido(d):
    redondo(d, 0, 0, 24, 23, SOL_L, 3)
    d.rectangle((2, 2, 21, 20), fill=(0, 0, 0, 0))
    d.rectangle((1, 2, 1, 20), fill=CORAL); d.rectangle((22, 2, 22, 20), fill=CORAL)
    d.rectangle((2, 21, 21, 21), fill=ROSA)

sprite('hud/hotbar_selection', 24, 23, escolhido)

# ---------------- céu do End ----------------
def ceu_do_end(n=128):
    """Nebulosa sem emendas. O jogo a escurece para 16%, então as cores são fortes."""
    r = random.Random(77)
    def grade_ruido(p):
        g = [[r.random() for _ in range(p)] for _ in range(p)]
        def f(x, y):
            x, y = x * p / n, y * p / n
            i, j = int(x), int(y); fx, fy = x - i, y - j
            fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
            a = g[j % p][i % p] * (1 - fx) + g[j % p][(i + 1) % p] * fx
            b = g[(j + 1) % p][i % p] * (1 - fx) + g[(j + 1) % p][(i + 1) % p] * fx
            return a * (1 - fy) + b * fy
        return f
    a, b, c, e = grade_ruido(3), grade_ruido(7), grade_ruido(16), grade_ruido(4)
    im = Image.new('RGB', (n, n))
    px = im.load()
    for y in range(n):
        for x in range(n):
            nev = a(x, y) * 0.55 + b(x, y) * 0.3 + c(x, y) * 0.15
            k = max(0.0, (nev - 0.40) * 2.6)
            t = max(0.0, (e(x, y) - 0.55) * 2.4) * max(0.0, (b(x, y) - 0.35) * 1.6)
            cor = [38 + 190 * k + 20 * t, 22 + 70 * k + 210 * t, 66 + 255 * k + 190 * t]
            px[x, y] = tuple(min(255, int(v)) for v in cor)
    for _ in range(55):
        x, y = r.randrange(n), r.randrange(n)
        px[x, y] = r.choice([(255, 255, 255), (200, 255, 245), (255, 220, 255)])
    return im

# ---------------- pacote ----------------
def icone():
    im, d = nova(64, 64)
    for y in range(64):
        d.line((0, y, 63, y), fill=mistura([NOITE2, LILAS, ROSA, CORAL, SOL], y / 58))
    estrelinhas(d, 2, 2, 60, 20, 20, 1)
    moldura(d, 12, 24, 40, 34); cabecalho(d, 12, 24, 40, 8)
    grade(d, 16, 39, 2, 1); slot(d, 34, 39, 18, True)
    return im

mcmeta = {"pack": {"description": "Céu de Verão: Janela de Verão", "min_format": [97, 0], "max_format": [104, 0]}}

def gravar():
    with zipfile.ZipFile('../ceu_de_verao_interface.zip', 'w', zipfile.ZIP_DEFLATED) as z:
        def put(n, im):
            b = io.BytesIO(); im.save(b, 'PNG'); z.writestr(n, b.getvalue())
        z.writestr('pack.mcmeta', json.dumps(mcmeta, ensure_ascii=False))
        put('pack.png', icone())
        base = 'assets/minecraft/textures/'
        for n, (im, _, _) in telas.items():
            put(f'{base}gui/container/{n}.png', im)
        put(base + 'gui/recipe_book.png', livro())
        for n, im in sprites.items():
            put(f'{base}gui/sprites/{n}.png', im)
            if n in metas:
                z.writestr(f'{base}gui/sprites/{n}.png.mcmeta', json.dumps(metas[n]))
        put(base + 'environment/end_sky.png', ceu_do_end())

# ---------------- prévia ----------------
def previa():
    def corte(n):
        im, w, h = telas[n]
        return im.crop((0, 0, w, h))
    bau = Image.new('RGBA', (176, 167), (0, 0, 0, 0))
    bau.paste(telas['generic_54'][0].crop((0, 0, 176, 71)), (0, 0))
    bau.paste(telas['generic_54'][0].crop((0, 126, 176, 222)), (0, 71))
    forn = corte('furnace')
    forn.alpha_composite(sprites['container/furnace/lit_progress'], (56, 36))
    forn.alpha_composite(sprites['container/furnace/burn_progress'].crop((0, 0, 16, 16)), (79, 34))
    enc = corte('enchanting_table')
    for i, k in enumerate(['enchantment_slot', 'enchantment_slot_highlighted', 'enchantment_slot_disabled']):
        enc.alpha_composite(sprites['container/enchanting_table/' + k], (60, 14 + 19 * i))
        enc.alpha_composite(sprites[f'container/enchanting_table/level_{i + 1}' + ('_disabled' if i == 2 else '')], (61, 15 + 19 * i))
    rl = livro().crop((1, 1, 148, 167))
    for i in range(20):
        n = 'slot_craftable' if i % 3 else ('slot_uncraftable' if i % 2 else 'slot_many_craftable')
        rl.alpha_composite(sprites['recipe_book/' + n], (11 + 25 * (i % 5), 31 + 25 * (i // 5)))
    rl.alpha_composite(sprites['recipe_book/filter_enabled'], (110, 12))
    rl.alpha_composite(sprites['recipe_book/page_forward'], (93, 137))
    rl.alpha_composite(sprites['recipe_book/page_backward'], (38, 137))
    cri = Image.new('RGBA', (195, 190), (0, 0, 0, 0))
    for i in range(6):
        cri.alpha_composite(sprites['container/creative_inventory/tab_top_unselected_1'], (i * 27, 0))
    cri.alpha_composite(corte('creative_inventory/tab_items'), (0, 28))
    cri.alpha_composite(sprites['container/creative_inventory/tab_top_selected_1'], (0, 0))
    cri.alpha_composite(sprites['container/creative_inventory/scroller'], (175, 46))
    lista = [corte('inventory'), rl, corte('crafting_table'), bau, forn, enc,
             corte('brewing_stand'), corte('beacon'), corte('villager'), cri]
    W, H = 900, 640
    p = Image.new('RGBA', (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(p)
    for y in range(H):
        d.line((0, y, W, y), fill=mistura([rgb(0x2B3A78), rgb(0x5A63A8), rgb(0xB57CA8), rgb(0xE89A80)], y / H))
    pos = [(10, 10), (196, 10), (353, 10), (539, 10), (10, 190), (196, 190), (382, 190), (568, 190), (10, 420), (300, 410)]
    for im, xy in zip(lista, pos):
        p.alpha_composite(im, xy)
    hb = sprites['hud/hotbar'].copy(); hb.alpha_composite(sprites['hud/hotbar_selection'].crop((0, 0, 22, 22)), (20, 0))
    p.alpha_composite(hb, (520, 610))
    by = 430
    for i, n in enumerate(['widget/button', 'widget/button_highlighted', 'widget/button_disabled']):
        p.alpha_composite(sprites[n].crop((0, 0, 120, 20)), (520, by + i * 26))
    p.alpha_composite(sprites['recipe_book/button'], (650, by))
    p.alpha_composite(ceu_do_end().convert('RGBA'), (690, 430))
    p.resize((W * 2, H * 2), Image.NEAREST).save('../previa_interface.png')

if __name__ == '__main__':
    gravar()
    previa()
    print(len(telas), 'telas,', len(sprites), 'sprites')
