extends RefCounted

signal changed
signal message_emise(texte: String)

const IvresseScript = preload("res://scripts/systems/ivresse.gd")
const WalletScript = preload("res://scripts/systems/wallet.gd")
const ReputationScript = preload("res://scripts/systems/reputation.gd")
const ChaleurScript = preload("res://scripts/systems/chaleur.gd")
const StressScript = preload("res://scripts/systems/stress.gd")
const QueteManagerScript = preload("res://scripts/systems/quete_manager.gd")
const RadioScript = preload("res://scripts/systems/radio.gd")

const FRAIS_MOMO: int = 100
const PERTE_ARNAQUE: int = 1000
const COTISATION_TONTINE: int = 1000
const GAINS_TONTINE: int = 4500
const TONTINE_ETAPES: int = 3
const COUT_REUNION: int = 500

var ivresse
var wallet
var reputation
var chaleur
var stress
var quetes
var radio

var jour: int = 1
var heure: int = 8
var minute: int = 0
var inflation: float = 1.0
var journal: Array = []
var rumeurs: Array = []
var inventaire: Array = []
var tontine_active: bool = false
var tontine_contributions: int = 0
var derniere_reunion_jour: int = 0
var papiers_en_regle: bool = false
var derniere_eglise_jour: int = 0
var derniere_ceremonie_jour: int = 0
var derniere_coiffure_jour: int = 0
var derniere_lien_jour: int = 0
var derniere_plage_jour: int = 0
var tenue: String = "normale"
var derniere_funerailles_jour: int = 0
var derniere_marche_nuit_jour: int = 0
var voiture_achetee: bool = false
var derniere_change_jour: int = 0
var ardoises: Array = []
var cv_complet: bool = false
var entretien_reussi: bool = false
var complice_recrute: bool = false


func _init() -> void:
	ivresse = IvresseScript.new()
	wallet = WalletScript.new()
	reputation = ReputationScript.new()
	chaleur = ChaleurScript.new()
	stress = StressScript.new()
	quetes = QueteManagerScript.new()
	radio = RadioScript.new()


func avancer_temps(minutes: int) -> void:
	if minutes <= 0:
		return
	var total: int = heure * 60 + minute + minutes
	var jours_ecoutes: int = int(total / 1440.0)
	heure = int((total % 1440) / 60.0)
	minute = total % 60
	ivresse.avancer_temps(minutes)
	stress.ajouter(int(minutes / 60.0))
	if jours_ecoutes > 0:
		jour += jours_ecoutes
		inflation += 0.02 * float(jours_ecoutes)
		wallet.reseau_connecte = jour % 4 != 0
		message_emise.emit("Jour %d — inflation ×%.2f — MoMo %s" % [jour, inflation, "OK" if wallet.reseau_connecte else "COUPÉ"])
	changed.emit()


func boire(quantite: float, frelate: bool = false) -> void:
	ivresse.consommer(quantite, frelate)
	stress.reduire(8)
	journal.append("Ivresse : %s" % ivresse.palier_nom())
	message_emise.emit("Palier d’ivresse : %s" % ivresse.palier_nom())
	changed.emit()


func gagner(montant: int, raison: String) -> void:
	wallet.crediter(montant)
	journal.append(raison)
	message_emise.emit("+%d FCFA — %s" % [montant, raison])
	changed.emit()


func depenser(montant: int, raison: String) -> bool:
	if wallet.debiter(montant):
		journal.append(raison)
		message_emise.emit("-%d FCFA — %s" % [montant, raison])
		changed.emit()
		return true
	message_emise.emit("Solde insuffisant pour : %s" % raison)
	return false


func transfert_mobile(montant: int) -> Dictionary:
	if not wallet.reseau_connecte:
		return {"ok": false, "message": "Réseau Mobile Money coupé. Réessaie plus tard."}
	if montant <= 0 or wallet.solde < montant + FRAIS_MOMO:
		return {"ok": false, "message": "Solde insuffisant pour le transfert et les frais."}
	wallet.solde -= montant + FRAIS_MOMO
	journal.append("Transfert Mobile Money")
	message_emise.emit("Transfert MoMo : %d FCFA + %d FCFA de frais." % [montant, FRAIS_MOMO])
	changed.emit()
	return {"ok": true, "message": "Transfert de %d FCFA envoyé. Frais : %d FCFA." % [montant, FRAIS_MOMO]}


func simuler_arnaque_mobile() -> Dictionary:
	wallet.solde = maxi(0, wallet.solde - PERTE_ARNAQUE)
	journal.append("Arnaque Mobile Money")
	message_emise.emit("Arnaque MoMo : %d FCFA perdus." % PERTE_ARNAQUE)
	changed.emit()
	return {"ok": false, "message": "Message suspect : %d FCFA perdus. Ne partage jamais ton code." % PERTE_ARNAQUE}


func rejoindre_tontine() -> Dictionary:
	if tontine_active:
		return {"ok": false, "message": "Tu es déjà dans la tontine."}
	tontine_active = true
	tontine_contributions = 0
	message_emise.emit("Tontine rejointe. Cotise 3 fois pour recevoir 4 500 FCFA.")
	changed.emit()
	return {"ok": true, "message": "Tontine rejointe. Cotise 3 fois pour recevoir 4 500 FCFA."}


func cotiser_tontine() -> Dictionary:
	if not tontine_active:
		return {"ok": false, "message": "Rejoins d’abord la tontine."}
	if wallet.solde < COTISATION_TONTINE:
		return {"ok": false, "message": "Solde insuffisant pour la cotisation."}
	wallet.solde -= COTISATION_TONTINE
	tontine_contributions += 1
	if tontine_contributions >= TONTINE_ETAPES:
		wallet.crediter(GAINS_TONTINE)
		tontine_active = false
		tontine_contributions = 0
		reputation.ajuster("quartier", 5)
		journal.append("Tontine terminée")
		message_emise.emit("Tontine terminée : %d FCFA reçus." % GAINS_TONTINE)
		changed.emit()
		return {"ok": true, "message": "Tontine terminée : %d FCFA reçus." % GAINS_TONTINE}
	journal.append("Cotisation tontine")
	message_emise.emit("Cotisation %d/%d." % [tontine_contributions, TONTINE_ETAPES])
	changed.emit()
	return {"ok": true, "message": "Cotisation %d/%d enregistrée." % [tontine_contributions, TONTINE_ETAPES]}


func acheter_a_credit(produit: String, montant: int) -> Dictionary:
	if montant <= 0:
		return {"ok": false, "message": "Montant de crédit invalide."}
	wallet.dette_boutique += montant
	inventaire.append(produit)
	journal.append("Crédit boutique : " + produit)
	message_emise.emit("Acheté à crédit : %s. Dette : %d FCFA." % [produit, wallet.dette_boutique])
	changed.emit()
	return {"ok": true, "message": "%s obtenu à crédit. Dette boutique : %d FCFA." % [produit, wallet.dette_boutique]}


func rembourser_boutique(montant: int) -> Dictionary:
	if wallet.dette_boutique <= 0:
		return {"ok": false, "message": "Aucune dette à rembourser chez la boutiquière."}
	var paiement: int = mini(montant, wallet.dette_boutique)
	if montant <= 0 or wallet.solde < paiement:
		return {"ok": false, "message": "Solde insuffisant pour le remboursement."}
	wallet.solde -= paiement
	wallet.dette_boutique -= paiement
	journal.append("Remboursement boutique")
	message_emise.emit("Remboursement de %d FCFA. Dette restante : %d FCFA." % [paiement, wallet.dette_boutique])
	changed.emit()
	return {"ok": true, "message": "Remboursement de %d FCFA. Dette restante : %d FCFA." % [paiement, wallet.dette_boutique]}


func reunion_famille(choix: String) -> Dictionary:
	if derniere_reunion_jour == jour:
		return {"ok": false, "message": "Tu as déjà participé à la réunion familiale aujourd’hui."}
	var message: String = ""
	match choix:
		"ecouter":
			stress.ajouter(10)
			reputation.ajuster("famille", -5)
			message = "Tu as écouté les comparisons avec la diaspora. Stress +10, réputation familiale -5."
		"aider":
			if wallet.solde < COUT_REUNION:
				return {"ok": false, "message": "Solde insuffisant pour participer et aider."}
			wallet.solde -= COUT_REUNION
			reputation.ajuster("famille", 10)
			reputation.ajuster("quartier", 5)
			stress.reduire(10)
			message = "Tu as participé et aidé. Réputation familiale +10, quartier +5, stress -10."
		"refuser":
			reputation.ajuster("famille", -10)
			stress.ajouter(5)
			message = "Tu as refusé poliment. Réputation familiale -10, stress +5."
		_:
			return {"ok": false, "message": "Posture de réunion inconnue."}
	derniere_reunion_jour = jour
	journal.append("Réunion familiale : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": true, "message": message}


func obtenir_papiers() -> void:
	papiers_en_regle = true
	journal.append("Papiers en règle obtenus")
	message_emise.emit("Papiers en règle obtenus.")
	changed.emit()


func montrer_papiers() -> Dictionary:
	if not papiers_en_regle:
		return {"ok": false, "message": "Papiers non en règle. Négocier ou fuir."}
	chaleur.apaiser(10)
	reputation.ajuster("police", 5)
	message_emise.emit("Papiers acceptés. Chaleur réduite.")
	changed.emit()
	return {"ok": true, "message": "Papiers acceptés. Chaleur : %s." % chaleur.statut()}


func voyager(cout: int, minutes: int, mode: String = "taxi") -> Dictionary:
	if cout < 0 or minutes <= 0:
		return {"ok": false, "message": "Trajet invalide."}
	var cout_reel: int = cout
	var minutes_reelles: int = minutes
	if voiture_achetee and mode == "taxi":
		cout_reel = int(cout * 0.5)
		minutes_reelles = maxi(15, minutes - 30)
	if not wallet.debiter(cout_reel):
		return {"ok": false, "message": "Solde insuffisant pour le transport."}
	avancer_temps(minutes_reelles)
	if mode == "bendskin" and jour % 2 != 0:
		chaleur.ajouter(10)
		stress.ajouter(10)
		journal.append("Accident de bendskin")
		message_emise.emit("Accident de bendskin : chaleur +10, stress +10.")
		changed.emit()
		return {"ok": false, "message": "Accident de bendskin : chaleur +10, stress +10."}
	var nom_mode: String = "taxi jaune partagé"
	if mode == "bendskin":
		nom_mode = "bendskin"
	elif mode == "car":
		nom_mode = "car de voyage"
	journal.append("Trajet : " + nom_mode)
	message_emise.emit("Trajet en %s : %d FCFA, %d min." % [nom_mode, cout_reel, minutes_reelles])
	changed.emit()
	return {"ok": true, "message": "Trajet en %s : %d FCFA, %d min." % [nom_mode, cout_reel, minutes_reelles]}


func assister_reveil(don: bool) -> Dictionary:
	if derniere_eglise_jour == jour:
		return {"ok": false, "message": "Tu as déjà assisté à un réveil aujourd’hui."}
	var message: String = ""
	if don:
		if wallet.solde < 500:
			return {"ok": false, "message": "Solde insuffisant pour le don."}
		wallet.solde -= 500
		stress.reduire(20)
		reputation.ajuster("famille", 5)
		message = "Don de 500 FCFA. Paix intérieure : stress -20, réputation familiale +5."
	else:
		stress.reduire(5)
		reputation.ajuster("famille", -5)
		message = "Tu as assisté sans donner. Stress -5, réputation familiale -5."
	derniere_eglise_jour = jour
	if quetes.est_active("reveil"):
		quetes.completer("reveil")
	journal.append("Réveil : don" if don else "Réveil sans don")
	message_emise.emit(message)
	changed.emit()
	return {"ok": true, "message": message}


func acheter_fetiche() -> Dictionary:
	if wallet.solde < 1000:
		return {"ok": false, "message": "Solde insuffisant pour le fétiche."}
	wallet.solde -= 1000
	if jour % 2 == 0:
		stress.reduire(15)
		journal.append("Fétiche authentique")
		message_emise.emit("Fétiche authentique : buff de chance, stress -15.")
		if quetes.est_active("fetiche"):
			quetes.completer("fetiche")
		changed.emit()
		return {"ok": true, "message": "Fétiche authentique : buff de chance, stress -15."}
	journal.append("Arnaque fétiche")
	message_emise.emit("Arnaque : fétiche sans effet. 1 000 FCFA perdus.")
	if quetes.est_active("fetiche"):
		quetes.completer("fetiche")
	changed.emit()
	return {"ok": false, "message": "Arnaque : fétiche sans effet. 1 000 FCFA perdus."}


func mariage_express(choix: String) -> Dictionary:
	if derniere_ceremonie_jour == jour:
		return {"ok": false, "message": "Tu as déjà organisé une cérémonie aujourd’hui."}
	var cout: int = 0
	match choix:
		"sobre":
			cout = 1000
		"fete":
			cout = 2000
		"diaspora":
			cout = 3000
		_:
			return {"ok": false, "message": "Formule de mariage inconnue."}
	if wallet.solde < cout:
		return {"ok": false, "message": "Solde insuffisant pour cette cérémonie."}
	wallet.solde -= cout
	var message: String = ""
	match choix:
		"sobre":
			reputation.ajuster("famille", 5)
			stress.reduire(5)
			message = "Mariage sobre : 1 000 FCFA, famille +5, stress -5."
		"fete":
			reputation.ajuster("famille", 10)
			reputation.ajuster("quartier", 5)
			stress.ajouter(10)
			message = "Grande fête : 2 000 FCFA, famille +10, quartier +5, stress +10."
		"diaspora":
			reputation.ajuster("famille", 15)
			stress.ajouter(15)
			message = "Cérémonie diaspora : 3 000 FCFA, famille +15, stress +15."
	derniere_ceremonie_jour = jour
	if quetes.est_active("mariage"):
		quetes.completer("mariage")
	journal.append("Mariage express : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": true, "message": message}


func travailler_coiffure() -> Dictionary:
	if derniere_coiffure_jour == jour:
		return {"ok": false, "message": "Tu as déjà travaillé au salon aujourd’hui."}
	wallet.crediter(1500)
	stress.ajouter(10)
	reputation.ajuster("quartier", 5)
	derniere_coiffure_jour = jour
	if quetes.est_active("coiffure"):
		quetes.completer("coiffure")
	journal.append("Journée de coiffure")
	message_emise.emit("Journée de coiffure : +1 500 FCFA, stress +10, quartier +5.")
	changed.emit()
	return {"ok": true, "message": "Journée de coiffure : +1 500 FCFA, stress +10, quartier +5."}


func faire_lien(choix: String) -> Dictionary:
	if derniere_lien_jour == jour:
		return {"ok": false, "message": "Tu as déjà fait un lien aujourd’hui."}
	if choix == "risk" and chaleur.points >= 70:
		return {"ok": false, "message": "Trop de chaleur pour ce lien risqué."}
	var commission: int = 0
	var message: String = ""
	match choix:
		"honnete":
			commission = 500
			reputation.ajuster("quartier", 5)
			stress.reduire(5)
			message = "Lien honnête : +500 FCFA, quartier +5, stress -5."
		"risk":
			commission = 1500
			chaleur.ajouter(20)
			reputation.ajuster("quartier", -5)
			message = "Lien risqué : +1 500 FCFA, chaleur +20, quartier -5."
		_:
			return {"ok": false, "message": "Type de lien inconnu."}
	wallet.crediter(commission)
	derniere_lien_jour = jour
	if quetes.est_active("lien"):
		quetes.completer("lien")
	journal.append("Lien : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": true, "message": message}


func aller_plage(choix: String) -> Dictionary:
	if derniere_plage_jour == jour:
		return {"ok": false, "message": "Tu as déjà passé un après-midi à la plage aujourd’hui."}
	var message: String = ""
	match choix:
		"calme":
			stress.reduire(25)
			reputation.ajuster("quartier", 2)
			message = "Après-midi calme : stress -25, quartier +2."
		"peche":
			if jour % 2 == 0:
				wallet.crediter(800)
				stress.reduire(10)
				message = "Belle prise : +800 FCFA, stress -10."
			else:
				stress.ajouter(5)
				message = "Filet vide : temps perdu, stress +5."
		_:
			return {"ok": false, "message": "Activité de plage inconnue."}
	derniere_plage_jour = jour
	if quetes.est_active("plage"):
		quetes.completer("plage")
	journal.append("Plage : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": true, "message": message}


func acheter_tenue() -> Dictionary:
	if wallet.solde < 1000:
		return {"ok": false, "message": "Solde insuffisant pour la tenue chic."}
	wallet.solde -= 1000
	tenue = "chic"
	journal.append("Tenue chic achetée")
	message_emise.emit("Tenue chic achetée. Les PNJ te regardent différemment.")
	changed.emit()
	return {"ok": true, "message": "Tenue chic achetée pour 1 000 FCFA."}


func funerailles_express(choix: String) -> Dictionary:
	if derniere_funerailles_jour == jour:
		return {"ok": false, "message": "Tu as déjà participé à une cérémonie de deuil aujourd’hui."}
	var message: String = ""
	match choix:
		"don":
			if wallet.solde < 1000:
				return {"ok": false, "message": "Solde insuffisant pour le don."}
			wallet.solde -= 1000
			reputation.ajuster("quartier", 5)
			stress.ajouter(5)
			message = "Don de 1 000 FCFA : quartier +5, stress +5."
		"aide":
			reputation.ajuster("quartier", 10)
			stress.reduire(10)
			message = "Tu as apporté ton aide : quartier +10, stress -10."
		"refuser":
			reputation.ajuster("quartier", -10)
			stress.ajouter(5)
			message = "Tu as refusé : quartier -10, stress +5."
		_:
			return {"ok": false, "message": "Choix de cérémonie inconnu."}
	derniere_funerailles_jour = jour
	if quetes.est_active("deuil"):
		quetes.completer("deuil")
	journal.append("Funérailles : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": true, "message": message}


func vendre_marche_nuit(choix: String) -> Dictionary:
	if derniere_marche_nuit_jour == jour:
		return {"ok": false, "message": "Tu as déjà fait une affaire au marché de nuit aujourd’hui."}
	var message: String = ""
	var succes: bool = true
	match choix:
		"rapid":
			wallet.crediter(1200)
			stress.ajouter(5)
			reputation.ajuster("quartier", 2)
			message = "Affaire rapide : +1 200 FCFA, stress +5, quartier +2."
		"patient":
			if jour % 2 == 0:
				wallet.crediter(2000)
				stress.reduire(5)
				reputation.ajuster("quartier", 2)
				message = "Bonne nuit : +2 000 FCFA, stress -5, quartier +2."
			else:
				wallet.solde = maxi(0, wallet.solde - 500)
				stress.ajouter(10)
				message = "Mauvaise affaire : -500 FCFA, stress +10."
				succes = false
		_:
			return {"ok": false, "message": "Type d’affaire inconnu."}
	derniere_marche_nuit_jour = jour
	if quetes.est_active("marche_nuit"):
		quetes.completer("marche_nuit")
	journal.append("Marché de nuit : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": succes, "message": message}


func acheter_voiture() -> Dictionary:
	if voiture_achetee:
		return {"ok": false, "message": "Tu as déjà une voiture."}
	if wallet.solde < 50000:
		return {"ok": false, "message": "Solde insuffisant pour acheter une voiture."}
	wallet.solde -= 50000
	voiture_achetee = true
	reputation.ajuster("quartier", 10)
	journal.append("Voiture achetée")
	message_emise.emit("Voiture achetée pour 50 000 FCFA. Trajets taxi réduits.")
	if quetes.est_active("voiture"):
		quetes.completer("voiture")
	changed.emit()
	return {"ok": true, "message": "Voiture achetée pour 50 000 FCFA. Trajets taxi réduits."}


func changer_gros_billets() -> Dictionary:
	if derniere_change_jour == jour:
		return {"ok": false, "message": "Tu as déjà changé tes billets aujourd’hui."}
	if wallet.solde < 10000:
		return {"ok": false, "message": "Tu n’as pas assez de gros billets."}
	derniere_change_jour = jour
	if jour % 2 == 0:
		wallet.solde -= 1000
		journal.append("Monnaie introuvable")
		message_emise.emit("Monnaie introuvable : 1 000 FCFA perdus en change.")
		changed.emit()
		return {"ok": false, "message": "Monnaie introuvable : 1 000 FCFA perdus en change."}
	journal.append("Change de billets")
	message_emise.emit("Change effectué sans perte.")
	changed.emit()
	return {"ok": true, "message": "Change effectué sans perte."}


func noter_ardoise(texte: String) -> void:
	ardoises.append("Jour %d : %s" % [jour, texte])
	message_emise.emit("Ardoise notée.")
	changed.emit()


func effacer_ardoises() -> void:
	ardoises.clear()
	changed.emit()


func remplir_cv() -> Dictionary:
	if cv_complet:
		return {"ok": false, "message": "Ton CV est déjà rempli."}
	cv_complet = true
	reputation.ajuster("famille", 2)
	journal.append("CV rempli")
	message_emise.emit("CV rempli. Réputation familiale +2.")
	changed.emit()
	return {"ok": true, "message": "CV rempli. Réputation familiale +2."}


func passer_entretien(choix: String) -> Dictionary:
	if not cv_complet:
		return {"ok": false, "message": "Remplis d’abord ton CV."}
	var succes: bool = false
	var message: String = ""
	match choix:
		"honnete":
			entretien_reussi = true
			reputation.ajuster("famille", 5)
			succes = true
			message = "Entretien réussi avec honnêteté. Réputation familiale +5."
		"menteur":
			entretien_reussi = false
			stress.ajouter(10)
			message = "Entretien raté : stress +10."
		_:
			return {"ok": false, "message": "Réponse d’entretien inconnue."}
	journal.append("Entretien : " + choix)
	message_emise.emit(message)
	changed.emit()
	return {"ok": succes, "message": message}


func recruter_complice() -> Dictionary:
	if complice_recrute:
		return {"ok": false, "message": "Tu as déjà recruté un complice."}
	if wallet.solde < 1000:
		return {"ok": false, "message": "Solde insuffisant pour recruter un complice."}
	wallet.solde -= 1000
	complice_recrute = true
	journal.append("Complice recruté")
	message_emise.emit("Complice recruté pour 1 000 FCFA. La prochaine casse sera moins chaude.")
	changed.emit()
	return {"ok": true, "message": "Complice recruté pour 1 000 FCFA."}


func notifier() -> void:
	changed.emit()


func exporter() -> Dictionary:
	return {
		"jour": jour,
		"heure": heure,
		"minute": minute,
		"inflation": inflation,
		"alcool": ivresse.alcool,
		"gueule_bois": ivresse.gueule_bois,
		"ko_active": ivresse.ko_active,
		"memoire_perdue": ivresse.memoire_perdue,
		"solde": wallet.solde,
		"reseau_connecte": wallet.reseau_connecte,
		"dette_boutique": wallet.dette_boutique,
		"reputation": {
			"quartier": reputation.quartier,
			"famille": reputation.famille,
			"police": reputation.police
		},
		"chaleur": chaleur.points,
		"stress": stress.niveau,
		"quetes": quetes.exporter(),
		"journal": journal.duplicate(),
		"rumeurs": rumeurs.duplicate(),
		"inventaire": inventaire.duplicate(),
		"tontine_active": tontine_active,
		"tontine_contributions": tontine_contributions,
		"radio": radio.exporter(),
		"derniere_reunion_jour": derniere_reunion_jour,
		"papiers_en_regle": papiers_en_regle,
		"derniere_eglise_jour": derniere_eglise_jour,
		"derniere_ceremonie_jour": derniere_ceremonie_jour,
		"derniere_coiffure_jour": derniere_coiffure_jour,
		"derniere_lien_jour": derniere_lien_jour,
		"derniere_plage_jour": derniere_plage_jour,
		"tenue": tenue,
		"derniere_funerailles_jour": derniere_funerailles_jour,
		"derniere_marche_nuit_jour": derniere_marche_nuit_jour,
		"voiture_achetee": voiture_achetee,
		"derniere_change_jour": derniere_change_jour,
		"ardoises": ardoises.duplicate(),
		"cv_complet": cv_complet,
		"entretien_reussi": entretien_reussi,
		"complice_recrute": complice_recrute
	}


func importer(data: Dictionary) -> void:
	jour = int(data.get("jour", 1))
	heure = int(data.get("heure", 8))
	minute = int(data.get("minute", 0))
	inflation = float(data.get("inflation", 1.0))
	ivresse.alcool = float(data.get("alcool", 0.0))
	ivresse.gueule_bois = float(data.get("gueule_bois", 0.0))
	ivresse.ko_active = bool(data.get("ko_active", false))
	ivresse.memoire_perdue = bool(data.get("memoire_perdue", false))
	wallet.solde = int(data.get("solde", 15000))
	wallet.reseau_connecte = bool(data.get("reseau_connecte", true))
	wallet.dette_boutique = int(data.get("dette_boutique", 0))
	var rep: Dictionary = data.get("reputation", {})
	reputation.quartier = int(rep.get("quartier", 0))
	reputation.famille = int(rep.get("famille", 0))
	reputation.police = int(rep.get("police", 0))
	chaleur.points = int(data.get("chaleur", 0))
	stress.niveau = int(data.get("stress", 20))
	quetes.importer(data.get("quetes", {}))
	journal = data.get("journal", []).duplicate()
	rumeurs = data.get("rumeurs", []).duplicate()
	inventaire = data.get("inventaire", []).duplicate()
	tontine_active = bool(data.get("tontine_active", false))
	tontine_contributions = int(data.get("tontine_contributions", 0))
	radio.importer(data.get("radio", {}))
	derniere_reunion_jour = int(data.get("derniere_reunion_jour", 0))
	papiers_en_regle = bool(data.get("papiers_en_regle", false))
	derniere_eglise_jour = int(data.get("derniere_eglise_jour", 0))
	derniere_ceremonie_jour = int(data.get("derniere_ceremonie_jour", 0))
	derniere_coiffure_jour = int(data.get("derniere_coiffure_jour", 0))
	derniere_lien_jour = int(data.get("derniere_lien_jour", 0))
	derniere_plage_jour = int(data.get("derniere_plage_jour", 0))
	tenue = str(data.get("tenue", "normale"))
	derniere_funerailles_jour = int(data.get("derniere_funerailles_jour", 0))
	derniere_marche_nuit_jour = int(data.get("derniere_marche_nuit_jour", 0))
	voiture_achetee = bool(data.get("voiture_achetee", false))
	derniere_change_jour = int(data.get("derniere_change_jour", 0))
	ardoises = data.get("ardoises", []).duplicate()
	cv_complet = bool(data.get("cv_complet", false))
	entretien_reussi = bool(data.get("entretien_reussi", false))
	complice_recrute = bool(data.get("complice_recrute", false))
	changed.emit()
