import 'dart:async';

/// Lanza ya el pedido de [pedir] para poder lanzar varios pedidos
/// independientes a la vez y esperarlos después uno por uno con el mismo
/// `try/catch` que si fueran en serie.
///
/// Cada pedido al backend tarda unos 200 ms solo de red (Uruguay → Render
/// en Virginia); lanzarlos juntos evita sumar esa demora por cada uno. Se
/// hacen exactamente los mismos pedidos que antes.
///
/// - Un error lanzado al llamar a [pedir] (antes de devolver el `Future`)
///   también llega como error del `Future`, igual que con `await` en serie.
/// - Si un pedido anterior falla, el `await` de este nunca llega a
///   ejecutarse: el manejador vacío que se agrega acá evita que su error
///   quede como "no manejado". Quien sí lo espera recibe el error igual.
Future<T> pedidoAnticipado<T>(FutureOr<T> Function() pedir) {
  final pedido = Future<T>.sync(pedir);
  unawaited(pedido.then<void>((_) {}, onError: (Object _) {}));
  return pedido;
}
