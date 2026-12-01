# Sistema de enemigos

Cinco arquetipos integrados en los tres niveles. Todos usan `scripts/enemy.gd`
y `Scenes/Enemies/Enemy.tscn`; el tipo se elige con la propiedad `enemy_type`.

| Tipo | enemy_type | Carpeta de animaciones | Escena específica |
|------|-----------:|------------------------|-------------------|
| Esqueleto | 0 | `Assets/enemies/esqueletos new/` | `Scenes/Enemies/Esqueleto.tscn` |
| Vampiro | 1 | `Assets/enemies/vampiro new/` | — (existente) |
| Zombi | 2 | `Assets/enemies/zombies new/` | — (existente) |
| Hombre Lobo | 3 | `Assets/enemies/hombres lobo new/` | `Scenes/Enemies/HombreLobo.tscn` |
| Zombi Soldado | 4 | `Assets/enemies/zombies soldados new/` | `Scenes/Enemies/ZombieSoldado.tscn` |

Cada carpeta contiene `frames.tres` con las ocho animaciones:
`idle`, `walk`, `run`, `jump`, `attack`, `hurt`, `death` y `defend`.

Los fotogramas miran a la derecha. El giro a la izquierda se resuelve en
tiempo de ejecución con `AnimatedSprite2D.flip_h`, por lo que armas y efectos
se reflejan correctamente.

Los bocetos originales se conservan en `Assets/enemigos_nuevos/`.
