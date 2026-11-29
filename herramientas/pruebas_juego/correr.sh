#!/usr/bin/env bash
# Corre las pruebas que juegan solas (Diana camina, ara, habla, cruza puertas...).
# Cada prueba se copia un momento dentro del proyecto, se corre sin ventana y se borra.
#
# Uso, desde la raíz del repo:
#   bash herramientas/pruebas_juego/correr.sh            # todas
#   bash herramientas/pruebas_juego/correr.sh prueba_gente
set -u
AQUI="$(cd "$(dirname "$0")" && pwd)"
PROYECTO="$AQUI/../../granja-viva"
cd "$PROYECTO" || exit 1
godot --headless --path . --import >/dev/null 2>&1
pruebas=("$@")
[ ${#pruebas[@]} -eq 0 ] && pruebas=($(cd "$AQUI" && ls *.gd | sed 's/\.gd$//'))
fallas=0
for p in "${pruebas[@]}"; do
  cp "$AQUI/$p.gd" "_$p.gd"
  printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_%s.gd" id="1"]\n\n[node name="Prueba" type="Node"]\nscript = ExtResource("1")\n' "$p" > "_$p.tscn"
  resultado=$(timeout 240 godot --headless --path . "res://_$p.tscn" 2>&1 | grep -E 'FALLA|RESULTADO|OK   el maíz|SCRIPT ERROR')
  rm -f "_$p.gd" "_$p.gd.uid" "_$p.tscn"
  echo "== $p"
  echo "$resultado"
  echo "$resultado" | grep -qE 'FALLA|SCRIPT ERROR' && fallas=$((fallas + 1))
done
echo
[ $fallas -eq 0 ] && echo "Todas las pruebas del juego pasaron" || echo "$fallas pruebas con fallas"
exit $fallas
