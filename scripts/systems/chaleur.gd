extends RefCounted

var points: int = 0


func ajouter(montant: int) -> void:
	points = clampi(points + montant, 0, 120)


func apaiser(montant: int) -> void:
	points = maxi(0, points - montant)


func statut() -> String:
	if points >= 100:
		return "PRISON"
	if points >= 70:
		return "CAVALE"
	if points >= 40:
		return "RECHERCHÉ"
	if points >= 15:
		return "SURVEILLÉ"
	return "CALME"
