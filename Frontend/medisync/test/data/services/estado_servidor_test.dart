import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/estado_servidor.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/ui/componentes/aviso_conexion_servidor.dart';

const urlBase = 'http://backend.local';

void main() {
  group('EstadoServidor', () {
    test('sin contacto previo despierta al servidor con GET /api/anuncios', () async {
      final pedidos = <Uri>[];
      final estado = EstadoServidor(
        cliente: MockClient((p) async {
          pedidos.add(p.url);
          return http.Response('[]', 200);
        }),
      );

      await estado.asegurarDespierto(urlBase);

      expect(pedidos, [Uri.parse('$urlBase/api/anuncios')]);
      expect(estado.conectando.value, isFalse);
    });

    test('con contacto reciente no vuelve a despertar; pasados 14 minutos sí', () async {
      var ahora = DateTime(2026, 11, 16, 10);
      var pedidos = 0;
      final estado = EstadoServidor(
        cliente: MockClient((p) async {
          pedidos++;
          return http.Response('[]', 200);
        }),
        reloj: () => ahora,
      );

      estado.registrarContacto();
      ahora = ahora.add(const Duration(minutes: 13));
      await estado.asegurarDespierto(urlBase);
      expect(pedidos, 0);

      ahora = ahora.add(const Duration(minutes: 2));
      await estado.asegurarDespierto(urlBase);
      expect(pedidos, 1);
    });

    test('los pedidos simultáneos comparten una sola espera', () async {
      final respuesta = Completer<http.Response>();
      var pedidos = 0;
      final estado = EstadoServidor(
        cliente: MockClient((p) {
          pedidos++;
          return respuesta.future;
        }),
      );

      final primero = estado.asegurarDespierto(urlBase);
      final segundo = estado.asegurarDespierto(urlBase);
      respuesta.complete(http.Response('[]', 200));
      await Future.wait([primero, segundo]);

      expect(pedidos, 1);
    });

    test('si el servidor no responde no lanza error', () async {
      final estado = EstadoServidor(
        cliente: MockClient((p) async => throw http.ClientException('sin red')),
      );

      await expectLater(estado.asegurarDespierto(urlBase), completes);
      expect(estado.conectando.value, isFalse);
    });

    testWidgets('avisa solo si el servidor tarda más de 2 segundos', (tester) async {
      final respuesta = Completer<http.Response>();
      final estado = EstadoServidor(cliente: MockClient((p) => respuesta.future));

      final espera = estado.asegurarDespierto(urlBase);
      await tester.pump(const Duration(seconds: 1));
      expect(estado.conectando.value, isFalse);

      await tester.pump(const Duration(seconds: 2));
      expect(estado.conectando.value, isTrue);

      respuesta.complete(http.Response('[]', 200));
      await tester.pump();
      await espera;
      expect(estado.conectando.value, isFalse);
    });
  });

  group('EstadoServidor — aviso de carga', () {
    testWidgets('avisa si hay pedidos de más de 1 segundo y se oculta al terminar todos', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)));

      estado.iniciarPedido();
      estado.iniciarPedido();
      await tester.pump(const Duration(milliseconds: 500));
      expect(estado.cargando.value, isFalse);

      await tester.pump(const Duration(milliseconds: 600));
      expect(estado.cargando.value, isTrue);

      estado.terminarPedido();
      expect(estado.cargando.value, isTrue);
      estado.terminarPedido();
      expect(estado.cargando.value, isFalse);
    });

    testWidgets('un pedido rápido no muestra el aviso', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)));

      estado.iniciarPedido();
      await tester.pump(const Duration(milliseconds: 300));
      estado.terminarPedido();
      await tester.pump(const Duration(seconds: 2));

      expect(estado.cargando.value, isFalse);
    });

    test('terminar sin pedidos en curso no rompe el contador', () {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)));

      estado.terminarPedido();

      expect(estado.cargando.value, isFalse);
    });
  });

  group('ApiClient con EstadoServidor', () {
    test('espera al servidor antes del pedido y registra el contacto', () async {
      final orden = <String>[];
      final estado = EstadoServidor(
        cliente: MockClient((p) async {
          orden.add('despertar ${p.url.path}');
          return http.Response('[]', 200);
        }),
      );
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt'),
        baseUrl: urlBase,
        cliente: MockClient((p) async {
          orden.add('pedido ${p.url.path}');
          return http.Response('{}', 200);
        }),
        estadoServidor: estado,
      );

      await api.get('/api/turnos');
      await api.get('/api/turnos');

      expect(orden, ['despertar /api/anuncios', 'pedido /api/turnos', 'pedido /api/turnos']);
    });

    testWidgets('un pedido lento muestra "Cargando" y en segundo plano no', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)))
        ..registrarContacto();
      var respuesta = Completer<http.Response>();
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt'),
        baseUrl: urlBase,
        cliente: MockClient((p) => respuesta.future),
        estadoServidor: estado,
      );

      final pedido = api.get('/api/turnos');
      await tester.pump(const Duration(milliseconds: 1100));
      expect(estado.cargando.value, isTrue);
      respuesta.complete(http.Response('{}', 200));
      await tester.pump();
      await pedido;
      expect(estado.cargando.value, isFalse);

      respuesta = Completer<http.Response>();
      final sondeo = api.get('/api/notificaciones/no-leidas', segundoPlano: true);
      await tester.pump(const Duration(milliseconds: 1100));
      expect(estado.cargando.value, isFalse);
      respuesta.complete(http.Response('{}', 200));
      await tester.pump();
      await sondeo;
    });

    testWidgets('un pedido con error también oculta el aviso', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)))
        ..registrarContacto();
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt'),
        baseUrl: urlBase,
        cliente: MockClient((p) async => throw http.ClientException('sin red')),
        estadoServidor: estado,
      );

      await expectLater(api.get('/api/turnos'), throwsA(isA<ErrorConexion>()));
      await tester.pump(const Duration(seconds: 2));

      expect(estado.cargando.value, isFalse);
    });

    test('con un cliente inyectado y sin estado no hace la espera', () async {
      final rutas = <String>[];
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt'),
        baseUrl: urlBase,
        cliente: MockClient((p) async {
          rutas.add(p.url.path);
          return http.Response('{}', 200);
        }),
      );

      await api.get('/api/turnos');

      expect(rutas, ['/api/turnos']);
    });
  });

  group('AvisoConexionServidor', () {
    testWidgets('muestra el aviso mientras conecta y lo oculta después', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)));
      await tester.pumpWidget(
        MaterialApp(
          home: AvisoConexionServidor(estado: estado, child: const Text('contenido')),
        ),
      );
      expect(find.text(AvisoConexionServidor.texto), findsNothing);

      estado.conectando.value = true;
      await tester.pump();
      expect(find.text(AvisoConexionServidor.texto), findsOneWidget);
      expect(find.text('contenido'), findsOneWidget);

      estado.conectando.value = false;
      await tester.pump();
      expect(find.text(AvisoConexionServidor.texto), findsNothing);
    });

    testWidgets('muestra "Cargando" y prioriza el aviso de conexión', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)));
      await tester.pumpWidget(
        MaterialApp(
          home: AvisoConexionServidor(estado: estado, child: const Text('contenido')),
        ),
      );

      estado.cargando.value = true;
      await tester.pump();
      expect(find.text(AvisoConexionServidor.textoCargando), findsOneWidget);

      estado.conectando.value = true;
      await tester.pump();
      expect(find.text(AvisoConexionServidor.texto), findsOneWidget);
      expect(find.text(AvisoConexionServidor.textoCargando), findsNothing);

      estado.conectando.value = false;
      estado.cargando.value = false;
      await tester.pump();
      expect(find.text(AvisoConexionServidor.textoCargando), findsNothing);
    });

    testWidgets('es un recuadro abajo a la izquierda que no bloquea los toques', (tester) async {
      final estado = EstadoServidor(cliente: MockClient((p) async => http.Response('[]', 200)));
      var toques = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AvisoConexionServidor(
            estado: estado,
            child: SizedBox.expand(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => toques++,
              ),
            ),
          ),
        ),
      );

      estado.conectando.value = true;
      await tester.pump();
      final aviso = find.text(AvisoConexionServidor.texto);
      final tamanioPantalla = tester.view.physicalSize / tester.view.devicePixelRatio;
      final recuadro = tester.getRect(aviso);
      expect(recuadro.left, lessThan(tamanioPantalla.width / 2));
      expect(recuadro.top, greaterThan(tamanioPantalla.height / 2));
      expect(recuadro.width, lessThanOrEqualTo(AvisoConexionServidor.anchoMaximo));

      await tester.tap(aviso, warnIfMissed: false);
      expect(toques, 1);
    });
  });
}
