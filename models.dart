import 'dart:math';

/// Les sortes de messages qui voyagent de téléphone en téléphone.
enum PostKind { drum, wall, ask, reply, bubble, bubbleMsg, dm, poll, vote, del }

/// Catégories permises pour une annonce du Mur local ('' = aucune).
const Set<String> kCategories = <String>{'', 'help', 'lost', 'service', 'sale'};

final RegExp _controlChars = RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]');

PostKind? postKindFromName(Object? name) {
  if (name is! String) {
    return null;
  }
  for (final PostKind kind in PostKind.values) {
    if (kind.name == name) {
      return kind;
    }
  }
  return null;
}

int maxTextLength(PostKind kind) {
  switch (kind) {
    case PostKind.drum:
      return 140;
    case PostKind.bubble:
      return 60;
    case PostKind.wall:
    case PostKind.ask:
    case PostKind.reply:
    case PostKind.bubbleMsg:
    case PostKind.dm:
      return 280;
    case PostKind.poll:
      return 240;
    case PostKind.vote:
    case PostKind.del:
      return 1;
  }
}

/// Un vote du quartier : une question et 2 à 4 choix. Le texte du message est
/// la question puis un choix par ligne.
class Poll {
  const Poll(this.question, this.options);

  final String question;
  final List<String> options;

  static Poll? parse(String text) {
    final List<String> lines =
        text.split('\n').map((String e) => e.trim()).toList();
    if (lines.length < 3 || lines.length > 5) {
      return null;
    }
    if (lines.any((String e) => e.isEmpty)) {
      return null;
    }
    if (lines.first.length > 100) {
      return null;
    }
    final List<String> options = lines.sublist(1);
    if (options.any((String o) => o.length > 30)) {
      return null;
    }
    return Poll(lines.first, options);
  }

  static String encode(String question, List<String> options) {
    return <String>[
      question.trim(),
      ...options.map((String o) => o.trim()),
    ].join('\n');
  }
}

/// Un message : un coup de Tambour, une annonce, une demande, une réponse,
/// une bulle ou un message dans une bulle.
class Post {
  const Post({
    required this.id,
    required this.kind,
    required this.text,
    required this.author,
    required this.authorId,
    required this.createdAt,
    required this.expiresAt,
    this.category = '',
    this.parentId = '',
    this.toId = '',
    this.ttl = 0,
    this.hops = 0,
  });

  final String id;
  final PostKind kind;
  final String text;
  final String author;

  /// Identifiant du téléphone de l'auteur (sert à reconnaître "mes" messages).
  final String authorId;

  /// Dates en millisecondes depuis 1970.
  final int createdAt;
  final int expiresAt;

  final String category;

  /// Pour une réponse ou un message de bulle : le message auquel il appartient.
  final String parentId;

  /// Pour un message privé (dm) : l'identifiant du téléphone destinataire.
  final String toId;

  /// Combien de fois ce message peut encore être relayé.
  final int ttl;

  /// Combien de fois il a déjà été relayé quand il est arrivé ici.
  final int hops;

  Post copyWith({int? ttl, int? hops}) {
    return Post(
      id: id,
      kind: kind,
      text: text,
      author: author,
      authorId: authorId,
      createdAt: createdAt,
      expiresAt: expiresAt,
      category: category,
      parentId: parentId,
      toId: toId,
      ttl: ttl ?? this.ttl,
      hops: hops ?? this.hops,
    );
  }

  Map<String, Object> toJson() {
    return <String, Object>{
      'id': id,
      'kind': kind.name,
      'text': text,
      'author': author,
      'aid': authorId,
      'created': createdAt,
      'expires': expiresAt,
      'cat': category,
      'parent': parentId,
      'to': toId,
      'ttl': ttl,
      'hops': hops,
    };
  }

  /// Lit un message reçu d'un autre téléphone. Renvoie null si quoi que ce soit
  /// cloche : on ne fait jamais confiance à ce qui arrive du réseau.
  static Post? tryParse(Object? json, {required int now}) {
    if (json is! Map) {
      return null;
    }
    final Object? id = json['id'];
    final PostKind? kind = postKindFromName(json['kind']);
    final Object? text = json['text'];
    final Object? author = json['author'];
    final Object? aid = json['aid'];
    final Object? created = json['created'];
    final Object? expires = json['expires'];
    final Object? cat = json['cat'];
    final Object? parent = json['parent'];
    final Object? ttl = json['ttl'];
    final Object? hops = json['hops'];
    final Object? to = json['to'];

    if (id is! String || id.isEmpty || id.length > 40) {
      return null;
    }
    if (kind == null) {
      return null;
    }
    if (text is! String) {
      return null;
    }
    final String cleanText = text.replaceAll(_controlChars, '').trim();
    if (cleanText.isEmpty || cleanText.length > maxTextLength(kind)) {
      return null;
    }
    if (kind == PostKind.poll && Poll.parse(cleanText) == null) {
      return null;
    }
    if (kind == PostKind.vote && !RegExp(r'^[0-3]$').hasMatch(cleanText)) {
      return null;
    }
    if (author is! String) {
      return null;
    }
    final String cleanAuthor = author.replaceAll(_controlChars, '').trim();
    if (cleanAuthor.isEmpty || cleanAuthor.length > 20) {
      return null;
    }
    if (aid is! String || aid.isEmpty || aid.length > 40) {
      return null;
    }
    if (created is! int || expires is! int) {
      return null;
    }
    const int day = 86400000;
    if (created > now + day) {
      return null; // l'horloge de l'autre téléphone avance trop
    }
    if (expires <= now) {
      return null; // déjà disparu
    }
    if (expires - created > 7 * day) {
      return null;
    }
    final String category = cat is String ? cat : '';
    if (!kCategories.contains(category)) {
      return null;
    }
    final String parentId = parent is String ? parent : '';
    if (parentId.length > 40) {
      return null;
    }
    final String toId = to is String ? to : '';
    if (toId.length > 40) {
      return null;
    }
    if (kind == PostKind.dm && (toId.isEmpty || toId == aid)) {
      return null;
    }
    if ((kind == PostKind.reply ||
            kind == PostKind.bubbleMsg ||
            kind == PostKind.vote ||
            kind == PostKind.del) &&
        parentId.isEmpty) {
      return null;
    }
    final int ttlValue = ttl is int ? max(0, min(5, ttl)) : 0;
    final int hopsValue = hops is int ? max(0, min(20, hops)) : 0;

    return Post(
      id: id,
      kind: kind,
      text: cleanText,
      author: cleanAuthor,
      authorId: aid,
      createdAt: created,
      expiresAt: expires,
      category: category,
      parentId: parentId,
      toId: (kind == PostKind.dm || kind == PostKind.del) ? toId : '',
      ttl: ttlValue,
      hops: hopsValue,
    );
  }

  /// Un identifiant au hasard pour un nouveau message.
  static String newId() {
    final Random random = Random.secure();
    const String chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List<String>.generate(
      12,
      (int _) => chars[random.nextInt(chars.length)],
    ).join();
  }
}
