import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/pedido_anticipado.dart';

void main() {
  group('pedidoAnticipado', () {
    test('los pedidos arrancan juntos y no uno detrás del otro', () async {
      final primero = Completer<int>();
      final segundo = Completer<String>();
      var arrancados = 0;
      Future<T> pedido<T>(Completer<T> completer) {
        arrancados++;
        return completer.future;
      }

      final pedidoUno = pedidoAnticipado(() => pedido(primero));
      final pedidoDos = pedidoAnticipado(() => pedido(segundo));
      expect(arrancados, 2);

      segundo.complete('b');
      primero.complete(1);
      expect(await pedidoUno, 1);
      expect(await pedidoDos, 'b');
    });

    test('quien lo espera recibe el error igual que en serie', () async {
      final pedido = pedidoAnticipado<int>(
        () => Future<int>.error(StateError('falla')),
      );
      await expectLater(pedido, throwsA(isA<StateError>()));
    });

    test('un error lanzado al llamar también llega por el Future', () async {
      final pedido = pedidoAnticipado<int>(() => throw StateError('al llamar'));
      await expectLater(pedido, throwsA(isA<StateError>()));
    });

    test(
      'un pedido que falla y nunca se espera no deja un error sin manejar',
      () async {
        final erroresSueltos = <Object>[];
        await runZonedGuarded(() async {
          final primero = pedidoAnticipado<int>(
            () => Future<int>.error(StateError('primero')),
          );
          pedidoAnticipado<int>(() => Future<int>.error(StateError('segundo')));
          try {
            await primero;
          } on StateError {
            // Como en serie: falla el primero y el segundo no se espera.
          }
          await Future<void>.delayed(Duration.zero);
        }, (error, _) => erroresSueltos.add(error));
        expect(erroresSueltos, isEmpty);
      },
    );
  });
}
