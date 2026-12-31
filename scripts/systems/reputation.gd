extends RefCounted

var quartier: int = 0
var famille: int = 0
var police: int = 0


func ajuster(axe: String, montant: int) -> void:
	match axe:
		"quartier":
			quartier += montant
		"famille":
			famille += montant
		"police":
			police += montant


func titre() -> String:
	var total: int = quartier + famille + police
	if total >= 50:
		return "NOTABLE"
	if total >= 20:
		return "RESPECTÉ"
	if total >= 0:
		return "CONNU"
	return "MAL VU"
