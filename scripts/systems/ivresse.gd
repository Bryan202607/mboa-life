extends RefCounted

var alcool: float = 0.0
var gueule_bois: float = 0.0
var ko_active: bool = false
var memoire_perdue: bool = false


func consommer(quantite: float, frelate: bool = false) -> void:
	alcool = clampf(alcool + quantite + (10.0 if frelate else 0.0), 0.0, 120.0)
	if alcool >= 80.0:
		ko_active = true


func avancer_temps(minutes: int) -> void:
	if not ko_active:
		alcool = maxf(0.0, alcool - float(minutes) * 0.08)
	gueule_bois = maxf(0.0, gueule_bois - float(minutes) * 0.03)


func est_ko() -> bool:
	return ko_active


func palier() -> int:
	if ko_active:
		return 5
	if alcool >= 60.0:
		return 4
	if alcool >= 40.0:
		return 3
	if alcool >= 20.0:
		return 2
	if alcool > 0.0:
		return 1
	if gueule_bois > 0.0:
		return 6
	return 0


func palier_nom() -> String:
	match palier():
		1:
			return "JOYEUX"
		2:
			return "BAVARD"
		3:
			return "ARROGANT"
		4:
			return "TITUBANT"
		5:
			return "KO"
		6:
			return "GUEULE DE BOIS"
		_:
			return "SOBRE"


func reveiller() -> void:
	ko_active = false
	alcool = 20.0
	gueule_bois = 40.0
	memoire_perdue = true


func intensite_visuelle() -> float:
	if ko_active:
		return 0.9
	return clampf((alcool - 20.0) / 100.0, 0.0, 0.75)
