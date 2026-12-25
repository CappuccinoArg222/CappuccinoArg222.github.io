// Catálogo y números del juego. Todo el dinero va en centavos enteros.
const rows = s => s.trim().split('\n').map(l => l.split('|').map(x => x.trim()));

// ---------- licencias: id | nombre | nivel | costo en $ | color ----------
export const LIC = rows(`
basico|Raciones básicas|1|0|#c98a2b
bebidas|Bebidas y sueros|2|150|#2f7fc4
desayuno|Desayuno de trinchera|4|400|#8a5a3a
lacteos|Lácteos dudosos|6|800|#5aa7d6
conservas|Conservas de guerra|8|1200|#b5432f
panaderia|Pan de supervivencia|11|1800|#d39a4a
limpieza|Descontaminación|14|2600|#3a9c8f
frutas|Mutafrutas|17|3500|#e0703a
verduras|Huerta de azotea|20|4600|#4f9a3f
golosinas|Golosinas atómicas|23|6000|#c9407f
perfumeria|Higiene de lujo|26|7800|#8a63b8
congelados|Criogenia|29|10000|#4a8fd0
carnes|Caza del páramo|33|13000|#a83a3a
mascotas|Compañeros|37|17000|#a0743c
bodega|Sótano y alambique|41|22000|#6d2f4a
gourmet|Tesoros de preguerra|45|28000|#3d5a3a
bazar|Tecnología|49|35000|#4a5568
`).map(([id, name, lvl, cost, color], i) => ({ id, name, lvl: +lvl, cost: cost * 100, color, i }));

// ---------- productos: id | nombre | marca | forma | ancho,alto,prof (m) | costo ctv | por caja | fondo | tinta | dibujo | guardado ----------
const P = {
  basico: `
fideos|Fideos de antes|Nonna Pía|bolsa|.17,.27,.09|95|16|#1f5fa8|#ffd23f|espiga
arroz|Arroz sellado|Búnker|bolsa|.16,.24,.09|110|16|#f5f0e2|#c8322b|grano
harina|Harina de rescate|Molino Sur|caja|.15,.22,.1|80|16|#f7f3ea|#2a5caa|espiga
azucar|Azúcar en ladrillo|Dulcinea|caja|.14,.2,.1|90|16|#ffffff|#e0447c|cubo
aceite|Aceite multiuso|Motor y Mesa|botella|.095,.31,.095|210|12|#f6c021|#2e6b2f|sol
yerba|Yerba del páramo|La Ribera|caja|.13,.24,.09|260|12|#2c6e3c|#fff3cf|hoja`,
  bebidas: `
agua|Agua purificada|Gota Limpia|botella|.09,.31,.09|60|18|#cfeaf7|#1c6fb0|gota
cola|Gaseosa Kaboom|Kaboom|botella|.1,.32,.1|140|12|#b3211f|#ffffff|burbuja
lima|Gaseosa Lima Neón|Neón|botella|.1,.32,.1|135|12|#3fa34a|#fff36b|citrico
jugo|Jugo de mutafruta|Solcito|carton|.11,.25,.09|150|12|#f58a1f|#ffffff|citrico
soda|Soda de sifón|Chispa|botella|.1,.32,.1|85|12|#e4f1f5|#c2342b|burbuja
energizante|Suero Voltio|Voltio|lata|.075,.17,.075|175|24|#1b1d29|#9dff3c|rayo`,
  desayuno: `
cafe|Café de trinchera|Última Guardia|bolsa|.13,.23,.09|390|12|#4a2a1b|#f3c37a|taza
te|Té de hongo|Hebras|caja|.16,.11,.09|130|20|#d9b23c|#3a2a12|hoja
galletas|Galletas Átomo|Átomo|tubo|.075,.25,.075|125|18|#5a2a7a|#ffd76b|galleta
crackers|Galletas marineras|Bote Salvavidas|tubo|.08,.24,.08|85|18|#2f6fb7|#ffffff|galleta
cereal|Cereal Cohetitos|Cohetitos|caja|.19,.29,.07|290|12|#f2502e|#ffe14a|espiga
mermelada|Mermelada fosforescente|Abuela Chela|tarro|.095,.14,.095|185|16|#fff4e2|#c2283a|frutilla`,
  lacteos: `
leche|Leche de dos cabezas|La Bicéfala|carton|.1,.26,.1|105|12|#ffffff|#1f66b5|vaca|frio
yogur|Yogur verde|Cultivo 7|pote|.09,.12,.09|75|24|#fbe3ee|#d8376f|frutilla|frio
manteca|Manteca de búnker|Búnker|caja|.14,.075,.1|160|20|#f8dc6a|#23508e|vaca|frio
quesocrema|Queso untable|Lata Feliz|pote|.11,.09,.11|190|18|#e9f4fb|#2b66ae|cuchara|frio
queso|Queso añejo (mucho)|Tambo Viejo|bandeja|.19,.08,.14|420|12|#f7cf57|#a83a1c|queso|frio
ddl|Dulce de leche|Estancia|tarro|.1,.13,.1|230|16|#f3e6cf|#7a3d17|cuchara|frio`,
  conservas: `
tomatelata|Tomate en lata|Huerta Roja|lata|.095,.14,.095|95|24|#c92f23|#ffffff|tomate
arvejas|Arvejas radiantes|Verdín|lata|.09,.13,.09|75|24|#3f8b3b|#fff6c9|arveja
atun|Pez de tres ojos|Mar Adentro|lata|.11,.065,.11|240|24|#1c4f8a|#ffd23f|pez
choclo|Choclo gigante|Maizal|lata|.09,.13,.09|90|24|#f3c22c|#2e6b2f|choclo
duraznos|Duraznos 1957|Cuyanos|lata|.11,.15,.11|195|18|#f59a3a|#ffffff|fruta
lentejas|Lentejas de ración|Regimiento|lata|.09,.13,.09|80|24|#8a4a22|#ffe9b8|arveja`,
  panaderia: `
panlactal|Pan de molde eterno|Miga Eterna|pan|.13,.14,.27|170|10|#f3d9a4|#a5371d|espiga
baguette|Garrote de pan|Horno Norte|barra|.1,.1,.4|90|12|#d99a4b|#8a4f1f|pan
medialunas|Medialunas del alba|Horno Norte|bandeja|.23,.08,.17|210|10|#fdf1dc|#c0702a|pan
panburger|Pan de campaña|Regimiento|bolsa|.22,.12,.16|155|10|#f7e3bd|#d0402a|pan
budin|Budín indestructible|Abuela Chela|caja|.12,.11,.25|240|10|#a8342c|#fff0c8|estrella
tostadas|Tostadas dobles|Crocantes|bolsa|.17,.22,.1|145|14|#e6a93a|#5a2d12|espiga`,
  limpieza: `
lavandina|Descontaminante|Blanquísima|botella|.11,.3,.11|120|12|#f4f7fb|#1d58b8|gota
detergente|Jabón de taller|Burbujón|botella|.085,.26,.085|165|16|#40b85a|#ffffff|burbuja
jabonpolvo|Polvo antirradiación|Radiante|caja|.2,.27,.09|430|10|#1f69c9|#ffdd33|estrella
esponja|Esponjas de acero|Fregona|bolsa|.15,.12,.09|110|20|#ffd940|#2b8a4a|burbuja
rollococina|Vendas y trapos|Absorbe|rollo|.13,.25,.13|185|12|#e9f3ec|#2c8f7a|hoja
aromatizante|Tapa olores|Brisa|lata|.07,.25,.07|255|16|#7fc7d9|#5d2a86|flor`,
  frutas: `
manzana|Mutamanzana|Del cráter|fruta|.1,.095,.1|35|40|#c4242b|#5a3a1a|fruta|fresco
naranja|Naranja brillante|Del cráter|fruta|.1,.1,.1|28|40|#f0861d|#3c7a2a|citrico|fresco
limon|Limón furioso|Del cráter|fruta|.085,.08,.085|26|48|#f4d52b|#3c7a2a|citrico|fresco
pera|Pera torcida|Del cráter|pera|.09,.13,.09|38|36|#b5c43c|#5a3a1a|fruta|fresco
banana|Banana de invernadero|Invernadero 3|banana|.2,.09,.09|42|30|#f5cf2e|#5a4018|fruta|fresco
durazno|Durazno peludo|Del cráter|fruta|.1,.095,.1|48|36|#ef8f5a|#3c7a2a|fruta|fresco`,
  verduras: `
tomate|Tomate doble|De la azotea|fruta|.095,.085,.095|40|40|#d6301f|#2f7a2a|tomate|fresco
papa|Papa de ceniza|De la azotea|papa|.12,.085,.095|22|40|#b98a52|#8a6236|fruta|fresco
cebolla|Cebolla llorona|De la azotea|fruta|.095,.09,.095|25|40|#c98a3f|#8a5a22|fruta|fresco
zanahoria|Zanahoria larga|De la azotea|zanahoria|.07,.07,.24|24|36|#ee7a22|#3f8f34|fruta|fresco
lechuga|Lechuga luminosa|De la azotea|lechuga|.19,.16,.19|65|14|#6db53c|#3f8f34|hoja|fresco
morron|Morrón picante|De la azotea|morron|.1,.12,.1|70|30|#c8281e|#2f7a2a|fruta|fresco`,
  golosinas: `
alfajor|Alfajor blindado|Triple Gaucho|bandeja|.12,.06,.12|85|30|#6a2f16|#ffd76b|galleta
chocolate|Chocolate militar|Regimiento|caja|.11,.2,.035|230|24|#3a1a5e|#f3c13a|corazon
caramelos|Caramelos ácidos|Frutimix|bolsa|.15,.2,.08|140|20|#ff5a8a|#ffffff|flor
chicles|Chicles Burbuja 2000|Globito|caja|.12,.08,.06|60|36|#2bb3c9|#ffffff|burbuja
turron|Turrón prehistórico|Feria|caja|.18,.05,.07|45|36|#e33d2e|#fff4c9|espiga
gomitas|Gomitas mutantes|Mutositos|bolsa|.14,.19,.08|165|20|#7ac23d|#ffffff|estrella`,
  perfumeria: `
shampoo|Shampoo anticeniza|Seda Viva|botella|.085,.25,.07|360|14|#8a4fc0|#ffffff|flor
acondicionador|Suaviza melena|Seda Viva|botella|.085,.25,.07|365|14|#c04f9c|#ffffff|flor
jabon|Jabón de sebo|Nácar|caja|.12,.06,.08|95|30|#f7dfe6|#c0407a|burbuja
pastadental|Pasta dental|Mentolín|caja|.22,.055,.055|210|24|#e4f5f4|#1f8f9c|sonrisa
papelhig|Papel higiénico (lujo)|Nube|bolsa|.24,.22,.13|320|8|#dfeefa|#3a6fc0|nube
desodorante|Desodorante Ártico|Ártico|lata|.06,.2,.06|280|20|#1d2f4a|#7fd0ff|gota`,
  congelados: `
helado|Helado criogénico|Cero Absoluto|pote|.17,.14,.17|520|8|#f7c6d3|#7a3420|helado|congelado
pizza|Pizza prensada|Don Mozza|caja|.26,.05,.26|430|8|#c8322b|#ffffff|pizza|congelado
hamburguesas|Hamburguesas de yak|Parrillero|caja|.2,.08,.16|470|10|#8a2a1c|#ffd23f|carne|congelado
papasfritas|Papas fritas|Crocantes|bolsa|.2,.25,.09|330|10|#f3c022|#c02a1c|papas|congelado
espinaca|Alga congelada|Verdín|caja|.18,.07,.13|210|14|#2f7f3c|#ffffff|hoja|congelado
patitas|Patitas de avestruz|Pío|bolsa|.2,.24,.09|450|10|#f08a24|#ffffff|pollo|congelado`,
  carnes: `
asado|Costillar de lagarto|Corte Páramo|bandeja|.24,.07,.17|980|8|#f4f1ec|#a11f1f|carne|frio
milanesas|Milanesas de escorpión|Corte Páramo|bandeja|.23,.07,.17|760|8|#f4f1ec|#c07a22|carne|frio
pollo|Pollo de cuatro patas|Pío|bandeja|.22,.1,.17|640|8|#fdf3d8|#c95a1a|pollo|frio
jamon|Jamón de jabalí|Don Fermín|bandeja|.2,.05,.15|540|12|#f9d4d2|#a8242e|carne|frio
salame|Salame ahumado|Don Fermín|barra|.07,.07,.26|690|12|#8a2a26|#f4e9d8|carne|frio
chorizo|Chorizos de topo|Parrillero|bandeja|.22,.07,.16|580|8|#f4f1ec|#b5401f|carne|frio`,
  mascotas: `
perro|Alimento para perro|Guau|bolsa|.24,.32,.12|1150|5|#c8322b|#ffffff|hueso
gato|Alimento para gato|Miau|bolsa|.21,.29,.11|980|6|#6a3fa0|#ffffff|pez
snackperro|Huesos premio|Guau|bolsa|.15,.2,.07|390|14|#e59a2a|#5a2d12|hueso
piedras|Piedritas de cráter|Miau|bolsa|.23,.28,.13|560|6|#3a8fb0|#ffffff|estrella
latagato|Lata para gato|Miau|lata|.1,.06,.1|180|24|#d14f8a|#ffffff|pez`,
  bodega: `
malbec|Vino de sótano|Finca Alta|vino|.085,.33,.085|890|12|#f3ead9|#5c1530|uva
torrontes|Vino blanco turbio|Finca Alta|vino|.085,.33,.085|820|12|#f6f0cf|#6f7a1f|uva
cerveza|Cerveza de alambique|Barrica|lata|.08,.17,.08|190|24|#e0a526|#5a1c10|espiga
sidra|Sidra de mutamanzana|Brindis|vino|.09,.33,.09|480|12|#2f6b3a|#ffe08a|fruta
aperitivo|Licor de cactus|Rojizo|vino|.09,.32,.09|1050|10|#c4371f|#ffffff|citrico`,
  gourmet: `
oliva|Aceite de oliva real|Olivar Viejo|vino|.08,.3,.08|1180|12|#e9e2c4|#43571f|oliva
miel|Miel de abeja gigante|Colmena|tarro|.1,.14,.1|720|14|#f2a91f|#4a2a0c|abeja
azul|Queso azul (de verdad)|Tambo Viejo|bandeja|.17,.08,.13|990|10|#e8edf4|#2b4a8f|queso|frio
aceitunas|Aceitunas de museo|Olivar Viejo|tarro|.095,.16,.095|540|14|#dfe6c0|#43571f|oliva
pistachos|Pistachos de oro|Nogal|bolsa|.14,.21,.07|1350|14|#2f3a2a|#b7d86a|arveja`,
  bazar: `
pilas|Celdas de energía|Voltio|caja|.1,.15,.03|620|24|#1b1d29|#f3b81f|rayo
lampara|Válvula de radio|Lumen|caja|.11,.15,.11|540|14|#f8f8f4|#e0861a|foco
cuaderno|Manual de supervivencia|Renglón|caja|.16,.22,.03|410|24|#2a6f9c|#ffffff|estrella
taza|Taza irrompible|Loza|taza|.12,.11,.09|690|12|#d8432f|#ffffff|corazon
auriculares|Radio de bolsillo|Sonar|caja|.17,.2,.08|2900|8|#2b2f3a|#46d3c0|nota`
};
export const STORE = { seco: 'Góndola', frio: 'Heladera', congelado: 'Freezer', fresco: 'Verdulería' };
export const PROD = Object.entries(P).flatMap(([lic, s]) => rows(s).map(([id, name, brand, shape, dim, cost, box, bg, fg, art, keep]) => { const [w, h, d] = dim.split(',').map(Number); return { id, name, brand, shape, w, h, d, cost: +cost, box: +box, bg, fg, art, keep: keep || 'seco', lic }; }));
PROD.forEach((p, i) => { p.i = i; p.lvl = LIC.find(l => l.id === p.lic).lvl; });
export const BY = Object.fromEntries(PROD.map(p => [p.id, p]));

// ---------- muebles. w y d en celdas de medio metro; el frente mira a +z ----------
const grid = (cols, ys, w, d, z = 0, f = 1, h = .36) => ys.flatMap(y => cols.map(x => ({ x, y, z, w, d, f, h })));
export const FURN = {
  gondola: { name: 'Góndola', w: 4, d: 1, cost: 12000, lvl: 1, keep: 'seco', slots: grid([-.5, .5], [.14, .54, .94, 1.34], .95, .4), info: '8 espacios' },
  heladera: { name: 'Heladera', w: 4, d: 1, cost: 38000, lvl: 6, keep: 'frio', power: 900, slots: grid([-.48, .48], [.24, .62, 1.0, 1.38], .9, .38), info: '8 espacios fríos' },
  verduleria: { name: 'Exhibidor de frescos', w: 4, d: 2, cost: 30000, lvl: 17, keep: 'fresco', slots: [...grid([-.66, 0, .66], [.62], .6, .42, .24), ...grid([-.66, 0, .66], [.86], .6, .42, -.22)], info: '6 cajones' },
  freezer: { name: 'Freezer', w: 4, d: 2, cost: 62000, lvl: 29, keep: 'congelado', power: 1500, slots: [...grid([-.48, .48], [.5], .88, .4, .22), ...grid([-.48, .48], [.5], .88, .4, -.22)], info: '4 espacios bajo cero' },
  doble: { name: 'Góndola doble', w: 4, d: 2, cost: 26000, lvl: 12, keep: 'seco', slots: [...grid([-.5, .5], [.14, .54, .94, 1.34], .95, .4, .24, 1), ...grid([-.5, .5], [.14, .54, .94, 1.34], .95, .4, -.24, -1)], info: '16 espacios, dos frentes' },
  caja: { name: 'Caja registradora', w: 4, d: 2, cost: 45000, lvl: 5, reg: true, info: 'Atendé vos o un cajero' },
  autocaja: { name: 'Caja automática', w: 2, d: 2, cost: 240000, lvl: 24, reg: true, auto: true, power: 400, info: 'Cobra sola, más lenta' },
  rack: { name: 'Estantería de depósito', w: 4, d: 1, cost: 9000, lvl: 1, rack: 9, info: 'Guarda 9 cajas' },
  pedidos: { name: 'Mesa de pedidos', w: 2, d: 1, cost: 20000, lvl: 9, online: true, info: 'Para armar envíos online' },
  planta: { name: 'Planta', w: 1, d: 1, cost: 4500, lvl: 3, deco: 2, info: '+2 de ambiente' },
  banco: { name: 'Banco de madera', w: 3, d: 1, cost: 9000, lvl: 7, deco: 3, info: '+3 de ambiente' },
  cafetera: { name: 'Rincón de café', w: 2, d: 1, cost: 32000, lvl: 15, deco: 7, info: '+7 de ambiente' },
  cartel: { name: 'Isla de ofertas', w: 2, d: 2, cost: 58000, lvl: 27, deco: 11, info: '+11 de ambiente' },
  torreta: { name: 'Torreta automática', w: 1, d: 1, cost: 85000, lvl: 8, turret: 7, power: 300, info: 'Dispara sola en los asaltos' },
  radio: { name: 'Rocola atómica', w: 2, d: 1, cost: 26000, lvl: 10, deco: 6, power: 200, info: '+6 de ambiente' },
  generador: { name: 'Generador de fusión', w: 2, d: 2, cost: 140000, lvl: 20, deco: 4, saves: .3, info: 'Baja 30 % la luz, +4 de ambiente' },
};

// ---------- ampliaciones, empleados, mejoras ----------
export const EXP = Array.from({ length: 20 }, (_, i) => ({ lvl: 3 + Math.floor(i * 2.4), cost: Math.round(300 * 1.21 ** i / 50) * 5000 }));
export const DEPO = [{ lvl: 5, cost: 90000, d: 4 }, { lvl: 15, cost: 320000, d: 5 }, { lvl: 25, cost: 900000, d: 6 }, { lvl: 35, cost: 2000000, d: 8 }];
export const size = n => ({ W: 8 + Math.floor((n + 1) / 2), D: 8 + Math.floor(n / 2) });
export const ROLES = {
  cajero: { name: 'Cajero', lvl: 7, hire: 40000, wage: 4500, max: 5, info: 'Atiende una caja libre' },
  repositor: { name: 'Repositor', lvl: 10, hire: 55000, wage: 5000, max: 5, info: 'Lleva cajas a las góndolas' },
  limpieza: { name: 'Limpieza', lvl: 13, hire: 45000, wage: 3500, max: 2, info: 'Limpia manchas y caza bichos' },
  guardia: { name: 'Seguridad', lvl: 18, hire: 90000, wage: 6000, max: 2, info: 'Pelea contra saqueadores' },
  compras: { name: 'Encargado de compras', lvl: 22, hire: 180000, wage: 11000, max: 1, info: 'Repone el depósito solo' },
};
export const NAMES = 'Lucía Mateo Sofía Bruno Valentina Thiago Camila Joaquín Martina Nicolás Julieta Franco Milagros Tomás Abril Ramiro Paula Gastón Rocío Damián'.split(' ');
export const UPG = {
  publicidad: { name: 'Publicidad', info: '+6 % de clientes', cost: 60000, lvl: 4, max: 5 },
  mayorista: { name: 'Trato con mayoristas', info: '−2 % en compras', cost: 90000, lvl: 8, max: 5 },
  energia: { name: 'Equipos eficientes', info: '−12 % de luz', cost: 70000, lvl: 12, max: 5 },
  comodidad: { name: 'Climatización', info: 'Los clientes esperan más', cost: 80000, lvl: 10, max: 5 },
  lector: { name: 'Lectores rápidos', info: 'Los cajeros cobran más rápido', cost: 120000, lvl: 16, max: 5 },
  alarma: { name: 'Cámaras y alarma', info: '−15 % de robos', cost: 100000, lvl: 14, max: 5 },
  logistica: { name: 'Logística', info: 'Repositores más rápidos', cost: 130000, lvl: 19, max: 5 },
  arma: { name: 'Lanzarrayos', info: 'Más daño y más cadencia', cost: 50000, lvl: 6, max: 5 },
  fidelidad: { name: 'Tarjeta de cliente', info: 'Compras más grandes', cost: 160000, lvl: 21, max: 5 },
};
export const WALLS = [['Arena', '#cdb68c'], ['Oliva', '#969c6e'], ['Turquesa gastado', '#8fb3ab'], ['Ladrillo', '#b0704f'], ['Óxido', '#c08a58'], ['Chapa', '#a3a9a2']];
export const FLOORS = [['Baldosa rota', 'ceramica'], ['Tablones', 'madera'], ['Damero', 'damero'], ['Chapa', 'terrazo']];
export const LOANS = [{ amt: 80000, lvl: 2 }, { amt: 400000, lvl: 12 }, { amt: 1800000, lvl: 26 }]; // 10 cuotas, 15 % de interés

// ---------- eventos del día ----------
export const EVENTS = [
  { t: 'Tormenta radiactiva', d: 'Pocos se animan a salir. Vuelan los sueros y la descontaminación', all: .7, m: { bebidas: 2, limpieza: 2.6 }, lvl: 2, storm: 1 },
  { t: 'Ola de calor', d: 'Se dispara la venta de bebidas y helados', m: { bebidas: 2.4, congelados: 1.8 }, lvl: 3 },
  { t: 'Gran cacería', d: 'Vuelven con hambre: carne, pan y bebidas', m: { carnes: 2.5, panaderia: 1.8, bodega: 2, bebidas: 1.4 }, lvl: 3 },
  { t: 'Llegó una caravana', d: 'Meriendas, golosinas y tecnología arriba', m: { desayuno: 2, golosinas: 2, bazar: 1.8 }, lvl: 5 },
  { t: 'Invierno nuclear', d: 'Café, té y conservas arriba', m: { desayuno: 2.2, conservas: 2 }, lvl: 5 },
  { t: 'Alerta de contaminación', d: 'Todos quieren descontaminarse', m: { limpieza: 2.6 }, lvl: 14 },
  { t: 'Brote verde', d: 'Más mutafrutas y verduras', m: { frutas: 2.2, verduras: 2.2 }, lvl: 17 },
  { t: 'Fiesta en el asentamiento', d: 'Llegan muchos más clientes', all: 1.4, m: { golosinas: 1.8, bebidas: 1.6 }, lvl: 6 },
  { t: 'Lluvia ácida', d: 'Sale poca gente a la calle', all: .72, m: {}, lvl: 4, storm: .6 },
  { t: 'Hallaron un depósito', d: 'Las compras de hoy cuestan 12 % menos', cost: .88, m: {}, lvl: 4 },
  { t: 'Rutas cortadas', d: 'Las compras de hoy cuestan 12 % más', cost: 1.12, m: {}, lvl: 8 },
];

// ---------- objetivos: [texto, estadística, meta, premio en $] ----------
const tiers = (txt, stat, list) => list.map(([g, r]) => [txt.replace('#', g.toLocaleString('es-AR')), stat, g, r]);
export const GOALS = [
  ...tiers('Vendé # productos', 'units', [[50, 40], [500, 150], [2500, 400], [10000, 1200], [40000, 4000], [120000, 12000]]),
  ...tiers('Atendé a # clientes', 'cust', [[20, 40], [200, 150], [1000, 500], [4000, 2000], [10000, 8000]]),
  ...tiers('Escaneá # productos vos mismo', 'scanned', [[60, 50], [600, 250], [3000, 1000], [10000, 4000]]),
  ...tiers('Reponé # productos a mano', 'stocked', [[80, 50], [1000, 250], [5000, 1000], [20000, 5000]]),
  ...tiers('Dá # vueltos exactos', 'exact', [[10, 60], [100, 400], [500, 2000]]),
  ...tiers('Facturá $ # en total', 'revK', [[1000, 80], [10000, 400], [100000, 2500], [500000, 9000]]),
  ...tiers('Limpiá # manchas', 'clean', [[5, 40], [50, 300], [250, 1500]]),
  ...tiers('Frená a # saqueadores', 'caught', [[1, 60], [15, 400], [60, 2000]]),
  ...tiers('Entregá # pedidos online', 'online', [[1, 100], [20, 800], [100, 5000]]),
  ...tiers('Conseguí # licencias', 'lic', [[3, 100], [8, 600], [17, 15000]]),
  ...tiers('Llegá a # muebles', 'furn', [[6, 80], [20, 600], [45, 4000]]),
  ...tiers('Contratá a # empleados', 'staff', [[1, 100], [6, 1000], [12, 5000]]),
  ...tiers('Ampliá el local # veces', 'exp', [[1, 80], [8, 1000], [20, 15000]]),
  ...tiers('Completá # días', 'days', [[3, 60], [15, 300], [50, 1500], [100, 8000]]),
  ...tiers('Rechazá # asaltos', 'raids', [[1, 150], [10, 1200], [30, 5000]]),
  ...tiers('Aplastá # bichos', 'bugs', [[10, 80], [100, 900]]),
];
export const LAST = 50; // nivel que cierra la campaña
export const need = l => Math.round(46 * l ** 1.6 + 50); // experiencia para pasar del nivel l al siguiente
export const peso = c => (c < 0 ? '−' : '') + '$ ' + (Math.abs(c) / 100).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
export const pesoK = c => (c < 0 ? '−' : '') + '$ ' + Math.round(Math.abs(c) / 100).toLocaleString('es-AR');
// cuántas unidades entran en un espacio, y cómo se acomodan
export function layout(p, s) { const nx = Math.max(1, Math.floor(s.w / (p.w + .012))), nz = Math.max(1, Math.floor(s.d / (p.d + .008))), ny = p.h < .17 ? Math.max(1, Math.min(3, Math.floor((s.h - .03) / p.h))) : 1; return { nx, ny, nz, cap: Math.min(48, nx * ny * nz) }; }
