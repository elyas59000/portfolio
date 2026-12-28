# Poulpagaille

Jeu Roblox coopératif (1 à 4 joueurs) : des poulpes chapardeurs sèment la pagaille
dans une station balnéaire, poursuivis par Astik, le robot nettoyeur.

## Lancer

1. Ouvrir `Poulpagaille.rbxlx` avec Roblox Studio.
2. Appuyer sur **Play** (F5). Avant Play, Studio montre un aperçu simplifié ;
   les modèles Blender s'affichent en jeu, après quelques secondes de chargement.
3. Pour tester à plusieurs : onglet **Test**, serveur local avec 2 à 4 joueurs.

## Publier

- **File > Publish to Roblox**, puis régler le nombre maximal de joueurs à 4 dans les paramètres de l'expérience.
- **Game Settings > Security > Allow Mesh / Image APIs** : à activer pour voir les modèles Blender dans le jeu publié
  (Roblox peut demander un compte vérifié). Sinon, le jeu utilise les formes simples.
- Pour sauvegarder les perles et tester la sauvegarde dans Studio : **Game Settings > Security > Enable Studio Access to API Services**.

## Commandes

| Action | Clavier | Manette |
| --- | --- | --- |
| Interagir | E | X |
| Cracher de l'encre | F ou clic gauche | R2 |
| Se camoufler | C | Y |
| Poser l'objet | G | B |
| Sprinter (bruyant) | Maj gauche | L2 |

Des boutons tactiles apparaissent sur mobile.

## Modifier

- `src/shared/Config.luau` : durée, vitesses, robot, prix, valeurs
- `src/shared/Missions.luau` : liste des bêtises
- `src/server/Monde.luau` : carte
- `src/server/Robot.luau` : comportement d'Astik

## Modèles Blender

`blender/modeles.blend` contient les 43 modèles. Ils sont générés par `blender/modeles.py`
(`pip install bpy`, puis `python3 blender/modeles.py sortie`), qui écrit aussi `src/modeles`,
les données lues par le jeu. Une retouche faite à la main dans le `.blend` n'est pas reprise automatiquement.

## Reconstruire et tester

Avec [Rojo](https://rojo.space) et [Lune](https://github.com/lune-org/lune) :

    rojo build -o Poulpagaille.rbxlx
    lune run tests/apercu Poulpagaille.rbxlx
    lune run tests/monde
