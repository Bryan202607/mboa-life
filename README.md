# MBOA LIFE — MVP

MVP 2D satirique inspiré du dossier de pré-production **MBOA LIFE**. Projet Godot 4.3, sans dépendance externe.

## Lancer le jeu

Ouvre le projet avec Godot 4.3 ou supérieur, puis lance `scenes/Main.tscn`.

En ligne de commande :

```bash
godot --path .
```

## Contrôles

- **WASD** ou **flèches** : se déplacer.
- **E** ou **Entrée** : interagir avec un lieu proche.
- **Échap** : fermer un dialogue.
- **Tactile** : joystick virtuel dans le coin inférieur gauche.

## Contenu du MVP

- 15 lieux : maison, marché central, marché de nuit, bureau, maquis, concessionnaire, carrefour, gare routière, barrage, église du réveil, marabout, mairie, salon de coiffure, zone de lien et plage.
- 11 PNJ avec dialogues et secrets révélés au palier **Bavard**.
- PNJ réactifs à l’heure, à la tenue, au solde et à l’ivresse, avec tenue chic achetable au salon.
- Dialogues déformés aux paliers **Arrogant**, **Titubant** et **gueule de bois**.
- Vignette visuelle pulsée dont l’intensité suit le taux d’alcool.
- 14 quêtes : stage non payé, revente de poisson, tournée au maquis, coup du car, entraide, réveil bruyant, fétiche du marabout, mariage express, petit boulot de coiffure, faire le lien, souffler à la mer, funérailles express, marché de nuit et ma première voiture.
- Machines à états : ivresse, solde/Mobile Money, réputation, chaleur policière et stress.
- Transferts Mobile Money avec frais, coupures réseau et arnaques simulées.
- Tontine rotative avec cotisations et gain, plus crédit boutique avec dette et remboursements.
- Radio FM locale avec deux stations, programmes selon l’heure et changement de station sauvegardé.
- Réunions familiales avec trois postures, effets sur la réputation et le stress, une fois par jour.
- Lieux de foi et marabout avec dons, fétiches authentiques ou arnaques.
- Mairie avec mariages express et salon de coiffure avec petit boulot quotidien.
- Zone de lien avec courtage informel : commission honnête ou risquée et gestion de la chaleur.
- Plage avec après-midis calme et pêche avec aléa de marée.
- Mairie avec funérailles express : don, aide communautaire ou refus, une fois par jour.
- Marché de nuit avec affaires rapides ou attente de la bonne nuit, avec gains ou pertes.
- Concessionnaire avec achat d’une voiture d’occasion pour 50 000 FCFA et quête « Ma première voiture ».
- Voiture personnelle : trajets en taxi jaune partagé à moitié prix et 30 minutes gagnées.
- Transports spéciaux : bendskin risqué (accident possible selon le jour) et car de voyage vers la plage.
- Change de gros billets au marché : monnaie introuvable certains jours, une opération par jour.
- Ardoises de quartier notées à la maison et effacées lors d’un trou noir.
- CV et entretien d’embauche au bureau : honnêteté ou mensonge avec effets sur la réputation et le stress.
- Recrutement d’un complice à la gare pour réduire la chaleur lors du braquage.
- Ambiance audio procédurale : musique, klaxon et générateur, désactivée en mode headless.
- Papiers en règle obtenus après le stage, contrôle au barrage et transports en taxi jaune partagé payant.
- Trou noir avec objets perdus, gueule de bois et rumeurs.
- Délestage, nuit et pluie qui réduisent la vitesse du joueur.
- Sauvegarde locale dans `user://mboa_save.json`.
- 4 fins au choix lorsque le solde atteint 100 000 FCFA, plus les fins Prison et Burn out.

## Tests

```bash
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/test_runner.gd
```

La CI GitHub Actions exécute l’import Godot, la validation JSON et les **106 tests automatisés**.

## Builds PC et Android debug

Avec les templates d’export Godot 4.3, Java 21 et le SDK Android debug installés :

```bash
mkdir -p build/linux build/windows build/android
godot --headless --path . --export-release "Linux" build/linux/mboa-life.x86_64
godot --headless --path . --export-release "Windows Desktop" build/windows/mboa-life.exe
godot --headless --path . --export-debug "Android" build/android/mboa-life.apk
apksigner verify --verbose build/android/mboa-life.apk
```

L’APK Android utilise le keystore de debug standard. Aucun keystore de release n’est inclus et aucune publication n’est effectuée.

La CI produit les artifacts `mboa-life-pc` et `mboa-life-android`, avec les archives ZIP correspondantes.

## Structure

```text
scenes/Main.tscn          Scène principale
scripts/main.gd           Interactions, quêtes, sauvegarde et fins
scripts/world.gd          Quartier dessiné et ambiance
scripts/player.gd         Déplacement clavier/tactile
scripts/hud.gd            Interface et dialogues
scripts/systems/          Machines à états et gestion des quêtes
data/                     Contenus JSON
tests/test_runner.gd      Tests automatisés
export_presets.cfg        Presets Linux, Windows et Android debug
shaders/ivresse.gdshader  Shader de vignette d’ivresse
docs/preview.png          Aperçu conceptuel du quartier
docs/preview-ivresse.png  Aperçu du système d’ivresse
docs/preview-shader.png   Aperçu de la vignette d’ivresse
docs/preview-momo.png     Aperçu du Mobile Money
docs/preview-tontine.png  Aperçu de la tontine et du crédit boutique
docs/preview-radio.png    Aperçu de la radio FM locale
docs/preview-reunion.png  Aperçu des réunions familiales
docs/preview-final.png    Aperçu final du MVP
docs/preview-foi.png      Aperçu de l’église et du marabout
docs/preview-ceremonie.png Aperçu de la mairie et du salon de coiffure
docs/preview-lien.png     Aperçu de la zone de lien
docs/preview-plage.png    Aperçu de la plage
docs/preview-pnj.png      Aperçu des PNJ réactifs
docs/preview-deuil.png    Aperçu des funérailles express
docs/preview-nuit.png     Aperçu du marché de nuit
docs/preview-concessionnaire.png Aperçu du concessionnaire et de l’achat de voiture
```

## Aperçu

![Aperçu conceptuel du quartier MBOA LIFE](docs/preview.png)

![Aperçu du système d’ivresse et des dialogues déformés](docs/preview-ivresse.png)

![Aperçu de la vignette visuelle d’ivresse](docs/preview-shader.png)

![Aperçu du Mobile Money](docs/preview-momo.png)

![Aperçu de la tontine et du crédit boutique](docs/preview-tontine.png)

![Aperçu de la radio FM locale](docs/preview-radio.png)

![Aperçu des réunions familiales](docs/preview-reunion.png)

![Aperçu final du MVP MBOA LIFE](docs/preview-final.png)

![Aperçu de l’église du réveil et du marabout](docs/preview-foi.png)

![Aperçu de la mairie et du salon de coiffure](docs/preview-ceremonie.png)

![Aperçu de la zone de lien](docs/preview-lien.png)

![Aperçu de la plage](docs/preview-plage.png)

![Aperçu des PNJ réactifs](docs/preview-pnj.png)

![Aperçu des funérailles express](docs/preview-deuil.png)

![Aperçu du marché de nuit](docs/preview-nuit.png)

![Aperçu du concessionnaire et de l’achat de voiture](docs/preview-concessionnaire.png)

## Limites du MVP

- Pas de multijoueur, publicités/IAP, doublage professionnel ou textures HD.
- Le `.aab` de release signé nécessite des secrets GitHub ; seul l’APK Android debug est produit.
