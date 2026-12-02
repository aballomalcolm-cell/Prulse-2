import 'dart:math';

import '../strings.dart';

/// "il y a 5 min", "à l'instant"...
String agoText(L l, int createdAt, int now) {
  final int diff = max(0, now - createdAt);
  final int minutes = diff ~/ 60000;
  if (minutes < 1) {
    return l.t('ago.now');
  }
  if (minutes < 60) {
    return l.f('ago.min', <String, String>{'n': '$minutes'});
  }
  final int hours = minutes ~/ 60;
  if (hours < 24) {
    return l.f('ago.hour', <String, String>{'n': '$hours'});
  }
  return l.f('ago.day', <String, String>{'n': '${hours ~/ 24}'});
}

/// Temps restant : "45 min", "2 h", "2 h 10".
String leftText(int millis) {
  final int minutes = max(1, millis ~/ 60000);
  if (minutes < 60) {
    return '$minutes min';
  }
  final int h = minutes ~/ 60;
  final int m = minutes % 60;
  return m == 0 ? '$h h' : '$h h $m';
}
