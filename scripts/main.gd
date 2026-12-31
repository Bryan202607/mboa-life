extends Node2D

const GameStateScript = preload("res://scripts/systems/game_state.gd")
const DialogueFxScript = preload("res://scripts/systems/dialogue_fx.gd")
const PnjScript = preload("res://scripts/systems/pnj.gd")

@onready var world: Variant = $World
@onready var player: Variant = $Player
@onready var hud: Variant = $HUD

var state: Variant
var locations: Array = []
var pnjs: Array = []
var items: Dictionary = {}
var lieu_courant: Dictionary = {}
var blackout_en_cours: bool = false
var fin_active: bool = false
var temps_accumule: float = 0.0
var musique_player: AudioStreamPlayer
var ambiance_player: AudioStreamPlayer
var klaxon_player: AudioStreamPlayer


func _ready() -> void:
	_configurer_entrees()
	_configurer_audio()
	state = GameStateScript.new()
	state.changed.connect(_rafraichir)
	state.message_emise.connect(_sur_message)
	_charger_donnees()
	world.setup(locations)
	hud.choix_demande.connect(_sur_choix)
	player.position = _position_lieu("maison") + Vector2(0, 80)
	_actualiser_ambiance()
	_rafraichir()
	hud.afficher_message("WASD/flèches : bouger • E : interagir • tactile : joystick en bas à gauche")
	_ouvrir_lieu(_lieu_par_id("maison"))


func _configurer_entrees() -> void:
	_ajouter_action("move_left", [KEY_A, KEY_LEFT])
	_ajouter_action("move_right", [KEY_D, KEY_RIGHT])
	_ajouter_action("move_up", [KEY_W, KEY_UP])
	_ajouter_action("move_down", [KEY_S, KEY_DOWN])
	_ajouter_action("interagir", [KEY_E, KEY_ENTER])
	_ajouter_action("fermer", [KEY_ESCAPE])


func _configurer_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	musique_player = AudioStreamPlayer.new()
	musique_player.stream = load("res://assets/audio/musique.wav")
	musique_player.volume_db = -18.0
	add_child(musique_player)
	musique_player.finished.connect(func(): musique_player.play())
	musique_player.play()
	ambiance_player = AudioStreamPlayer.new()
	ambiance_player.stream = load("res://assets/audio/generateur.wav")
	ambiance_player.volume_db = -24.0
	add_child(ambiance_player)
	ambiance_player.finished.connect(func(): ambiance_player.play())
	ambiance_player.play()
	klaxon_player = AudioStreamPlayer.new()
	klaxon_player.stream = load("res://assets/audio/klaxon.wav")
	add_child(klaxon_player)


func _ajouter_action(nom: String, touches: Array) -> void:
	if not InputMap.has_action(nom):
		InputMap.add_action(nom)
	for touche in touches:
		var event := InputEventKey.new()
		event.physical_keycode = touche
		InputMap.action_add_event(nom, event)


func _charger_donnees() -> void:
	var quartier: Dictionary = _lire_json("res://data/quartier.json")
	locations = quartier.get("lieux", [])
	var personnes: Dictionary = _lire_json("res://data/pnj.json")
	pnjs = personnes.get("pnjs", [])
	items = _lire_json("res://data/items.json").get("items", {})
	var quetes_data: Dictionary = _lire_json("res://data/quetes.json")
	state.quetes.setup(quetes_data.get("quetes", []))
	var radio_data: Dictionary = _lire_json("res://data/radio.json")
	state.radio.setup(radio_data.get("stations", []))


func _lire_json(chemin: String):
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	if fichier == null:
		push_error("Impossible de lire " + chemin)
		return {}
	var data: Variant = JSON.parse_string(fichier.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("JSON invalide : " + chemin)
		return {}
	return data


func _process(delta: float) -> void:
	if fin_active:
		return
	temps_accumule += delta
	if temps_accumule < 1.5:
		return
	temps_accumule = 0.0
	state.avancer_temps(1)
	_actualiser_ambiance()
	if state.ivresse.est_ko() and not blackout_en_cours:
		_gerer_blackout()
	_verifier_fin()


func _actualiser_ambiance() -> void:
	var h: int = state.heure
	var n: bool = h >= 18 or h < 6
	var d: bool = (h >= 18 and h < 20) or h >= 22 or h < 2
	var p: bool = state.jour % 3 == 0
	world.set_ambiance(n, d, p)
	if ambiance_player:
		ambiance_player.volume_db = -12.0 if d else -24.0
	player.multiplicateur = 0.75 if p else 1.0
	match state.ivresse.palier():
		1:
			player.couleur = Color("#ffd166")
		2:
			player.couleur = Color("#f4a261")
		3:
			player.couleur = Color("#e76f51")
		4:
			player.couleur = Color("#ef476f")
		5:
			player.couleur = Color("#9d4edd")
		6:
			player.couleur = Color("#8d99ae")
		_:
			player.couleur = Color("#ffd166")
	hud.mettre_a_jour_ivresse(state.ivresse.intensite_visuelle(), player.couleur)


func _rafraichir() -> void:
	var momo: String = "OK" if state.wallet.reseau_connecte else "COUPÉ"
	var texte: String = "Jour %d • %02d:%02d • %d FCFA • MoMo %s\n%s • Stress %s • Chaleur %s • Inflation ×%.2f" % [
		state.jour,
		state.heure,
		state.minute,
		state.wallet.solde,
		momo,
		state.ivresse.palier_nom(),
		state.stress.statut(),
		state.chaleur.statut(),
		state.inflation
	]
	hud.mettre_a_jour(texte, state.quetes.texte_resume())


func _sur_message(texte: String) -> void:
	hud.afficher_message(texte)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and not hud.dialogue_visible():
		_interagir_proche()
	elif event.is_action_pressed("fermer") and hud.dialogue_visible():
		hud.fermer_dialogue()


func _position_lieu(id: String) -> Vector2:
	for location in locations:
		if location["id"] == id:
			var pos: Array = location["position"]
			return Vector2(float(pos[0]), float(pos[1]))
	return Vector2.ZERO


func _lieu_par_id(id: String):
	for location in locations:
		if location["id"] == id:
			return location
	return {}


func _interagir_proche() -> void:
	var plus_proche: Dictionary = {}
	var distance_min: float = 110.0
	for location in locations:
		var distance: float = player.position.distance_to(_position_lieu(location["id"]))
		if distance < distance_min:
			distance_min = distance
			plus_proche = location
	if plus_proche.is_empty():
		hud.afficher_message("Approche d’un lieu puis appuie sur E.")
		return
	_ouvrir_lieu(plus_proche)


func _ouvrir_lieu(location: Dictionary) -> void:
	if location.is_empty():
		hud.fermer_dialogue()
		return
	lieu_courant = location
	if klaxon_player:
		klaxon_player.play()
	match str(location["id"]):
		"maison":
			_menu_maison()
		"marche":
			_menu_marche()
		"marche_nuit":
			_menu_marche_nuit()
		"concessionnaire":
			_menu_concessionnaire()
		"bureau":
			_menu_bureau()
		"maquis":
			_menu_maquis()
		"carrefour":
			_menu_carrefour()
		"gare":
			_menu_gare()
		"barrage":
			_menu_barrage()
		"eglise":
			_menu_eglise()
		"marabout":
			_menu_marabout()
		"mairie":
			_menu_mairie()
		"coiffeur":
			_menu_coiffeur()
		"zone_lien":
			_menu_zone_lien()
		"plage":
			_menu_plage()


func _menu_lieu(location: Dictionary, options: Array) -> void:
	var texte: String = str(location.get("description", ""))
	var pnj: String = _texte_pnj(str(location["id"]))
	if pnj != "":
		texte += "\n\n" + pnj
	texte = DialogueFxScript.deformer(texte, state.ivresse.palier())
	hud.afficher_dialogue(str(location["nom"]), texte, options)


func _texte_pnj(lieu_id: String) -> String:
	for pnj in pnjs:
		if pnj["lieu"] == lieu_id:
			var salut: String = PnjScript.salutation(pnj, state.heure, state.wallet.solde, state.ivresse.palier(), state.tenue)
			return "%s (%s) : %s" % [pnj["nom"], pnj["role"], salut]
	return ""


func _menu_maison() -> void:
	var options: Array = [
		{"id": "maison_reposer", "label": "Se reposer 8 h"},
		{"id": "maison_sauvegarder", "label": "Sauvegarder"},
		{"id": "maison_charger", "label": "Charger la sauvegarde"},
		{"id": "maison_momo", "label": "Mobile Money"},
		{"id": "maison_tontine", "label": "Tontine du quartier"},
		{"id": "maison_radio", "label": "Radio FM locale"},
		{"id": "maison_reunion", "label": "Réunion familiale"},
		{"id": "maison_solidarite", "label": "Aider un voisin (entraide)"},
		{"id": "maison_ardoise", "label": "Noter une ardoise"},
		{"id": "fermer", "label": "Fermer"}
	]
	if state.wallet.solde >= 100000:
		options.insert(3, {"id": "maison_choisir_fin", "label": "Faire le point sur ta vie"})
	_menu_lieu(lieu_courant, options)


func _menu_momo() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "momo_famille", "label": "Envoyer 2 000 FCFA à la famille"},
		{"id": "momo_arnaque", "label": "Vérifier un message suspect"},
		{"id": "fermer", "label": "Fermer"}
	])


func _menu_tontine() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "tontine_rejoindre", "label": "Rejoindre la tontine"},
		{"id": "tontine_cotiser", "label": "Cotiser 1 000 FCFA"},
		{"id": "fermer", "label": "Fermer"}
	])


func _menu_radio() -> void:
	var station: Dictionary = state.radio.station_courante()
	var programme: Dictionary = state.radio.programme_courant(state.heure)
	if station.is_empty() or programme.is_empty():
		hud.afficher_message("Radio FM indisponible.")
		return
	var texte: String = "%s\n%s\n\n%s" % [station["nom"], programme["titre"], programme["texte"]]
	hud.afficher_dialogue("Radio FM locale", texte, [
		{"id": "radio_ecouter", "label": "Écouter le programme"},
		{"id": "radio_changer", "label": "Changer de station"},
		{"id": "fermer", "label": "Fermer"}
	])


func _menu_reunion() -> void:
	var texte: String = "Réputation familiale : %s\nChoisis ta posture pour la réunion." % state.reputation.titre()
	hud.afficher_dialogue("Réunion familiale", texte, [
		{"id": "reunion_ecouter", "label": "Écouter les comparisons de la diaspora"},
		{"id": "reunion_aider", "label": "Participer et aider (500 FCFA)"},
		{"id": "reunion_refuser", "label": "Refuser poliment"},
		{"id": "fermer", "label": "Fermer"}
	])


func _menu_marche() -> void:
	var options: Array = []
	if not state.quetes.est_active("poisson") and not state.quetes.terminees.has("poisson"):
		options.append({"id": "marche_demarrer_poisson", "label": "Démarrer : le poisson du marché"})
	options.append({"id": "marche_acheter", "label": "Acheter un poisson braisé"})
	options.append({"id": "marche_credit_riz", "label": "Acheter du riz à crédit (1 000 FCFA)"})
	options.append({"id": "marche_remboursement", "label": "Rembourser la boutiquière (1 000 FCFA)"})
	options.append({"id": "marche_change", "label": "Changer des gros billets"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_marche_nuit() -> void:
	var options: Array = []
	if not state.quetes.est_active("marche_nuit") and not state.quetes.terminees.has("marche_nuit"):
		options.append({"id": "nuit_demarrer", "label": "Démarrer : le marché de nuit"})
	options.append({"id": "nuit_rapid", "label": "Affaire rapide (+1 200 FCFA, stress +5)"})
	options.append({"id": "nuit_patient", "label": "Attendre la bonne nuit (gain ou perte)"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_concessionnaire() -> void:
	var options: Array = []
	if not state.quetes.est_active("voiture") and not state.quetes.terminees.has("voiture"):
		options.append({"id": "concessionnaire_demarrer", "label": "Démarrer : ma première voiture"})
	options.append({"id": "concessionnaire_acheter", "label": "Acheter une voiture (50 000 FCFA)"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_bureau() -> void:
	var options: Array = []
	if not state.quetes.est_active("stage") and not state.quetes.terminees.has("stage"):
		options.append({"id": "bureau_demarrer_stage", "label": "Postuler au stage (CV + entretien)"})
	elif state.quetes.est_active("stage"):
		options.append({"id": "bureau_avancer_stage", "label": "Avancer le stage"})
	options.append({"id": "bureau_cv", "label": "Remplir son CV"})
	options.append({"id": "bureau_entretien", "label": "Passer un entretien"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_entretien() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "entretien_honnete", "label": "Répondre avec honnêteté"},
		{"id": "entretien_menteur", "label": "Mentir pour impressionner"},
		{"id": "fermer", "label": "Fermer"}
	])


func _menu_maquis() -> void:
	var options: Array = [
		{"id": "maquis_boire_biere", "label": "Boire une bière locale"},
		{"id": "maquis_boire_vin", "label": "Boire du vin de palme"},
		{"id": "maquis_boire_frelate", "label": "Boire un alcool frelaté"},
		{"id": "fermer", "label": "Fermer"}
	]
	if not state.quetes.est_active("maquis") and not state.quetes.terminees.has("maquis"):
		options.insert(0, {"id": "maquis_demarrer", "label": "Démarrer : la tournée qui dérape"})
	elif state.quetes.est_active("maquis") and int(state.quetes.etapes["maquis"]) >= 4:
		options.insert(0, {"id": "maquis_embrouille", "label": "Gérer l’embrouille"})
	_menu_lieu(lieu_courant, options)


func _menu_carrefour() -> void:
	var options: Array = []
	if state.inventaire.has("poisson"):
		options.append({"id": "carrefour_vendre", "label": "Revendre le poisson braisé"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_gare() -> void:
	var options: Array = []
	if not state.quetes.est_active("braquage") and not state.quetes.terminees.has("braquage"):
		options.append({"id": "gare_demarrer_braquage", "label": "Démarrer : le coup du car de ligne"})
	elif state.quetes.est_active("braquage"):
		options.append({"id": "gare_avancer_braquage", "label": "Avancer le coup"})
	if state.quetes.est_active("braquage") and not state.complice_recrute:
		options.append({"id": "gare_complice", "label": "Recruter un complice (1 000 FCFA)"})
	options.append({"id": "gare_voyager", "label": "Voyager en taxi jaune partagé"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_eglise() -> void:
	var options: Array = []
	if not state.quetes.est_active("reveil") and not state.quetes.terminees.has("reveil"):
		options.append({"id": "eglise_demarrer", "label": "Démarrer : le réveil bruyant"})
	options.append({"id": "eglise_don", "label": "Assister au réveil avec don (500 FCFA)"})
	options.append({"id": "eglise_sans_don", "label": "Assister sans donner"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_marabout() -> void:
	var options: Array = []
	if not state.quetes.est_active("fetiche") and not state.quetes.terminees.has("fetiche"):
		options.append({"id": "marabout_demarrer", "label": "Démarrer : le fétiche du marabout"})
	options.append({"id": "marabout_fetiche", "label": "Acheter un fétiche (1 000 FCFA)"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_mairie() -> void:
	var options: Array = []
	if not state.quetes.est_active("mariage") and not state.quetes.terminees.has("mariage"):
		options.append({"id": "mairie_demarrer", "label": "Démarrer : mariage express"})
	options.append({"id": "mairie_sobre", "label": "Mariage sobre (1 000 FCFA)"})
	options.append({"id": "mairie_fete", "label": "Grande fête (2 000 FCFA)"})
	options.append({"id": "mairie_diaspora", "label": "Cérémonie diaspora (3 000 FCFA)"})
	options.append({"id": "mairie_deuil", "label": "Participer à un deuil express"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_deuil() -> void:
	var options: Array = []
	if not state.quetes.est_active("deuil") and not state.quetes.terminees.has("deuil"):
		options.append({"id": "deuil_demarrer", "label": "Démarrer : funérailles express"})
	options.append({"id": "deuil_don", "label": "Faire un don (1 000 FCFA)"})
	options.append({"id": "deuil_aide", "label": "Apporter son aide à la communauté"})
	options.append({"id": "deuil_refuser", "label": "Refuser poliment"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_coiffeur() -> void:
	var options: Array = []
	if not state.quetes.est_active("coiffure") and not state.quetes.terminees.has("coiffure"):
		options.append({"id": "coiffeur_demarrer", "label": "Démarrer : petit boulot de coiffure"})
	options.append({"id": "coiffeur_tenue", "label": "Acheter une tenue chic (1 000 FCFA)"})
	options.append({"id": "coiffeur_travailler", "label": "Travailler une journée (+1 500 FCFA)"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_zone_lien() -> void:
	var options: Array = []
	if not state.quetes.est_active("lien") and not state.quetes.terminees.has("lien"):
		options.append({"id": "zone_demarrer", "label": "Démarrer : faire le lien"})
	options.append({"id": "zone_honnete", "label": "Faire un lien honnête (+500 FCFA)"})
	options.append({"id": "zone_risk", "label": "Faire un lien risqué (+1 500 FCFA, chaleur +20)"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_plage() -> void:
	var options: Array = []
	if not state.quetes.est_active("plage") and not state.quetes.terminees.has("plage"):
		options.append({"id": "plage_demarrer", "label": "Démarrer : souffler à la mer"})
	options.append({"id": "plage_calme", "label": "Après-midi calme (stress -25)"})
	options.append({"id": "plage_peche", "label": "Pêche au bord de l’eau (aléa)"})
	options.append({"id": "fermer", "label": "Fermer"})
	_menu_lieu(lieu_courant, options)


func _menu_voyage() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "voyage_maison", "label": "Maison — 1 000 FCFA, 60 min"},
		{"id": "voyage_marche", "label": "Marché — 1 000 FCFA, 60 min"},
		{"id": "voyage_maquis", "label": "Maquis — 1 500 FCFA, 90 min"},
		{"id": "voyage_carrefour", "label": "Carrefour — 1 000 FCFA, 60 min"},
		{"id": "voyage_barrage", "label": "Barrage — 1 500 FCFA, 90 min"},
		{"id": "voyage_bendskin", "label": "Bendskin vers le maquis — 500 FCFA, 30 min, risque"},
		{"id": "voyage_car", "label": "Car de voyage vers la plage — 1 000 FCFA, 120 min"},
		{"id": "fermer", "label": "Fermer"}
	])


func _menu_barrage() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "barrage_papiers", "label": "Montrer les papiers"},
		{"id": "barrage_negocier", "label": "Négocier un billet de motivation (2 000 FCFA)"},
		{"id": "barrage_fuir", "label": "Fuir le barrage"},
		{"id": "fermer", "label": "Fermer"}
	])


func _sur_choix(id: String) -> void:
	match id:
		"fermer":
			hud.fermer_dialogue()
		"retour_lieu":
			if lieu_courant.is_empty():
				hud.fermer_dialogue()
			else:
				_ouvrir_lieu(lieu_courant)
		"maison_reposer":
			_reposer()
		"maison_sauvegarder":
			_sauvegarder()
		"maison_charger":
			_charger()
		"maison_solidarite":
			_solidarite()
		"maison_ardoise":
			_noter_ardoise()
		"maison_momo":
			_menu_momo()
		"maison_tontine":
			_menu_tontine()
		"maison_radio":
			_menu_radio()
		"maison_reunion":
			_menu_reunion()
		"reunion_ecouter":
			_reunion("ecouter")
		"reunion_aider":
			_reunion("aider")
		"reunion_refuser":
			_reunion("refuser")
		"radio_ecouter":
			_ecouter_radio()
		"radio_changer":
			_changer_radio()
		"tontine_rejoindre":
			_rejoindre_tontine()
		"tontine_cotiser":
			_cotiser_tontine()
		"momo_famille":
			_transfert_famille()
		"momo_arnaque":
			_verifier_arnaque()
		"maison_choisir_fin":
			_menu_fin()
		"fin_noteable":
			_afficher_fin("Fin — Grand notable corrompu", "Tu as intégré le système. Riche, influent, mais les potes du quartier ne répondent plus.")
		"fin_entrepreneur":
			_afficher_fin("Fin — Entrepreneur respecté", "Ton commerce tient debout. Le quartier te respecte et tu as gardé tes valeurs.")
		"fin_cavale":
			_afficher_fin("Fin — Légende en cavale", "Le grand coup a fait de toi une légende, mais tu vis libre et recherché.")
		"fin_exil":
			_afficher_fin("Fin — Disparaître en exil", "Tu as assez pour partir vers la diaspora. Une fin mélancolique, mais libératrice.")
		"marche_demarrer_poisson":
			_demarrer_quete("poisson")
		"marche_acheter":
			_acheter_poisson()
		"nuit_demarrer":
			_demarrer_quete("marche_nuit")
		"nuit_rapid":
			_vendre_marche_nuit("rapid")
		"nuit_patient":
			_vendre_marche_nuit("patient")
		"concessionnaire_demarrer":
			_demarrer_quete("voiture")
		"concessionnaire_acheter":
			_acheter_voiture()
		"marche_credit_riz":
			_acheter_riz_credit()
		"marche_remboursement":
			_rembourser_boutique()
		"marche_change":
			_changer_billets()
		"bureau_demarrer_stage":
			_demarrer_quete("stage")
		"bureau_avancer_stage":
			_avancer_stage()
		"bureau_cv":
			_remplir_cv()
		"bureau_entretien":
			_menu_entretien()
		"entretien_honnete":
			_passer_entretien("honnete")
		"entretien_menteur":
			_passer_entretien("menteur")
		"maquis_demarrer":
			_demarrer_quete("maquis")
		"maquis_boire_biere":
			_boire("biere")
		"maquis_boire_vin":
			_boire("vin")
		"maquis_boire_frelate":
			_boire("frelate")
		"maquis_embrouille":
			_menu_embrouille()
		"embrouille_calmer":
			_calmer_embrouille()
		"embrouille_escalader":
			_escalader_embrouille()
		"carrefour_vendre":
			_vendre_poisson()
		"gare_demarrer_braquage":
			_demarrer_quete("braquage")
		"gare_avancer_braquage":
			_avancer_braquage()
		"gare_complice":
			_recruter_complice()
		"gare_voyager":
			_menu_voyage()
		"voyage_maison":
			_voyager("maison", 1000, 60)
		"voyage_marche":
			_voyager("marche", 1000, 60)
		"voyage_maquis":
			_voyager("maquis", 1500, 90)
		"voyage_carrefour":
			_voyager("carrefour", 1000, 60)
		"voyage_barrage":
			_voyager("barrage", 1500, 90)
		"voyage_bendskin":
			_voyager("maquis", 500, 30, "bendskin")
		"voyage_car":
			_voyager("plage", 1000, 120, "car")
		"barrage_papiers":
			_montrer_papiers()
		"barrage_negocier":
			_negocier_barrage()
		"barrage_fuir":
			_fuir_barrage()
		"eglise_demarrer":
			_demarrer_quete("reveil")
		"eglise_don":
			_assister_reveil(true)
		"eglise_sans_don":
			_assister_reveil(false)
		"marabout_demarrer":
			_demarrer_quete("fetiche")
		"marabout_fetiche":
			_acheter_fetiche()
		"mairie_demarrer":
			_demarrer_quete("mariage")
		"mairie_sobre":
			_mariage("sobre")
		"mairie_fete":
			_mariage("fete")
		"mairie_diaspora":
			_mariage("diaspora")
		"mairie_deuil":
			_menu_deuil()
		"deuil_demarrer":
			_demarrer_quete("deuil")
		"deuil_don":
			_funerailles("don")
		"deuil_aide":
			_funerailles("aide")
		"deuil_refuser":
			_funerailles("refuser")
		"coiffeur_demarrer":
			_demarrer_quete("coiffure")
		"coiffeur_tenue":
			_acheter_tenue()
		"coiffeur_travailler":
			_travailler_coiffure()
		"zone_demarrer":
			_demarrer_quete("lien")
		"zone_honnete":
			_faire_lien("honnete")
		"zone_risk":
			_faire_lien("risk")
		"plage_demarrer":
			_demarrer_quete("plage")
		"plage_calme":
			_aller_plage("calme")
		"plage_peche":
			_aller_plage("peche")


func _demarrer_quete(id: String) -> void:
	if state.quetes.demarrer(id):
		var definition: Dictionary = state.quetes.definitions.get(id, {})
		_resultat("Quête démarrée", str(definition.get("description", "")))
	else:
		_resultat("Quête", "Cette quête est déjà active ou terminée.")


func _definition_quete(id: String) -> Dictionary:
	return state.quetes.definitions.get(id, {})


func _reunion(choix: String) -> void:
	var resultat: Dictionary = state.reunion_famille(choix)
	_resultat("Réunion familiale", str(resultat["message"]))


func _ecouter_radio() -> void:
	var station: Dictionary = state.radio.station_courante()
	var programme: Dictionary = state.radio.programme_courant(state.heure)
	if station.is_empty() or programme.is_empty():
		return
	_resultat("Radio FM — " + str(station["nom"]), str(programme["texte"]))


func _changer_radio() -> void:
	state.radio.changer_station()
	state.notifier()
	_menu_radio()


func _rejoindre_tontine() -> void:
	var resultat: Dictionary = state.rejoindre_tontine()
	_resultat("Tontine", str(resultat["message"]))


func _cotiser_tontine() -> void:
	var resultat: Dictionary = state.cotiser_tontine()
	_resultat("Tontine", str(resultat["message"]))


func _acheter_riz_credit() -> void:
	var resultat: Dictionary = state.acheter_a_credit("Riz", 1000)
	_resultat("Boutique", str(resultat["message"]))


func _rembourser_boutique() -> void:
	var resultat: Dictionary = state.rembourser_boutique(1000)
	_resultat("Boutique", str(resultat["message"]))


func _transfert_famille() -> void:
	var resultat: Dictionary = state.transfert_mobile(2000)
	_resultat("Mobile Money", str(resultat["message"]))


func _verifier_arnaque() -> void:
	var resultat: Dictionary = state.simuler_arnaque_mobile()
	_resultat("Mobile Money", str(resultat["message"]))


func _reposer() -> void:
	state.avancer_temps(480)
	state.stress.reduire(25)
	state.ivresse.gueule_bois = maxf(0.0, state.ivresse.gueule_bois - 20.0)
	state.notifier()
	_resultat("Repos", "Tu as dormi 8 h. Le quartier continue sans toi.")


func _solidarite() -> void:
	if state.quetes.terminees.has("solidarite"):
		_resultat("Entraide", "Tu as déjà participé à l’entraide de quartier.")
		return
	if not state.quetes.est_active("solidarite"):
		state.quetes.demarrer("solidarite")
	state.avancer_temps(120)
	state.stress.reduire(20)
	state.reputation.ajuster("quartier", 10)
	state.quetes.completer("solidarite")
	state.notifier()
	_resultat("Entraide de quartier", "Tu as aidé un voisin. Stress réduit et solidarité renforcée.")


func _acheter_voiture() -> void:
	var resultat: Dictionary = state.acheter_voiture()
	_resultat("Concessionnaire", str(resultat["message"]))


func _changer_billets() -> void:
	var resultat: Dictionary = state.changer_gros_billets()
	_resultat("Marché", str(resultat["message"]))


func _noter_ardoise() -> void:
	state.noter_ardoise("Point de quartier")
	_resultat("Maison", "Ardoise notée.")


func _remplir_cv() -> void:
	var resultat: Dictionary = state.remplir_cv()
	_resultat("Bâton & Fils", str(resultat["message"]))


func _passer_entretien(choix: String) -> void:
	var resultat: Dictionary = state.passer_entretien(choix)
	_resultat("Entretien", str(resultat["message"]))


func _recruter_complice() -> void:
	var resultat: Dictionary = state.recruter_complice()
	_resultat("Gare routière", str(resultat["message"]))


func _vendre_marche_nuit(choix: String) -> void:
	var resultat: Dictionary = state.vendre_marche_nuit(choix)
	_resultat("Marché de Nuit", str(resultat["message"]))


func _acheter_poisson() -> void:
	var prix: int = int(2000.0 * state.inflation)
	if state.depenser(prix, "Poisson braisé"):
		state.inventaire.append("poisson")
		state.notifier()
		_resultat("Marché", "Poisson braisé acheté pour %d FCFA." % prix)
	else:
		_resultat("Marché", "Pas assez d’argent pour le poisson.")


func _vendre_poisson() -> void:
	if not state.inventaire.has("poisson"):
		_resultat("Carrefour", "Tu n’as pas de poisson à revendre.")
		return
	state.inventaire.erase("poisson")
	var prix: int = int(4500.0 * state.inflation)
	state.gagner(prix, "Revente du poisson braisé")
	if state.quetes.est_active("poisson"):
		state.quetes.completer("poisson")
		state.reputation.ajuster("quartier", 5)
		state.notifier()
		_resultat("Coup de débrouille", "Quête terminée : poisson revendu %d FCFA. Réputation de finaud." % prix)
	else:
		_resultat("Carrefour", "Poisson revendu %d FCFA." % prix)


func _boire(item_id: String) -> void:
	var item: Dictionary = items.get(item_id, {})
	if item.is_empty():
		return
	var prix: int = int(float(item["prix"]) * state.inflation)
	if not state.depenser(prix, str(item["nom"])):
		_resultat("Maquis", "Pas assez d’argent pour cette boisson.")
		return
	state.boire(float(item["alcool"]), item_id == "frelate")
	if state.quetes.est_active("maquis") and int(state.quetes.etapes["maquis"]) < 4:
		state.quetes.avancer("maquis")
		state.notifier()
	if state.ivresse.est_ko():
		_gerer_blackout()
	else:
		_resultat("Maquis", "%s bue. Palier : %s" % [item["nom"], state.ivresse.palier_nom()])


func _menu_embrouille() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "embrouille_calmer", "label": "Calmer l’embrouille"},
		{"id": "embrouille_escalader", "label": "Escalader"},
		{"id": "fermer", "label": "Fermer"}
	])


func _calmer_embrouille() -> void:
	state.quetes.completer("maquis")
	state.reputation.ajuster("quartier", 5)
	state.stress.reduire(10)
	state.notifier()
	_resultat("Embrouille calmée", "La tournée continue. Le quartier te voit comme un médiateur.")


func _escalader_embrouille() -> void:
	state.quetes.completer("maquis")
	state.notifier()
	if state.ivresse.palier() >= 4:
		_gerer_blackout()
	else:
		state.reputation.ajuster("quartier", 2)
		state.notifier()
		_resultat("Embrouille", "Tu escalades, mais tu restes debout. Le comptoir retient ta sortie.")


func _gerer_blackout() -> void:
	if blackout_en_cours:
		return
	blackout_en_cours = true
	state.avancer_temps(120)
	var perdu: int = mini(2000, state.wallet.solde)
	state.wallet.solde -= perdu
	state.reputation.ajuster("quartier", -10)
	state.chaleur.ajouter(10)
	state.rumeurs.append("Jour %d : vol et bagarre au maquis." % state.jour)
	if state.journal.size() > 2:
		state.journal = state.journal.slice(0, state.journal.size() - 2)
	state.effacer_ardoises()
	player.position = _position_lieu("maquis")
	state.ivresse.reveiller()
	state.notifier()
	blackout_en_cours = false
	_resultat("Trou noir", "Tu te réveilles au maquis, gueule de bois. %d FCFA disparus. Une rumeur court dans le quartier." % perdu)


func _avancer_stage() -> void:
	if not state.quetes.est_active("stage"):
		_resultat("Stage", "Quête non active.")
		return
	var etape: int = int(state.quetes.etapes["stage"])
	match etape:
		1:
			state.avancer_temps(480)
			state.quetes.avancer("stage")
			state.stress.ajouter(10)
			state.notifier()
			_resultat("Stage", "Journée non payée. Le dossier traîne.")
		2:
			state.avancer_temps(480)
			state.quetes.avancer("stage")
			state.notifier()
			_resultat("Entretien", "Ton CV passe. Dernière étape : le salaire.")
		_:
			state.gagner(5000, "Salaire de stage")
			state.quetes.completer("stage")
			state.reputation.ajuster("famille", 5)
			state.obtenir_papiers()
			state.notifier()
			_resultat("Stage terminé", "5 000 FCFA reçus en retard. Pression familiale toujours présente.")


func _avancer_braquage() -> void:
	if not state.quetes.est_active("braquage"):
		_resultat("Coup du car", "Quête non active.")
		return
	var etape: int = int(state.quetes.etapes["braquage"])
	match etape:
		1:
			state.avancer_temps(60)
			state.quetes.avancer("braquage")
			state.notifier()
			_resultat("Repérage", "Horaires et itinéraire notés.")
		2:
			if state.chaleur.points >= 70:
				_resultat("Casse annulée", "Trop de chaleur policière. Abandon pour ne pas finir en prison.")
			else:
				state.gagner(20000, "Butin du car de ligne")
				var heat_casse: int = 40 if state.complice_recrute else 50
				state.chaleur.ajouter(heat_casse)
				state.quetes.avancer("braquage")
				state.notifier()
				var message_casse: String = "20 000 FCFA de butin. Chaleur : %s" % state.chaleur.statut()
				if state.complice_recrute:
					message_casse += " Complice présent : chaleur réduite."
				_resultat("Casse", message_casse)
		_:
			state.quetes.completer("braquage")
			state.reputation.ajuster("quartier", -5)
			state.notifier()
			_resultat("Recel", "Butin recouper. La légende du quartier grandit.")


func _aller_plage(choix: String) -> void:
	var resultat: Dictionary = state.aller_plage(choix)
	_resultat("Plage", str(resultat["message"]))


func _faire_lien(choix: String) -> void:
	var resultat: Dictionary = state.faire_lien(choix)
	_resultat("Zone de Lien", str(resultat["message"]))


func _funerailles(choix: String) -> void:
	var resultat: Dictionary = state.funerailles_express(choix)
	_resultat("Mairie", str(resultat["message"]))


func _mariage(choix: String) -> void:
	var resultat: Dictionary = state.mariage_express(choix)
	_resultat("Mairie", str(resultat["message"]))


func _acheter_tenue() -> void:
	var resultat: Dictionary = state.acheter_tenue()
	_resultat("Salon de Coiffure", str(resultat["message"]))


func _travailler_coiffure() -> void:
	var resultat: Dictionary = state.travailler_coiffure()
	_resultat("Salon de Coiffure", str(resultat["message"]))


func _assister_reveil(don: bool) -> void:
	var resultat: Dictionary = state.assister_reveil(don)
	_resultat("Église du Réveil", str(resultat["message"]))


func _acheter_fetiche() -> void:
	var resultat: Dictionary = state.acheter_fetiche()
	_resultat("Marabout", str(resultat["message"]))


func _montrer_papiers() -> void:
	var resultat: Dictionary = state.montrer_papiers()
	_resultat("Barrage", str(resultat["message"]))


func _voyager(destination: String, cout: int, minutes: int, mode: String = "taxi") -> void:
	var resultat: Dictionary = state.voyager(cout, minutes, mode)
	if resultat["ok"]:
		player.position = _position_lieu(destination)
		_actualiser_ambiance()
	_resultat("Transport", str(resultat["message"]))


func _negocier_barrage() -> void:
	if state.depenser(2000, "Billet de motivation"):
		state.chaleur.apaiser(25)
		state.reputation.ajuster("police", -5)
		state.notifier()
		_resultat("Barrage", "Papiers acceptés. Chaleur réduite à %s." % state.chaleur.statut())
	else:
		_resultat("Barrage", "Pas assez pour le billet de motivation.")


func _fuir_barrage() -> void:
	state.chaleur.ajouter(20)
	state.stress.ajouter(10)
	state.notifier()
	_resultat("Cavale", "Tu as fui. Chaleur : %s." % state.chaleur.statut())


func _sauvegarder() -> void:
	var data: Dictionary = {
		"etat": state.exporter(),
		"position": [player.position.x, player.position.y]
	}
	var fichier := FileAccess.open("user://mboa_save.json", FileAccess.WRITE)
	if fichier == null:
		_resultat("Sauvegarde", "Impossible d’écrire la sauvegarde.")
		return
	fichier.store_string(JSON.stringify(data))
	_resultat("Sauvegarde", "Partie sauvegardée.")


func _charger() -> void:
	if not FileAccess.file_exists("user://mboa_save.json"):
		_resultat("Sauvegarde", "Aucune sauvegarde trouvée.")
		return
	var fichier := FileAccess.open("user://mboa_save.json", FileAccess.READ)
	var data: Variant = JSON.parse_string(fichier.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		_resultat("Sauvegarde", "Sauvegarde illisible.")
		return
	state.importer(data["etat"])
	var pos: Array = data.get("position", [140, 240])
	player.position = Vector2(float(pos[0]), float(pos[1]))
	_actualiser_ambiance()
	_resultat("Sauvegarde", "Partie chargée.")


func _menu_fin() -> void:
	_menu_lieu(lieu_courant, [
		{"id": "fin_noteable", "label": "Devenir grand notable corrompu"},
		{"id": "fin_entrepreneur", "label": "Devenir entrepreneur respecté"},
		{"id": "fin_cavale", "label": "Devenir légende en cavale"},
		{"id": "fin_exil", "label": "Disparaître en exil"},
		{"id": "fermer", "label": "Fermer"}
	])


func _afficher_fin(titre: String, texte: String) -> void:
	fin_active = true
	var bilan: String = "%s\n\nJour %d • %d FCFA • Réputation %s" % [texte, state.jour, state.wallet.solde, state.reputation.titre()]
	hud.afficher_dialogue(titre, bilan, [{"id": "fermer", "label": "Fermer"}])


func _verifier_fin() -> void:
	if fin_active:
		return
	if state.chaleur.statut() == "PRISON":
		_afficher_fin("Fin — Prison", "La chaleur policière est maximale. Le système te rattrape.")
	elif state.stress.statut() == "BURN_OUT":
		_afficher_fin("Fin — Burn out", "La fatigue mentale prend le dessus. Il faut souffler avant de tout perdre.")


func _resultat(titre: String, texte: String) -> void:
	texte = DialogueFxScript.deformer(texte, state.ivresse.palier())
	hud.afficher_dialogue(titre, texte, [
		{"id": "retour_lieu", "label": "Continuer"},
		{"id": "fermer", "label": "Fermer"}
	])


func _exit_tree() -> void:
	for player in [musique_player, ambiance_player, klaxon_player]:
		if player:
			player.stop()
			player.stream = null
