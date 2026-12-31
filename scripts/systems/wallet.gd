extends RefCounted

var solde: int = 15000
var reseau_connecte: bool = true
var dette_boutique: int = 0


func crediter(montant: int) -> void:
	if montant > 0:
		solde += montant


func debiter(montant: int) -> bool:
	if montant < 0 or solde < montant:
		return false
	solde -= montant
	return true
