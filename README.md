# Worth It?

Application iPhone qui donne la rentabilité d'une course à vélo sur 100 %.

Le score compte le temps total : trajet au resto, attente, trajet au client et retour en zone. En mode « Dernière course », il compte seulement le détour par rapport à un retour direct à la maison.

L'app conseille. Elle n'accepte et ne refuse jamais une course à ta place.

## Ce qu'il te faut

- Un PC Windows et le câble de l'iPhone
- Un compte GitHub (gratuit)
- Un compte Apple, de préférence un compte secondaire créé pour ça
- iOS 18 ou plus récent

## 1. Faire compiler l'app par GitHub

1. Dézippe le dossier `worth-it` sur ton PC.
2. Sur GitHub, crée un dépôt nommé `worth-it`, en **Public**. Les Mac de GitHub sont gratuits pour les projets publics.
3. Sur la page du dépôt vide, clique sur **uploading an existing file**.
4. Ouvre le dossier `worth-it`, sélectionne tout son contenu et glisse-le dans la page. Le dossier `.github` doit en faire partie.
5. Clique sur **Commit changes**. La compilation démarre seule.
6. Ouvre l'onglet **Actions** et attends que la ligne passe au vert.
7. Clique sur la ligne, descends jusqu'à **Artifacts** et télécharge **WorthIt**.
8. Dézippe le fichier. Il contient `WorthIt.ipa`.

Si la ligne passe au rouge, télécharge l'artefact **journal**, ou copie le message d'erreur, et envoie-le à Claude.

Si `.github` n'est pas passé : dans le dépôt, choisis **Add file > Create new file**, écris `.github/workflows/build.yml` comme nom et colle le contenu du fichier.

Le dépôt est public. N'écris jamais ton adresse dans le code : elle se tape dans l'app et reste sur ton téléphone.

## 2. Installer l'app sur l'iPhone

1. Installe iTunes depuis le site d'Apple, pas depuis le Microsoft Store.
2. Installe Sideloadly depuis `sideloadly.io`.
3. Branche l'iPhone et touche **Se fier** sur le téléphone.
4. Dans Sideloadly, glisse `WorthIt.ipa`, entre ton compte Apple et clique sur **Start**.
5. Sur l'iPhone : **Réglages > Général > VPN et gestion de l'appareil**, touche ton compte et fais confiance.
6. Si iOS le demande : **Réglages > Confidentialité et sécurité > Mode développeur**, active-le et redémarre.

Avec un compte Apple gratuit, l'app s'arrête après 7 jours. Active le renouvellement automatique dans Sideloadly, ou refais l'étape 4. Tes réglages restent si tu ne supprimes pas l'app.

## 3. Régler l'app

1. Onglet **Réglages** : ton adresse, ta zone active, ta vitesse.
2. Touche **Autoriser la position**, puis recommence pour choisir **Toujours**. Sans ça, iOS bloque la position quand l'app de livraison est à l'écran.
3. Onglet **Calcul** : teste avec deux adresses que tu connais.

## 4. Créer le raccourci et la bulle

Les étapes sont dans l'app, onglet **Raccourci**. Le raccourci a deux actions : prendre une capture d'écran, puis « Analyser la course ».

Arrête-toi avant de regarder le score.

## Données

- La capture est lue sur le téléphone. L'app ne l'enregistre pas.
- Les adresses partent chez Apple Plans pour calculer les trajets.
- L'adresse du client n'est pas enregistrée. Le dernier texte lu reste en mémoire jusqu'à la fermeture de l'app.

## Pour modifier le code

- `WorthItCore` : calcul du score et lecture des adresses, avec les tests
- `App/Services` : carte, position, lecture du texte
- `App/Intents` : action pour Raccourcis
- `App/Views` : écrans
- `project.yml` : projet Xcode, généré par XcodeGen
