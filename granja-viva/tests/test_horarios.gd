extends GutTest
## Pruebas de dónde está cada personaje según la hora.

var horarios: Horarios


func before_each() -> void:
	horarios = Horarios.new()
	horarios.cargar("res://data/personajes/horarios.json")


func test_la_abuela_entre_semana() -> void:
	assert_eq(horarios.lugar_de(&"ines", "lunes", 6.5), "iglesia")
	assert_eq(horarios.lugar_de(&"ines", "lunes", 9.0), "casa_ines")
	assert_eq(horarios.lugar_de(&"ines", "lunes", 12.0), "plaza")
	assert_eq(horarios.lugar_de(&"ines", "lunes", 22.0), "", "de noche está acostada")


func test_el_miercoles_va_donde_ruperta() -> void:
	assert_eq(horarios.lugar_de(&"ines", "miercoles", 12.0), "")


func test_el_domingo_tiene_su_propio_horario() -> void:
	assert_eq(horarios.lugar_de(&"ines", "domingo", 8.0), "mercado")


func test_antes_de_la_primera_hora_no_se_ve() -> void:
	assert_eq(horarios.lugar_de(&"camila", "lunes", 6.0), "")


func test_saldana_aparece_solo_cuando_llega_altamira() -> void:
	assert_eq(horarios.lugar_de(&"saldana", "lunes", 12.5), "")
	assert_eq(horarios.lugar_de(&"saldana", "lunes", 12.5, {"altamira_llego": true}), "plaza")


func test_dias_con_tilde() -> void:
	assert_eq(Horarios.dia_clave("Miércoles"), "miercoles")
	assert_eq(Horarios.dia_clave("Sábado"), "sabado")


func test_todos_los_lugares_de_los_horarios_existen_en_los_mapas() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personajes/horarios.json"))
	for pid in datos["personajes"]:
		for dia in datos["personajes"][pid]:
			if dia == "requiere_bandera":
				continue
			for tramo in datos["personajes"][pid][dia]:
				if tramo[1] == null:
					continue
				var ubicacion := horarios.ubicacion(tramo[1])
				assert_false(ubicacion.is_empty(), "%s usa el lugar %s que no está en la tabla" % [pid, tramo[1]])
				if ubicacion.is_empty():
					continue
				assert_true(ResourceLoader.exists(ubicacion["mapa"]), "no existe %s" % ubicacion["mapa"])
				var mapa: Node = load(ubicacion["mapa"]).instantiate()
				assert_not_null(mapa.get_node_or_null(ubicacion["punto"]), "%s no tiene %s" % [ubicacion["mapa"], ubicacion["punto"]])
				mapa.free()
