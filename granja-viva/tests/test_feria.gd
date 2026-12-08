extends GutTest
## La feria del último día de la temporada: Diana le lleva a Don Efraín 5 de un
## producto y la Junta se los compra al 150 % (Metas).

var _fecha: Fecha
var _gente: Dictionary
var _partida: Dictionary


func before_each() -> void:
	_fecha = TimeManager.fecha
	_gente = Gente.guardar()
	_partida = Partida.guardar()
	Partida.inventario.cargar([])
	Gente.relaciones.relacion(&"efrain").escena_hoy = false
	TimeManager.fecha = Fecha.new(Calendario.DIAS_POR_TEMPORADA, _fecha.temporada, _fecha.año)


func after_each() -> void:
	TimeManager.fecha = _fecha
	Gente.cargar(_gente)
	Partida.cargar(_partida)


func test_solo_el_ultimo_dia() -> void:
	assert_true(Metas.es_dia_de_feria())
	assert_ne(Metas.texto_feria(), "")
	TimeManager.fecha = Fecha.new(3, _fecha.temporada, _fecha.año)
	assert_false(Metas.es_dia_de_feria())
	assert_eq(Metas.texto_feria(), "")
	assert_true(Metas.escena_feria(&"efrain").is_empty())


func test_lleva_lo_que_mas_vale() -> void:
	assert_eq(Metas.producto_para_feria(), &"", "sin nada no hay feria")
	Partida.inventario.agregar(&"huevo", 12)
	Partida.inventario.agregar(&"papa", 4)
	assert_eq(Metas.producto_para_feria(), &"huevo", "de papa no alcanza")
	Partida.inventario.agregar(&"papa", 1)
	assert_eq(Metas.producto_para_feria(), &"papa", "la papa vale más")
	assert_eq(Metas.premio_feria(&"papa"), roundi(Partida.precio_de(&"papa") * 5 * 1.5))


func test_efrain_premia_una_vez() -> void:
	Partida.inventario.agregar(&"huevo", 6)
	assert_true(Metas.escena_feria(&"rosalba").is_empty(), "solo Efraín es jurado")
	var escena := Gente.escena_disponible(&"efrain")
	assert_eq(escena.get("id"), Metas.ESCENA_FERIA, "hablarle a Efraín abre la feria")
	var dinero := Partida.dinero
	var carino := Gente.relaciones.relacion(&"efrain").carino
	watch_signals(EventBus)
	Gente.aplicar_efectos(&"efrain", escena["pasos"][-1]["efectos"])
	assert_eq(Partida.dinero, dinero + 90, "5 huevos a 12 por 1,5")
	assert_eq(Partida.inventario.cantidad(&"huevo"), 1)
	assert_gt(Gente.relaciones.relacion(&"efrain").carino, carino)
	assert_signal_emitted_with_parameters(EventBus, "mensaje_importante", ["¡Primer puesto en la feria con huevo! +90 Dz"])
	Partida.inventario.agregar(&"huevo", 10)
	assert_eq(Metas.producto_para_feria(), &"", "una vez por feria")
	assert_eq(Metas.texto_feria(), "")


func test_la_radio_la_anuncia() -> void:
	assert_true(Metas.avisos_radio().any(func(a: String) -> bool: return a.contains("feria")))
