extends RefCounted

var niveau: int = 20


func ajouter(montant: int) -> void:
	niveau = clampi(niveau + montant, 0, 120)


func reduire(montant: int) -> void:
	niveau = maxi(0, niveau - montant)


func statut() -> String:
	if niveau >= 100:
		return "BURN_OUT"
	if niveau >= 70:
		return "ÉPUISÉ"
	if niveau >= 40:
		return "FATIGUÉ"
	return "OK"
