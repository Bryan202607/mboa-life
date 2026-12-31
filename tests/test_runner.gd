extends SceneTree

const GameStateScript = preload("res://scripts/systems/game_state.gd")
const DialogueFxScript = preload("res://scripts/systems/dialogue_fx.gd")
const PnjScript = preload("res://scripts/systems/pnj.gd")

var echecs: int = 0


func _init() -> void:
	call_deferred("_executer")


func _executer() -> void:
	_test_ivresse()
	_test_intensite_visuelle()
	_test_dialogue_fx()
	_test_wallet()
	_test_mobile_money()
	_test_tontine_et_credit()
	_test_radio()
	_test_reunion_famille()
	_test_papiers_et_transport()
	_test_foi_et_marabout()
	_test_ceremonies_et_coiffure()
	_test_voie_grise()
	_test_plage()
	_test_pnj_et_tenue()
	_test_funerailles()
	_test_marche_nuit()
	_test_contenu_final()
	_test_chaleur_et_stress()
	_test_temps()
	_test_quetes()
	_test_sauvegarde()
	if echecs == 0:
		print("TOUS_LES_TESTS_PASSENT")
		quit(0)
	else:
		push_error("%d test(s) en échec" % echecs)
		quit(1)


func _verifier(condition: bool, nom: String) -> void:
	if condition:
		print("OK — " + nom)
	else:
		echecs += 1
		push_error("ÉCHEC — " + nom)


func _test_ivresse() -> void:
	var state = GameStateScript.new()
	state.ivresse.consommer(85.0)
	_verifier(state.ivresse.est_ko(), "KO à 85 points d’alcool")
	_verifier(state.ivresse.palier() == 5, "Palier KO")
	state.ivresse.reveiller()
	_verifier(not state.ivresse.est_ko() and state.ivresse.gueule_bois > 0.0, "Réveil avec gueule de bois")


func _test_intensite_visuelle() -> void:
	var state = GameStateScript.new()
	_verifier(is_equal_approx(state.ivresse.intensite_visuelle(), 0.0), "Intensité visuelle nulle quand sobre")
	state.ivresse.alcool = 70.0
	_verifier(state.ivresse.intensite_visuelle() > 0.0, "Intensité visuelle positive à 70 points d’alcool")
	state.ivresse.ko_active = true
	_verifier(is_equal_approx(state.ivresse.intensite_visuelle(), 0.9), "Intensité visuelle maximale au KO")


func _test_dialogue_fx() -> void:
	var texte: String = "Bonjour, comment vas-tu ?"
	_verifier(DialogueFxScript.deformer(texte, 2) == texte, "Dialogue intact au palier Bavard")
	_verifier(DialogueFxScript.deformer(texte, 3) != texte, "Dialogue déformé au palier Arrogant")
	_verifier(DialogueFxScript.deformer(texte, 4).ends_with("..."), "Dialogue titubant avec points de suspension")
	_verifier(DialogueFxScript.deformer(texte, 5) == "...", "Dialogue KO réduit à un trou noir")


func _test_wallet() -> void:
	var state = GameStateScript.new()
	_verifier(not state.wallet.debiter(16000), "Débit refusé si solde insuffisant")
	_verifier(state.wallet.solde == 15000, "Solde inchangé après refus")
	_verifier(state.wallet.debiter(5000) and state.wallet.solde == 10000, "Débit accepté")


func _test_mobile_money() -> void:
	var state = GameStateScript.new()
	var resultat: Dictionary = state.transfert_mobile(2000)
	_verifier(resultat["ok"] and state.wallet.solde == 12900, "Transfert MoMo avec frais")
	resultat = state.transfert_mobile(20000)
	_verifier(not resultat["ok"] and state.wallet.solde == 12900, "Transfert refusé si solde insuffisant")
	state.wallet.reseau_connecte = false
	resultat = state.transfert_mobile(100)
	_verifier(not resultat["ok"], "Transfert refusé si réseau coupé")
	state.wallet.reseau_connecte = true
	var avant: int = state.wallet.solde
	resultat = state.simuler_arnaque_mobile()
	_verifier(not resultat["ok"] and state.wallet.solde == avant - 1000, "Arnaque MoMo simulée")


func _test_tontine_et_credit() -> void:
	var state = GameStateScript.new()
	var resultat: Dictionary = state.cotiser_tontine()
	_verifier(not resultat["ok"], "Cotisation refusée sans tontine")
	resultat = state.rejoindre_tontine()
	_verifier(resultat["ok"] and state.tontine_active, "Tontine rejointe")
	state.cotiser_tontine()
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.tontine_active and recharge.tontine_contributions == 1, "Sauvegarde de la tontine")
	state.cotiser_tontine()
	resultat = state.cotiser_tontine()
	_verifier(resultat["ok"] and not state.tontine_active and state.wallet.solde == 16500, "Tontine terminée avec gain")
	resultat = state.acheter_a_credit("Riz", 1000)
	_verifier(resultat["ok"] and state.wallet.dette_boutique == 1000 and state.inventaire.has("Riz"), "Achat à crédit")
	resultat = state.rembourser_boutique(1000)
	_verifier(resultat["ok"] and state.wallet.dette_boutique == 0, "Remboursement boutique")
	resultat = state.rembourser_boutique(1000)
	_verifier(not resultat["ok"], "Remboursement sans dette refusé")


func _test_radio() -> void:
	var state = GameStateScript.new()
	var stations: Array = [
		{
			"nom": "FM Test",
			"programmes": [
				{"debut": 6, "fin": 12, "titre": "Matin", "texte": "Matin"},
				{"debut": 22, "fin": 6, "titre": "Nuit", "texte": "Nuit"}
			]
		},
		{
			"nom": "FM Deux",
			"programmes": [
				{"debut": 0, "fin": 24, "titre": "Tout le jour", "texte": "Tout le jour"}
			]
		}
	]
	state.radio.setup(stations)
	_verifier(state.radio.station_courante()["nom"] == "FM Test", "Station radio initiale")
	_verifier(state.radio.programme_courant(8)["titre"] == "Matin", "Programme du matin")
	_verifier(state.radio.programme_courant(23)["titre"] == "Nuit", "Programme de nuit")
	state.radio.changer_station()
	_verifier(state.radio.station_courante()["nom"] == "FM Deux", "Changement de station radio")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.radio.setup(stations)
	recharge.importer(data)
	_verifier(recharge.radio.station_courante()["nom"] == "FM Deux", "Sauvegarde de la station radio")


func _test_reunion_famille() -> void:
	var state = GameStateScript.new()
	var resultat: Dictionary = state.reunion_famille("aider")
	_verifier(resultat["ok"] and state.wallet.solde == 14500 and state.reputation.famille == 10 and state.stress.niveau == 10, "Réunion familial aider")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_reunion_jour == 1, "Sauvegarde de la réunion")
	resultat = state.reunion_famille("refuser")
	_verifier(not resultat["ok"] and state.wallet.solde == 14500, "Réunion unique par jour")
	state.jour = 2
	resultat = state.reunion_famille("refuser")
	_verifier(resultat["ok"] and state.reputation.famille == 0 and state.stress.niveau == 15, "Réunion refuser le jour suivant")
	var autre = GameStateScript.new()
	resultat = autre.reunion_famille("inconnu")
	_verifier(not resultat["ok"], "Posture de réunion inconnue")


func _test_papiers_et_transport() -> void:
	var state = GameStateScript.new()
	var resultat: Dictionary = state.montrer_papiers()
	_verifier(not resultat["ok"], "Papiers non en règle refusés")
	state.obtenir_papiers()
	state.chaleur.ajouter(30)
	resultat = state.montrer_papiers()
	_verifier(resultat["ok"] and state.chaleur.points == 20, "Papiers en règle réduisent la chaleur")
	resultat = state.voyager(1000, 60)
	_verifier(resultat["ok"] and state.wallet.solde == 14000 and state.heure == 9, "Transport taxi payé")
	var solde: int = state.wallet.solde
	resultat = state.voyager(20000, 60)
	_verifier(not resultat["ok"] and state.wallet.solde == solde, "Transport refusé si solde insuffisant")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.papiers_en_regle, "Sauvegarde des papiers")


func _test_foi_et_marabout() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "reveil", "titre": "Réveil"}, {"id": "fetiche", "titre": "Fétiche"}])
	state.quetes.demarrer("reveil")
	var resultat: Dictionary = state.assister_reveil(true)
	_verifier(resultat["ok"] and state.wallet.solde == 14500 and state.stress.niveau == 0 and state.quetes.statut("reveil") == "TERMINÉE", "Réveil avec don")
	resultat = state.assister_reveil(false)
	_verifier(not resultat["ok"], "Réveil unique par jour")
	state.jour = 2
	state.stress.niveau = 20
	resultat = state.assister_reveil(false)
	_verifier(resultat["ok"] and state.stress.niveau == 15 and state.reputation.famille == 0, "Réveil sans don le jour suivant")
	state.quetes.demarrer("fetiche")
	resultat = state.acheter_fetiche()
	_verifier(resultat["ok"] and state.wallet.solde == 13500 and state.stress.niveau == 0 and state.quetes.statut("fetiche") == "TERMINÉE", "Fétiche authentique un jour pair")
	state.jour = 3
	var avant: int = state.wallet.solde
	resultat = state.acheter_fetiche()
	_verifier(not resultat["ok"] and state.wallet.solde == avant - 1000, "Arnaque fétiche un jour impair")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_eglise_jour == 2, "Sauvegarde de l’église")


func _test_ceremonies_et_coiffure() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "mariage", "titre": "Mariage"}, {"id": "coiffure", "titre": "Coiffure"}])
	state.quetes.demarrer("mariage")
	var resultat: Dictionary = state.mariage_express("sobre")
	_verifier(resultat["ok"] and state.wallet.solde == 14000 and state.reputation.famille == 5 and state.stress.niveau == 15 and state.quetes.statut("mariage") == "TERMINÉE", "Mariage sobre")
	resultat = state.mariage_express("fete")
	_verifier(not resultat["ok"], "Cérémonie unique par jour")
	state.jour = 2
	resultat = state.mariage_express("fete")
	_verifier(resultat["ok"] and state.wallet.solde == 12000 and state.reputation.famille == 15 and state.stress.niveau == 25, "Grande fête le jour suivant")
	state.quetes.demarrer("coiffure")
	resultat = state.travailler_coiffure()
	_verifier(resultat["ok"] and state.wallet.solde == 13500 and state.stress.niveau == 35 and state.reputation.quartier == 10 and state.quetes.statut("coiffure") == "TERMINÉE", "Journée de coiffure")
	resultat = state.travailler_coiffure()
	_verifier(not resultat["ok"], "Coiffure unique par jour")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_ceremonie_jour == 2 and recharge.derniere_coiffure_jour == 2, "Sauvegarde cérémonies et coiffure")


func _test_voie_grise() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "lien", "titre": "Lien"}])
	state.quetes.demarrer("lien")
	var resultat: Dictionary = state.faire_lien("honnete")
	_verifier(resultat["ok"] and state.wallet.solde == 15500 and state.reputation.quartier == 5 and state.stress.niveau == 15 and state.quetes.statut("lien") == "TERMINÉE", "Lien honnête")
	resultat = state.faire_lien("honnete")
	_verifier(not resultat["ok"], "Lien unique par jour")
	state.jour = 2
	resultat = state.faire_lien("risk")
	_verifier(resultat["ok"] and state.wallet.solde == 17000 and state.chaleur.points == 20 and state.reputation.quartier == 0, "Lien risqué le jour suivant")
	state.jour = 3
	state.chaleur.points = 70
	var solde: int = state.wallet.solde
	resultat = state.faire_lien("risk")
	_verifier(not resultat["ok"] and state.wallet.solde == solde, "Lien risqué bloqué par la chaleur")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_lien_jour == 2, "Sauvegarde du lien")


func _test_plage() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "plage", "titre": "Plage"}])
	state.quetes.demarrer("plage")
	var resultat: Dictionary = state.aller_plage("calme")
	_verifier(resultat["ok"] and state.stress.niveau == 0 and state.reputation.quartier == 2 and state.quetes.statut("plage") == "TERMINÉE", "Après-midi calme")
	resultat = state.aller_plage("calme")
	_verifier(not resultat["ok"], "Plage unique par jour")
	state.jour = 2
	resultat = state.aller_plage("peche")
	_verifier(resultat["ok"] and state.wallet.solde == 15800 and state.stress.niveau == 0, "Belle prise un jour pair")
	state.jour = 3
	var solde: int = state.wallet.solde
	resultat = state.aller_plage("peche")
	_verifier(resultat["ok"] and state.wallet.solde == solde and state.stress.niveau == 5, "Filet vide un jour impair")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_plage_jour == 3, "Sauvegarde de la plage")


func _test_pnj_et_tenue() -> void:
	var pnj: Dictionary = {"salut": "Salut", "secret": "Secret"}
	var texte: String = PnjScript.salutation(pnj, 23, 60000, 0, "chic")
	_verifier(texte.contains("Bonne nuit") and texte.contains("allure") and texte.contains("lourd"), "PNJ réactif nuit/richesse/tenue")
	texte = PnjScript.salutation(pnj, 8, 1000, 2, "normale")
	_verifier(texte.contains("Bonjour") and texte.contains("peu d’argent") and texte.contains("Secret bavard"), "PNJ réactif matin/pauvreté/ivresse")
	texte = PnjScript.salutation(pnj, 8, 10000, 0, "normale")
	_verifier(not texte.contains("Secret bavard"), "Secret caché quand sobre")
	var state = GameStateScript.new()
	var resultat: Dictionary = state.acheter_tenue()
	_verifier(resultat["ok"] and state.wallet.solde == 14000 and state.tenue == "chic", "Tenue chic achetée")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.tenue == "chic", "Sauvegarde de la tenue")


func _test_funerailles() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "deuil", "titre": "Deuil"}])
	state.quetes.demarrer("deuil")
	var resultat: Dictionary = state.funerailles_express("don")
	_verifier(resultat["ok"] and state.wallet.solde == 14000 and state.reputation.quartier == 5 and state.stress.niveau == 25 and state.quetes.statut("deuil") == "TERMINÉE", "Funérailles avec don")
	resultat = state.funerailles_express("aide")
	_verifier(not resultat["ok"], "Funérailles unique par jour")
	state.jour = 2
	resultat = state.funerailles_express("aide")
	_verifier(resultat["ok"] and state.reputation.quartier == 15 and state.stress.niveau == 15, "Aide communautaire le jour suivant")
	state.jour = 3
	resultat = state.funerailles_express("refuser")
	_verifier(resultat["ok"] and state.reputation.quartier == 5 and state.stress.niveau == 20, "Refus le jour suivant")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_funerailles_jour == 3, "Sauvegarde des funérailles")


func _test_marche_nuit() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "marche_nuit", "titre": "Nuit"}])
	state.quetes.demarrer("marche_nuit")
	var resultat: Dictionary = state.vendre_marche_nuit("rapid")
	_verifier(resultat["ok"] and state.wallet.solde == 16200 and state.stress.niveau == 25 and state.reputation.quartier == 2 and state.quetes.statut("marche_nuit") == "TERMINÉE", "Affaire rapide")
	resultat = state.vendre_marche_nuit("patient")
	_verifier(not resultat["ok"], "Affaire unique par jour")
	state.jour = 2
	resultat = state.vendre_marche_nuit("patient")
	_verifier(resultat["ok"] and state.wallet.solde == 18200 and state.stress.niveau == 20 and state.reputation.quartier == 4, "Bonne nuit un jour pair")
	state.jour = 3
	var solde: int = state.wallet.solde
	resultat = state.vendre_marche_nuit("patient")
	_verifier(not resultat["ok"] and state.wallet.solde == solde - 500 and state.stress.niveau == 30, "Mauvaise affaire un jour impair")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.derniere_marche_nuit_jour == 3, "Sauvegarde du marché de nuit")


func _test_contenu_final() -> void:
	var state = GameStateScript.new()
	var resultat: Dictionary = state.acheter_voiture()
	_verifier(not resultat["ok"] and not state.voiture_achetee, "Voiture refusée sans fonds")
	state.wallet.solde = 60000
	state.quetes.setup([{"id": "voiture", "titre": "Ma première voiture"}])
	state.quetes.demarrer("voiture")
	resultat = state.acheter_voiture()
	_verifier(resultat["ok"] and state.wallet.solde == 10000 and state.voiture_achetee and state.quetes.statut("voiture") == "TERMINÉE", "Voiture achetée au concessionnaire")
	resultat = state.acheter_voiture()
	_verifier(not resultat["ok"] and state.wallet.solde == 10000, "Voiture unique")
	resultat = state.voyager(1000, 60)
	_verifier(resultat["ok"] and state.wallet.solde == 9500 and state.heure == 8 and state.minute == 30, "Voiture personnelle réduit les trajets")

	var state_bendskin = GameStateScript.new()
	resultat = state_bendskin.voyager(500, 30, "bendskin")
	_verifier(not resultat["ok"] and state_bendskin.chaleur.points == 10 and state_bendskin.stress.niveau == 30, "Accident de bendskin un jour impair")
	state_bendskin.jour = 2
	resultat = state_bendskin.voyager(500, 30, "bendskin")
	_verifier(resultat["ok"], "Bendskin sans accident un jour pair")

	var state_car = GameStateScript.new()
	resultat = state_car.voyager(1000, 120, "car")
	_verifier(resultat["ok"] and state_car.wallet.solde == 14000 and state_car.heure == 10, "Car de voyage")

	var state_change = GameStateScript.new()
	resultat = state_change.changer_gros_billets()
	_verifier(resultat["ok"] and state_change.wallet.solde == 15000, "Change sans perte un jour impair")
	resultat = state_change.changer_gros_billets()
	_verifier(not resultat["ok"], "Change unique par jour")
	state_change.jour = 2
	resultat = state_change.changer_gros_billets()
	_verifier(not resultat["ok"] and state_change.wallet.solde == 14000, "Monnaie introuvable un jour pair")

	var state_final = GameStateScript.new()
	state_final.noter_ardoise("Test")
	_verifier(state_final.ardoises.size() == 1, "Ardoise notée")
	state_final.effacer_ardoises()
	_verifier(state_final.ardoises.is_empty(), "Ardoises effacées")
	resultat = state_final.passer_entretien("honnete")
	_verifier(not resultat["ok"], "Entretien refusé sans CV")
	resultat = state_final.remplir_cv()
	_verifier(resultat["ok"] and state_final.cv_complet, "CV rempli")
	resultat = state_final.passer_entretien("honnete")
	_verifier(resultat["ok"] and state_final.entretien_reussi, "Entretien honnête réussi")
	resultat = state_final.passer_entretien("menteur")
	_verifier(not resultat["ok"] and not state_final.entretien_reussi and state_final.stress.niveau == 30, "Entretien menteur raté")
	resultat = state_final.recruter_complice()
	_verifier(resultat["ok"] and state_final.complice_recrute and state_final.wallet.solde == 14000, "Complice recruté")
	resultat = state_final.recruter_complice()
	_verifier(not resultat["ok"], "Complice unique")

	var data: Dictionary = state_final.exporter()
	var recharge = GameStateScript.new()
	recharge.importer(data)
	_verifier(recharge.complice_recrute and recharge.cv_complet and not recharge.entretien_reussi, "Sauvegarde du contenu final")


func _test_chaleur_et_stress() -> void:
	var state = GameStateScript.new()
	state.chaleur.ajouter(100)
	_verifier(state.chaleur.statut() == "PRISON", "Chaleur maximale mène à la prison")
	state.chaleur.apaiser(100)
	_verifier(state.chaleur.statut() == "CALME", "Apaisement de la chaleur")
	state.stress.ajouter(100)
	_verifier(state.stress.statut() == "BURN_OUT", "Stress maximal mène au burn-out")


func _test_temps() -> void:
	var state = GameStateScript.new()
	state.avancer_temps(600)
	_verifier(state.jour == 1 and state.heure == 18 and state.minute == 0, "Avance de 600 minutes")
	state.avancer_temps(400)
	_verifier(state.jour == 2 and state.heure == 0 and state.minute == 40, "Changement de jour")


func _test_quetes() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "test", "titre": "Test"}])
	_verifier(state.quetes.demarrer("test"), "Démarrage d’une quête")
	_verifier(state.quetes.avancer("test") and int(state.quetes.etapes["test"]) == 2, "Avance d’une quête")
	_verifier(state.quetes.completer("test") and state.quetes.statut("test") == "TERMINÉE", "Completion d’une quête")


func _test_sauvegarde() -> void:
	var state = GameStateScript.new()
	state.quetes.setup([{"id": "test", "titre": "Test"}])
	state.gagner(5000, "Test de gain")
	state.quetes.demarrer("test")
	state.inventaire.append("poisson")
	var data: Dictionary = state.exporter()
	var recharge = GameStateScript.new()
	recharge.quetes.setup([{"id": "test", "titre": "Test"}])
	recharge.importer(data)
	_verifier(recharge.wallet.solde == 20000, "Sauvegarde du solde")
	_verifier(recharge.inventaire.has("poisson"), "Sauvegarde de l’inventaire")
	_verifier(recharge.quetes.statut("test") == "ÉTAPE 1", "Sauvegarde des quêtes")
