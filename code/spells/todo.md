# Create spells
desc: Needs to be corresponding with previous defined spells, such as getsuga_tensho.dm, or nake.dm.

Standard formatting:
	- Follow formatting of previously designed spells
	- include a Cost define for reishi(mana) usage, though make it all 1 for now.
	- use "mob/spell_cd" to track cooldowns.
		note: 	see "core/spell.dm" for examples.
				(it might need some fixes, not sure.)
	- flag dirty stats
	- define new /aura types for spells required(list below)
	- icons are located in "./assets/icons/spell/"
	- put each spell into it's own file within ./spells/

	note: spell icons are one-directional(south), and needs a turn and translate for repositioning appearance. see "core/spell.dm" for examples

	
	spell/beam
		-> needs a trail transform/translate matrix, for scaling a trail and repositioning it's appearance.
		-> a beam projectile is 2 objects, "head" and "trail". "head" is what hits, trail follows.

		note: this game uses pixelmovement. be aware.
	
	spell/beam/hado_4_byakurai
		icon: "hado_4_byakurai_white.dmi"
		size: 32x32
		cooldown: 15s
		pierces objects.

	spell/hado_32_shakkaho
		icon: "hado_32_shakkaho.dmi"
		size: 32x32
		cooldown: 20s
		note:
			explodes on impact
			creates a ripple and smoke vfx(need an effect for smoke)
			knocks target 16 pixels backwards.

	spell/hado_33_sokatsui
		icon: "hado_33_sokatsui.dmi"
		size: 32x32
		cooldown: 45s
		note:
			copy from hado_32_shakkaho, but scale smoke up by 1.5
		applies aura to user:
			+10% "stat_reiatsu" for 15s
	
	spell/hado_63_raikouhou
		icon: "hado_63_raikouhou.dmi"
		size: 32x32
		cooldown: 45s
		note: 
			-stuns the target for 3s, making target immovable(/aura type, maybe?). Need to add the stun-effect to "movement.dm", and the effect is added/removed by aura. make the aura a general stun type, with 3s duration.
	
	spell/hado_90_kurohitsugi
		icon: "hado_90_kurohitsugi_48x64.dmi"
		size: 48x64
		cooldown: 1 minute
		range: 3*32 pixels
		note:
			- make it sure-hit on closest target.
			- make target immovable for the duration of the icon animation(i think 10 ticks).
			- apply aura to target: +20 damage taken for 10s 

	// SKIP THESE FOR NOW
	spell/bloodmist-shield
		icon: "bloodmist-shield-32x52.dmi"
		size: 32x52
		note:
			stationary, spawned in the direction of the user.
			blocks damage, destroying colliding spell projectiles.
	

