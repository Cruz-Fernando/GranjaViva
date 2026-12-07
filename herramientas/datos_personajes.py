#!/usr/bin/env python3
"""Pasa las fichas de docs/personajes/ a datos que lee el juego.

Lee de cada ficha el nombre, los valores iniciales, el cumpleaños y los regalos,
y escribe granja-viva/data/personajes/personajes.json. Los horarios no se leen
de aquí: están escritos a mano en data/personajes/horarios.json.

Uso: python3 herramientas/datos_personajes.py
"""

import json
import re
import unicodedata
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FICHAS = RAIZ / "docs" / "personajes"
ITEMS = RAIZ / "granja-viva" / "data" / "items"
SALIDA = RAIZ / "granja-viva" / "data" / "personajes" / "personajes.json"

TEMPORADAS = {"Verano grande": "verano_grande", "Primeras lluvias": "primeras_lluvias",
              "Veranillo": "veranillo", "Segundas lluvias": "segundas_lluvias"}
PERDON = {"lento": 0.5, "normal": 1.0, "rápido": 2.0}
# Gustos que en el juego son otro objeto o varios: la leche viene en tres calidades.
VARIOS = {
    "leche": ["leche_corriente", "leche_buena", "leche_excelente"],
    "leche_de_calidad_excelente": ["leche_excelente"],
    "abono_o_compost": ["compost"],
}
# Objetos que crean otros chats y quizá todavía no tienen su .tres en esta rama.
OBJETOS_NUEVOS = {"platano", "cuajada", "compost"}


def id_de(texto: str) -> str:
    """'Tomate de árbol' -> 'tomate_de_arbol'."""
    sin_tildes = unicodedata.normalize("NFD", texto).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "_", sin_tildes.lower()).strip("_")


def filas(tabla_md: str) -> list:
    resultado = []
    for linea in tabla_md.splitlines():
        if linea.startswith("|") and not set(linea) <= set("|- "):
            resultado.append([c.strip() for c in linea.strip("|").split("|")])
    return resultado


def seccion(texto: str, titulo: str) -> str:
    m = re.search(rf"^## {titulo}\n(.*?)(?=^## |\Z)", texto, re.S | re.M)
    return m.group(1) if m else ""


def main() -> None:
    items = {p.stem for p in ITEMS.glob("*.tres")}
    # Nombres visibles de los objetos: "Mazorca" es maíz, "Tomate de árbol" es tomate_arbol...
    nombres = {}
    for p in ITEMS.glob("*.tres"):
        m = re.search(r'^nombre = "(.*)"$', p.read_text(), re.M)
        if m:
            nombres[id_de(m.group(1))] = p.stem
    alias = {"maiz": "maiz", "mazorca": "maiz", "tomate_de_arbol": "tomate_arbol", "lena": "lena"}

    def objeto(texto: str) -> str:
        limpio = id_de(texto.strip("* "))
        if limpio in items:
            return limpio
        if limpio in nombres:
            return nombres[limpio]
        if limpio in alias:
            return alias[limpio]
        # Singular sencillo: "huevos" -> "huevo"
        if limpio.endswith("s") and limpio[:-1] in items:
            return limpio[:-1]
        return limpio

    indice = (FICHAS / "README.md").read_text()
    tabla = filas(seccion(indice, "Personajes de GranjaViva") or indice.split("## Valores iniciales")[0])
    valores = {f[0].lower(): f for f in filas(seccion(indice, "Valores iniciales"))[1:]}

    personajes = {}
    faltan = set()
    for fila in tabla[1:]:
        m = re.match(r"\[(.+?)\]\((\w+)\.md\)", fila[0])
        if not m:
            continue
        nombre, pid = m.group(1), m.group(2)
        cumple = re.match(r"(.+?) (\d+)$", fila[4])
        corto = nombre.split()[-1].replace("Ortiz", "Camila").replace("Saldaña", "Saldaña")
        v = next((val for clave, val in valores.items() if id_de(clave) == pid or id_de(clave) in id_de(nombre)), None)
        ficha = (FICHAS / f"{pid}.md").read_text()
        regalos = filas(seccion(ficha, "Regalos"))
        gustos = {}
        if len(regalos) >= 2:
            for categoria, celda in zip(("ama", "gusta", "disgusta", "odia"), regalos[1]):
                lista = []
                for parte in re.split(r",|\by\b", re.sub(r"\(.*?\)", "", celda)):
                    if parte.strip(" *."):
                        for oid in VARIOS.get(objeto(parte), [objeto(parte)]):
                            lista.append(oid)
                            if oid not in items and oid not in OBJETOS_NUEVOS:
                                faltan.add(oid)
                gustos[categoria] = lista
        personajes[pid] = {
            "nombre": nombre,
            "romance": "♥" in fila[3],
            "cumpleanos": {"temporada": TEMPORADAS[cumple.group(1)], "dia": int(cumple.group(2))} if cumple else None,
            "carino_inicial": int(v[1]) * 10 if v else 0,
            "confianza_inicial": int(v[2]) if v else 0,
            "perdon": PERDON.get(v[3], 1.0) if v else 1.0,
            "chisme": float(v[4].replace(",", ".")) if v else 0.5,
            "celoso": float(v[5].replace(",", ".")) if v else 0.5,
            "regalos": gustos,
        }
    SALIDA.parent.mkdir(parents=True, exist_ok=True)
    SALIDA.write_text(json.dumps(personajes, ensure_ascii=False, indent=1) + "\n")
    print(f"{len(personajes)} personajes en {SALIDA.relative_to(RAIZ)}")
    print("Regalos que todavía no existen como objeto:", ", ".join(sorted(faltan)))


if __name__ == "__main__":
    main()
