import 'models.dart';
import 'nearby_service.dart';
import 'post_store.dart';
import 'settings.dart';
import 'widgets/delete_sheet.dart';

/// Supprime un message. « Chez moi » : il disparaît de ce téléphone.
/// « Pour tout le monde » (seulement l'auteur) : un ordre de suppression part
/// aussi vers les autres téléphones. Ça ne peut pas être garanti : un téléphone
/// hors de portée ou qui a déjà fait une copie peut le garder.
void performDelete({
  required PostStore store,
  required NearbyService mesh,
  required AppSettings settings,
  required Post post,
  required DeleteChoice choice,
}) {
  if (choice == DeleteChoice.everywhere && post.authorId == settings.deviceId) {
    final int now = store.now;
    final bool isPrivate = post.kind == PostKind.dm;
    mesh.publish(
      Post(
        id: Post.newId(),
        kind: PostKind.del,
        text: '-',
        author: settings.name,
        authorId: settings.deviceId,
        createdAt: now,
        expiresAt: post.expiresAt > now ? post.expiresAt : now + 3600000,
        parentId: post.id,
        toId: isPrivate ? post.toId : '',
        ttl: isPrivate ? 0 : 3,
      ),
    );
  }
  store.removeLocally(post);
}
