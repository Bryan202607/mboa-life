extends RefCounted

var definitions: Dictionary = {}
var etapes: Dictionary = {}
var terminees: Array = []


func setup(liste: Array) -> void:
	definitions.clear()
	for definition in liste:
		definitions[definition["id"]] = definition


func demarrer(id: String) -> bool:
	if not definitions.has(id) or terminees.has(id) or etapes.has(id):
		return false
	etapes[id] = 1
	return true


func est_active(id: String) -> bool:
	return etapes.has(id) and not terminees.has(id)


func avancer(id: String) -> bool:
	if not est_active(id):
		return false
	etapes[id] = int(etapes[id]) + 1
	return true


func completer(id: String) -> bool:
	if not est_active(id):
		return false
	etapes.erase(id)
	if not terminees.has(id):
		terminees.append(id)
	return true


func statut(id: String) -> String:
	if terminees.has(id):
		return "TERMINÉE"
	if etapes.has(id):
		return "ÉTAPE %d" % int(etapes[id])
	return "DISPONIBLE"


func texte_resume() -> String:
	if definitions.is_empty():
		return "Aucune quête"
	var ids: Array = definitions.keys()
	ids.sort()
	var lignes: Array = []
	for id in ids:
		var definition: Dictionary = definitions[id]
		lignes.append("%s — %s" % [definition["titre"], statut(id)])
	return "\n".join(lignes)


func exporter() -> Dictionary:
	return {
		"etapes": etapes.duplicate(true),
		"terminees": terminees.duplicate()
	}


func importer(data: Dictionary) -> void:
	etapes = data.get("etapes", {}).duplicate(true)
	terminees = data.get("terminees", []).duplicate()
