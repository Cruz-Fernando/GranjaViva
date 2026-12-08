#!/usr/bin/env python3
"""Revisa los archivos de diálogo de granja-viva/data/dialogos/.

Comprueba que cada archivo siga el formato de docs/personajes/relaciones.md:
claves conocidas, ids únicos, textos que caben en la caja de diálogo y
condiciones con valores válidos.

Uso: python3 herramientas/revisar_dialogos.py [archivo.json ...]
Sin argumentos revisa todos los .json de la carpeta de diálogos y las notas de la
abuela para la libreta (data/libreta/notas_abuela.json).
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
}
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
        elif clave in ("lugar", "bandera", "sin_bandera"):
            if not isinstance(valor, str) or not ID_VALIDO.match(valor):
                errores.append(f"{donde}: {clave} debe ser un id en minúscula")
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


def revisar_texto(texto, donde: str, errores: list) -> None:
    if not isinstance(texto, str) or not texto.strip():
        errores.append(f"{donde}: falta el texto")
        return
    for marca in re.findall(r"\{(\w+)\}", texto):
        if marca not in MARCAS:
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


def revisar_archivo(ruta: Path) -> tuple[list, list]:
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
    for i, linea in enumerate(datos.get("lineas", [])):
        donde = f"{ruta.name} línea {linea.get('id', i)}"
        registrar_id(linea.get("id"), donde)
        for clave in linea:
            if clave not in ("id", "tipo", "texto", "cond", "peso"):
                errores.append(f"{donde}: clave desconocida '{clave}'")
        tipo = linea.get("tipo")
        if tipo not in TIPOS:
            errores.append(f"{donde}: tipo desconocido '{tipo}'")
        tipos_vistos.add(tipo)
        revisar_texto(linea.get("texto"), donde, errores)
        if "cond" in linea:
            revisar_cond(linea["cond"], donde, errores)
        peso = linea.get("peso", 1)
        if not isinstance(peso, (int, float)) or isinstance(peso, bool) or peso <= 0:
            errores.append(f"{donde}: peso debe ser un número mayor que 0")

    faltan = TIPOS_MINIMOS - tipos_vistos
    if faltan:
        avisos.append(f"{ruta.name}: faltan líneas de tipo {', '.join(sorted(faltan))}")

    escenas = datos.get("escenas", [])
    ids_escenas = {e.get("id") for e in escenas}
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
            print(f"OK     {ruta.name}: {len(datos.get('lineas', []))} líneas, "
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
