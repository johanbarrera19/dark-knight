extends RefCounted
## Perfil original de la espada de Rael.

const WEAPONS := [
	{
		"name": "ESPADA",
		"icon": "res://Assets/ui/weapon_espada_new.png",
		"desc": "Equilibrada",
		"damage": 22.0,
		"windup": 5.0 / 60.0,
		"active": 4.0 / 60.0,
		"recovery": 5.0 / 60.0,
		"reach": 72.0,
		"attack_height": 58.0,
		"knockback": 230.0,
		"move_mult": 1.0,
		"run_mult": 1.0,
		"combo_window": 0.32,
		"charged_damage": 44.0,
		"charged_reach": 104.0,
		"charged_height": 72.0,
		"charged_knockback": 360.0,
		"charged_windup": 0.20,
		"charged_active": 0.16,
		"charged_recovery": 0.26,
		"color": Color(0.72, 0.55, 1.0),
		"slash_scale": 1.05,
		"ranged": false,
		"sequence": [
			[1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
			[0.80, 1.0, 0.80, 1.10, 1.00, 1.08],
			[1.20, 1.25, 1.40, 1.38, 1.08, 1.12],
		],
	},
]
