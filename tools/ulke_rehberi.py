"""Ülke çizimleri için yapay zekâ komut rehberini veriden üretir: docs/ULKE_GORSEL_REHBERI.md

Çalıştırma (proje kökünden):  python tools/ulke_rehberi.py
Izgara düzeni tools/cizim_isle.gd içindeki izgara_boyu() ile aynı kuraldır.
"""
import json
import math
import os

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(KOK, "data")

ACIKLAMA = {
    # malzemeler
    "makarna": "a bundle of dry spaghetti pasta", "feslegen": "a sprig of fresh basil leaves",
    "mantar": "two brown mushrooms", "pirinc": "a small burlap sack of white rice",
    "ekmek": "a rustic bread loaf with two slices", "kahve": "a small cup of espresso coffee",
    "krema": "a bowl of whipped cream", "cilek": "two ripe strawberries", "yumurta": "two eggs, one cracked open",
    "tortilla": "a stack of soft corn tortillas", "fasulye": "a bowl of cooked black beans",
    "avokado": "an avocado cut in half with the pit", "tavuk": "a raw chicken drumstick on butcher paper",
    "misir": "a yellow corn cob with husk", "cikolata": "a chocolate bar with a broken piece",
    "baharat": "a small bowl of orange curry spice powder", "tereyagi": "a block of butter on a small dish",
    "patates": "two potatoes", "bezelye": "an open green pea pod with peas", "mango": "a ripe mango with a slice",
    "sut": "a glass bottle of milk", "seker": "a bowl of white sugar cubes",
    # yemekler
    "pizza": "a whole Margherita pizza with tomato, mozzarella and basil",
    "spagetti": "a plate of spaghetti with tomato sauce and basil",
    "lazanya": "a square slice of lasagna with visible layers and melted cheese",
    "risotto": "a bowl of creamy mushroom risotto",
    "bruschetta": "two bruschetta toasts topped with diced tomato and basil",
    "tiramisu": "a square slice of tiramisu dusted with cocoa",
    "gelato": "a cone with two scoops of strawberry gelato",
    "carbonara": "a plate of spaghetti carbonara with egg yolk and grated cheese",
    "taco": "two tacos with minced meat, tomato and lettuce",
    "burrito": "a burrito cut in half showing rice and beans",
    "quesadilla": "a quesadilla cut in triangles with melted cheese",
    "guakamole": "a stone bowl of guacamole with tortilla chips",
    "enchilada": "enchiladas with red sauce and melted cheese on a plate",
    "elote": "a grilled corn cob on a stick with cheese and chili powder",
    "churros": "churros with a small cup of chocolate sauce",
    "nachos": "a plate of nachos with melted cheese and jalapeño slices",
    "tavuk_kori": "a bowl of chicken curry with rice",
    "naan": "a stack of naan bread with melting butter",
    "samosa": "three golden samosas with green chutney",
    "biryani": "a pot of biryani rice with chicken pieces",
    "mango_lassi": "a tall glass of mango lassi",
    "dal": "a bowl of yellow lentil dal with a sprig of coriander",
    "tandir_tavuk": "red tandoori chicken legs with lemon and onion rings",
    "gulab_camun": "a bowl of gulab jamun balls in syrup",
}

ULKE = {
    "turkiye": {
        "harita": "the region of Türkiye: a mosque with blue domes and minarets, Cappadocia rock chimneys with hot air balloons, tea gardens, olive trees, the Bosphorus coast along the edges",
    },
    "italya": {
        "usta": "a cheerful Italian pizza chef with a tall white chef hat, curly mustache, white jacket and a green-white-red neckerchief, holding a pizza peel",
        "arka_plan": "a cozy Italian trattoria: warm brick wall, shelves with wine bottles without labels, hanging garlic and tomatoes, a window with a view of hills",
        "harita": "the region of Italy: green hills, cypress trees, vineyards, an ancient round arena with arches, a small hilltop town, the Mediterranean coast along the edges",
    },
    "meksika": {
        "usta": "a cheerful Mexican chef with a white chef hat and a colorful embroidered apron, holding a wooden spoon",
        "arka_plan": "a colorful Mexican cantina: terracotta and turquoise walls, papel picado garlands without text, potted cacti, painted tiles, hanging chili peppers",
        "harita": "the region of Mexico: desert with tall cacti, agave fields, an ancient step pyramid, a colorful village, palm trees on the coast along the edges",
    },
    "hindistan": {
        "usta": "a cheerful Indian chef with a white chef hat and a saffron-colored neckerchief, holding a ladle",
        "arka_plan": "a warm Indian restaurant: carved arched windows, brass lamps, patterned textiles, shelves with jars of colorful spices",
        "harita": "the region of India: palm trees, rice terraces, a river, a white marble palace with onion domes, a small elephant, the coast along the edges",
    },
}

ORTAK = """Art style: cute, cozy casual mobile cooking game art. Hand-painted cartoon look,
soft gradient shading, gentle highlights, clean dark-brown outline, warm and
saturated colors, appetizing food. Consistent soft light from the top-left.
Plain flat white background (or transparent). No text, no labels, no numbers,
no watermark, no drop shadow on the ground. Each item centered in its own cell
with generous empty space around it; items must not touch or overlap."""


def izgara(n):
    if n <= 4:
        return n, 1
    if n <= 6:
        return 3, 2
    if n <= 8:
        return 4, 2
    if n <= 9:
        return 3, 3
    return 4, math.ceil(n / 4)


def izgara_metni(baslik, kimlikler, adlar):
    s, r = izgara(len(kimlikler))
    satirlar = []
    for i in range(r):
        parca = []
        for j in range(s):
            k = i * s + j
            parca.append(ACIKLAMA[kimlikler[k]] if k < len(kimlikler) else "(leave this cell empty)")
        satirlar.append("Row %d: %s." % (i + 1, "; ".join(parca)))
    sira = ", ".join(adlar[k] for k in kimlikler)
    metin = ("Draw a sprite sheet: a %d x %d grid of separate game icons of %s, viewed from a\n"
             "three-quarter top-down angle, every icon the same size. Fill the cells\n"
             "left-to-right, top-to-bottom in exactly this order:\n%s") % (s, r, baslik, "\n".join(satirlar))
    return metin, sira, (s, r)


def main():
    ulkeler = json.load(open(os.path.join(D, "ulkeler.json"), encoding="utf-8"))
    yemekler = json.load(open(os.path.join(D, "yemekler.json"), encoding="utf-8"))
    malzemeler = json.load(open(os.path.join(D, "malzemeler.json"), encoding="utf-8"))
    ad = {y["id"]: y["ad"] for y in yemekler}
    ad.update({m["id"]: m["ad"] for m in malzemeler})

    out = ["# Ülke Çizimleri Rehberi", "",
           "Haritadaki yeni ülkelerin (ve Türkiye haritasının) çizimlerini yapay zekâyla üretmek için komut metinleri.",
           "Bu dosya `python tools/ulke_rehberi.py` ile veriden üretilir; elle değiştirme.", "",
           "## Nasıl yapılır", "",
           "1. Daha önce Kebap Bandı resimlerini ürettiğin sohbeti aç (aynı tarz için en iyisi). Yoksa yeni sohbette önce **Ortak tarz** metnini yapıştır.",
           "2. Her ülke için aşağıdaki resimleri sırayla üret: her seferinde \"Aynı tarzda şimdi şunu çiz:\" yazıp metni yapıştır.",
           "3. İndirdiğin resimleri o ülkenin klasörüne **tam bu adlarla** koy: `E:\\projeler\\kebap-bandi\\assets\\ham\\<klasör>\\`",
           "4. Bana \"<ülke> resimlerini koydum\" yaz. Keserim, oyuna koyarım; ülke haritada açılır.", "",
           "Bir ülkenin yemek ve malzeme resimleri tamamlanmadan o ülke haritada \"Yakında\" görünür. Şef, restoran ve harita resmi isteğe bağlıdır (yoksa Türkiye'ninki ya da kodla çizilmiş hâli kullanılır).",
           "", "## Ortak tarz", "", "```", ORTAK, "```", ""]

    for u in ulkeler:
        uid = u["id"]
        out += ["---", "", "## %s — klasör: `assets\\ham\\%s\\`" % (u["ad"], uid), ""]
        if uid != "turkiye":
            yeni = [m["id"] for m in malzemeler if m.get("ulke") == uid]
            metin, sira, (s, r) = izgara_metni("ingredients", yeni, ad)
            out += ["### malzemeler.png (%d x %d ızgara)" % (s, r), "", "Sıra: " + sira, "", "```", metin, "```", ""]
            metin, sira, (s, r) = izgara_metni("dishes from " + u["ad"].replace("İ", "I").replace("ü", "u"), u["yemekler"], ad)
            out += ["### yemekler.png (%d x %d ızgara)" % (s, r), "", "Sıra: " + sira, "", "```", metin, "```", ""]
            t = ULKE[uid]
            out += ["### usta.png", "", "```",
                    "Draw a single chibi character, waist up, facing the viewer, big expressive\n"
                    "eyes, friendly smile, same style as the other characters: " + t["usta"] + ".", "```", ""]
            out += ["### arka_plan.png", "", "```",
                    "Draw a single portrait background image (9:16) for a mobile game, seen from\n"
                    "above at an angle: " + t["arka_plan"] + ". Bottom part: a warm wooden floor.\n"
                    "The center of the image must be plain floor with nothing on it. No people, no text.", "```", ""]
        out += ["### harita.png", "", "```",
                "Draw a single tall portrait illustration (9:16) for a mobile game world map,\n"
                "seen from above like a board game map: " + ULKE[uid]["harita"] + ".\n"
                "Keep the middle area open land (a path will be drawn over it). No text, no\n"
                "labels, no people, no roads.", "```", ""]

    open(os.path.join(KOK, "docs", "ULKE_GORSEL_REHBERI.md"), "w", encoding="utf-8", newline="\n").write("\n".join(out))
    print("docs/ULKE_GORSEL_REHBERI.md yazıldı")


main()
