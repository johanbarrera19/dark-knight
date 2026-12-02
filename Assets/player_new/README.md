# Combate de Rael

Rael equipa siempre su espada. Los sprites se cargan desde
`Assets/player_new/espada/frames.tres`.

| Entrada | Acción |
| --- | --- |
| J | Corte horizontal, corte ascendente y corte descendente |
| K | Guardia a dos manos con reacción al impacto |
| L | Ataque cargado |
| Z | Corte espectral |
| B | Estallido abismal |
| N | Tormenta de sombras |

El atlas activo `renewal.png` se obtiene de `Assets/NUEVO_PROTA/NUEVO.png` y
de las hojas `rael_walk.png`, `rael_run.png` y `rael_charge.png` de esa misma carpeta. Para regenerarlo, ejecuta
`python tools/build_rael_renewal.py` con Pillow instalado.

Las hojas complementarias aportan 12 poses de caminata, 16 de carrera y
9 de recarga. La postura baja, el aterrizaje, la recepción de daño y la
recuperación del ataque básico usan los trazos de la hoja original `NUEVO.png`. Las regiones comparten un lienzo lógico y un pivote de apoyo.
El recorte usa máscaras individuales donde las estelas cruzaban los límites
entre celdas. La caminata y
la carrera avanzan por la distancia real recorrida durante la física.

Los poderes conservan sus ventanas de impacto y los nombres del catálogo del juego.
