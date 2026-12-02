import '../nearby_service.dart';
import '../strings.dart';

/// Texte lisible de l'état d'un de MES messages :
/// reçu par X voisin(s) (accusé de réception), en attente, ou gardé ici.
String deliveryLabel(L l, NearbyService mesh, String postId) {
  final String status = mesh.deliveryStatus(postId);
  if (status == 'sent') {
    return l.f('tx.sent', <String, String>{
      'n': '${mesh.deliveredToCount(postId)}',
    });
  }
  if (status == 'queued') {
    return l.t('tx.queued');
  }
  return l.t('tx.local');
}
