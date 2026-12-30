extends CanvasLayer

const ShaderIvresse = preload("res://shaders/ivresse.gdshader")

signal choix_demande(id: String)

var statut_label: Label
var message_label: Label
var quetes_label: Label
var dialogue_panel: Panel
var dialogue_titre: Label
var dialogue_texte: Label
var options_box: VBoxContainer
var effet_rect: ColorRect


func _ready() -> void:
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	effet_rect = ColorRect.new()
	root.add_child(effet_rect)
	effet_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effet_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var materiel := ShaderMaterial.new()
	materiel.shader = ShaderIvresse
	effet_rect.material = materiel

	_make_panel(root, Rect2(12, 12, 1256, 64), Color(0.05, 0.07, 0.10, 0.95))
	statut_label = _make_label(root, "", Vector2(24, 24), Vector2(1230, 40), 16)

	_make_panel(root, Rect2(12, 644, 1256, 64), Color(0.05, 0.07, 0.10, 0.95))
	message_label = _make_label(root, "", Vector2(24, 656), Vector2(1230, 40), 16)

	_make_panel(root, Rect2(944, 88, 324, 544), Color(0.05, 0.07, 0.10, 0.90))
	quetes_label = _make_label(root, "", Vector2(956, 100), Vector2(300, 520), 15)
	quetes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	dialogue_panel = _make_panel(root, Rect2(220, 140, 840, 420), Color(0.08, 0.10, 0.14, 0.98))
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	dialogue_panel.visible = false

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(20, 20)
	vbox.size = Vector2(800, 380)
	dialogue_panel.add_child(vbox)

	dialogue_titre = Label.new()
	dialogue_titre.add_theme_font_size_override("font_size", 22)
	vbox.add_child(dialogue_titre)

	dialogue_texte = Label.new()
	dialogue_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_texte.custom_minimum_size = Vector2(800, 130)
	dialogue_texte.add_theme_font_size_override("font_size", 17)
	vbox.add_child(dialogue_texte)

	options_box = VBoxContainer.new()
	vbox.add_child(options_box)


func _make_panel(parent: Control, rect: Rect2, couleur: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = couleur
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _make_label(parent: Control, texte: String, pos: Vector2, taille: Vector2, taille_police: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = taille
	label.text = texte
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", taille_police)
	parent.add_child(label)
	return label


func mettre_a_jour_ivresse(intensite: float, teinte: Color) -> void:
	if effet_rect == null or effet_rect.material == null:
		return
	var materiel := effet_rect.material as ShaderMaterial
	materiel.set_shader_parameter("intensite", intensite)
	materiel.set_shader_parameter("teinte", teinte)


func mettre_a_jour(texte_statut: String, texte_quetes: String) -> void:
	statut_label.text = texte_statut
	quetes_label.text = "QUÊTES\n\n" + texte_quetes


func afficher_message(texte: String) -> void:
	message_label.text = texte


func afficher_dialogue(titre: String, texte: String, options: Array) -> void:
	dialogue_panel.visible = true
	dialogue_titre.text = titre
	dialogue_texte.text = texte
	for enfant in options_box.get_children():
		options_box.remove_child(enfant)
		enfant.queue_free()
	for option in options:
		var bouton := Button.new()
		bouton.text = str(option["label"])
		bouton.pressed.connect(_sur_bouton.bind(str(option["id"])))
		options_box.add_child(bouton)


func fermer_dialogue() -> void:
	dialogue_panel.visible = false


func dialogue_visible() -> bool:
	return dialogue_panel.visible


func _sur_bouton(id: String) -> void:
	choix_demande.emit(id)
