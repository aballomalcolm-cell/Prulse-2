import 'package:flutter/widgets.dart';

import 'settings.dart';

/// Tous les textes de l'app, en français (fr) et en anglais (en).
const Map<String, Map<String, String>> kStrings = <String, Map<String, String>>{
  // --- Général
  'common.cancel': {'fr': 'Annuler', 'en': 'Cancel'},
  'nav.explore': {'fr': 'Explorer', 'en': 'Explore'},
  'nav.drum': {'fr': 'Tambour', 'en': 'Drum'},
  'nav.bubbles': {'fr': 'Bulles', 'en': 'Bubbles'},
  'nav.wall': {'fr': 'Mur local', 'en': 'Local wall'},
  'nav.me': {'fr': 'Moi', 'en': 'Me'},
  'name.title': {'fr': 'Ton prénom', 'en': 'Your first name'},
  'name.hint': {
    'fr': "Comment les gens t'appellent ?",
    'en': 'What do people call you?',
  },
  'name.ok': {'fr': "C'est parti", 'en': "Let's go"},
  'you': {'fr': 'Toi', 'en': 'You'},
  'ago.now': {'fr': "à l'instant", 'en': 'just now'},
  'ago.min': {'fr': 'il y a {n} min', 'en': '{n} min ago'},
  'ago.hour': {'fr': 'il y a {n} h', 'en': '{n} h ago'},
  'ago.day': {'fr': 'il y a {n} j', 'en': '{n} d ago'},
  'err.permission': {
    'fr': 'Il manque une autorisation. Ouvre les réglages de Prulse et autorise le Bluetooth et la localisation.',
    'en': 'A permission is missing. Open the Prulse settings and allow Bluetooth and location.',
  },
  'err.start': {
    'fr': "Prulse n'a pas pu démarrer. Active le Bluetooth et la localisation du téléphone, puis réessaie.",
    'en': "Prulse could not start. Turn on the phone's Bluetooth and location, then try again.",
  },

  // --- Explorer
  'ex.title': {'fr': 'Autour de toi', 'en': 'Around you'},
  'ex.sub.starting': {'fr': 'Prulse se prépare...', 'en': 'Prulse is getting ready...'},
  'ex.sub.none': {'fr': 'Personne à portée', 'en': 'Nobody in range'},
  'ex.sub.one': {'fr': '1 personne à portée', 'en': '1 person in range'},
  'ex.sub.many': {'fr': '{n} personnes à portée', 'en': '{n} people in range'},
  'ex.sub.perm': {'fr': 'Autorisation nécessaire', 'en': 'Permission needed'},
  'ex.sub.error': {'fr': 'Un problème est arrivé', 'en': 'Something went wrong'},
  'ex.sub.stopped': {'fr': 'Prulse est arrêté', 'en': 'Prulse is stopped'},
  'ex.visible': {'fr': 'Visible', 'en': 'Visible'},
  'ex.invisible': {'fr': 'Invisible', 'en': 'Invisible'},
  'ex.sem.invisible': {
    'fr': 'Mode invisible activé. Toucher pour devenir visible.',
    'en': 'Invisible mode is on. Tap to become visible.',
  },
  'ex.sem.visible': {
    'fr': 'Tu es visible. Toucher pour devenir invisible.',
    'en': 'You are visible. Tap to become invisible.',
  },
  'ex.perm.text': {
    'fr': 'Prulse a besoin de la localisation et du Bluetooth pour voir les gens autour de toi.',
    'en': 'Prulse needs location and Bluetooth to see the people around you.',
  },
  'ex.perm.button': {'fr': 'Autoriser', 'en': 'Allow'},
  'ex.retry': {'fr': 'Réessayer', 'en': 'Try again'},
  'ex.radar.note': {
    'fr': 'Les points sont placés au hasard : Prulse ne mesure pas la distance.',
    'en': 'Dots are placed at random: Prulse does not measure distance.',
  },
  'ex.empty': {
    'fr': "Personne autour de toi pour l'instant. Demande à un ami d'ouvrir Prulse près de toi.",
    'en': 'Nobody around you yet. Ask a friend to open Prulse near you.',
  },
  'ex.inrange': {'fr': 'à portée', 'en': 'in range'},
  'ex.linked': {'fr': 'relié', 'en': 'linked'},
  'ex.activity': {'fr': 'Ça bouge près de toi', 'en': "What's happening near you"},
  'ex.activity.none': {
    'fr': 'Rien pour l\'instant. Lance une bulle ou publie une annonce !',
    'en': 'Nothing yet. Start a bubble or post a notice!',
  },
  'ex.invisible.note': {
    'fr': 'Mode invisible : tu vois les autres, mais ton téléphone ne se relie à personne et ne relaie rien.',
    'en': 'Invisible mode: you see others, but your phone links to nobody and relays nothing.',
  },
  'ex.tag.bubble': {'fr': 'Bulle', 'en': 'Bubble'},
  'ex.tag.ask': {'fr': 'Je cherche', 'en': 'Looking for'},

  // --- Tambour
  'dr.title': {'fr': 'Tambour', 'en': 'Drum'},
  'dr.sub': {
    'fr': 'Un message court, passé de téléphone en téléphone.',
    'en': 'A short message passed from phone to phone.',
  },
  'dr.field': {'fr': 'Ton message', 'en': 'Your message'},
  'dr.counter': {'fr': '{n} / 140 lettres', 'en': '{n} / 140 characters'},
  'dr.relays': {'fr': 'Relais max : {n}', 'en': 'Max relays: {n}'},
  'dr.send': {'fr': 'Battre le tambour', 'en': 'Beat the drum'},
  'dr.heard': {'fr': 'Entendu près de toi', 'en': 'Heard near you'},
  'dr.none': {'fr': 'Aucun message pour l\'instant.', 'en': 'No messages yet.'},
  'dr.alone': {
    'fr': "Aucun téléphone n'est relié au tien pour l'instant. Ton message reste ici et partira dès qu'un téléphone se relie.",
    'en': 'No phone is linked to yours yet. Your message stays here and goes out as soon as a phone links up.',
  },
  'dm.write': {'fr': 'Écrire en privé', 'en': 'Write privately'},
  'dm.tag': {'fr': 'Privé', 'en': 'Private'},
  'dm.threads': {'fr': 'Messages privés', 'en': 'Private messages'},
  'dm.unknown': {'fr': "Quelqu'un", 'en': 'Someone'},
  'dm.hint': {'fr': 'Écrire à {name}', 'en': 'Write to {name}'},
  'dm.private': {
    'fr': 'Privé : seulement entre vous deux, jamais relayé. Disparaît dans 24 h.',
    'en': 'Private: only between you two, never relayed. Disappears in 24 h.',
  },
  'dm.linked': {
    'fr': 'Relié à {name} : tes messages partent tout de suite.',
    'en': 'Linked to {name}: your messages go out right away.',
  },
  'dm.away': {
    'fr': '{name} est hors de portée. Tes messages partiront dès que vos téléphones se relient.',
    'en': '{name} is out of range. Your messages will go out as soon as your phones link up.',
  },
  'dm.empty': {'fr': 'Aucun message. Dis bonjour !', 'en': 'No messages yet. Say hello!'},
  'dm.delivered': {'fr': 'Remis', 'en': 'Delivered'},
  'dm.waiting': {'fr': 'En attente', 'en': 'Waiting'},
  'dm.youprefix': {'fr': 'Toi : {text}', 'en': 'You: {text}'},
  'ex.weak': {
    'fr': 'signal faible, rapproche-toi',
    'en': 'weak signal, move closer',
  },
  'ex.gps.off': {
    'fr': "La localisation du téléphone est éteinte. Allume-la, sinon les téléphones ne se trouvent pas.",
    'en': 'Location is off on this phone. Turn it on, otherwise phones cannot find each other.',
  },
  'ab.button': {'fr': 'À propos / Comment ça marche', 'en': 'About / How it works'},
  'ab.title': {'fr': 'À propos de Prulse', 'en': 'About Prulse'},
  'ab.intro': {
    'fr': "Prulse est une appli de proximité : tu parles et tu t'entraides avec les gens autour de toi, même sans Internet et sans forfait.",
    'en': 'Prulse is a nearby app: talk and help people around you, even without Internet or a data plan.',
  },
  'ab.how.t': {'fr': 'Comment ça marche', 'en': 'How it works'},
  'ab.how': {
    'fr': "Les téléphones proches se relient directement entre eux (Bluetooth et Wi-Fi direct). Un message passe de téléphone en téléphone, sans serveur et sans compte.",
    'en': 'Nearby phones link directly to each other (Bluetooth and Wi-Fi Direct). A message hops from phone to phone, with no server and no account.',
  },
  'ab.tabs.t': {'fr': 'Les 5 onglets', 'en': 'The 5 tabs'},
  'ab.tabs': {
    'fr': "Explorer : les personnes autour de toi.\nDiscussions : tes chats privés et les Bulles, de petits groupes éphémères.\nTambour : un message court que tout le monde autour reçoit.\nMur local : annonces, demandes « Je l'ai » et votes du quartier.\nMoi : ton prénom, tes réglages et le diagnostic.",
    'en': 'Explore: people around you.\nChats: your private chats and Bubbles, small short-lived group chats.\nDrum: a short message everyone around receives.\nLocal wall: posts, requests, "I have it" and neighborhood votes.\nMe: your name, settings and diagnostics.',
  },
  'ab.need.t': {'fr': 'Pour que ça marche', 'en': 'To make it work'},
  'ab.need': {
    'fr': "Allume le Bluetooth et la localisation du téléphone. Accepte les autorisations, y compris la notification : elle permet à Prulse de rester à l'écoute écran éteint. L'autre personne doit aussi avoir Prulse.",
    'en': 'Turn on Bluetooth and location. Accept the permissions, including notifications: they let Prulse keep listening with the screen off. The other person needs Prulse too.',
  },
  'ab.range.t': {'fr': 'Portée', 'en': 'Range'},
  'ab.range': {
    'fr': "La portée est courte : en général 10 à 30 mètres, moins à travers les murs. Prulse ne peut ni la mesurer ni l'allonger. Si tu t'éloignes, le lien se coupe puis revient tout seul quand vous vous rapprochez. Avec d'autres téléphones entre vous, les messages passent de proche en proche.",
    'en': 'Range is short: usually 10 to 30 meters, less through walls. Prulse cannot measure or extend it. If you move away the link drops, then comes back by itself when you get closer. With other phones in between, messages hop along.',
  },
  'ab.priv.t': {'fr': 'Vie privée', 'en': 'Privacy'},
  'ab.priv': {
    'fr': "Pas de compte, pas d'e-mail : seuls ton prénom et un identifiant d'appareil sont partagés. Les messages disparaissent tout seuls. Les messages privés ne sont lisibles que par vous deux, mais ne sont pas chiffrés.",
    'en': 'No account, no email: only your first name and a device ID are shared. Messages disappear by themselves. Private messages are only readable by you two, but are not encrypted.',
  },
  'wa.poll': {'fr': 'Votes', 'en': 'Votes'},
  'wa.poll.tag': {'fr': 'Vote du quartier', 'en': 'Neighborhood vote'},
  'wa.poll.new': {'fr': 'Lancer un vote', 'en': 'Start a vote'},
  'wa.poll.go': {'fr': 'Lancer', 'en': 'Launch'},
  'wa.poll.q': {'fr': 'Ta question', 'en': 'Your question'},
  'wa.poll.opt': {'fr': 'Choix {n}', 'en': 'Choice {n}'},
  'wa.poll.hint': {
    'fr': 'Mets 2 à 4 choix. Les gens autour de toi votent une fois, et le résultat voyage de téléphone en téléphone.',
    'en': 'Add 2 to 4 choices. People around you vote once, and the result travels from phone to phone.',
  },
  'wa.poll.votes': {'fr': '{n} vote(s)', 'en': '{n} vote(s)'},
  'wa.poll.tap': {'fr': 'Touche un choix pour voter', 'en': 'Tap a choice to vote'},
  'wa.poll.done': {'fr': 'Ton vote est pris en compte', 'en': 'Your vote is counted'},
  'wa.poll.note': {
    'fr': 'Résultat indicatif : un téléphone = un vote, sans vérification.',
    'en': 'Indicative result: one phone = one vote, not verified.',
  },
  'wa.poll.hops': {
    'fr': 'Arrivé après {n} saut(s) de téléphone en téléphone',
    'en': 'Arrived after {n} hop(s) from phone to phone',
  },
  'nav.chats': {'fr': 'Discussions', 'en': 'Chats'},
  'ch.title': {'fr': 'Discussions', 'en': 'Chats'},
  'ch.private': {'fr': 'Privé', 'en': 'Private'},
  'ch.bubbles': {'fr': 'Bulles', 'en': 'Bubbles'},
  'ch.empty': {
    'fr': "Aucune discussion pour l'instant. Touche une personne ci-dessous pour lui écrire en privé.",
    'en': 'No chats yet. Tap a person below to write to them privately.',
  },
  'ch.around': {'fr': "Écrire à quelqu'un autour de toi", 'en': 'Write to someone around you'},
  'ch.none.around': {
    'fr': 'Personne autour pour le moment.',
    'en': 'Nobody around right now.',
  },
  'nav.home': {'fr': 'Accueil', 'en': 'Home'},
  'nav.around': {'fr': 'Autour', 'en': 'Around'},
  'ho.hello': {'fr': 'Salut {name}', 'en': 'Hi {name}'},
  'ho.status': {
    'fr': '{a} autour de toi · {b} relié(s)',
    'en': '{a} around you · {b} linked',
  },
  'ho.hint': {'fr': 'Quoi de neuf autour de toi ?', 'en': "What's new around you?"},
  'ho.drum': {'fr': 'Frapper le tambour', 'en': 'Beat the drum'},
  'ho.also': {'fr': 'Publier aussi :', 'en': 'Also post:'},
  'ho.around': {'fr': 'Autour de toi', 'en': 'Around you'},
  'ho.feed': {'fr': 'Ce qui se passe autour de toi', 'en': 'What is happening around you'},
  'ho.recent': {'fr': 'Récent', 'en': 'Recent'},
  'ho.near': {'fr': "Proche d'abord", 'en': 'Nearest first'},
  'ho.left': {'fr': 'disparaît dans {t}', 'en': 'gone in {t}'},
  'ho.warn': {
    'fr': "Prulse ne trouve personne pour l'instant. Touche ici pour voir pourquoi (onglet Autour).",
    'en': 'Prulse cannot find anyone right now. Tap here to see why (Around tab).',
  },
  'ho.empty': {
    'fr': "Rien pour l'instant. Frappe le tambour : ton message ira vers les téléphones autour de toi, et plus loin s'ils le relaient.",
    'en': 'Nothing yet. Beat the drum: your message goes to phones around you, and further if they relay it.',
  },
  'wa.sale': {'fr': 'Vitrine (à vendre)', 'en': 'Shop (for sale)'},
  'me.relaypoint': {'fr': 'Point relais', 'en': 'Relay point'},
  'me.relaypoint.text': {
    'fr': "Pour un téléphone laissé branché dans un marché, une boutique ou une école : il garde plus de messages et les donne à tous ceux qui passent. Laisse Prulse ouvert.",
    'en': 'For a phone left plugged in at a market, shop or school: it keeps more messages and hands them to everyone passing by. Leave Prulse open.',
  },
  'ab.share.t': {'fr': 'Passer Prulse à un voisin', 'en': 'Pass Prulse to a neighbor'},
  'ab.share': {
    'fr': "Sans Internet : ouvre l'appli Fichiers du téléphone, trouve le fichier APK de Prulse (dossier Téléchargements), touche Partager puis choisis Bluetooth ou Partage à proximité. Ton voisin l'installe en autorisant l'installation depuis cette source.",
    'en': 'Without Internet: open the Files app, find the Prulse APK (Downloads folder), tap Share, then choose Bluetooth or Nearby Share. Your neighbor installs it by allowing installation from that source.',
  },
  'ab.relay.t': {'fr': 'Point relais et vitrine', 'en': 'Relay point and shop'},
  'ab.relay': {
    'fr': "Plus il y a de téléphones, plus Prulse porte loin. Un vieux téléphone branché dans un marché, une boutique ou une école, avec « Point relais » activé, garde les messages et les donne à tous ceux qui passent. Un vendeur peut publier une « Vitrine » sur le Mur local : elle reste 3 jours.",
    'en': 'The more phones, the further Prulse reaches. An old phone plugged in at a market, shop or school with "Relay point" on keeps messages and hands them to everyone passing by. A seller can post a "Shop" notice on the local wall: it stays for 3 days.',
  },
  'del.title': {'fr': 'Supprimer ce message ?', 'en': 'Delete this message?'},
  'del.local': {'fr': 'Supprimer pour moi', 'en': 'Delete for me'},
  'del.all': {'fr': 'Supprimer pour tout le monde', 'en': 'Delete for everyone'},
  'del.both': {'fr': 'Supprimer pour nous deux', 'en': 'Delete for both of us'},
  'del.note': {
    'fr': "Les autres téléphones l'effacent s'ils reçoivent l'ordre. Ce n'est pas garanti s'ils sont hors de portée ou s'ils ont déjà fait une copie.",
    'en': 'Other phones erase it if they get the order. Not guaranteed if they are out of range or already made a copy.',
  },
  'md.photo': {'fr': 'Photo', 'en': 'Photo'},
  'md.video': {'fr': 'Vidéo', 'en': 'Video'},
  'md.pick.photo': {'fr': 'Photo de la galerie', 'en': 'Photo from gallery'},
  'md.take.photo': {'fr': 'Prendre une photo', 'en': 'Take a photo'},
  'md.pick.video': {'fr': 'Vidéo de la galerie (15 Mo max)', 'en': 'Video from gallery (15 MB max)'},
  'md.toobig': {
    'fr': 'Fichier trop lourd (15 Mo maximum). Choisis une vidéo plus courte.',
    'en': 'File too large (15 MB maximum). Pick a shorter video.',
  },
  'md.waiting': {'fr': 'En attente du fichier…', 'en': 'Waiting for the file…'},
  'md.receiving': {'fr': 'Réception… {p} %', 'en': 'Receiving… {p} %'},
  'md.sending': {'fr': 'Envoi… {p} %', 'en': 'Sending… {p} %'},
  'md.error': {'fr': 'Fichier illisible', 'en': 'Cannot open file'},
  'md.unplayable': {'fr': 'Impossible de lire cette vidéo', 'en': 'Cannot play this video'},
  'ab.media.t': {'fr': 'Photos, vidéos et suppression', 'en': 'Photos, videos and deleting'},
  'ab.media': {
    'fr': "Les photos (réduites automatiquement) et les vidéos (15 Mo maximum) s'envoient dans une discussion privée, à une personne reliée. Si elle est hors de portée, l'envoi reprend dès que vous êtes de nouveau reliés. Appui long sur un message pour le supprimer chez toi, ou chez tous si c'est le tien. Ça ne peut pas être garanti pour un téléphone hors de portée.",
    'en': 'Photos (resized automatically) and videos (15 MB maximum) are sent in a private chat to a linked person. If they are out of range, sending resumes as soon as you are linked again. Long-press a message to delete it on your phone, or for everyone if it is yours. This cannot be guaranteed for a phone out of range.',
  },
  'th.title': {'fr': 'Apparence', 'en': 'Appearance'},
  'th.text': {
    'fr': "Choisis un thème : il change toutes les couleurs de l'appli.",
    'en': 'Pick a theme: it changes all the colors of the app.',
  },
  'th.retro': {'fr': 'Rétro', 'en': 'Retro'},
  'th.cyber': {'fr': 'Cyber', 'en': 'Cyber'},
  'th.nature': {'fr': 'Neo Nature', 'en': 'Neo Nature'},
  'th.chromatic': {'fr': 'Chromatic', 'en': 'Chromatic'},
  'th.light': {'fr': 'Clair', 'en': 'Light'},
  'th.dark': {'fr': 'Sombre', 'en': 'Dark'},
  'th.system': {'fr': 'Système', 'en': 'System'},
  'th.custom': {'fr': 'Personnalisé', 'en': 'Custom'},
  'th.accent': {'fr': "Couleur d'accent", 'en': 'Accent color'},
  'th.dark.bg': {'fr': 'Fond sombre', 'en': 'Dark background'},
  'tx.sent': {
    'fr': 'Reçu par {n} voisin(s)',
    'en': 'Received by {n} neighbor(s)',
  },
  'tx.queued': {
    'fr': "En attente d'un voisin",
    'en': 'Waiting for a neighbor',
  },
  'tx.local': {
    'fr': 'Gardé sur ce téléphone',
    'en': 'Kept on this phone',
  },
  'dr.direct': {'fr': 'Direct', 'en': 'Direct'},
  'dr.relayed': {'fr': 'Relayé {n} fois', 'en': 'Relayed {n} times'},

  // --- Bulles
  'bu.title': {'fr': 'Bulles', 'en': 'Bubbles'},
  'bu.sub': {
    'fr': 'Des discussions qui disparaissent toutes seules.',
    'en': 'Chats that disappear on their own.',
  },
  'bu.create': {'fr': 'Créer une bulle', 'en': 'Create a bubble'},
  'bu.new.title': {'fr': 'Nouvelle bulle', 'en': 'New bubble'},
  'bu.new.field': {
    'fr': 'De quoi veux-tu parler ?',
    'en': 'What do you want to talk about?',
  },
  'bu.duration': {'fr': 'Elle disparaît dans', 'en': 'It disappears in'},
  'bu.none': {
    'fr': 'Aucune bulle pour l\'instant. Crée la première !',
    'en': 'No bubbles yet. Create the first one!',
  },
  'bu.left': {'fr': 'Disparaît dans {t}', 'en': 'Disappears in {t}'},
  'bu.by': {'fr': 'par {name}', 'en': 'by {name}'},
  'bu.public': {
    'fr': 'Bulle publique : tous les téléphones qui la reçoivent peuvent la lire.',
    'en': 'Public bubble: every phone that receives it can read it.',
  },
  'bu.write': {'fr': 'Écrire un message', 'en': 'Write a message'},
  'bu.empty': {'fr': "Personne n'a encore écrit.", 'en': 'Nobody has written yet.'},
  'bu.gone': {'fr': 'Cette bulle a disparu.', 'en': 'This bubble has disappeared.'},
  'bu.send': {'fr': 'Envoyer', 'en': 'Send'},

  // --- Mur local
  'wa.title': {'fr': 'Mur local', 'en': 'Local wall'},
  'wa.sub': {
    'fr': "Les annonces utiles du quartier, rien d'autre.",
    'en': 'Useful notices for the neighbourhood, nothing else.',
  },
  'wa.all': {'fr': 'Tout', 'en': 'All'},
  'wa.help': {'fr': 'Aide', 'en': 'Help'},
  'wa.lost': {'fr': 'Perdu / trouvé', 'en': 'Lost / found'},
  'wa.service': {'fr': 'Services', 'en': 'Services'},
  'wa.ask': {'fr': 'Je cherche', 'en': "I'm looking for"},
  'wa.publish': {'fr': 'Publier', 'en': 'Publish'},
  'wa.new.title': {'fr': 'Nouvelle publication', 'en': 'New post'},
  'wa.type': {'fr': 'Type', 'en': 'Type'},
  'wa.type.notice': {'fr': 'Annonce', 'en': 'Notice'},
  'wa.cat': {'fr': 'Catégorie', 'en': 'Category'},
  'wa.field.notice': {'fr': 'Ton annonce', 'en': 'Your notice'},
  'wa.field.ask': {'fr': 'Ce que tu veux acheter', 'en': 'What you want to buy'},
  'wa.none': {'fr': "Rien à afficher pour l'instant.", 'en': 'Nothing to show yet.'},
  'wa.have': {'fr': "Je l'ai", 'en': 'I have it'},
  'wa.offer.title': {'fr': 'Ta réponse', 'en': 'Your answer'},
  'wa.offer.hint': {
    'fr': "Ex. : J'en ai, 3 000 F, boutique près du marché",
    'en': 'E.g.: I have it, 3,000 F, shop near the market',
  },
  'wa.offers': {'fr': 'Réponses des vendeurs', 'en': 'Seller answers'},
  'wa.offers.none': {'fr': 'Aucune réponse pour l\'instant.', 'en': 'No answers yet.'},

  // --- Moi
  'me.title': {'fr': 'Moi', 'en': 'Me'},
  'me.name': {'fr': 'Mon prénom', 'en': 'My first name'},
  'me.edit': {'fr': 'Changer', 'en': 'Change'},
  'me.invisible': {'fr': 'Mode invisible', 'en': 'Invisible mode'},
  'me.invisible.text': {
    'fr': "Personne ne te voit autour de toi. Tu vois les autres, mais ton téléphone ne se relie à personne.",
    'en': 'Nobody around you can see you. You see others, but your phone links to nobody.',
  },
  'me.relay': {'fr': 'Relayer les messages des autres', 'en': "Relay other people's messages"},
  'me.relay.text': {
    'fr': 'Ton téléphone fait passer les messages du Tambour, des Bulles et du Mur. Tu choisis.',
    'en': 'Your phone passes on Drum, Bubble and Wall messages. Your choice.',
  },
  'me.offline': {
    'fr': 'Mode hors ligne strict',
    'en': 'Strict offline mode',
  },
  'me.offline.text': {
    'fr': "Tout marche sans Internet (proximité, stockage local, file d'attente). Désactive pour tester l'accès Internet.",
    'en': 'Everything works without Internet (proximity, local storage, queue). Turn off to check Internet access.',
  },
  'me.net.checking': {
    'fr': 'Vérification Internet...',
    'en': 'Checking Internet...',
  },
  'me.net.online': {
    'fr': 'Internet détecté (fonctions en ligne disponibles)',
    'en': 'Internet detected (online features available)',
  },
  'me.net.none': {
    'fr': 'Pas d\'Internet — mode proximité 100 % actif',
    'en': 'No Internet — proximity mode 100% active',
  },
  'me.net.check': {
    'fr': 'Tester',
    'en': 'Check',
  },
  'me.lang': {'fr': 'Langue', 'en': 'Language'},
  'me.know': {'fr': 'À savoir', 'en': 'Good to know'},
  'me.know.1': {
    'fr': "Prulse marche quand l'application est ouverte.",
    'en': 'Prulse works while the app is open.',
  },
  'me.know.2': {
    'fr': 'Les messages ne sont pas secrets : tout téléphone Prulse proche peut les lire.',
    'en': 'Messages are not private: any nearby Prulse phone can read them.',
  },
  'me.know.3': {
    'fr': "Tout peut être faux : n'importe qui peut écrire n'importe quel prénom.",
    'en': 'Anything can be fake: anyone can use any name.',
  },
  'me.know.4': {
    'fr': 'Les messages disparaissent tout seuls (Tambour 6 h, Je cherche 24 h, Mur 2 jours).',
    'en': 'Messages vanish on their own (Drum 6 h, Looking for 24 h, Wall 2 days).',
  },
  'me.know.5': {
    'fr': "Pour payer, fais-le en main propre ou par mobile money, hors de l'app.",
    'en': 'To pay, do it in person or by mobile money, outside the app.',
  },
  'me.know.6': {
    'fr': 'Sans Internet : Explorer, Tambour, Bulles et Mur marchent en proximité et en file locale. Avec Internet : vérification réseau et fonctions connectées optionnelles.',
    'en': 'Without Internet: Explore, Drum, Bubbles and Wall work via proximity and local queue. With Internet: network check and optional connected features.',
  },
};

/// Donne les textes dans la langue choisie.
class L {
  const L(this.lang);

  final String lang;

  static L of(BuildContext context) => L(SettingsScope.of(context).lang);

  String t(String key) {
    final Map<String, String>? entry = kStrings[key];
    if (entry == null) {
      return key;
    }
    return entry[lang] ?? entry['fr'] ?? key;
  }

  /// Comme t(), en remplaçant {n}, {t}, {name}... par des valeurs.
  String f(String key, Map<String, String> values) {
    String text = t(key);
    values.forEach((String k, String v) {
      text = text.replaceAll('{$k}', v);
    });
    return text;
  }
}
