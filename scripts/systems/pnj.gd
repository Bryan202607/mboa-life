extends RefCounted


static func salutation(pnj: Dictionary, heure: int, solde: int, palier_alcool: int, tenue: String) -> String:
	var texte: String = str(pnj.get("salut", ""))
	if heure >= 22 or heure < 6:
		texte = "Bonne nuit. " + texte
	elif heure < 12:
		texte = "Bonjour. " + texte
	if tenue == "chic":
		texte += " Ton allure change tout."
	if solde >= 50000:
		texte += " On voit que tu as du lourd."
	elif solde < 5000:
		texte += " Avec peu d’argent, il faut faire attention."
	if palier_alcool >= 2:
		texte += "\nSecret bavard : " + str(pnj.get("secret", ""))
	return texte
