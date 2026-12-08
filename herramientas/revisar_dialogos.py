#!/usr/bin/env python3
"""Revisa los archivos de diálogo de granja-viva/data/dialogos/.

Comprueba que cada archivo siga el formato de docs/personajes/relaciones.md:
claves conocidas, ids únicos, textos que caben en la caja de diálogo y
condiciones con valores válidos.

También revisa el archivo de Diana (diana.json): sus respuestas por tema y tono,
sus despedidas, las réplicas generales y las líneas comunes.

Uso: python3 herramientas/revisar_dialogos.py [archivo.json ...]
Sin argumentos revisa todos los .json de la carpeta de diálogos y las notas de la
abuela para la libreta (data/libreta/notas_abuela.json), y al final cuenta las
charlas de cada vecino.
Sale con código 1 si encuentra errores.
"""

import json
import re
import sys
from pathlib import Path

CARPETA = Path(__file__).resolve().parent.parent / "granja-viva" / "data" / "dialogos"
MAX_LETRAS = 120
NOTAS_ABUELA = CARPETA.parent / "libreta" / "notas_abuela.json"
# Lo que cabe en una página de la libreta (docs/diseno/objetos/libreta_de_campo.md).
MAX_LETRAS_NOTA = 300
MAX_LETRAS_TITULO = 30

TIPOS = {
    "saludo", "charla", "regalo_ama", "regalo_gusta", "regalo_neutro",
    "regalo_disgusta", "regalo_odia", "cumpleanos", "favor_pide",
    "favor_gracias", "favor_vencido", "tienda", "coqueteo", "celos",
    "extrana", "resentido", "reaccion_amable", "despedida", "cierre",
    "reencuentro", "replica",
}
# De qué habla una línea: con eso Diana elige qué contestar (sim/charla_sim.gd).
TEMAS = {
    "saludo", "pregunta", "consejo", "queja", "chisme", "broma", "noticia", "triste",
    "recuerdo", "opinion", "agradece", "rechazo", "molesto", "celos", "pedido",
    "coqueteo", "carino",
}
TONOS = {"amable", "curiosa", "chistosa", "seria"}
# Claves que puede traer una línea de un vecino.
CLAVES_LINEA = {"id", "tipo", "texto", "cond", "peso", "tema", "respuestas", "replica"}
# Claves de una respuesta propia de Diana en una línea.
CLAVES_RESPUESTA = {"texto", "tono", "replica", "efectos", "sigue", "cond"}
ARCHIVO_DIANA = "diana.json"
TIPOS_MINIMOS = {
    "saludo", "charla", "regalo_ama", "regalo_gusta", "regalo_neutro",
    "regalo_disgusta", "regalo_odia", "cumpleanos",
}
ANIMOS = {"molestia", "celos", "gratitud", "extrana", "preocupada", "triste"}
ROMANCE = {"amigos", "interes", "saliendo", "novios", "casados", "ex", "libre", "con_pareja"}
TEMPORADAS = {"verano_grande", "primeras_lluvias", "veranillo", "segundas_lluvias"}
DIAS = {"lunes", "martes", "miercoles", "jueves", "viernes", "sabado", "domingo"}
CLIMAS = {"sol", "nublado", "lluvia", "tormenta"}
EFECTOS = {"carino", "confianza", "animo", "romance", "bandera", "abre_mision", "da_objeto", "reconcilia",
           "da_animal", "cantidad", "carino_a", "quita_objeto", "abre_encargo"}
# Vecinos que pueden recibir cariño con "carino_a" (los de personajes.json).
PERSONAJES = Path(__file__).resolve().parent.parent / "granja-viva" / "data" / "personajes" / "personajes.json"
# Objetos que puede pedir "tiene_objeto" o quitar "quita_objeto".
ITEMS = Path(__file__).resolve().parent.parent / "granja-viva" / "data" / "items"
# Encargos que puede abrir "abre_encargo" (uno por .tres, el id es el nombre del archivo).
ENCARGOS = Path(__file__).resolve().parent.parent / "granja-viva" / "data" / "encargos" / "pedidos"
# Especies que pueden llegar con "da_animal" (EventBus.animal_llega).
ESPECIES = {"gallina", "vaca"}
MARCAS = {"diana", "regalo"}
# En las frases de Diana va también {trato}: cómo le dice a ese vecino.
MARCAS_DIANA = {"trato"}
ID_VALIDO = re.compile(r"^[a-z0-9_]+$")


def _es_entero(valor) -> bool:
    return isinstance(valor, int) and not isinstance(valor, bool)


def revisar_cond(cond, donde: str, errores: list) -> None:
    if not isinstance(cond, dict):
        errores.append(f"{donde}: 'cond' debe ser un objeto")
        return
    for clave, valor in cond.items():
        if clave in ("corazones_min", "corazones_max"):
            if not _es_entero(valor) or not -3 <= valor <= 10:
                errores.append(f"{donde}: {clave} debe ser un entero de -3 a 10")
        elif clave in ("confianza_min", "confianza_max"):
            if not _es_entero(valor) or not 0 <= valor <= 100:
                errores.append(f"{donde}: {clave} debe ser un entero de 0 a 100")
        elif clave == "animo":
            if valor not in ANIMOS:
                errores.append(f"{donde}: ánimo desconocido '{valor}'")
        elif clave == "romance":
            if valor not in ROMANCE:
                errores.append(f"{donde}: estado de romance desconocido '{valor}'")
        elif clave == "temporada":
            if valor not in TEMPORADAS:
                errores.append(f"{donde}: temporada desconocida '{valor}'")
        elif clave == "dia_semana":
            if valor not in DIAS:
                errores.append(f"{donde}: día desconocido '{valor}' (minúscula y sin tilde)")
        elif clave in ("clima", "clima_manana"):
            if valor not in CLIMAS:
                errores.append(f"{donde}: clima desconocido '{valor}'")
        elif clave == "hora":
            if (not isinstance(valor, list) or len(valor) != 2
                    or not all(_es_entero(h) and 0 <= h <= 24 for h in valor)
                    or valor[0] >= valor[1]):
                errores.append(f"{donde}: hora debe ser [desde, hasta] entre 0 y 24")
        elif clave == "tono":
            if valor not in TONOS:
                errores.append(f"{donde}: tono desconocido '{valor}'")
        elif clave == "tema":
            if valor not in TEMAS:
                errores.append(f"{donde}: tema desconocido '{valor}'")
        elif clave in ("lugar", "bandera", "sin_bandera"):
            if not isinstance(valor, str) or not ID_VALIDO.match(valor):
                errores.append(f"{donde}: {clave} debe ser un id en minúscula")
        elif clave in ("energia_max", "vida_max"):
            if isinstance(valor, bool) or not isinstance(valor, (int, float)) or not 0 <= valor <= 1:
                errores.append(f"{donde}: {clave} debe ser un número de 0 a 1 (la fracción que le queda a Diana)")
        elif clave == "cumpleanos":
            if not isinstance(valor, bool):
                errores.append(f"{donde}: cumpleanos debe ser true o false")
        elif clave == "tiene_objeto":
            revisar_objeto(valor, clave, donde, errores)
        elif clave == "cantidad":
            if "tiene_objeto" not in cond:
                errores.append(f"{donde}: en 'cond', 'cantidad' va junto a 'tiene_objeto'")
            elif not _es_entero(valor) or valor < 1:
                errores.append(f"{donde}: cantidad debe ser un entero de 1 en adelante")
        else:
            errores.append(f"{donde}: condición desconocida '{clave}'")
    for rango in ("corazones", "confianza"):
        minimo, maximo = cond.get(f"{rango}_min"), cond.get(f"{rango}_max")
        if _es_entero(minimo) and _es_entero(maximo) and minimo > maximo:
            errores.append(f"{donde}: {rango}_min es mayor que {rango}_max")


def revisar_objeto(valor, clave: str, donde: str, errores: list) -> None:
    """tiene_objeto y quita_objeto: el id de un objeto que exista en data/items/."""
    if not isinstance(valor, str) or not ID_VALIDO.match(valor):
        errores.append(f"{donde}: {clave} debe ser el id de un objeto de data/items/")
    elif not (ITEMS / f"{valor}.tres").exists():
        errores.append(f"{donde}: {clave} '{valor}' no existe en data/items/")


def revisar_texto(texto, donde: str, errores: list, marcas: set = MARCAS) -> None:
    if not isinstance(texto, str) or not texto.strip():
        errores.append(f"{donde}: falta el texto")
        return
    for marca in re.findall(r"\{(\w+)\}", texto):
        if marca not in marcas:
            errores.append(f"{donde}: marca desconocida {{{marca}}}")
    if len(texto) > MAX_LETRAS:
        errores.append(f"{donde}: el texto tiene {len(texto)} letras (máximo {MAX_LETRAS})")


def revisar_efectos(efectos, donde: str, errores: list) -> None:
    if not isinstance(efectos, dict):
        errores.append(f"{donde}: 'efectos' debe ser un objeto")
        return
    for clave, valor in efectos.items():
        if clave not in EFECTOS:
            errores.append(f"{donde}: efecto desconocido '{clave}'")
        elif clave in ("carino", "confianza") and not _es_entero(valor):
            errores.append(f"{donde}: {clave} debe ser un entero")
        elif clave == "animo":
            if not isinstance(valor, dict) or not all(
                    a in ANIMOS and _es_entero(n) and 0 <= n <= 3 for a, n in valor.items()):
                errores.append(f"{donde}: animo debe ser como {{\"molestia\": 1}} (de 0 a 3)")
        elif clave == "romance" and valor not in ROMANCE:
            errores.append(f"{donde}: estado de romance desconocido '{valor}'")
        elif clave == "reconcilia" and valor is not True:
            errores.append(f"{donde}: reconcilia solo puede ser true")
        elif clave == "da_animal":
            revisar_animal(valor, donde, errores)
        elif clave == "da_objeto" and (not isinstance(valor, str) or not ID_VALIDO.match(valor)):
            errores.append(f"{donde}: da_objeto debe ser el id de un objeto de data/items/")
        elif clave == "quita_objeto":
            revisar_objeto(valor, clave, donde, errores)
            if "da_objeto" in efectos:
                errores.append(f"{donde}: da_objeto y quita_objeto van en pasos distintos (comparten 'cantidad')")
        elif clave == "cantidad":
            if "da_objeto" not in efectos and "quita_objeto" not in efectos:
                errores.append(f"{donde}: 'cantidad' va junto a 'da_objeto' o 'quita_objeto'")
            elif not _es_entero(valor) or valor < 1:
                errores.append(f"{donde}: cantidad debe ser un entero de 1 en adelante")
        elif clave == "carino_a":
            revisar_carino_a(valor, donde, errores)
        elif clave == "abre_encargo":
            if not isinstance(valor, str) or not ID_VALIDO.match(valor):
                errores.append(f"{donde}: abre_encargo debe ser el id de un encargo de data/encargos/pedidos/")
            elif not (ENCARGOS / f"{valor}.tres").exists():
                errores.append(f"{donde}: abre_encargo '{valor}' no existe en data/encargos/pedidos/")


def _vecinos() -> set:
    try:
        return set(json.loads(PERSONAJES.read_text(encoding="utf-8")))
    except (OSError, ValueError):
        return set()


def revisar_carino_a(valor, donde: str, errores: list) -> None:
    """carino_a: cariño para otros vecinos, como {"rosalba": 3, "efrain": -2}."""
    if not isinstance(valor, dict) or not valor:
        errores.append(f"{donde}: carino_a debe ser como {{\"rosalba\": 3}}")
        return
    vecinos = _vecinos()
    for vecino, puntos in valor.items():
        if vecinos and vecino not in vecinos:
            errores.append(f"{donde}: carino_a nombra a '{vecino}', que no está en personajes.json")
        if not _es_entero(puntos):
            errores.append(f"{donde}: el cariño para '{vecino}' debe ser un entero")


def revisar_animal(valor, donde: str, errores: list) -> None:
    """da_animal: {"especie": "vaca", "raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7}."""
    if not isinstance(valor, dict):
        errores.append(f"{donde}: da_animal debe ser un objeto")
        return
    if valor.get("especie") not in ESPECIES:
        errores.append(f"{donde}: da_animal necesita 'especie' ({', '.join(sorted(ESPECIES))})")
    if "raza" in valor and (not isinstance(valor["raza"], str) or not ID_VALIDO.match(valor["raza"])):
        errores.append(f"{donde}: la raza de da_animal debe ser un id de data/breeds/")
    if "nombre" in valor and (not isinstance(valor["nombre"], str) or not valor["nombre"].strip()):
        errores.append(f"{donde}: el nombre de da_animal debe ser un texto")
    for numero in ("dias_prenez", "edad_dias"):
        if numero in valor and (not _es_entero(valor[numero]) or valor[numero] < 0):
            errores.append(f"{donde}: {numero} de da_animal debe ser un entero de 0 en adelante")
    for clave in valor:
        if clave not in ("especie", "raza", "nombre", "dias_prenez", "edad_dias"):
            errores.append(f"{donde}: dato desconocido en da_animal '{clave}'")


# Tipos de línea después de los cuales Diana elige una respuesta.
TIPOS_CON_RESPUESTA = {
    "saludo", "charla", "regalo_ama", "regalo_gusta", "regalo_neutro", "regalo_disgusta",
    "regalo_odia", "cumpleanos",
}


def revisar_linea(linea, donde: str, errores: list, ids_escenas: set) -> None:
    """Una línea de un vecino (o común): claves, tipo, texto, tema, respuestas y réplica."""
    for clave in linea:
        if clave not in CLAVES_LINEA:
            errores.append(f"{donde}: clave desconocida '{clave}'")
    tipo = linea.get("tipo")
    if tipo not in TIPOS:
        errores.append(f"{donde}: tipo desconocido '{tipo}'")
    revisar_texto(linea.get("texto"), donde, errores)
    if "cond" in linea:
        revisar_cond(linea["cond"], donde, errores)
    peso = linea.get("peso", 1)
    if not isinstance(peso, (int, float)) or isinstance(peso, bool) or peso <= 0:
        errores.append(f"{donde}: peso debe ser un número mayor que 0")
    if "tema" in linea and linea["tema"] not in TEMAS:
        errores.append(f"{donde}: tema desconocido '{linea['tema']}' ({', '.join(sorted(TEMAS))})")
    if tipo == "replica":
        cond = linea.get("cond", {})
        if not isinstance(cond, dict) or not ("tono" in cond or "tema" in cond):
            errores.append(f"{donde}: una línea 'replica' necesita 'tono' o 'tema' en 'cond'")
    if "replica" in linea:
        revisar_replica(linea["replica"], donde, errores)
    if "respuestas" in linea:
        revisar_respuestas(linea["respuestas"], donde, errores, ids_escenas)


def revisar_replica(replica, donde: str, errores: list) -> None:
    """Lo que contesta el vecino: un texto o una lista de textos."""
    textos = replica if isinstance(replica, list) else [replica]
    if not textos:
        errores.append(f"{donde}: 'replica' vacía")
    for texto in textos:
        revisar_texto(texto, f"{donde} (réplica)", errores)


def revisar_respuestas(respuestas, donde: str, errores: list, ids_escenas: set) -> None:
    """Las respuestas propias de Diana a una línea: de 2 a 3, con tonos distintos."""
    if not isinstance(respuestas, list) or not 1 <= len(respuestas) <= 3:
        errores.append(f"{donde}: 'respuestas' debe ser una lista de 1 a 3 respuestas")
        return
    tonos = []
    for n, respuesta in enumerate(respuestas, 1):
        donde_r = f"{donde} respuesta {n}"
        if not isinstance(respuesta, dict):
            errores.append(f"{donde_r}: debe ser un objeto con 'texto' y 'tono'")
            continue
        for clave in respuesta:
            if clave not in CLAVES_RESPUESTA:
                errores.append(f"{donde_r}: clave desconocida '{clave}'")
        revisar_texto(respuesta.get("texto"), donde_r, errores)
        tono = respuesta.get("tono")
        if tono not in TONOS:
            errores.append(f"{donde_r}: falta 'tono' ({', '.join(sorted(TONOS))})")
        if "cond" not in respuesta:
            tonos.append(tono)  # con cond puede repetir tono: salen en momentos distintos
        if "replica" in respuesta:
            revisar_replica(respuesta["replica"], donde_r, errores)
        if "efectos" in respuesta:
            revisar_efectos(respuesta["efectos"], donde_r, errores)
        if "cond" in respuesta:
            revisar_cond(respuesta["cond"], donde_r, errores)
        sigue = respuesta.get("sigue")
        if sigue is not None and sigue not in ids_escenas:
            errores.append(f"{donde_r}: 'sigue' apunta a una escena que no existe: '{sigue}'")
    if len(set(tonos)) < len(tonos):
        errores.append(f"{donde}: las respuestas de Diana deben tener tonos distintos (salvo las que traen 'cond')")


def revisar_frases(lista, donde: str, errores: list, claves: set) -> None:
    """Frases del archivo de Diana: texto o {"texto", "cond", ...}."""
    if not isinstance(lista, list) or not lista:
        errores.append(f"{donde}: debe ser una lista con al menos una frase")
        return
    for frase in lista:
        if isinstance(frase, str):
            revisar_texto(frase, donde, errores, MARCAS | MARCAS_DIANA)
            continue
        if not isinstance(frase, dict):
            errores.append(f"{donde}: cada frase es un texto o un objeto con 'texto'")
            continue
        for clave in frase:
            if clave not in claves:
                errores.append(f"{donde}: clave desconocida '{clave}'")
        revisar_texto(frase.get("texto"), donde, errores, MARCAS | MARCAS_DIANA)
        if "cond" in frase:
            revisar_cond(frase["cond"], donde, errores)
        if "replica" in frase:
            revisar_replica(frase["replica"], donde, errores)


def revisar_diana(ruta: Path) -> tuple[list, list]:
    """El archivo de Diana: tratos, respuestas por tema y tono, despedidas, réplicas y comunes."""
    try:
        datos = json.loads(ruta.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        return [f"{ruta.name}: JSON inválido en la línea {e.lineno}: {e.msg}"], []
    errores, avisos = [], []
    if datos.get("personaje") != "diana":
        errores.append(f"{ruta.name}: 'personaje' debe ser 'diana'")
    for clave in datos:
        if clave not in ("personaje", "tratos", "respuestas", "despedidas", "replicas", "comunes"):
            errores.append(f"{ruta.name}: clave desconocida '{clave}'")
    vecinos = _vecinos()
    tratos = datos.get("tratos", {})
    for vecino in vecinos - set(tratos):
        avisos.append(f"{ruta.name}: falta el trato de '{vecino}'")
    for vecino, trato in tratos.items():
        if vecinos and vecino not in vecinos:
            errores.append(f"{ruta.name}: trato de '{vecino}', que no está en personajes.json")
        if not isinstance(trato, str) or not trato.strip():
            errores.append(f"{ruta.name}: el trato de '{vecino}' debe ser un texto")
    for seccion in ("respuestas", "replicas"):
        grupo = datos.get(seccion, {})
        if not isinstance(grupo, dict) or "_" not in grupo:
            errores.append(f"{ruta.name}: '{seccion}' necesita el tema general '_'")
            continue
        for tema, por_tono in grupo.items():
            donde = f"{ruta.name} {seccion} {tema}"
            if tema != "_" and tema not in TEMAS:
                errores.append(f"{donde}: tema desconocido")
            if not isinstance(por_tono, dict):
                errores.append(f"{donde}: debe ser un objeto tono -> frases")
                continue
            for tono, frases in por_tono.items():
                if tono not in TONOS:
                    errores.append(f"{donde}: tono desconocido '{tono}'")
                claves = {"texto", "cond", "peso", "replica"} if seccion == "respuestas" else {"texto", "cond", "peso"}
                revisar_frases(frases, f"{donde} {tono}", errores, claves)
        if seccion == "respuestas":
            for tema in TEMAS - set(grupo):
                avisos.append(f"{ruta.name}: el tema '{tema}' no tiene respuestas de Diana (usa las generales)")
            for tema, por_tono in grupo.items():
                if isinstance(por_tono, dict) and "amable" not in por_tono:
                    errores.append(f"{ruta.name} respuestas {tema}: falta el tono 'amable' (es la primera opción)")
                if isinstance(por_tono, dict) and not set(por_tono) - {"amable"}:
                    errores.append(f"{ruta.name} respuestas {tema}: necesita otro tono además de 'amable'")
    revisar_frases(datos.get("despedidas"), f"{ruta.name} despedidas", errores, {"texto", "cond", "peso"})
    ids = set()
    for i, linea in enumerate(datos.get("comunes", [])):
        donde = f"{ruta.name} común {linea.get('id', i)}"
        id_ = linea.get("id")
        if not isinstance(id_, str) or not id_.startswith("comun_") or not ID_VALIDO.match(id_):
            errores.append(f"{donde}: el id debe ir en minúscula y empezar por 'comun_'")
        elif id_ in ids:
            errores.append(f"{donde}: id repetido '{id_}'")
        ids.add(id_)
        revisar_linea(linea, donde, errores, set())
        if "respuestas" in linea or "replica" in linea:
            errores.append(f"{donde}: las líneas comunes no traen respuestas ni réplica")
    return errores, avisos


def revisar_archivo(ruta: Path) -> tuple[list, list]:
    if ruta.name == ARCHIVO_DIANA:
        return revisar_diana(ruta)
    errores, avisos = [], []
    try:
        datos = json.loads(ruta.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        return [f"{ruta.name}: JSON inválido en la línea {e.lineno}: {e.msg}"], []

    personaje = datos.get("personaje")
    if personaje != ruta.stem:
        errores.append(f"{ruta.name}: 'personaje' debe ser '{ruta.stem}', no '{personaje}'")
    for clave in datos:
        if clave not in ("personaje", "lineas", "escenas"):
            errores.append(f"{ruta.name}: clave desconocida '{clave}'")

    ids = set()

    def registrar_id(id_, donde):
        if not isinstance(id_, str) or not ID_VALIDO.match(id_):
            errores.append(f"{donde}: id inválido '{id_}'")
            return
        if not id_.startswith(f"{ruta.stem}_"):
            errores.append(f"{donde}: el id '{id_}' debe empezar por '{ruta.stem}_'")
        if id_ in ids:
            errores.append(f"{donde}: id repetido '{id_}'")
        ids.add(id_)

    tipos_vistos = set()
    charlas = 0
    ids_escenas = {e.get("id") for e in datos.get("escenas", [])}
    for i, linea in enumerate(datos.get("lineas", [])):
        donde = f"{ruta.name} línea {linea.get('id', i)}"
        registrar_id(linea.get("id"), donde)
        tipo = linea.get("tipo")
        tipos_vistos.add(tipo)
        revisar_linea(linea, donde, errores, ids_escenas)
        if tipo == "charla":
            charlas += 1
        if tipo in TIPOS_CON_RESPUESTA:
            if "tema" not in linea:
                errores.append(f"{donde}: falta 'tema' (Diana necesita saber de qué le hablan para contestar)")
            elif linea["tema"] == "pregunta" and "respuestas" not in linea:
                errores.append(f"{donde}: tema 'pregunta' sin respuestas propias de Diana (el banco no sabe qué contestar)")

    faltan = TIPOS_MINIMOS - tipos_vistos
    if faltan:
        avisos.append(f"{ruta.name}: faltan líneas de tipo {', '.join(sorted(faltan))}")

    escenas = datos.get("escenas", [])
    for escena in escenas:
        donde = f"{ruta.name} escena {escena.get('id')}"
        registrar_id(escena.get("id"), donde)
        if "cond" in escena:
            revisar_cond(escena["cond"], donde, errores)
        pasos = escena.get("pasos")
        if not isinstance(pasos, list) or not pasos:
            errores.append(f"{donde}: necesita al menos un paso")
            continue
        for n, paso in enumerate(pasos, 1):
            donde_paso = f"{donde} paso {n}"
            if "opciones" in paso:
                if n != len(pasos):
                    errores.append(f"{donde_paso}: las opciones deben ser el último paso")
                for opcion in paso["opciones"]:
                    revisar_texto(opcion.get("texto"), donde_paso, errores)
                    if "efectos" in opcion:
                        revisar_efectos(opcion["efectos"], donde_paso, errores)
                    sigue = opcion.get("sigue")
                    if sigue is not None and sigue not in ids_escenas:
                        errores.append(f"{donde_paso}: 'sigue' apunta a una escena que no existe: '{sigue}'")
            else:
                habla = paso.get("habla")
                if not isinstance(habla, str) or not ID_VALIDO.match(habla):
                    errores.append(f"{donde_paso}: falta 'habla' con el id de quien habla")
                revisar_texto(paso.get("texto"), donde_paso, errores)
                if "efectos" in paso:
                    revisar_efectos(paso["efectos"], donde_paso, errores)
    return errores, avisos


def revisar_notas(ruta: Path) -> list:
    """Notas de la abuela: {"notas": [{"id", "titulo", "texto", "requiere_bandera"}]}."""
    try:
        datos = json.loads(ruta.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        return [f"{ruta.name}: JSON inválido en la línea {e.lineno}: {e.msg}"]
    errores, ids = [], set()
    notas = datos.get("notas")
    if not isinstance(notas, list) or not notas:
        return [f"{ruta.name}: falta la lista 'notas'"]
    for i, nota in enumerate(notas):
        donde = f"{ruta.name} nota {nota.get('id', i)}"
        for clave in nota:
            if clave not in ("id", "titulo", "texto", "requiere_bandera"):
                errores.append(f"{donde}: clave desconocida '{clave}'")
        id_ = nota.get("id")
        if not isinstance(id_, str) or not ID_VALIDO.match(id_) or not id_.startswith("nota_"):
            errores.append(f"{donde}: el id debe ser minúscula y empezar por 'nota_'")
        elif id_ in ids:
            errores.append(f"{donde}: id repetido '{id_}'")
        ids.add(id_)
        titulo, texto = nota.get("titulo"), nota.get("texto")
        if not isinstance(titulo, str) or not titulo.strip() or len(titulo) > MAX_LETRAS_TITULO:
            errores.append(f"{donde}: el título debe tener de 1 a {MAX_LETRAS_TITULO} letras")
        if not isinstance(texto, str) or not texto.strip():
            errores.append(f"{donde}: falta el texto")
        elif len(texto) > MAX_LETRAS_NOTA:
            errores.append(f"{donde}: el texto tiene {len(texto)} letras (máximo {MAX_LETRAS_NOTA})")
        bandera = nota.get("requiere_bandera", "")
        if not isinstance(bandera, str) or (bandera and not ID_VALIDO.match(bandera)):
            errores.append(f"{donde}: requiere_bandera debe ser un id en minúscula o vacío")
    return errores


def main(argumentos: list) -> int:
    rutas = [Path(a) for a in argumentos] or sorted(CARPETA.glob("*.json"))
    if not rutas:
        print(f"No hay archivos de diálogo en {CARPETA}")
        return 1
    total_errores = 0
    for ruta in rutas:
        errores, avisos = revisar_archivo(ruta)
        for aviso in avisos:
            print(f"AVISO  {aviso}")
        for error in errores:
            print(f"ERROR  {error}")
        total_errores += len(errores)
        if not errores:
            datos = json.loads(ruta.read_text(encoding="utf-8"))
            if ruta.name == ARCHIVO_DIANA:
                frases = sum(len(f) for por_tono in datos.get("respuestas", {}).values() for f in por_tono.values())
                print(f"OK     {ruta.name}: {frases} respuestas, {len(datos.get('despedidas', []))} despedidas, "
                      f"{len(datos.get('comunes', []))} líneas comunes")
                continue
            lineas = datos.get("lineas", [])
            charlas = sum(1 for l in lineas if l.get("tipo") == "charla")
            con_respuestas = sum(1 for l in lineas if "respuestas" in l)
            print(f"OK     {ruta.name}: {len(lineas)} líneas ({charlas} charlas, {con_respuestas} con respuestas), "
                  f"{len(datos.get('escenas', []))} escenas")
    if not argumentos and NOTAS_ABUELA.exists():
        errores = revisar_notas(NOTAS_ABUELA)
        for error in errores:
            print(f"ERROR  {error}")
        total_errores += len(errores)
        if not errores:
            print(f"OK     {NOTAS_ABUELA.name}: "
                  f"{len(json.loads(NOTAS_ABUELA.read_text(encoding='utf-8'))['notas'])} notas")
    return 1 if total_errores else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
