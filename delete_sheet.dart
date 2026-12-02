import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme.dart';

enum DeleteChoice { local, everywhere }

/// La feuille « Supprimer ce message ? » (appui long sur un message).
Future<DeleteChoice?> askDelete(
  BuildContext context, {
  required bool canDeleteForAll,
  bool privateChat = false,
}) {
  final L l = L.of(context);
  return showModalBottomSheet<DeleteChoice>(
    context: context,
    builder: (BuildContext sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              l.t('del.title'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(l.t('del.local')),
            onTap: () => Navigator.of(sheetContext).pop(DeleteChoice.local),
          ),
          if (canDeleteForAll)
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined),
              title: Text(l.t(privateChat ? 'del.both' : 'del.all')),
              subtitle: Text(
                l.t('del.note'),
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
              onTap: () =>
                  Navigator.of(sheetContext).pop(DeleteChoice.everywhere),
            ),
          ListTile(
            leading: const Icon(Icons.close),
            title: Text(l.t('common.cancel')),
            onTap: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      ),
    ),
  );
}
