# Poulpagaille

Jeu Roblox coopératif (1 à 4 joueurs) : des poulpes chapardeurs sèment la pagaille
dans une station balnéaire, poursuivis par Astik, le robot nettoyeur.

## Lancer

1. Ouvrir `Poulpagaille.rbxlx` avec Roblox Studio.
2. Appuyer sur **Play** (F5). La carte est construite par script : elle n'apparaît qu'en jeu.
3. Pour tester à plusieurs : onglet **Test**, serveur local avec 2 à 4 joueurs.

## Publier

- **File > Publish to Roblox**, puis régler le nombre maximal de joueurs à 4 dans les paramètres de l'expérience.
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

Reconstruire avec [Rojo](https://rojo.space) : `rojo build -o Poulpagaille.rbxlx`.
Tester avec [Lune](https://github.com/lune-org/lune) : `lune run tests/monde`.
