# Ülke Çizimleri Rehberi

Haritadaki yeni ülkelerin (ve Türkiye haritasının) çizimlerini yapay zekâyla üretmek için komut metinleri.
Bu dosya `python tools/ulke_rehberi.py` ile veriden üretilir; elle değiştirme.

## Nasıl yapılır

1. Daha önce Kebap Bandı resimlerini ürettiğin sohbeti aç (aynı tarz için en iyisi). Yoksa yeni sohbette önce **Ortak tarz** metnini yapıştır.
2. Her ülke için aşağıdaki resimleri sırayla üret: her seferinde "Aynı tarzda şimdi şunu çiz:" yazıp metni yapıştır.
3. İndirdiğin resimleri o ülkenin klasörüne **tam bu adlarla** koy: `E:\projeler\kebap-bandi\assets\ham\<klasör>\`
4. Bana "<ülke> resimlerini koydum" yaz. Keserim, oyuna koyarım; ülke haritada açılır.

Bir ülkenin yemek ve malzeme resimleri tamamlanmadan o ülke haritada "Yakında" görünür. Şef, restoran ve harita resmi isteğe bağlıdır (yoksa Türkiye'ninki ya da kodla çizilmiş hâli kullanılır).

## Ortak tarz

```
Art style: cute, cozy casual mobile cooking game art. Hand-painted cartoon look,
soft gradient shading, gentle highlights, clean dark-brown outline, warm and
saturated colors, appetizing food. Consistent soft light from the top-left.
Plain flat white background (or transparent). No text, no labels, no numbers,
no watermark, no drop shadow on the ground. Each item centered in its own cell
with generous empty space around it; items must not touch or overlap.
```

---

## Türkiye — klasör: `assets\ham\turkiye\`

### harita.png

```
Draw a single tall portrait illustration (9:16) for a mobile game world map,
seen from above like a board game map: the region of Türkiye: a mosque with blue domes and minarets, Cappadocia rock chimneys with hot air balloons, tea gardens, olive trees, the Bosphorus coast along the edges.
Keep the middle area open land (a path will be drawn over it). No text, no
labels, no people, no roads.
```

---

## İtalya — klasör: `assets\ham\italya\`

### malzemeler.png (3 x 3 ızgara)

Sıra: Makarna, Fesleğen, Mantar, Pirinç, Ekmek, Kahve, Krema, Çilek, Yumurta

```
Draw a sprite sheet: a 3 x 3 grid of separate game icons of ingredients, viewed from a
three-quarter top-down angle, every icon the same size. Fill the cells
left-to-right, top-to-bottom in exactly this order:
Row 1: a bundle of dry spaghetti pasta; a sprig of fresh basil leaves; two brown mushrooms.
Row 2: a small burlap sack of white rice; a rustic bread loaf with two slices; a small cup of espresso coffee.
Row 3: a bowl of whipped cream; two ripe strawberries; two eggs, one cracked open.
```

### yemekler.png (4 x 2 ızgara)

Sıra: Pizza, Spagetti, Lazanya, Risotto, Bruschetta, Tiramisu, Gelato, Carbonara

```
Draw a sprite sheet: a 4 x 2 grid of separate game icons of dishes from Italya, viewed from a
three-quarter top-down angle, every icon the same size. Fill the cells
left-to-right, top-to-bottom in exactly this order:
Row 1: a whole Margherita pizza with tomato, mozzarella and basil; a plate of spaghetti with tomato sauce and basil; a square slice of lasagna with visible layers and melted cheese; a bowl of creamy mushroom risotto.
Row 2: two bruschetta toasts topped with diced tomato and basil; a square slice of tiramisu dusted with cocoa; a cone with two scoops of strawberry gelato; a plate of spaghetti carbonara with egg yolk and grated cheese.
```

### usta.png

```
Draw a single chibi character, waist up, facing the viewer, big expressive
eyes, friendly smile, same style as the other characters: a cheerful Italian pizza chef with a tall white chef hat, curly mustache, white jacket and a green-white-red neckerchief, holding a pizza peel.
```

### arka_plan.png

```
Draw a single portrait background image (9:16) for a mobile game, seen from
above at an angle: a cozy Italian trattoria: warm brick wall, shelves with wine bottles without labels, hanging garlic and tomatoes, a window with a view of hills. Bottom part: a warm wooden floor.
The center of the image must be plain floor with nothing on it. No people, no text.
```

### harita.png

```
Draw a single tall portrait illustration (9:16) for a mobile game world map,
seen from above like a board game map: the region of Italy: green hills, cypress trees, vineyards, an ancient round arena with arches, a small hilltop town, the Mediterranean coast along the edges.
Keep the middle area open land (a path will be drawn over it). No text, no
labels, no people, no roads.
```

---

## Meksika — klasör: `assets\ham\meksika\`

### malzemeler.png (3 x 2 ızgara)

Sıra: Tortilla, Fasulye, Avokado, Tavuk, Mısır, Çikolata

```
Draw a sprite sheet: a 3 x 2 grid of separate game icons of ingredients, viewed from a
three-quarter top-down angle, every icon the same size. Fill the cells
left-to-right, top-to-bottom in exactly this order:
Row 1: a stack of soft corn tortillas; a bowl of cooked black beans; an avocado cut in half with the pit.
Row 2: a raw chicken drumstick on butcher paper; a yellow corn cob with husk; a chocolate bar with a broken piece.
```

### yemekler.png (4 x 2 ızgara)

Sıra: Taco, Burrito, Quesadilla, Guakamole, Enchilada, Elote, Churros, Nachos

```
Draw a sprite sheet: a 4 x 2 grid of separate game icons of dishes from Meksika, viewed from a
three-quarter top-down angle, every icon the same size. Fill the cells
left-to-right, top-to-bottom in exactly this order:
Row 1: two tacos with minced meat, tomato and lettuce; a burrito cut in half showing rice and beans; a quesadilla cut in triangles with melted cheese; a stone bowl of guacamole with tortilla chips.
Row 2: enchiladas with red sauce and melted cheese on a plate; a grilled corn cob on a stick with cheese and chili powder; churros with a small cup of chocolate sauce; a plate of nachos with melted cheese and jalapeño slices.
```

### usta.png

```
Draw a single chibi character, waist up, facing the viewer, big expressive
eyes, friendly smile, same style as the other characters: a cheerful Mexican chef with a white chef hat and a colorful embroidered apron, holding a wooden spoon.
```

### arka_plan.png

```
Draw a single portrait background image (9:16) for a mobile game, seen from
above at an angle: a colorful Mexican cantina: terracotta and turquoise walls, papel picado garlands without text, potted cacti, painted tiles, hanging chili peppers. Bottom part: a warm wooden floor.
The center of the image must be plain floor with nothing on it. No people, no text.
```

### harita.png

```
Draw a single tall portrait illustration (9:16) for a mobile game world map,
seen from above like a board game map: the region of Mexico: desert with tall cacti, agave fields, an ancient step pyramid, a colorful village, palm trees on the coast along the edges.
Keep the middle area open land (a path will be drawn over it). No text, no
labels, no people, no roads.
```

---

## Hindistan — klasör: `assets\ham\hindistan\`

### malzemeler.png (4 x 2 ızgara)

Sıra: Baharat, Tereyağı, Patates, Bezelye, Mango, Süt, Şeker

```
Draw a sprite sheet: a 4 x 2 grid of separate game icons of ingredients, viewed from a
three-quarter top-down angle, every icon the same size. Fill the cells
left-to-right, top-to-bottom in exactly this order:
Row 1: a small bowl of orange curry spice powder; a block of butter on a small dish; two potatoes; an open green pea pod with peas.
Row 2: a ripe mango with a slice; a glass bottle of milk; a bowl of white sugar cubes; (leave this cell empty).
```

### yemekler.png (4 x 2 ızgara)

Sıra: Tavuk Köri, Naan, Samosa, Biryani, Mango Lassi, Dal, Tandır Tavuk, Gulab Camun

```
Draw a sprite sheet: a 4 x 2 grid of separate game icons of dishes from Hindistan, viewed from a
three-quarter top-down angle, every icon the same size. Fill the cells
left-to-right, top-to-bottom in exactly this order:
Row 1: a bowl of chicken curry with rice; a stack of naan bread with melting butter; three golden samosas with green chutney; a pot of biryani rice with chicken pieces.
Row 2: a tall glass of mango lassi; a bowl of yellow lentil dal with a sprig of coriander; red tandoori chicken legs with lemon and onion rings; a bowl of gulab jamun balls in syrup.
```

### usta.png

```
Draw a single chibi character, waist up, facing the viewer, big expressive
eyes, friendly smile, same style as the other characters: a cheerful Indian chef with a white chef hat and a saffron-colored neckerchief, holding a ladle.
```

### arka_plan.png

```
Draw a single portrait background image (9:16) for a mobile game, seen from
above at an angle: a warm Indian restaurant: carved arched windows, brass lamps, patterned textiles, shelves with jars of colorful spices. Bottom part: a warm wooden floor.
The center of the image must be plain floor with nothing on it. No people, no text.
```

### harita.png

```
Draw a single tall portrait illustration (9:16) for a mobile game world map,
seen from above like a board game map: the region of India: palm trees, rice terraces, a river, a white marble palace with onion domes, a small elephant, the coast along the edges.
Keep the middle area open land (a path will be drawn over it). No text, no
labels, no people, no roads.
```
