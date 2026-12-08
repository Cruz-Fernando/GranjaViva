# Ideas pendientes

Aquí van las ideas que surgen pero no son de la fase actual. Nada pasa al MVP si no está en la lista de la Fase 1 del [documento de diseño](diseno.md#hoja-de-ruta).

Formato: `- [fase sugerida] idea · fecha`

## Próximos pasos (en este orden)

Lo que sigue para terminar el MVP (Fase 1). Cada paso cierra algo jugable.

1. ~~**Tienda de Don Aurelio.**~~ Hecha: se vende lo cosechado y se compran semillas, con precio según el cariño. Queda para después lo que dice su ficha: regatear una vez al día, el fiado, los celos de negocio y el "precio de bienvenida" de la primera compra.
2. **Animales: gallinas y la vaca Lucero.** El corazón del juego (`docs/diseno.md`, "Sistema de zootecnia"): nutrición, salud y bienestar diarios en `sim/`, producción de huevos y leche. **Gallinas hechas** (30/11/2026): se compran donde Aurelio, viven en el gallinero, comen del comedero (maíz o concentrado), beben del bebedero (regadera) y ponen huevos según Potencial × Nutrición × Salud × Bienestar; enferman y se curan, no mueren. Todos sus números están en `data/breeds/gallina_criolla.tres` y `data/instalaciones/gallinero.tres`, **para validar con Diana**. **Lucero hecha**: el corral, el pesebre, el ordeño, la preñez y la misión de la cerca; la abuela la regala preñada con `EventBus.animal_llega`. **Animales en el guardado hechos** (05/12/2026): formato versión 2; las partidas viejas quedan sin gallinas y, si la abuela ya había regalado a Lucero, ella vuelve al corral. Falta lo de "Ideas" (parto de Lucero, limpieza del gallinero...).
3. ~~**Guardado (SaveManager).**~~ Hecho: se guarda cada mañana en `user://save.json` (ver [API_SISTEMAS.md](API_SISTEMAS.md)), con los animales y el clima (formato versión 3, con migración de las partidas viejas).
4. ~~**Clima y radio comunitaria.**~~ Hecho (05/12/2026): el autoload `Clima` elige cada amanecer sol, nublado o lluvia con las probabilidades de la temporada (`data/clima/clima.tres`, para validar con Diana); si llueve, los cultivos amanecen regados; la lluvia se ve al aire libre (temporal, `scenes/world/lluvia.tscn`). La radio está en la mesa de la casa y en la cabina de la casa comunal: saludo, pronóstico de mañana, precios, noticia y cierre, con los textos de `data/radio/radio.json` (ver [API_SISTEMAS.md](API_SISTEMAS.md)). Queda en "Ideas" lo que falta: El Niño y La Niña y las alertas de la radio. El clima de hoy ya se ve en el HUD (06/12/2026). La radio ya no repite siempre lo mismo: rota sus líneas y da primero las noticias nuevas (06/12/2026).
5. **Plátano y libreta de campo.** El cuarto cultivo del MVP y la libreta con las fichas de los animales. **Libreta hecha** (06/12/2026): tecla L, fichas de los animales con su registro de 28 noches, la huerta, los vecinos con sus corazones y los regalos descubiertos, y las notas de la abuela. Con el arte del artista, sus animaciones y sonidos y los retratos (07/12/2026).
6. **Vecinos:** ver los corazones (libreta de relaciones), ~~encargos (`favor_pide`)~~ y los diálogos de los otros 10 vecinos. **Encargos hechos** (08/12/2026): 12 encargos en `data/encargos/pedidos/`, se publican en la radio y en el tablero de la tienda, se aceptan hablando o en el tablero (máximo 3), se entregan hablando y vencen con reclamo; números para validar con Diana (ver [encargos y Junta](diseno/encargos_y_junta.md)).
7. ~~**Tablero de la Junta** con los proyectos que abren zonas (puente colgante → bosque, reserva → páramo).~~ Hecho (08/12/2026): tablero en la casa comunal (se abre con la escena de Efraín), 4 proyectos en `data/junta/` (puente colgante → bosque, camino real → el cajón paga el 90 %, Reserva → páramo, antena → el encargo de Fernando), aportes de objetos y de Duraznos; números para validar con Diana. Faltan los proyectos de la historia que piden cosas que todavía no hay (escuela, acueducto, plaza, puesto de salud).

## Preguntas abiertas del diseño

- [x] ¿Los animales pueden morir, o solo enfermar y recuperarse? **Decidido (30/11/2026): en el MVP no mueren; enferman y se recuperan si se cuidan.**
- [x] ¿Se incluye sacrificio para carne o solo huevos, leche y miel? **Decidido (30/11/2026): por ahora sin sacrificio, solo huevos y leche.**
- [x] ¿De dónde salen los números de zootecnia? **Decidido (30/11/2026): lo que no esté en `diseno.md` va como parámetro en un `.tres` de `data/` marcado "para validar con Diana". No se inventan cifras como si fueran reales.**
- [ ] ¿Juego en español con traducción al inglés más adelante?
- [ ] ¿Un personaje del pueblo inspirado en Diana?
- [x] El cajón de envío frente a la tienda de Aurelio. **Decidido (05/12/2026): el cajón paga el 80 % de `precio_venta` (lo recoge la chiva de Yeison) y Aurelio entre el 90 y el 110 % según el cariño.**
- [x] ¿Se equilibra la pesca? **Decidido (05/12/2026): gasta energía al lanzar, cada pozo da pocas truchas por día y la trucha baja de precio** (ver `docs/diseno/economia.md`). Hecho el 06/12/2026: 2 de energía por lance, 2 peces por pozo al día, trucha 40 y capitán 55.
- [x] Precios nuevos. **Decidido (05/12/2026): se aplican todos los de `docs/diseno/economia.md`: gallina 180, concentrado 20, semilla de papa 25 y plántula de fresa 35 siempre en la tienda, receta para desgranar maíz y el encargo de Rosalba a 150 Dz la docena.**
- [x] ¿Quién enseña la cuajada? **Decidido (05/12/2026): Ruperta, en su quesera; entra al MVP con su escena.**
- [x] ¿La regadera se llena en el bebedero? **Decidido (05/12/2026): no; se llena en la quebrada o la pila, y ella llena el bebedero.**

## Pendiente de la Fase 1

- [x] Tienda de Don Aurelio para vender y comprar semillas (`precio_venta` y `precio_compra` en `data/items/`)
- [x] Plátano (perenne, 32x48, cosecha cada 7 días), con arte temporal
- [x] Regadera con capacidad que se llena en la quebrada o en la pila, con su barra de agua en la ranura (07/12/2026)
- [x] Suelo vivo: fertilidad que baja al repetir cultivo y sube con fríjol o compost y la tierra rica y cansada se ve en el campo y en la libreta (07/12/2026)
- [x] Clima: lluvia que riega sola, con la radio comunitaria (pronóstico y precios)
- [ ] Temporadas por cultivo (por ahora todo crece en cualquier temporada)
- [ ] Animación de Diana usando herramientas y sonidos (el machete usa por ahora la del hacha: falta su golpe en `diana_acciones.png`)
- [x] Guardado (SaveManager): cada mañana en `user://save.json`, con los animales y el clima

## Para los otros chats (mapas y personajes)

- La finca sale al **borde este** por `SalidaVereda`, que lleva a `res://scenes/world/vereda.tscn` al punto `Llegadas/DesdeFinca`. Para volver, la vereda necesita una puerta hacia `res://scenes/world/finca.tscn` con punto de llegada `DesdeVereda`. Mientras la vereda no exista, el camino avisa que todavía no lleva a ninguna parte.
- **Señales y funciones de los sistemas** (reloj, dinero, mochila, cultivos, cajón de envío, animales, clima, radio, guardado): ver [API_SISTEMAS.md](API_SISTEMAS.md).
- **Objetos, cultivos y recetas nuevos:** basta con crear el `.tres` en `data/items/`, `data/crops/` o `data/recetas/`; Partida los carga solos.
- **Precios de venta:** cada `ItemData` tiene `precio_venta`.

## Pendiente de los personajes

- [ ] Diálogos de los otros 10 vecinos (`data/dialogos/<id>.json`)
- [ ] Mapas para la casa de Efraín, la de Ruperta y su quesera, la escuela, la cooperativa y los huertos
- [x] Ver los corazones de cada vecino: pestaña Vecinos de la libreta de campo (06/12/2026)
- [ ] ~~Encargos (`favor_pide`)~~ (hechos el 08/12/2026), chisme, celos y romance: los datos ya están, falta el código
- [ ] Que los vecinos caminen entre sus puntos en vez de aparecer

## Ideas

- [x] ~~[Fase 1] Guardar los animales~~: hecho, formato versión 2 · 05/12/2026
- [Fase 1] Para la vaca: nutrientes del pasto de corte y del fríjol en sus `.tres`, y fibra requerida en la raza · 30/11/2026
- [Fase 1] Banderas nuevas de los diálogos para el código: `receta_ahumador` (la pone la escena `efrain_ahumador`; que desbloquee la receta del ahumador con `requiere_bandera`) y `diana_se_desmayo` (debe ponerla el juego al desmayarse; la leen `camila_desmayo`, `ines_desmayo` y la radio). Sería bueno que el desmayo ponga a Inés **preocupada** · 07/12/2026
- [x] ~~[Fase 1] Barra de la ración (déficit, en su punto, exceso) y condición corporal de 1 a 5 en la libreta de campo~~: hecho con la fórmula provisional, para validar con Diana · 06/12/2026
- [Fase 2] Limpiar el gallinero cada 3 días: si no, baja el bienestar (`docs/historia.md`, labores) · 30/11/2026
- [Fase 2] El calor baja la postura (con el WeatherManager), como dice la tabla de especies · 30/11/2026
- [x] ~~[Fase 1] Miel sin talar el árbol~~: E con el ahumador en un panal calmado da 1 frasco cada 3 días (para validar con Diana); y talar a veces suelta hojas de la copa · 07/12/2026
- [x] ~~[Fase 1] Machete~~: lo vende Aurelio; maleza de a tres, plátano de un golpe, espanta a la culebra · 07/12/2026
- [x] ~~[Fase 1] Avisperos en los aleros de las casas~~: 2 en el pueblo y 1 en la vereda · 07/12/2026
- [x] ~~[Fase 1] La tienda le compraba a Diana lo que pide una bandera que falta (la miel sin `receta_ahumador`)~~: `Gente.le_compra` mira `item.disponible(banderas)` · 07/12/2026
- [x] ~~[Fase 1] Puerta del gallinero~~: E la abre y la cierra; cerrada pone `gallinero_cerrado` (el zorro no hace daño) y las gallinas quedan adentro; un día entero encerradas baja 0,05 el bienestar (para validar con Diana); se guarda · 07/12/2026
- [Fase 2] Las gallinas se entran solas al gallinero de noche (hoy se entran solo si Diana cierra la puerta) y una gallina sola tiene menos bienestar (compañía de su especie) · 30/11/2026
- [Fase 1] La entrada de arriba del corral viejo queda abierta (para que Diana entre): que el corral de Lucero no la deje salir por ahí o pedir un portón (ya existe) · 30/11/2026
- [Para decidir] La cerca del corral ya arreglada se puede desarmar con el hacha como cualquier cerca construida y queda un hueco aunque `corral_arreglado` siga puesta. ¿La del corral no se tala, o Lucero se sale por el hueco? · 30/11/2026
- [x] ~~[Para decidir] Precio del huevo frente al encargo de Rosalba~~: el encargo queda en una docena por 150 Dz (`docs/historia.md`) · 06/12/2026
- [x] ~~[Fase 1] Parto de Lucero (la ternera Aurora, `docs/historia.md` Acto 1)~~: nace Aurora al cumplir la gestación, calostro el primer día, lactancia y sitio en el corral; se guarda · 06/12/2026
- [Fase 1] ~~Escena o líneas del parto de Lucero con la bandera `primer_parto` (guionistas)~~ (hechas el 07/12/2026: `ines_parto`, `ruperta_calostro`, `camila_parto` y la radio; las líneas que leían `lucero_parida`, que nadie ponía, ahora leen `primer_parto`), sprite de la ternera (artista; hoy es la vaca a escala) y números de la cría para validar con Diana (lactancia 56 días, 1 L al día, salud −0,75 sin calostro) · 06/12/2026
- [x] ~~[Arte] Sprite de la ternera Aurora~~: `ternera.png` y `retratos/aurora.png` conectados en `corral_animales.gd` y `LibretaSim.retrato_animal` · 07/12/2026
- [x] ~~[Para decidir] Unificar `gallinas_llegaron` y `primera_gallina` en los diálogos~~: los JSON usan solo `primera_gallina`; el código pone las dos por las partidas viejas · 07/12/2026
- [Para decidir] Secado y curva de lactancia: en la vida real la vaca se deja de ordeñar unas semanas antes del parto y la leche cambia a lo largo de la lactancia. Hoy Lucero da leche parejo hasta el final de la preñez. Decidir con Diana si se modela y con qué números · 30/11/2026
- [Fase 2] Mastitis por ordeño sin higiene (el diseño) y su tratamiento con la Dra. Camila; hoy solo sale por no ordeñar y se cura con cuidado · 30/11/2026
- [Fase 2] Calidad de los huevos (corriente, buena, excelente) como la leche: `RazaData.calidad()` ya existe · 30/11/2026
- [Fase 1] Ordeñar podría gastar energía y usar un balde como herramienta; hoy es gratis con E · 30/11/2026
- [x] ~~[Fase 1] El clima de hoy en el HUD (un ícono junto a la fecha)~~: hecho, con dibujo temporal; el artista puede poner `assets/sprites/ui/clima_<sol|nublado|lluvia>.png` · 06/12/2026
- [Fase 1] Arte de la lluvia y del sprite de la radio (temporales): `scenes/world/lluvia.tscn` y `assets/sprites/temporal/radio.png`, para el artista · 05/12/2026
- [Fase 2] El Niño y La Niña: un año más seco o más lluvioso que la radio anuncia con una temporada de anticipación (`docs/diseno.md`). Se puede hacer cambiando los pesos de `ClimaData` por año · 05/12/2026
- [Fase 2] Alertas en la radio: brote de parásitos en lluvias, derrumbes, aviso de El Niño; y el pronóstico de 3 días cuando Fernando ponga la antena (`docs/historia.md`) · 05/12/2026
- [Fase 2] Efectos de la lluvia: trabajar bajo lluvia fuerte cansa más, barro, hongos y cojeras; los bebederos al aire libre se llenan solos · 05/12/2026
- [Para decidir] Tormenta: `revisar_dialogos.py` acepta el clima "tormenta", pero el juego solo tiene sol, nublado y lluvia. ¿Se agrega como cuarto clima o se quita del revisor? · 05/12/2026
- [Para decidir] Los precios de la radio son los `precio_venta` fijos de `data/items/`. El diseño habla de precios por oferta (Market): que cambien por temporada o por lo que se vendió · 05/12/2026
- [x] ~~[Mapas] La radio de la casa comunal se puso a mano en `interiores/casa_comunal.tscn`~~: ya la pone `generar_mapas.py` (`Muebles/Radio` sobre la cabina, con `mostrar_sprite = false`); regenerar no la borra · 06/12/2026
- [x] ~~[Fase 1] Banderas que leen los diálogos~~: unificadas en `primera_gallina`; `tierra_cansada` y `compostera_hecha` ya las pone el suelo vivo y la compostera · 07/12/2026
- [x] ~~[Fase 1] Los diálogos no pueden mirar la mochila~~: condición `tiene_objeto` con `cantidad` y efecto `quita_objeto`; `ruperta_cuajada` sale con 3 litros de leche buena y Ruperta se los queda · 07/12/2026
- [x] ~~[Fase 1] La receta de la compostera está en la mochila desde el día 1~~: pide la bandera `receta_compostera`, que llega con `tierra_cansada` o con la tercera boñiga recogida · 07/12/2026
- [x] ~~[Fase 1] El colino de plátano está en la tienda desde el día 1~~: ya pide `colinos_regalados` · 06/12/2026
- [x] ~~[Fase 1] Barra de agua de la regadera en la ranura~~: hecha, con el parpadeo y el ícono de vacía · 07/12/2026
- [x] ~~[Fase 1] Tierra rica y cansada en el `Campo`~~: `Campo.tile_de(banda, mojada)` y el mapa de la huerta de la libreta por fertilidad · 07/12/2026
- [x] ~~[Fase 1] Sprites de las mejoras~~: el comedero con tolva, el bebedero con flotador y el nidal cambian de dibujo; la manguera de la pila a los bebederos con flotador ya se dibuja (`Manguera`) · 07/12/2026
- [x] ~~[Fase 1] Pila animada y vapor de la compostera~~: la pila brilla y gotea; la compostera echa vapor en la mañana con el lote haciéndose · 07/12/2026
- [x] ~~[Fase 1] Sonidos y efectos que ya existían pero no sonaban~~: `grano`, `cacareo_huevo`, `recoger_huevos`, `chorrito`, `chapoteo` y los efectos `llenar` y `compost` (ver "Sonidos y efectos de la granja" en [API_SISTEMAS.md](API_SISTEMAS.md)) · 07/12/2026
- ~~[Para decidir] Los avisos del amanecer se pisan: el HUD muestra un solo mensaje y el último borra a los demás. Si anoche se vendió el cajón, parió Lucero y entraron ratas, solo se lee lo de las ratas y se pierde "Nació Aurora. Hoy necesita el calostro". Decidir si el HUD pone en fila los mensajes que llegan juntos (`hud.gd`, `mostrar_mensaje`) o si Partida junta los del amanecer en uno (encontrado por el tester)~~ Hecho: el HUD pone los avisos en fila (`ColaMensajes`) y los importantes (parto, desmayo, animal enfermo) no se descartan · 08/12/2026
- ~~[Para decidir] Lo que no cabe en la mochila se pierde en varios sitios que no preguntan antes con `inventario.cabe()`: los colinos y demás `da_objeto` de las escenas (no se repiten, así que se pierden para siempre), la miel del panal al talar el árbol, la compostera y el portón al desarmarlos con el hacha, y la leña y las piedras al talar o picar. Decidir si esas cosas esperan (no se hacen con la mochila llena) o caen al suelo para recogerlas (encontrado por el tester)~~ Hecho: cae al suelo junto a Diana (`CaidosSim`), se recoge al pasar encima o con E, se guarda y no desaparece al dormir · 08/12/2026
- ~~[Fase 1] Ficha de Aurora en la libreta: muestra la ración del pesebre y la gráfica "Leche, últimas 14 noches" aunque es cría y toma leche de la madre; y "se ve sana y contenta" aunque tenga el bienestar en 0,5. Ya no dice "sin ordeñar hoy" (arreglado el 08/12/2026). Decidir qué debe mostrar la ficha de una cría (encontrado por el tester)~~ Hecho: la cría tiene ficha propia (días de vida, calostro, lactancia, salud y bienestar en palabras, sin ración ni gráfica) y "sana y contenta" solo sale con valores altos en todos los animales · 08/12/2026
- ~~[Para decidir] La radio da precios de cualquier producto con precio, también fibra, cuajo o piedra a 1-2 Dz, y de cosas que Diana todavía no conoce (miel, cuajada). ¿Se limita a lo que se cosecha y se vende en serio? (encontrado por el tester)~~ Hecho: solo anuncia lo que Diana ya cosechó, produjo, recibió o vendió (`Partida.conocidos`) y de 5 Dz para arriba (`EconomiaData.precio_minimo_radio`); si no hay nada, una línea `sin_precios`. De paso ya no dice "15 Dz Duraznos" · 08/12/2026
- [Fase 2] Encargos de Camila para vacunar o desparasitar (su favor_pide): necesitan las vacunas y el desparasitante en el juego · 08/12/2026
- [Fase 1] Encargo cumplido tarde (+2 cariño, +2 confianza en relaciones.md): hoy un encargo vence y ya no se puede entregar · 08/12/2026
- [Fase 1] La feria de fin de temporada es la versión pequeña (Efraín compra 5 de un producto al 150 %): faltan los puestos, el concurso entre vecinos y las fiestas propias de cada temporada (San Isidro, Feria ganadera, Feria de la trucha) · 08/12/2026
