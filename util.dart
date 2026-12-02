/// Un nombre qui reste le même pour un même texte (contrairement à hashCode).
/// Sert à placer chaque personne toujours au même endroit sur le radar.
int stableHash(String text) {
  int h = 7;
  for (final int unit in text.codeUnits) {
    h = (h * 31 + unit) & 0x7fffffff;
  }
  return h;
}
