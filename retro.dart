import 'package:flutter/material.dart';

import '../theme.dart';

/// Un panneau à relief modéré : fond dégradé léger, bord fin et ombre douce.
/// Il prend les couleurs du thème choisi.
class RetroBox extends StatelessWidget {
  const RetroBox({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.shadow = 4,
  });

  final Widget child;

  /// Fond du panneau (la couleur des cartes du thème si absent).
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double shadow;

  @override
  Widget build(BuildContext context) {
    final PTheme t = PTheme.current;
    final Color base = color ?? t.card;
    final bool light = t.brightness == Brightness.light;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[shade(base, light ? 0.03 : 0.04), base],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: t.line, width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(light ? 0.14 : 0.40),
            offset: Offset(0, shadow),
            blurRadius: shadow * 3,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Un bouton 3D à relief modéré : dégradé, reflet et liseré inférieur.
/// Assez grand pour le doigt (au moins 48 de haut).
/// Si onTap est null, le bouton est grisé et ne fait rien.
class RetroButton extends StatelessWidget {
  const RetroButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
  });

  final String label;
  final VoidCallback? onTap;

  /// Couleur du bouton (l'accent fort du thème si absent).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final PTheme t = PTheme.current;
    final Color base = color ?? t.sunset;
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(26),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[shade(base, 0.10), base],
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: shade(base, -0.28), width: 1.5),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: shade(base, -0.28),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    offset: const Offset(0, 8),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: readableOn(base),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une petite pastille à toucher pour choisir (filtre, durée, catégorie...).
class RetroChip extends StatelessWidget {
  const RetroChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PTheme t = PTheme.current;
    final Color base = selected ? t.sun : t.card;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[shade(base, 0.08), base],
                  )
                : null,
            color: selected ? null : base,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? shade(base, -0.30) : t.line,
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: readableOn(base),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une étiquette colorée (catégorie d'une annonce, par exemple).
class RetroTag extends StatelessWidget {
  const RetroTag({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: shade(color, -0.30), width: 1.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: readableOn(color),
        ),
      ),
    );
  }
}
