"""Gera o pacote de texturas da interface. Desenho próprio; só as posições dos espaços seguem o jogo."""
import json, zipfile, io
from PIL import Image, ImageDraw

NOITE=(28,38,72,255); NOITE2=(52,70,118,255); CREME=(238,226,204,255); CREME_L=(252,245,230,255)
CREME_S=(206,190,170,255); SLOT=(168,170,188,255); SLOT_E=(92,96,128,255); SLOT_L=(255,250,240,255)
CEU=[(58,92,170),(104,96,174),(176,104,160),(232,122,128),(248,158,96),(255,198,110)]
ESC=(34,44,78,255); LARANJA=(236,142,78,255)

def painel(d,w,h,x=0,y=0):
    d.rectangle((x+2,y,x+w-3,y+h-1),fill=NOITE); d.rectangle((x,y+2,x+w-1,y+h-3),fill=NOITE)
    d.rectangle((x+1,y+1,x+w-2,y+h-2),fill=NOITE)
    d.rectangle((x+2,y+2,x+w-3,y+h-3),fill=CREME)
    d.line((x+2,y+2,x+w-3,y+2),fill=CREME_L); d.line((x+2,y+2,x+2,y+h-3),fill=CREME_L)
    d.line((x+2,y+h-3,x+w-3,y+h-3),fill=CREME_S); d.line((x+w-3,y+2,x+w-3,y+h-3),fill=CREME_S)
def faixa(d,w,x=0,y=0):
    # fio de pôr do sol no topo; fino para não cobrir o título
    n=w-6
    for i in range(n):
        t=i/(n-1)*(len(CEU)-1); a=int(min(t,len(CEU)-2)); f=t-a
        c=tuple(int(CEU[a][k]*(1-f)+CEU[a+1][k]*f) for k in range(3))+(255,)
        d.point((x+3+i,y+3),fill=c); d.point((x+3+i,y+4),fill=c)
def slot(d,ix,iy,tam=18,acento=False):
    x,y=ix-(tam-16)//2,iy-(tam-16)//2
    d.rectangle((x,y,x+tam-1,y+tam-1),fill=SLOT)
    d.line((x,y,x+tam-1,y),fill=SLOT_E); d.line((x,y,x,y+tam-1),fill=SLOT_E)
    d.line((x,y+tam-1,x+tam-1,y+tam-1),fill=SLOT_L); d.line((x+tam-1,y,x+tam-1,y+tam-1),fill=SLOT_L)
    d.point((x,y),fill=NOITE2)
    if acento:
        d.rectangle((x-1,y-1,x+tam,y+tam),outline=LARANJA)
def grade(d,ix,iy,col,lin):
    for r in range(lin):
        for c in range(col): slot(d,ix+c*18,iy+r*18)
def mochila(d,y=84,x=8):
    d.line((x-1,y-3,x+9*18-2,y-3),fill=CREME_S)
    grade(d,x,y,9,3); grade(d,x,y+58,9,1)
def seta(d,x,y,w=22):
    d.rectangle((x,y+5,x+w-9,y+9),fill=CREME_S)
    for i in range(8): d.line((x+w-8+i,y+i,x+w-8+i,y+14-i),fill=CREME_S)
def chama(d,x,y):
    for i,(a,b) in enumerate([(6,7),(5,8),(5,8),(4,9),(3,9),(3,10),(2,11),(2,11),(2,11),(2,11),(3,10),(3,10),(4,9)]):
        d.line((x+a,y+i,x+b,y+i),fill=CREME_S)
def mais(d,x,y):
    d.rectangle((x+5,y,x+7,y+12),fill=CREME_S); d.rectangle((x,y+5,x+12,y+7),fill=CREME_S)
def escuro(d,x,y,w,h):
    d.rectangle((x,y,x+w-1,y+h-1),fill=ESC); d.rectangle((x,y,x+w-1,y+h-1),outline=NOITE)

def base(w=176,h=166,lado=256):
    im=Image.new('RGBA',(max(lado,512 if w>256 else 256),256),(0,0,0,0)); d=ImageDraw.Draw(im); painel(d,w,h); faixa(d,w); return im,d

telas={}
def tela(nome,fn,w=176,h=166):
    im,d=base(w,h); fn(d); telas[nome]=im

def inventario(d):
    for i in range(4): slot(d,8,8+i*18)
    escuro(d,26,7,51,72)
    for i,c in enumerate(CEU): d.rectangle((27,8+i*12,75,min(19+i*12,77)),fill=c+(255,))
    d.rectangle((27,68,75,77),fill=ESC)
    slot(d,77,62); grade(d,98,18,2,2); seta(d,134,29,17); slot(d,154,28,18,True); mochila(d)
tela('inventory',inventario)
tela('crafting_table',lambda d:(grade(d,30,17,3,3),seta(d,90,35),slot(d,124,35,26,True),mochila(d)))
for n in ['furnace','blast_furnace','smoker']:
    tela(n,lambda d:(slot(d,56,17),chama(d,56,36),slot(d,56,53),seta(d,79,34,24),slot(d,116,35,26,True),mochila(d)))
tela('generic_54',lambda d:(grade(d,8,18,9,6),mochila(d,140)),176,222)
tela('shulker_box',lambda d:(grade(d,8,18,9,3),mochila(d)))
tela('dispenser',lambda d:(grade(d,62,17,3,3),mochila(d)))
tela('hopper',lambda d:(grade(d,44,20,5,1),mochila(d,51)),176,133)
tela('crafter',lambda d:(grade(d,26,17,3,3),slot(d,134,35,26,True),mochila(d)))
def pocao(d):
    for x,y in [(56,51),(79,58),(102,51),(79,17),(17,17)]: slot(d,x,y)
    d.line((87,36,87,56),fill=CREME_S,width=2); d.line((64,44,87,44),fill=CREME_S,width=2); d.line((87,44,110,44),fill=CREME_S,width=2)
    mochila(d)
tela('brewing_stand',pocao)
tela('anvil',lambda d:(slot(d,27,47),mais(d,53,48),slot(d,76,47),seta(d,102,48),slot(d,134,47,18,True),mochila(d)))
tela('enchanting_table',lambda d:(slot(d,15,47),slot(d,35,47),escuro(d,59,13,110,59),mochila(d)))
tela('grindstone',lambda d:(slot(d,49,19),slot(d,49,40),seta(d,94,34),slot(d,129,34,18,True),mochila(d)))
tela('smithing',lambda d:(slot(d,8,48),slot(d,26,48),slot(d,44,48),seta(d,68,49),slot(d,98,48,18,True),mochila(d)))
tela('stonecutter',lambda d:(slot(d,20,33),escuro(d,51,13,66,56),escuro(d,118,14,14,56),slot(d,143,33,26,True),mochila(d)))
tela('cartography_table',lambda d:(slot(d,15,15),mais(d,17,34),slot(d,15,52),escuro(d,66,12,68,68),slot(d,145,39,26,True),mochila(d)))
tela('loom',lambda d:(slot(d,13,26),slot(d,33,26),slot(d,23,45),escuro(d,59,12,58,58),escuro(d,118,12,14,58),escuro(d,140,7,22,42),slot(d,143,57,18,True),mochila(d)))

# barra de itens do HUD
def hotbar():
    im=Image.new('RGBA',(182,22),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.rectangle((0,0,181,21),fill=(28,38,72,220))
    for i in range(9):
        x=1+i*20; d.rectangle((x+1,2,x+18,19),fill=(52,70,118,170),outline=(150,160,200,200))
    return im
def selecao():
    im=Image.new('RGBA',(24,23),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.rectangle((0,0,23,22),outline=NOITE); d.rectangle((1,1,22,21),outline=LARANJA); d.rectangle((2,2,21,20),outline=(255,214,130,255))
    return im

mcmeta={"pack":{"description":"Céu de Verão: interface","min_format":[104,0],"max_format":[104,0]}}
icone=Image.new('RGB',(64,64)); d=ImageDraw.Draw(icone)
for y in range(64):
    t=y/63*(len(CEU)-1); a=int(min(t,len(CEU)-2)); f=t-a
    d.line((0,y,63,y),fill=tuple(int(CEU[a][k]*(1-f)+CEU[a+1][k]*f) for k in range(3)))
d.rectangle((14,40,50,63),fill=(28,38,72)); d.rectangle((22,46,27,52),fill=(255,198,110)); d.rectangle((37,46,42,52),fill=(255,198,110))

with zipfile.ZipFile('../ceu_de_verao_interface.zip','w',zipfile.ZIP_DEFLATED) as z:
    def put(n,im):
        b=io.BytesIO(); im.save(b,'PNG'); z.writestr(n,b.getvalue())
    z.writestr('pack.mcmeta',json.dumps(mcmeta,ensure_ascii=False))
    put('pack.png',icone)
    for n,im in telas.items(): put(f'assets/minecraft/textures/gui/container/{n}.png',im)
    put('assets/minecraft/textures/gui/sprites/hud/hotbar.png',hotbar())
    put('assets/minecraft/textures/gui/sprites/hud/hotbar_selection.png',selecao())

# prévia
def recorte(n,h=166): return telas[n].crop((0,0,176,h))
bau=Image.new('RGBA',(176,167),(0,0,0,0)); bau.paste(telas['generic_54'].crop((0,0,176,71)),(0,0)); bau.paste(telas['generic_54'].crop((0,126,176,222)),(0,71))
lista=[recorte('inventory'),bau,recorte('crafting_table'),recorte('furnace')]
p=Image.new('RGBA',(176*2+30,167*2+30+32),(70,110,150,255))
for i,im in enumerate(lista): p.alpha_composite(im,(10+(i%2)*186,10+(i//2)*177))
hb=hotbar(); hb.alpha_composite(selecao().crop((0,0,22,22)),(20,0)); p.alpha_composite(hb,(100,p.height-28))
p.resize((p.width*3,p.height*3),Image.NEAREST).save('../previa_interface.png')
