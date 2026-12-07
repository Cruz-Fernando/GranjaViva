class_name EnemigoSim
extends RefCounted
## Lo que decide un bicho en cada momento: quedarse tranquilo, perseguir a Diana,
## morderla o huir. No es un nodo ni sabe de física: la escena Enemigo le cuenta a
## qué distancia está Diana y si está en el agua, y mueve el dibujo según el estado.
## Los números vienen de su EnemigoData.

enum Estado {
	QUIETO,    ## tranquilo: ronda, come o duerme
	PERSIGUE,  ## va detrás de Diana
	HUYE,      ## se va (lo espantaron o Diana se le escapó)
	SE_FUE,    ## ya desapareció: la escena se borra
}

var datos: EnemigoData
var estado := Estado.QUIETO
## Golpes con una herramienta que sirve (para golpes_para_ahuyentar).
var golpes := 0

var _persiguiendo := 0.0
var _huyendo := 0.0
var _espera_mordisco := 0.0


func _init(p_datos: EnemigoData = null) -> void:
	datos = p_datos if p_datos else EnemigoData.new()


## Pasa [param delta] segundos con Diana a [param distancia] px. [param en_agua]: Diana
## está en el agua o pegada a la orilla. [param de_frente]: Diana está delante de él.
## [param desmayada]: Diana se desmayó (todos se van). Devuelve el estado nuevo.
func actualizar(delta: float, distancia: float, en_agua := false, de_frente := true, desmayada := false) -> Estado:
	_espera_mordisco = maxf(0.0, _espera_mordisco - delta)
	match estado:
		Estado.QUIETO:
			if desmayada:
				pass
			elif datos.agresivo and distancia <= datos.radio_alerta \
					and not (en_agua and datos.se_va_con_agua) \
					and (de_frente or not datos.solo_de_frente):
				perseguir()
		Estado.PERSIGUE:
			_persiguiendo += delta
			if desmayada or (en_agua and datos.se_va_con_agua):
				huir()
			elif distancia > datos.radio_abandono \
					or (datos.segundos_persecucion > 0.0 and _persiguiendo >= datos.segundos_persecucion):
				_perderla()
		Estado.HUYE:
			_huyendo += delta
			if _huyendo >= datos.segundos_huida:
				estado = Estado.SE_FUE
	return estado


## Empieza a perseguirla ya (el enjambre que sale del panal alborotado).
func perseguir() -> void:
	if estado == Estado.HUYE or estado == Estado.SE_FUE:
		return
	estado = Estado.PERSIGUE
	_persiguiendo = 0.0


## Se va y, al rato, desaparece.
func huir() -> void:
	if estado == Estado.HUYE or estado == Estado.SE_FUE:
		return
	estado = Estado.HUYE
	_huyendo = 0.0


## Alcanza a picar o morder a Diana a esa distancia ahora mismo.
func puede_morder(distancia: float) -> bool:
	if datos.danio <= 0 or _espera_mordisco > 0.0 or distancia > datos.radio_mordisco:
		return false
	return estado == Estado.PERSIGUE or (estado == Estado.QUIETO and datos.muerde_al_tocarla)


## Picó o mordió: espera un rato antes del siguiente.
func morder() -> void:
	_espera_mordisco = datos.segundos_entre_mordiscos


## Diana le pegó con [param herramienta] (ItemData.Herramienta). Devuelve true si
## esa herramienta le sirve; con golpes_para_ahuyentar golpes, huye.
func recibir_golpe(herramienta: int) -> bool:
	if estado == Estado.HUYE or estado == Estado.SE_FUE or not datos.se_ahuyenta_con(herramienta):
		return false
	golpes += 1
	if golpes >= datos.golpes_para_ahuyentar:
		huir()
	return true


## El humo del ahumador. Devuelve true si lo espantó.
func humo() -> bool:
	if not datos.se_espanta_con_humo or estado == Estado.HUYE or estado == Estado.SE_FUE:
		return false
	huir()
	return true


## Segundos que lleva huyendo (para desvanecer el dibujo).
func segundos_huyendo() -> float:
	return _huyendo


func _perderla() -> void:
	if datos.al_perderla == EnemigoData.AlPerderla.HUIR:
		huir()
	else:
		estado = Estado.QUIETO
