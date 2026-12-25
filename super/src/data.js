// Catálogo y números del juego. Todo el dinero va en centavos enteros.
const rows = s => s.trim().split('\n').map(l => l.split('|').map(x => x.trim()));

// ---------- licencias: id | nombre | nivel | costo en $ | color ----------
export const LIC = rows(`
basico|Almacén básico|1|0|#c98a2b
bebidas|Bebidas|2|150|#2f7fc4
desayuno|Desayuno y merienda|4|400|#8a5a3a
lacteos|Lácteos|6|800|#5aa7d6
conservas|Conservas|8|1200|#b5432f
panaderia|Panadería|11|1800|#d39a4a
limpieza|Limpieza|14|2600|#3a9c8f
frutas|Frutas|17|3500|#e0703a
verduras|Verduras|20|4600|#4f9a3f
golosinas|Golosinas|23|6000|#c9407f
perfumeria|Perfumería|26|7800|#8a63b8
congelados|Congelados|29|10000|#4a8fd0
carnes|Carnes y fiambres|33|13000|#a83a3a
mascotas|Mascotas|37|17000|#a0743c
bodega|Bodega|41|22000|#6d2f4a
gourmet|Gourmet|45|28000|#3d5a3a
bazar|Bazar y electro|49|35000|#4a5568
`).map(([id, name, lvl, cost, color], i) => ({ id, name, lvl: +lvl, cost: cost * 100, color, i }));

// ---------- productos: id | nombre | marca | forma | ancho,alto,prof (m) | costo ctv | por caja | fondo | tinta | dibujo | guardado ----------
const P = {
  basico: `
fideos|Fideos|Nonna Pía|bolsa|.17,.27,.09|95|16|#1f5fa8|#ffd23f|espiga
arroz|Arroz|Doña Flor|bolsa|.16,.24,.09|110|16|#f5f0e2|#c8322b|grano
harina|Harina|Molino Sur|caja|.15,.22,.1|80|16|#f7f3ea|#2a5caa|espiga
azucar|Azúcar|Dulcinea|caja|.14,.2,.1|90|16|#ffffff|#e0447c|cubo
aceite|Aceite de girasol|Girasoles|botella|.095,.31,.095|210|12|#f6c021|#2e6b2f|sol
yerba|Yerba mate|La Ribera|caja|.13,.24,.09|260|12|#2c6e3c|#fff3cf|hoja`,
  bebidas: `
agua|Agua mineral|Cumbre|botella|.09,.31,.09|60|18|#cfeaf7|#1c6fb0|gota
cola|Gaseosa cola|Kolita|botella|.1,.32,.1|140|12|#b3211f|#ffffff|burbuja
lima|Gaseosa lima|Limón Pop|botella|.1,.32,.1|135|12|#3fa34a|#fff36b|citrico
jugo|Jugo de naranja|Solcito|carton|.11,.25,.09|150|12|#f58a1f|#ffffff|citrico
soda|Soda|Chispa|botella|.1,.32,.1|85|12|#e4f1f5|#c2342b|burbuja
energizante|Energizante|Voltio|lata|.075,.17,.075|175|24|#1b1d29|#9dff3c|rayo`,
  desayuno: `
cafe|Café molido|Tostado 9|bolsa|.13,.23,.09|390|12|#4a2a1b|#f3c37a|taza
te|Té|Hebras|caja|.16,.11,.09|130|20|#d9b23c|#3a2a12|hoja
galletas|Galletitas de chocolate|Chocotín|tubo|.075,.25,.075|125|18|#5a2a7a|#ffd76b|galleta
crackers|Galletitas de agua|Marinas|tubo|.08,.24,.08|85|18|#2f6fb7|#ffffff|galleta
cereal|Cereal|Crunchis|caja|.19,.29,.07|290|12|#f2502e|#ffe14a|espiga
mermelada|Mermelada|Abuela Chela|tarro|.095,.14,.095|185|16|#fff4e2|#c2283a|frutilla`,
  lacteos: `
leche|Leche|La Lechera Azul|carton|.1,.26,.1|105|12|#ffffff|#1f66b5|vaca|frio
yogur|Yogur|Yogui|pote|.09,.12,.09|75|24|#fbe3ee|#d8376f|frutilla|frio
manteca|Manteca|Pampa|caja|.14,.075,.1|160|20|#f8dc6a|#23508e|vaca|frio
quesocrema|Queso crema|Cremix|pote|.11,.09,.11|190|18|#e9f4fb|#2b66ae|cuchara|frio
queso|Queso cremoso|Tambo Viejo|bandeja|.19,.08,.14|420|12|#f7cf57|#a83a1c|queso|frio
ddl|Dulce de leche|Estancia|tarro|.1,.13,.1|230|16|#f3e6cf|#7a3d17|cuchara|frio`,
  conservas: `
tomatelata|Tomate perita|Huerta Roja|lata|.095,.14,.095|95|24|#c92f23|#ffffff|tomate
arvejas|Arvejas|Verdín|lata|.09,.13,.09|75|24|#3f8b3b|#fff6c9|arveja
atun|Atún|Mar Adentro|lata|.11,.065,.11|240|24|#1c4f8a|#ffd23f|pez
choclo|Choclo en grano|Maizal|lata|.09,.13,.09|90|24|#f3c22c|#2e6b2f|choclo
duraznos|Duraznos en almíbar|Cuyanos|lata|.11,.15,.11|195|18|#f59a3a|#ffffff|fruta
lentejas|Lentejas|Verdín|lata|.09,.13,.09|80|24|#8a4a22|#ffe9b8|arveja`,
  panaderia: `
panlactal|Pan lactal|Miga Tierna|pan|.13,.14,.27|170|10|#f3d9a4|#a5371d|espiga
baguette|Baguette|Horno Norte|barra|.1,.1,.4|90|12|#d99a4b|#8a4f1f|pan
medialunas|Medialunas|Horno Norte|bandeja|.23,.08,.17|210|10|#fdf1dc|#c0702a|pan
panburger|Pan de hamburguesa|Miga Tierna|bolsa|.22,.12,.16|155|10|#f7e3bd|#d0402a|pan
budin|Budín|Abuela Chela|caja|.12,.11,.25|240|10|#a8342c|#fff0c8|estrella
tostadas|Tostadas|Crocantes|bolsa|.17,.22,.1|145|14|#e6a93a|#5a2d12|espiga`,
  limpieza: `
lavandina|Lavandina|Blanquísima|botella|.11,.3,.11|120|12|#f4f7fb|#1d58b8|gota
detergente|Detergente|Burbujón|botella|.085,.26,.085|165|16|#40b85a|#ffffff|burbuja
jabonpolvo|Jabón en polvo|Radiante|caja|.2,.27,.09|430|10|#1f69c9|#ffdd33|estrella
esponja|Esponjas x3|Fregona|bolsa|.15,.12,.09|110|20|#ffd940|#2b8a4a|burbuja
rollococina|Rollo de cocina|Absorbe|rollo|.13,.25,.13|185|12|#e9f3ec|#2c8f7a|hoja
aromatizante|Aromatizante|Brisa|lata|.07,.25,.07|255|16|#7fc7d9|#5d2a86|flor`,
  frutas: `
manzana|Manzana|Del valle|fruta|.1,.095,.1|35|40|#c4242b|#5a3a1a|fruta|fresco
naranja|Naranja|Del valle|fruta|.1,.1,.1|28|40|#f0861d|#3c7a2a|citrico|fresco
limon|Limón|Del valle|fruta|.085,.08,.085|26|48|#f4d52b|#3c7a2a|citrico|fresco
pera|Pera|Del valle|pera|.09,.13,.09|38|36|#b5c43c|#5a3a1a|fruta|fresco
banana|Banana|Del trópico|banana|.2,.09,.09|42|30|#f5cf2e|#5a4018|fruta|fresco
durazno|Durazno|Del valle|fruta|.1,.095,.1|48|36|#ef8f5a|#3c7a2a|fruta|fresco`,
  verduras: `
tomate|Tomate|De la quinta|fruta|.095,.085,.095|40|40|#d6301f|#2f7a2a|tomate|fresco
papa|Papa|De la quinta|papa|.12,.085,.095|22|40|#b98a52|#8a6236|fruta|fresco
cebolla|Cebolla|De la quinta|fruta|.095,.09,.095|25|40|#c98a3f|#8a5a22|fruta|fresco
zanahoria|Zanahoria|De la quinta|zanahoria|.07,.07,.24|24|36|#ee7a22|#3f8f34|fruta|fresco
lechuga|Lechuga|De la quinta|lechuga|.19,.16,.19|65|14|#6db53c|#3f8f34|hoja|fresco
morron|Morrón|De la quinta|morron|.1,.12,.1|70|30|#c8281e|#2f7a2a|fruta|fresco`,
  golosinas: `
alfajor|Alfajor|Triple Gaucho|bandeja|.12,.06,.12|85|30|#6a2f16|#ffd76b|galleta
chocolate|Chocolate|Cacao Real|caja|.11,.2,.035|230|24|#3a1a5e|#f3c13a|corazon
caramelos|Caramelos|Frutimix|bolsa|.15,.2,.08|140|20|#ff5a8a|#ffffff|flor
chicles|Chicles|Globito|caja|.12,.08,.06|60|36|#2bb3c9|#ffffff|burbuja
turron|Turrón|Feria|caja|.18,.05,.07|45|36|#e33d2e|#fff4c9|espiga
gomitas|Gomitas|Ositos|bolsa|.14,.19,.08|165|20|#7ac23d|#ffffff|estrella`,
  perfumeria: `
shampoo|Shampoo|Seda Viva|botella|.085,.25,.07|360|14|#8a4fc0|#ffffff|flor
acondicionador|Acondicionador|Seda Viva|botella|.085,.25,.07|365|14|#c04f9c|#ffffff|flor
jabon|Jabón de tocador|Nácar|caja|.12,.06,.08|95|30|#f7dfe6|#c0407a|burbuja
pastadental|Pasta dental|Mentolín|caja|.22,.055,.055|210|24|#e4f5f4|#1f8f9c|sonrisa
papelhig|Papel higiénico x4|Nube|bolsa|.24,.22,.13|320|8|#dfeefa|#3a6fc0|nube
desodorante|Desodorante|Ártico|lata|.06,.2,.06|280|20|#1d2f4a|#7fd0ff|gota`,
  congelados: `
helado|Helado|Heladero|pote|.17,.14,.17|520|8|#f7c6d3|#7a3420|helado|congelado
pizza|Pizza|Don Mozza|caja|.26,.05,.26|430|8|#c8322b|#ffffff|pizza|congelado
hamburguesas|Hamburguesas|Parrillero|caja|.2,.08,.16|470|10|#8a2a1c|#ffd23f|carne|congelado
papasfritas|Papas fritas|Crocantes|bolsa|.2,.25,.09|330|10|#f3c022|#c02a1c|papas|congelado
espinaca|Espinaca|Verdín|caja|.18,.07,.13|210|14|#2f7f3c|#ffffff|hoja|congelado
patitas|Patitas de pollo|Pío|bolsa|.2,.24,.09|450|10|#f08a24|#ffffff|pollo|congelado`,
  carnes: `
asado|Asado|Corte Pampa|bandeja|.24,.07,.17|980|8|#f4f1ec|#a11f1f|carne|frio
milanesas|Milanesas|Corte Pampa|bandeja|.23,.07,.17|760|8|#f4f1ec|#c07a22|carne|frio
pollo|Pollo|Pío|bandeja|.22,.1,.17|640|8|#fdf3d8|#c95a1a|pollo|frio
jamon|Jamón cocido|Don Fermín|bandeja|.2,.05,.15|540|12|#f9d4d2|#a8242e|carne|frio
salame|Salame|Don Fermín|barra|.07,.07,.26|690|12|#8a2a26|#f4e9d8|carne|frio
chorizo|Chorizos x4|Parrillero|bandeja|.22,.07,.16|580|8|#f4f1ec|#b5401f|carne|frio`,
  mascotas: `
perro|Alimento para perro|Guau|bolsa|.24,.32,.12|1150|5|#c8322b|#ffffff|hueso
gato|Alimento para gato|Miau|bolsa|.21,.29,.11|980|6|#6a3fa0|#ffffff|pez
snackperro|Snacks para perro|Guau|bolsa|.15,.2,.07|390|14|#e59a2a|#5a2d12|hueso
piedras|Piedritas sanitarias|Miau|bolsa|.23,.28,.13|560|6|#3a8fb0|#ffffff|estrella
latagato|Lata para gato|Miau|lata|.1,.06,.1|180|24|#d14f8a|#ffffff|pez`,
  bodega: `
malbec|Vino malbec|Finca Alta|vino|.085,.33,.085|890|12|#f3ead9|#5c1530|uva
torrontes|Vino torrontés|Finca Alta|vino|.085,.33,.085|820|12|#f6f0cf|#6f7a1f|uva
cerveza|Cerveza rubia|Barrica|lata|.08,.17,.08|190|24|#e0a526|#5a1c10|espiga
sidra|Sidra|Brindis|vino|.09,.33,.09|480|12|#2f6b3a|#ffe08a|fruta
aperitivo|Aperitivo|Rojizo|vino|.09,.32,.09|1050|10|#c4371f|#ffffff|citrico`,
  gourmet: `
oliva|Aceite de oliva|Olivar Viejo|vino|.08,.3,.08|1180|12|#e9e2c4|#43571f|oliva
miel|Miel|Colmena|tarro|.1,.14,.1|720|14|#f2a91f|#4a2a0c|abeja
azul|Queso azul|Tambo Viejo|bandeja|.17,.08,.13|990|10|#e8edf4|#2b4a8f|queso|frio
aceitunas|Aceitunas|Olivar Viejo|tarro|.095,.16,.095|540|14|#dfe6c0|#43571f|oliva
pistachos|Pistachos|Nogal|bolsa|.14,.21,.07|1350|14|#2f3a2a|#b7d86a|arveja`,
  bazar: `
pilas|Pilas x4|Voltio|caja|.1,.15,.03|620|24|#1b1d29|#f3b81f|rayo
lampara|Lámpara LED|Lumen|caja|.11,.15,.11|540|14|#f8f8f4|#e0861a|foco
cuaderno|Cuaderno|Renglón|caja|.16,.22,.03|410|24|#2a6f9c|#ffffff|estrella
taza|Taza|Loza|taza|.12,.11,.09|690|12|#d8432f|#ffffff|corazon
auriculares|Auriculares|Sonar|caja|.17,.2,.08|2900|8|#2b2f3a|#46d3c0|nota`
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
};

// ---------- ampliaciones, empleados, mejoras ----------
export const EXP = Array.from({ length: 20 }, (_, i) => ({ lvl: 3 + Math.floor(i * 2.4), cost: Math.round(300 * 1.21 ** i / 50) * 5000 }));
export const DEPO = [{ lvl: 5, cost: 90000, d: 4 }, { lvl: 15, cost: 320000, d: 5 }, { lvl: 25, cost: 900000, d: 6 }, { lvl: 35, cost: 2000000, d: 8 }];
export const size = n => ({ W: 8 + Math.floor((n + 1) / 2), D: 8 + Math.floor(n / 2) });
export const ROLES = {
  cajero: { name: 'Cajero', lvl: 7, hire: 40000, wage: 4500, max: 5, info: 'Atiende una caja libre' },
  repositor: { name: 'Repositor', lvl: 10, hire: 55000, wage: 5000, max: 5, info: 'Lleva cajas a las góndolas' },
  limpieza: { name: 'Limpieza', lvl: 13, hire: 45000, wage: 3500, max: 2, info: 'Limpia las manchas del piso' },
  guardia: { name: 'Seguridad', lvl: 18, hire: 90000, wage: 6000, max: 2, info: 'Frena a los ladrones' },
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
  fidelidad: { name: 'Tarjeta de cliente', info: 'Compras más grandes', cost: 160000, lvl: 21, max: 5 },
};
export const WALLS = [['Crema', '#f1e6d0'], ['Salvia', '#b9c9ae'], ['Celeste', '#bcd6e2'], ['Terracota', '#dba383'], ['Durazno', '#f3cdb0'], ['Gris perla', '#d5d8d9']];
export const FLOORS = [['Cerámica', 'ceramica'], ['Madera', 'madera'], ['Damero', 'damero'], ['Terrazo', 'terrazo']];
export const LOANS = [{ amt: 80000, lvl: 2 }, { amt: 400000, lvl: 12 }, { amt: 1800000, lvl: 26 }]; // 10 cuotas, 15 % de interés

// ---------- eventos del día ----------
export const EVENTS = [
  { t: 'Ola de calor', d: 'Se dispara la venta de bebidas y helados', m: { bebidas: 2.4, congelados: 1.8 }, lvl: 3 },
  { t: 'Domingo de asado', d: 'Todos buscan carne, pan y bebidas', m: { carnes: 2.5, panaderia: 1.8, bodega: 2, bebidas: 1.4 }, lvl: 3 },
  { t: 'Vuelta a clases', d: 'Meriendas y golosinas arriba', m: { desayuno: 2, golosinas: 2, bazar: 1.8 }, lvl: 5 },
  { t: 'Frente frío', d: 'Café, té y conservas arriba', m: { desayuno: 2.2, conservas: 2 }, lvl: 5 },
  { t: 'Limpieza general', d: 'El barrio limpia sus casas', m: { limpieza: 2.6 }, lvl: 14 },
  { t: 'Semana saludable', d: 'Más frutas y verduras', m: { frutas: 2.2, verduras: 2.2 }, lvl: 17 },
  { t: 'Fiesta en el barrio', d: 'Llegan muchos más clientes', all: 1.4, m: { golosinas: 1.8, bebidas: 1.6 }, lvl: 6 },
  { t: 'Día de lluvia', d: 'Sale poca gente a la calle', all: .72, m: {}, lvl: 4 },
  { t: 'Feria mayorista', d: 'Las compras de hoy cuestan 12 % menos', cost: .88, m: {}, lvl: 4 },
  { t: 'Paro de transporte', d: 'Las compras de hoy cuestan 12 % más', cost: 1.12, m: {}, lvl: 8 },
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
  ...tiers('Atrapá a # ladrones', 'caught', [[1, 60], [15, 400], [60, 2000]]),
  ...tiers('Entregá # pedidos online', 'online', [[1, 100], [20, 800], [100, 5000]]),
  ...tiers('Conseguí # licencias', 'lic', [[3, 100], [8, 600], [17, 15000]]),
  ...tiers('Llegá a # muebles', 'furn', [[6, 80], [20, 600], [45, 4000]]),
  ...tiers('Contratá a # empleados', 'staff', [[1, 100], [6, 1000], [12, 5000]]),
  ...tiers('Ampliá el local # veces', 'exp', [[1, 80], [8, 1000], [20, 15000]]),
  ...tiers('Completá # días', 'days', [[3, 60], [15, 300], [50, 1500], [100, 8000]]),
];
export const LAST = 50; // nivel que cierra la campaña
export const need = l => Math.round(46 * l ** 1.6 + 50); // experiencia para pasar del nivel l al siguiente
export const peso = c => (c < 0 ? '−' : '') + '$ ' + (Math.abs(c) / 100).toLocaleString('es-AR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
export const pesoK = c => (c < 0 ? '−' : '') + '$ ' + Math.round(Math.abs(c) / 100).toLocaleString('es-AR');
// cuántas unidades entran en un espacio, y cómo se acomodan
export function layout(p, s) { const nx = Math.max(1, Math.floor(s.w / (p.w + .012))), nz = Math.max(1, Math.floor(s.d / (p.d + .008))), ny = p.h < .17 ? Math.max(1, Math.min(3, Math.floor((s.h - .03) / p.h))) : 1; return { nx, ny, nz, cap: Math.min(48, nx * ny * nz) }; }
