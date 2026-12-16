PROJET GODOT - FUITE DU BOEUF
=============================

Version cible : Godot 4.x

OUVRIR LE PROJET
1. Décompressez le fichier ZIP.
2. Ouvrez Godot et cliquez sur Importer.
3. Sélectionnez project.godot.
4. Appuyez sur F6 ou F5 pour lancer la scène.

DÉROULEMENT
- Le dialogue commence par un gros plan sur le personnage.
- La caméra passe ensuite en gros plan sur le boeuf.
- Après le dialogue, le boeuf s'enfuit et le personnage le poursuit.
- La route défile horizontalement et comporte des trous.
- Le personnage court automatiquement.
- Le boeuf saute automatiquement les trous.

COMMANDES
- ESPACE ou ENTRÉE : afficher/terminer une réplique pendant le dialogue.
- ESPACE : faire sauter le personnage pendant la poursuite.
- ESPACE : sauter pendant la poursuite.
- En cas de chute dans un trou : retour automatique au départ avec 3 vies.

STYLE VISUEL
- Noir, blanc et nuances de gris uniquement.
- Route horizontale avec plateformes et trous.
- Personnage et boeuf dessinés en formes simples, sans images externes.

MODIFIER LE JEU
- scripts/main.gd : dialogues, vitesse, gravité, puissance du saut, vitesse des obstacles et positions des trous.
- scripts/actor.gd : apparence du personnage et du boeuf.

NOTE
Le projet est une base Greybox. Les graphismes sont volontairement simples.

MODE FACILE
- Les obstacles avancent plus lentement.
- Une chute dans un trou relance la poursuite au départ et restaure les 3 vies.

OBSTACLES PLUS FACILES
- Les obstacles sont fixes sur le parcours au lieu de foncer vers le joueur.
- Le premier obstacle est placé à 850 unités du départ, pour laisser du temps au joueur.
- Les obstacles sont espacés et placés sur les plateformes, à distance des trous.
\nAJUSTEMENTS DU PARCOURS\n- Saut du personnage plus haut et plus long.\n- Saut automatique anticipé au-dessus des trous.\n- Deux obstacles apparaissent à droite à chaque nouvelle fenêtre du parcours.\n- Les obstacles sont espacés d'environ 300 unités (approximation des 8 cm demandés).\n- Les obstacles ne sont pas placés dans les trous.\n
DUREE ET CONTROLE
- Le saut du personnage est manuel avec ESPACE / ENTRÉE uniquement.
- Hauteur de saut ramenée à une valeur normale.
- La poursuite dure 60 secondes.
- Le boeuf s’arrête à la ligne d’arrivée à 40 secondes et attend le personnage.

MINUTEUR ET ATTERRISSAGE
- Un compte à rebours de 60 secondes apparaît en haut à droite.
- Le personnage peut atterrir lorsque son corps chevauche le bord d'une plateforme.
- S'il n'a plus de contact avec le trajet pendant la descente, il tombe et revient au départ.


COMMANDES DU JEU
- Flèche droite : avancer.
- Flèche gauche : reculer.
- Flèche haut : sauter.
- Espace : attaquer et détruire un obstacle proche.

Le personnage est entièrement contrôlé par le joueur. Les obstacles apparaissent à droite de l’écran et avancent vers la gauche lorsqu’ils deviennent visibles. Le boeuf apparaît au début, à 70 % du parcours, puis à l’arrivée.


FUITЕ DU BOEUF - AJUSTEMENTS
- Au début de la poursuite, le boeuf apparaît devant le personnage et s'enfuit plus vite.
- Le boeuf disparaît après sa première fuite.
- À 70 % du parcours, il réapparaît et court jusqu'à la ligne d'arrivée, où il attend le personnage.
- À partir de 70 % du parcours, la vitesse du personnage augmente.
- À partir de 70 % du parcours, les obstacles avancent plus vite et apparaissent plus fréquemment.
- La durée de la poursuite est de 60 secondes.


MISE A JOUR - OBSTACLES INTELLIGENTS ET 2 MINUTES
- La poursuite dure 120 secondes (constante CHASE_DURATION dans main.gd).
- Le parcours est plus court (constante TRACK_LENGTH dans main.gd).
- Si le personnage saute un obstacle, celui-ci fait demi-tour, devient noir
  et le poursuit par l'arriere, plus vite que le personnage.
- Pour le tuer : touche GAUCHE (tourne la tete vers l'arriere), puis ESPACE.
- Un message "OBSTACLE DERRIERE" s'affiche en haut a gauche quand un poursuivant approche.
- Les poursuivants sautent les trous. Un obstacle qui touche le personnage = -1 vie.

MISE A JOUR - BOEUF (VERSION FINALE DU CONCEPT)
- Apres le dialogue, le boeuf s'enfuit tres vite vers la droite et sort de l'ecran.
- Avec les obstacles, on ne peut pas le suivre : on ne le voit plus.
- A 70 % du trajet, il reapparait a droite et court vers la ligne d'arrivee.
- Il attend a la ligne d'arrivee. Il faut s'approcher et appuyer sur ESPACE pour l'attraper.
- Reglage : BULL_CATCH_DISTANCE dans main.gd.

MISE A JOUR - PARALLAXE AVEC TES IMAGES PNG
- Mets tes PNG dans assets/parallax/ (voir LISEZMOI.txt dans ce dossier) :
  sky.png, mountains.png, firs.png, foreground.png (et clouds.png en plus, facultatif).
- Un PNG = un objet, repete par le code. Image absente = couche vide.
- Couches : ciel fixe, nuages 0.06, montagnes 0.15 et 0.30, sapins 0.55 et 0.80, sol 1.0, avant-plan 1.55.
- Reglage : liste "layers" dans _build_parallax (scripts/main.gd).
