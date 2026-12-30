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

- 7 lieux : maison, marché central, bureau, maquis, carrefour, gare routière et barrage.
- 3 PNJ avec dialogues et secrets révélés au palier **Bavard**.
- Dialogues déformés aux paliers **Arrogant**, **Titubant** et **gueule de bois**.
- Vignette visuelle pulsée dont l’intensité suit le taux d’alcool.
- 5 quêtes : stage non payé, revente de poisson, tournée au maquis, coup du car et entraide de quartier.
- Machines à états : ivresse, solde/Mobile Money, réputation, chaleur policière et stress.
- Trou noir avec objets perdus, gueule de bois et rumeurs.
- Délestage, nuit et pluie qui réduisent la vitesse du joueur.
- Sauvegarde locale dans `user://mboa_save.json`.
- 4 fins au choix lorsque le solde atteint 100 000 FCFA, plus les fins Prison et Burn out.

## Tests

```bash
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/test_runner.gd
```

La CI GitHub Actions exécute l’import Godot, la validation JSON et les tests.

## Builds PC

Avec les templates d’export Godot 4.3 installés :

```bash
mkdir -p build/linux build/windows
godot --headless --path . --export-release "Linux" build/linux/mboa-life.x86_64
godot --headless --path . --export-release "Windows Desktop" build/windows/mboa-life.exe
```

La CI produit aussi `mboa-life-linux.zip` et `mboa-life-windows.zip` dans les artifacts du workflow.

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
export_presets.cfg        Presets Linux et Windows
shaders/ivresse.gdshader  Shader de vignette d’ivresse
docs/preview.png          Aperçu conceptuel du quartier
docs/preview-ivresse.png  Aperçu du système d’ivresse
docs/preview-shader.png   Aperçu de la vignette d’ivresse
```

## Aperçu

![Aperçu conceptuel du quartier MBOA LIFE](docs/preview.png)

![Aperçu du système d’ivresse et des dialogues déformés](docs/preview-ivresse.png)

![Aperçu de la vignette visuelle d’ivresse](docs/preview-shader.png)
