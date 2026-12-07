class_name EnemigoData
extends Resource
## Ficha de un bicho que molesta a Diana: abeja, avispa, culebra, rata o zorro.
## Un .tres por bicho en data/enemigos/. Las decisiones (perseguir, morder, huir)
## las toma EnemigoSim con estos números; la escena Enemigo solo los mueve y dibuja.
## Ninguno muere: los insectos se esquivan (o se van con el agua o el humo) y a las
## plagas se les pega con una herramienta para que huyan. Ver docs/diseno/vida_y_enemigos.md.

## Qué hace cuando Diana se le escapa.
enum AlPerderla {
	HUIR,      ## se va y desaparece (el enjambre vuelve al panal)
	CALMARSE,  ## vuelve a lo suyo (la rata a comer, la culebra a arrastrarse)
}

@export var id: StringName
@export var nombre: String
## De dónde sale cada número y qué falta validar.
@export_multiline var notas: String = ""

@export_group("Movimiento")
## Píxeles por segundo al perseguir. Diana camina a 80: lo que va más despacio se
## puede dejar atrás corriendo.
@export_range(0.0, 200.0, 1.0) var velocidad: float = 50.0
## Píxeles por segundo al huir.
@export_range(0.0, 200.0, 1.0) var velocidad_huida: float = 70.0
## Píxeles por segundo cuando está tranquilo (ronda cerca de donde apareció).
@export_range(0.0, 100.0, 1.0) var velocidad_ronda: float = 12.0
## Qué tan lejos de donde apareció se pasea cuando está tranquilo.
@export_range(0.0, 200.0, 1.0) var radio_ronda: float = 16.0
## Vuela: pasa por encima de cercas y paredes.
@export var vuela := false

@export_group("Comportamiento")
## Persigue a Diana si se le acerca a menos de radio_alerta.
@export var agresivo := true
@export_range(0.0, 300.0, 1.0) var radio_alerta: float = 40.0
## Solo se alerta si Diana se le acerca por delante (la culebra).
@export var solo_de_frente := false
## Deja de perseguirla si Diana se aleja más que esto.
@export_range(0.0, 600.0, 1.0) var radio_abandono: float = 120.0
## Deja de perseguirla después de tantos segundos (0: no se cansa).
@export_range(0.0, 120.0, 0.5) var segundos_persecucion: float = 0.0
@export var al_perderla: AlPerderla = AlPerderla.HUIR
## Si Diana se mete al agua (o se pega a la orilla), se va: las abejas y las avispas.
@export var se_va_con_agua := false
## Segundos que huye antes de desaparecer.
@export_range(0.0, 20.0, 0.1) var segundos_huida: float = 2.0

@export_group("Mordisco")
## Corazones que quita cada picadura o mordisco (decidido: 1).
@export_range(0, 5) var danio: int = 1
## Distancia (px) a la que alcanza a picar o morder.
@export_range(0.0, 48.0, 1.0) var radio_mordisco: float = 10.0
## Segundos entre un mordisco y el siguiente (aparte de la invulnerabilidad de Diana).
@export_range(0.0, 10.0, 0.1) var segundos_entre_mordiscos: float = 1.0
## Muerde también estando tranquilo si Diana lo toca (pisar la culebra).
@export var muerde_al_tocarla := false

@export_group("Ahuyentar")
## Herramientas (ItemData.Herramienta) con que se le puede pegar para que huya.
## Vacío: no se le puede pegar (los insectos se esquivan).
@export var herramientas_que_ahuyentan: Array[int] = []
## Golpes que hacen falta para que huya.
@export_range(1, 10) var golpes_para_ahuyentar: int = 1
## El humo del ahumador lo espanta.
@export var se_espanta_con_humo := false

@export_group("Dibujo y sonido")
## Hoja del artista. Si no existe se usa sprite_temporal.
@export_file("*.png") var sprite: String = ""
@export_file("*.png") var sprite_temporal: String = ""
## Cuadros en fila de la hoja; los primeros cuadros_caminar son para moverse.
@export_range(1, 16) var cuadros: int = 1
@export_range(1, 16) var cuadros_caminar: int = 1
@export_range(0.0, 30.0, 0.5) var cuadros_por_segundo: float = 6.0
## Cuántos se dibujan juntos (un enjambre son varias abejas revoloteando).
@export_range(1, 12) var cuantos: int = 1
## Sonido mientras persigue (se repite) y al picar o morder (Sonido.tocar_en).
@export var sonido: StringName = &""
@export var sonido_mordisco: StringName = &""
@export_range(0.0, 10.0, 0.1) var segundos_entre_sonidos: float = 1.5


## Si se le puede pegar con esa herramienta para ahuyentarlo.
func se_ahuyenta_con(herramienta: int) -> bool:
	return herramienta in herramientas_que_ahuyentan
