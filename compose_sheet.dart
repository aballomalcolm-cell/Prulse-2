import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme.dart';
import 'retro.dart';

/// Une rangée de choix (ex. : durée, catégorie).
class OptionGroup {
  const OptionGroup({
    required this.id,
    required this.label,
    required this.options,
    required this.initial,
    this.onlyWhenGroup,
    this.onlyWhenValue,
  });

  final String id;
  final String label;

  /// valeur -> texte affiché
  final List<MapEntry<String, String>> options;
  final String initial;

  /// Si renseigné : cette rangée n'apparaît que quand le groupe [onlyWhenGroup]
  /// a la valeur [onlyWhenValue].
  final String? onlyWhenGroup;
  final String? onlyWhenValue;
}

class ComposeResult {
  const ComposeResult(this.text, this.choices);

  final String text;
  final Map<String, String> choices;
}

/// Une feuille qui monte du bas : un champ de texte, des choix, un bouton.
Future<ComposeResult?> showComposeSheet(
  BuildContext context, {
  required String title,
  required String buttonLabel,
  required int maxLength,
  required String Function(Map<String, String> choices) hintFor,
  List<OptionGroup> groups = const <OptionGroup>[],
}) {
  return showModalBottomSheet<ComposeResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: PColors.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: PColors.ink, width: 3),
    ),
    builder: (BuildContext sheetContext) {
      return _ComposeSheet(
        title: title,
        buttonLabel: buttonLabel,
        maxLength: maxLength,
        hintFor: hintFor,
        groups: groups,
      );
    },
  );
}

class _ComposeSheet extends StatefulWidget {
  const _ComposeSheet({
    required this.title,
    required this.buttonLabel,
    required this.maxLength,
    required this.hintFor,
    required this.groups,
  });

  final String title;
  final String buttonLabel;
  final int maxLength;
  final String Function(Map<String, String> choices) hintFor;
  final List<OptionGroup> groups;

  @override
  State<_ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<_ComposeSheet> {
  final TextEditingController _controller = TextEditingController();
  late final Map<String, String> _choices = <String, String>{
    for (final OptionGroup g in widget.groups) g.id: g.initial,
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _visible(OptionGroup g) {
    final String? when = g.onlyWhenGroup;
    return when == null || _choices[when] == g.onlyWhenValue;
  }

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final bool canSend = _controller.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            for (final OptionGroup g in widget.groups)
              if (_visible(g)) ...<Widget>[
                Text(
                  g.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final MapEntry<String, String> o in g.options)
                      RetroChip(
                        label: o.value,
                        selected: _choices[g.id] == o.key,
                        onTap: () => setState(() => _choices[g.id] = o.key),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            RetroBox(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shadow: 3,
              child: TextField(
                controller: _controller,
                autofocus: true,
                maxLength: widget.maxLength,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (String _) => setState(() {}),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: widget.hintFor(_choices),
                  counterText: '',
                ),
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: RetroButton(
                label: widget.buttonLabel,
                onTap: canSend
                    ? () => Navigator.of(context).pop(
                          ComposeResult(
                            _controller.text.trim(),
                            Map<String, String>.of(_choices),
                          ),
                        )
                    : null,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.t('common.cancel')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
