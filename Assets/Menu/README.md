# Menú principal animado

La composición base es `imagen_menu.png` y no se modifica.  El menú de
`Scenes/UI/MainMenu.tscn` dibuja esa pintura como fondo y coloca controles
reales encima de sus marcos.

## Capas

- `buttons/`: los cuatro botones comparten exactamente el mismo marco
  canónico y el mismo panel oscuro común (`*_base.png`); solo cambia el
  rótulo, recuperado de la pintura original y recoloreado a una plata común.
  Los `*_hover.png` son copias idénticas de un único brillo que sigue las
  líneas ornamentales y los rombos de los extremos; no llevan ningún fondo
  rectangular ni relleno interior, de modo que los cuatro botones se
  iluminan con la misma intensidad y se apagan igual al salir. Los botones
  JUGAR, CONTINUAR, OPCIONES y SALIR son `Button` de Godot con foco, hover,
  pulsación y clic.
- `glow_sweep.gdshader`: añade un brillo aditivo y un lento recorrido de luz
  sobre esos adornos.
- `cape_mask.png` y `flag_mask.png`: máscaras para el shader
  `menu_background.gdshader`, que ondula únicamente la capa y la bandera.
- `sword_core.png` y `sword_aura.png`: energía de la espada.  Se suman con
  mezcla aditiva y se pulsan desde `main_menu.gd`; las partículas se generan
  en tiempo de ejecución.
- `Assets/fx/smoke.png`, `dot.png` y `light.png` se reutilizan para niebla,
  motas ambientales y reflejos morados.

## Regenerar los recortes

```bash
python tools/build_menu_assets.py
```

El script lee `Assets/Menu/imagen_menu.png` y regenera los botones, las
máscaras y las capas de la espada.  Después hay que dejar que Godot reimporte
los PNG modificados (`godot --headless --path . --import`).

El panel de OPCIONES conserva los ajustes existentes de `GameState`
(volúmenes, vibración, sangre, pantalla completa) y se cierra con VOLVER o
ESC.
