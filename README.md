# Prulse — le pouls de ton quartier

App Flutter (Android) pour parler et s'entraider autour de soi, même avec peu ou pas d'Internet.
Français + anglais.

## Ce qui est dans le code
- **Explorer** : radar rétro avec le baobab, liste des gens à portée, activités proches.
- **Mode invisible** : tu vois les autres, tu te caches, ton téléphone ne se relie à personne.
- **Tambour** : message de 140 lettres max, relayé de téléphone en téléphone (1 à 5 relais).
- **Bulles** : discussions publiques qui disparaissent (1 h, 3 h ou 12 h).
- **Mur local** : annonces (aide, perdu/trouvé, services).
- **Je cherche** : tu publies ce que tu veux acheter, les vendeurs proches répondent (prix, lieu).
- **Moi** : prénom, invisible, relais on/off, langue.
- Les messages restent sur le téléphone et disparaissent tout seuls (Tambour 6 h, Je cherche 24 h, Mur 2 jours).

## Comment le relais marche
- Chaque message a un identifiant unique : un message déjà vu est ignoré (pas de boucle).
- Chaque message a un nombre de relais permis (ttl) qui baisse à chaque saut.
- Chaque message a une date de fin.
- Un téléphone ne relaie que si « Relayer » est activé.
- Quand deux téléphones se relient, ils s'échangent les messages récents.
- Protection : un voisin ne peut pas envoyer plus de 40 paquets par minute ; tout message reçu est vérifié (taille, type, dates).

## Ce qui n'est PAS fait / limites (à lire)
- **v5 : corrige 2 erreurs de compilation de v3 (état des messages) ; toujours jamais compilé ni testé sur un vrai téléphone** : il peut rester des erreurs.
- **Distance** : Nearby ne la donne pas. Le radar dit « à portée » et place les points au hasard.
- **Portée** : inconnue tant qu'on n'a pas testé. Aucune distance n'est promise.
- **Arrière-plan** : ça marche quand l'app est ouverte (pas encore de service en arrière-plan).
- **Sécurité** : messages non chiffrés et non signés ; n'importe qui peut écrire n'importe quel prénom.
- **Horloge** : si l'heure d'un téléphone est très fausse, ses messages peuvent être refusés.
- Pas de paiement dans l'app. Pas de messages privés. Pas de drone Ghost Sentinelle.
- Titres en gras italique (pas encore la police rétro, à embarquer dans l'app).
- L'APK n'est pas signé pour le Play Store (clé à créer).

## Fabriquer l'APK (sans rien installer)
1. Mets tous ces fichiers dans un dépôt GitHub (branche `main`).
2. Onglet **Actions** → **Fabriquer l'APK Prulse** → **Run workflow**.
3. Quand c'est terminé, ouvre l'exécution et télécharge **prulse-apk**.
4. Décompresse et installe `app-release.apk` sur 2 ou 3 téléphones Android.
Si c'est rouge : copie le message d'erreur et envoie-le.

## Plan de test avec de vrais téléphones
1. Ouvre Prulse sur 2 téléphones, donne un prénom, accepte les autorisations.
2. Chacun doit voir l'autre dans Explorer (« relié » après quelques secondes).
3. Tambour : envoie un message, l'autre doit le recevoir.
4. Mets un téléphone en invisible : il disparaît de l'autre.
5. **Relais** (3 téléphones A, B, C) : A proche de B, B proche de C, A loin de C. A envoie un Tambour : C doit le recevoir avec « Relayé 1 fois ».
6. Mesure : note à quelle distance (en mètres) deux téléphones se perdent, en intérieur et en extérieur.
7. Bulles : crée une bulle sur A, écris depuis B.
8. Je cherche : publie sur A, réponds depuis B, la réponse doit apparaître sur A.
9. Change la langue dans Moi : tout passe en anglais.

## v6 — discussion privée 1-à-1

- Nouveau type de message `dm` (champ `to` = identifiant du téléphone destinataire).
- Privé : envoyé uniquement vers le téléphone du destinataire, jamais relayé, jamais mis dans les lots de synchro, ignoré par les autres téléphones. Disparaît après 24 h.
- Accès : toucher une personne dans Explorer, « Écrire en privé » sur une annonce du Mur, ou sur une réponse « Je l'ai » reçue.
- Les discussions apparaissent dans Explorer (« Messages privés »).
- Les messages encore vivants sont remis en file d'envoi au redémarrage de l'appli.
- Limite : sans chiffrement, un message privé n'est lisible que par les deux téléphones, mais on ne peut pas encore écrire à quelqu'un hors de portée de tous (pas de relais privé).

## v7 — connexion hors ligne renforcée

- Plus d'abandon : un téléphone vu mais pas relié est retenté en continu (3, 6, 12, 24, puis 45 s max, avec un peu de hasard).
- Détection des liens morts : un petit « signe de vie » est échangé toutes les 15 s ; un lien muet depuis 50 s (ou 3 échecs d'envoi de suite) est coupé puis reconnecté.
- Relance de la radio : découverte + annonce relancées si on est seul depuis 2 min, sinon toutes les 5 min (les liens existants restent).
- Démarrage raté (Bluetooth éteint, etc.) : nouvelle tentative automatique toutes les 30 s.
- Retour au premier plan : vérification immédiate des liens.
- Écran Moi → Diagnostic : les liens actifs et « entendu il y a X s » en tête du journal.
- Limite connue : le réseau marche tant que l'appli est ouverte (pas de service au premier plan).

### v7 (suite) — diagnostic et description
- Moi → Diagnostic → **Tester la liaison** : envoie un message d'essai à chaque voisin relié et dit en clair où ça bloque (aucun téléphone vu / vu mais pas relié / relié mais sans réponse). Il faut la v7 sur les deux téléphones.
- Moi → Diagnostic → **Copier** : copie tout le journal pour l'envoyer.
- Explorer : « signal faible, rapproche-toi » quand un voisin relié ne répond plus depuis 20 s, et bandeau si la localisation du téléphone est éteinte.
- Moi → **À propos / Comment ça marche** : description de l'appli, des onglets, de la portée et de la vie privée.

## v8 — Vote du quartier

- Mur local → **Lancer un vote** : une question et 2 à 4 choix. Le vote voyage de téléphone en téléphone (relais, 24 h) sans Internet.
- Chaque téléphone vote **une seule fois** par sondage ; on touche un choix et les résultats s'affichent (pourcentages et nombre de votes), mis à jour quand d'autres votes arrivent.
- Filtre « Votes » sur le Mur. Nouveaux types de message : `poll` et `vote`.
- Limite : résultat indicatif. Un téléphone = un vote, sans vérification d'identité.

## v9 — onglet Discussions

- Nouvel onglet **Discussions** (idée reprise d'une autre version de Prulse) : la liste de tes chats privés avec aperçu du dernier message, heure et **badge de messages non lus** (sur l'icône aussi), plus « Écrire à quelqu'un autour de toi ».
- Les **Bulles** sont rangées dans cet onglet (bouton « Bulles » en haut), ce qui garde 5 onglets : Explorer, Discussions, Tambour, Mur local, Moi.
- Les messages privés restent ceux de la v6 (jamais relayés, accusé « Remis », 24 h).

## v10 — mises à jour par-dessus (clé de signature fixe)

- `tool/debug.keystore` : clé de signature fixe, installée par `tool/patch_android.py` avant la compilation. Chaque APK est ensuite signé avec la même clé, donc **une nouvelle version s'installe par-dessus l'ancienne** (plus besoin de désinstaller).
- La première installation de la v10 demande une dernière désinstallation de l'ancienne version (elle était signée avec une autre clé).
- Si la clé est absente ou illisible, le build continue avec une clé temporaire de Gradle (comme avant).
- Cette clé est une clé de test : ne pas l'utiliser pour publier sur Google Play.

## Ce qui reste à faire

1. Tester sur 2 téléphones : liaison, Tambour, messages privés, Discussions/non-lus, votes, signal faible.
2. Comprendre pourquoi un message n'arrive pas (le Test de liaison doit le dire).
3. Service au premier plan : fonctionner écran éteint (aujourd'hui l'appli doit rester ouverte).
4. Parcours d'achat + livraison Ghost Sentinelle.
5. Nom et style visuel définitifs (vérifier le nom sur Google Play).
6. Chiffrer les messages privés, photos / vocaux / emojis, notifications.

## v11 — liaison plus robuste (d'après les journaux de test réels)

Constats sur 2 téléphones : les messages passent (accusés en ~1 s, test de liaison en 190-260 ms). Ce qui cassait : les liens meurent en silence quand l'appli n'est pas au premier plan, puis la reconnexion mettait 10 à 90 s avec des erreurs 8003, 8011, 8007, 8012, 8034.

- **Sonde de lien** : message d'essai + réponse en 4 s. Un lien sans réponse est coupé proprement puis refait, au lieu d'attendre 50 à 80 s.
- **Retour au premier plan** : chaque lien est sondé immédiatement. La radio n'est plus relancée si un lien est vivant.
- **Arrière-plan** : plus de relance de la radio ni de reconnexion (Android coupe alors la localisation : erreur 8034).
- **Erreur 8003** (« déjà relié ») : on vérifie que le lien répond vraiment avant de s'en servir.
- **Erreur 8011** (voisin inconnu) : on oublie l'ancien identifiant et on relance la découverte pour le retrouver.
- **Messages sans accusé** : dès le 2e essai, le lien est sondé.
- Reste à faire pour fonctionner écran éteint : un service au premier plan.

## v12 — page d'accueil (fil d'actualité)

- Nouvel onglet **Accueil** : un seul fil avec Tambour, annonces, demandes et votes, mélangés. Une zone pour écrire (« Quoi de neuf autour de toi ? » → Frapper le tambour), les personnes autour de toi (toucher = discussion privée), des filtres (Tout, Tambour, Annonces, Demandes, Votes) et un tri **Récent / Proche d'abord**.
- Chaque carte montre le chemin parcouru (Direct ou « Relayé N fois »), quand elle disparaît, et le suivi d'envoi pour tes messages. « Écrire en privé » sur les messages des autres.
- Navigation : Accueil, Autour (l'ancien Explorer), Discussions, Mur local, Moi. Le Tambour est maintenant dans l'Accueil (l'ancien écran Tambour n'est plus dans la barre ; le fichier reste).
- Les votes se font aussi depuis l'Accueil (la carte de vote est partagée dans `lib/widgets/poll_card.dart`).

## v13 — la liaison continue écran éteint, point relais, vitrine

- **Service Android au premier plan** (sans plugin) : `tool/patch_android.py` ajoute `MainActivity.kt` + `PrulseService.kt` et le déclare dans le manifeste. Une notification permanente « Prulse reste à l'écoute » garde la liaison active écran éteint ou dans une autre appli. Si l'ajout échoue, l'appli fonctionne comme avant.
- **Point relais** (Moi) : garde jusqu'à 900 messages (300 sinon), envoie jusqu'à 150 messages récents à chaque nouveau voisin et relaie toujours. Pour un téléphone branché dans un marché, une boutique, une école.
- **Vitrine (à vendre)** : nouvelle catégorie du Mur local, visible 3 jours.
- **À propos** : sections « Point relais et vitrine » et « Passer Prulse à un voisin ».
- **Version** : `1.13.0+13` (le versionCode était 1 jusqu'ici ; à augmenter à chaque nouvelle version).
- **Clé de signature** : `tool/debug.keystore` doit être conservée telle quelle pour que les mises à jour s'installent par-dessus.

## v14 — photos, vidéos et suppression de messages

- **Photos et vidéos** dans les messages privés (trombone à gauche du champ de texte) : photo de la galerie ou de l'appareil photo (réduite à 1 280 px, JPEG qualité 70 par `image_picker`), vidéo de la galerie (15 Mo maximum). Le message privé ne contient qu'une référence `[media:photo:ID:TAILLE]` ; le fichier voyage à part, en morceaux de 20 Ko avec accusés, fenêtre de 6 morceaux, reprise automatique si le lien se coupe (`lib/nearby_service.dart`, section « photos et vidéos »). Aucun nouveau service Nearby : on réutilise l'envoi d'octets existant.
- Fichiers gardés dans le cache de l'appli (`lib/media_store.dart`), effacés au bout d'environ 26 h ou quand le message est supprimé. Lecture vidéo par `video_player`, photo en plein écran avec zoom.
- **Suppression** (appui long sur un message : discussion privée, Accueil, Mur local, Bulles) : « pour moi » (le message est caché et ignoré s'il revient par un relais) ou « pour tout le monde » (réservé à l'auteur : ordre de suppression `del`, relayé ; privé pour un message privé). Pas garanti si un téléphone est hors de portée ou a déjà copié le message.
- Nouvelles dépendances : `image_picker`, `video_player`. Version `1.14.0+14`.
- Limites : pas de compression des vidéos (15 Mo max), pas de sauvegarde dans la galerie, photos et vidéos seulement en privé, jamais relayées.

## v15 — Phase 1 : design system et thèmes (« Retro-Future Social »)

- **Huit thèmes** : Rétro, Cyber, Neo Nature, Chromatic, Clair, Sombre, Système (suit le téléphone) et Personnalisé (couleur d'accent au choix, fond clair ou sombre). Choix dans **Moi → Apparence**, appliqué tout de suite à toute l'appli, sans perdre l'écran ni la liaison.
- **Lisibilité garantie** : toutes les paires texte/fond atteignent un contraste d'au moins 4,5 (7 pour le texte principal). Le texte sur un bouton ou une pastille est choisi automatiquement clair ou foncé. Le thème personnalisé éclaircit ou assombrit la couleur jusqu'à rester lisible. Voir `test/theme_test.dart`.
- **Composants à relief modéré** (`lib/widgets/retro.dart`) : panneaux à dégradé léger, bord fin et ombre douce ; boutons 3D (dégradé, reflet, liseré inférieur) ; pastilles et étiquettes qui suivent le thème.
- **Mécanique** : `lib/theme.dart` (classe `PTheme`, `PColors` lit le thème actuel, `contrastRatio`, `readableOn`, `ensureContrast`), `lib/theme_scope.dart` (applique le thème et redessine l'appli), réglages `themeId`, `customAccent`, `customDark`.
- **Aucune donnée touchée** : ni messages, ni réglages existants, ni liaison. Version `1.15.0+15`.
- Pas encore fait de la proposition de design : navigation à 5 onglets avec Guildes et bascule PRISME (phase 2), illustrations, polices embarquées, logo « P » orbité.
