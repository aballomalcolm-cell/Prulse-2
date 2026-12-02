import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme.dart';

/// Demande le prénom. Renvoie null si la personne annule.
Future<String?> askName(
  BuildContext context, {
  String initial = '',
  bool allowCancel = false,
}) {
  final TextEditingController controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    barrierDismissible: allowCancel,
    builder: (BuildContext dialogContext) {
      final L l = L.of(dialogContext);
      return StatefulBuilder(
        builder: (BuildContext _, StateSetter setLocal) {
          return AlertDialog(
            backgroundColor: PColors.paper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: PColors.ink, width: 3),
            ),
            title: Text(
              l.t('name.title'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 20,
              textCapitalization: TextCapitalization.words,
              onChanged: (String _) => setLocal(() {}),
              decoration: InputDecoration(hintText: l.t('name.hint')),
            ),
            actions: <Widget>[
              if (allowCancel)
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l.t('common.cancel')),
                ),
              TextButton(
                onPressed: controller.text.trim().isEmpty
                    ? null
                    : () => Navigator.of(dialogContext).pop(controller.text.trim()),
                child: Text(
                  l.t('name.ok'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
