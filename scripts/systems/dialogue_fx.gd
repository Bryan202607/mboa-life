extends RefCounted


static func deformer(texte: String, palier: int) -> String:
	if palier == 5:
		return "..."
	if palier < 3 or texte.is_empty():
		return texte

	var pas: int = 13
	var symbole: String = "."
	if palier == 4:
		pas = 7
		symbole = "~"
	elif palier == 6:
		pas = 17

	var resultat: String = ""
	var index: int = 0
	while index < texte.length():
		var caractere: String = texte[index]
		if caractere == "\n":
			resultat += caractere
		elif index % pas == 0:
			resultat += symbole
		elif caractere == " " and palier == 4:
			resultat += "  "
		else:
			resultat += caractere
		index += 1

	if palier == 4:
		resultat += "..."
	return resultat
