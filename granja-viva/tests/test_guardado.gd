extends GutTest
## Pruebas del guardado: cada pieza de la simulación se guarda, pasa por JSON
## (que convierte los números en decimales y las claves en texto) y vuelve igual.

const FRESA := preload("res://data/crops/fresa.tres")


func _por_json(datos: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(datos))


func test_fecha() -> void:
	var fecha := Fecha.new(17, Calendario.Temporada.VERANILLO, 2)
	var otra := Fecha.desde(_por_json(fecha.guardar()))
	assert_true(otra.es_igual(fecha))


func test_cultivos() -> void:
	var tierra := CultivosSim.new()
	tierra.arar(Vector2i(3, 4))
	tierra.arar(Vector2i(5, 6))
	tierra.sembrar(Vector2i(5, 6), FRESA)
	tierra.regar(Vector2i(5, 6))
	tierra.nuevo_dia()
	tierra.regar(Vector2i(5, 6))

	var otra := CultivosSim.new()
	otra.cargar(_por_json(tierra.guardar()), func(id: StringName) -> CultivoData: return FRESA if id == &"fresa" else null)
	assert_true(otra.esta_arada(Vector2i(3, 4)))
	assert_null(otra.parcela(Vector2i(3, 4)).cultivo)
	var p := otra.parcela(Vector2i(5, 6))
	assert_eq(p.cultivo, FRESA)
	assert_eq(p.dias, 1)
	assert_true(p.mojada)


func test_cargar_cultivos_borra_lo_que_habia() -> void:
	var tierra := CultivosSim.new()
	tierra.arar(Vector2i(1, 1))
	tierra.cargar([], func(_id: StringName) -> CultivoData: return null)
	assert_false(tierra.esta_arada(Vector2i(1, 1)))


func test_finca() -> void:
	var finca := FincaSim.new()
	finca.quitar("arbol:Arbol12")
	finca.colocar(Vector2i(8, 9), &"cerca")
	finca.golpear(FincaSim.clave_celda(Vector2i(2, 2)), 3)
	finca.desbloquear(&"terreno_norte")

	var otra := FincaSim.new()
	otra.cargar(_por_json(finca.guardar()))
	assert_true(otra.esta_quitado("arbol:Arbol12"))
	assert_eq(otra.colocado_en(Vector2i(8, 9)), &"cerca")
	assert_eq(otra.golpes(FincaSim.clave_celda(Vector2i(2, 2))), 1)
	assert_true(otra.esta_desbloqueado(&"terreno_norte"))


func test_relaciones() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 20, 10)
	rel.hablar(&"ines")
	rel.regalar(&"ines", &"hierbabuena", "ama")
	rel.relacion(&"ines").escenas_vistas["visita_1"] = true
	rel.relacion(&"ines").ultimas_lineas.append("¡Mija!")
	rel.banderas["sabe_de_lucero"] = true

	var otra := RelacionesSim.new()
	otra.agregar(&"ines", 0, 0)
	otra.cargar(_por_json(rel.guardar()))
	var r := otra.relacion(&"ines")
	assert_eq(r.carino, rel.relacion(&"ines").carino)
	assert_eq(r.confianza, 10)
	assert_eq(r.regalos_temporada.get(&"hierbabuena", 0), 1)
	assert_true(r.escenas_vistas.has("visita_1"))
	assert_eq(r.ultimas_lineas, ["¡Mija!"] as Array[String])
	assert_true(r.animos.has("gratitud"))
	assert_true(otra.banderas.get("sabe_de_lucero", false))


func test_relaciones_ignora_personajes_que_ya_no_existen() -> void:
	var otra := RelacionesSim.new()
	otra.cargar({"gente": {"fantasma": {"carino": 5}}})
	assert_null(otra.relacion(&"fantasma"))


func test_recolectables() -> void:
	var registro := RecolectablesSim.new()
	registro.cosechar("res://x.tscn:Mora", 12)
	var otro := RecolectablesSim.new()
	otro.cargar(_por_json(registro.guardar()))
	assert_false(otro.esta_lista("res://x.tscn:Mora", 13, 3))
	assert_true(otro.esta_lista("res://x.tscn:Mora", 15, 3))
