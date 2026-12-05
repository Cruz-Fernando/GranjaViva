class_name ClimaSim
extends RefCounted
## El clima de hoy y el de mañana. Cada amanecer el de mañana pasa a ser el de
## hoy y se sortea uno nuevo para mañana, con las probabilidades de la temporada
## (ClimaData, en data/clima/clima.tres). Así el pronóstico de la radio siempre
## acierta: el clima de mañana ya se sabe desde hoy.
##
## El autoload Clima tiene uno y lo mueve con el reloj. Si mañana llueve, los
## cultivos amanecen regados (Partida le pasa llovio a CultivosSim.nuevo_dia).

const SOL := "sol"
const NUBLADO := "nublado"
const LLUVIA := "lluvia"
const TIPOS: Array[String] = [SOL, NUBLADO, LLUVIA]
## Cómo se dice cada clima en una frase ("mañana va a estar ...").
const PALABRAS := {SOL: "soleado", NUBLADO: "nublado", LLUVIA: "lluvioso"}

var datos: ClimaData
## El azar del clima. Las pruebas le ponen semilla.
var azar := RandomNumberGenerator.new()
var hoy := SOL
var manana := SOL


func _init(datos_clima: ClimaData = null) -> void:
	datos = datos_clima
	azar.randomize()


static func es_valido(clima: String) -> bool:
	return clima in TIPOS


static func palabra(clima: String) -> String:
	return PALABRAS.get(clima, clima)


## Un clima al azar según los pesos de la temporada. Sin datos o sin pesos, sol.
func sortear(temporada: Calendario.Temporada) -> String:
	var id := Calendario.id_temporada(temporada)
	var total := 0.0
	for clima in TIPOS:
		total += _peso(id, clima)
	if total <= 0.0:
		return SOL
	var tiro := azar.randf() * total
	for clima in TIPOS:
		var peso := _peso(id, clima)
		if peso <= 0.0:
			continue
		tiro -= peso
		if tiro < 0.0:
			return clima
	return TIPOS[-1]


## Partida nueva: el primer día hace sol, para que Diana conozca la finca con
## calma, y se sortea el de mañana. [param fecha] es la de hoy.
func empezar(fecha: Fecha) -> void:
	hoy = SOL
	manana = sortear(fecha.siguiente().temporada)


## Amanece [param fecha]: el pronóstico de ayer se cumple y se sortea el de mañana.
func amanecer(fecha: Fecha) -> void:
	hoy = manana
	manana = sortear(fecha.siguiente().temporada)


func llueve_hoy() -> bool:
	return hoy == LLUVIA


func llueve_manana() -> bool:
	return manana == LLUVIA


## Para el guardado: solo texto.
func guardar() -> Dictionary:
	return {"hoy": hoy, "manana": manana}


## Lo que falte o no se entienda: hoy hace sol y mañana se sortea con [param fecha] (hoy).
func cargar(datos_guardados: Dictionary, fecha: Fecha) -> void:
	var de_hoy := String(datos_guardados.get("hoy", ""))
	var de_manana := String(datos_guardados.get("manana", ""))
	hoy = de_hoy if es_valido(de_hoy) else SOL
	manana = de_manana if es_valido(de_manana) else sortear(fecha.siguiente().temporada)


func _peso(temporada: String, clima: String) -> float:
	return datos.peso(temporada, clima) if datos else 0.0
