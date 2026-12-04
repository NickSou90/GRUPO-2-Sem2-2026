import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'api_error.dart';
import 'estado_servidor.dart';
import 'token_provider.dart';
import '../../l10n/errores_backend.dart';
import '../../l10n/idioma_app.dart';

class MultipartFormFile {
  const MultipartFormFile({
    required this.nombreCampo,
    required this.nombreArchivo,
    required this.bytes,
    this.tipoContenido,
  });

  final String nombreCampo;
  final String nombreArchivo;
  final Uint8List bytes;

  /// Content-Type de la parte (p. ej. `image/png`). `null` deja el valor por
  /// defecto de `http` (`application/octet-stream`), que es lo que usaban
  /// los envíos existentes (CSV, novedades).
  final String? tipoContenido;
}

/// Único punto de contacto HTTP con el backend de MediSync.
///
/// Reglas de arquitectura (README del frontend): las vistas no hacen HTTP;
/// los ViewModels delegan en repositorios, y los repositorios usan
/// [ApiClient] para el transporte, convirtiendo el JSON decodificado en
/// modelos de dominio. El cliente no serializa modelos de dominio ni conoce
/// reglas de negocio (RN-03, RN-11 quedan en el backend).
///
/// Contrato con el backend MediSync:
/// - Base `/api` (sin `/api/v1`), configurada por constructor o con
///   `--dart-define=API_BASE_URL=...` (default `http://localhost:8080`).
/// - Header `Authorization: Bearer <token>` en toda llamada; sin token no
///   se hace la llamada (lanza [ErrorSesion]).
/// - Header `Authorization` en toda llamada autorizada; las llamadas `sinToken: true` (rutas públicas) lo omiten.
/// - Errores `ProblemDetail` RFC 7807 con `detail` en español; se clasifican
///   por código de estado HTTP (ver [ApiError]).
///
/// Métodos nuevos (p. ej. multipart para CSV) se agregan aquí con un PR;
/// no se reimplementa transporte en repositorios individuales.
class ApiClient {
  final TokenProvider tokenProvider;
  final http.Client _cliente;
  final String _baseUrl;
  final Duration _timeout;
  final Duration _timeoutArchivos;
  final EstadoServidor? _estadoServidor;

  /// [estadoServidor] espera a que el backend despierte antes de cada pedido
  /// (ver [EstadoServidor]). Si no se indica, se usa la instancia compartida
  /// solo cuando tampoco se inyecta [cliente]: los tests que inyectan un
  /// cliente falso no hacen esa espera.
  ApiClient({
    required this.tokenProvider,
    http.Client? cliente,
    String? baseUrl,
    Duration? timeout,
    Duration? timeoutArchivos,
    EstadoServidor? estadoServidor,
  }) : _estadoServidor =
           estadoServidor ??
           (cliente == null ? EstadoServidor.instancia : null),
       _timeoutArchivos = timeoutArchivos ?? const Duration(minutes: 2),
       _cliente = cliente ?? http.Client(),
       _baseUrl =
           baseUrl ??
           const String.fromEnvironment(
             'API_BASE_URL',
             defaultValue: 'http://localhost:8080',
           ),
       _timeout = timeout ?? const Duration(seconds: 10);

  /// GET con query opcional; devuelve el JSON decodificado.
  /// [sinToken] permite consultar rutas públicas sin exigir sesión.
  /// [segundoPlano] es para consultas periódicas que el usuario no está
  /// esperando (p. ej. el contador de la campana): no muestran el aviso de
  /// "Cargando".
  /// Ej.: `get('/api/turnos', query: {'consultorioId': '2', 'tamano': '100'})`.
  Future<Map<String, Object?>> get(
    String ruta, {
    Map<String, String>? query,
    bool sinToken = false,
    bool segundoPlano = false,
  }) async {
    final encabezados = await _headers(sinToken: sinToken);
    final respuesta = await _ejecutar(
      () => _cliente.get(_uri(ruta, query), headers: encabezados),
      segundoPlano: segundoPlano,
    );
    return _decodificado(respuesta);
  }

  /// GET que devuelve una lista JSON en el nivel superior.
  Future<List<Object?>> getList(
    String ruta, {
    Map<String, String>? query,
  }) async {
    final encabezados = await _headers();
    final respuesta = await _ejecutar(
      () => _cliente.get(_uri(ruta, query), headers: encabezados),
    );
    return _lista(respuesta);
  }

  /// POST con body JSON cuya respuesta es un arreglo (p. ej.
  /// `POST /api/consultas/{id}/pases`). Mismos errores que [post].
  Future<List<Object?>> postList(String ruta, {Object? cuerpo}) async {
    final respuesta = await _ejecutar(() async {
      final peticion = http.Request('POST', _uri(ruta));
      peticion.headers.addAll(await _headersJson());
      peticion.body = jsonEncode(cuerpo);
      return http.Response.fromStream(await _cliente.send(peticion));
    });
    return _lista(respuesta);
  }

  List<Object?> _lista(http.Response respuesta) {
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      _decodificado(respuesta);
    }
    if (respuesta.bodyBytes.isEmpty) return const [];
    try {
      final json = jsonDecode(_textoUtf8(respuesta));
      if (json is List) return List<Object?>.from(json);
    } on FormatException {
      throw ErrorServidor(
        'La respuesta del servidor no tiene el formato esperado.',
        respuesta.statusCode,
      );
    }
    throw ErrorServidor(
      'La respuesta del servidor no tiene el formato esperado.',
      respuesta.statusCode,
    );
  }

  /// POST con body JSON. [cuerpo] admite `Map`/`List` o valores primitivos,
  /// necesario para rutas que esperan JSON crudo (p. ej. el preview de
  /// suspensión espera la string `"TEMPORAL"`).
  /// [sinToken] SOLO rutas PÚBLICAS (p. ej. CU 1.1 login): no exige token y
  /// no envía el header `Authorization`.
  /// [encabezados] se agregan a los de siempre (p. ej. `X-Canal` del login).
  Future<Map<String, Object?>> post(
    String ruta, {
    Object? cuerpo,
    bool sinToken = false,
    Map<String, String>? encabezados,
  }) => _enviar(
    'POST',
    ruta,
    cuerpo,
    sinToken: sinToken,
    encabezados: encabezados,
  );

  /// POST multipart/form-data con un CSV en la parte [nombreCampo].
  Future<Map<String, Object?>> postMultipart(
    String ruta, {
    required String nombreArchivo,
    required Uint8List bytes,
    String nombreCampo = 'archivo',
  }) => postMultipartForm(
    ruta,
    campos: const {},
    archivos: [
      MultipartFormFile(
        nombreCampo: nombreCampo,
        nombreArchivo: nombreArchivo,
        bytes: bytes,
      ),
    ],
  );

  /// POST multipart/form-data con campos de texto y uno o más archivos.
  Future<Map<String, Object?>> postMultipartForm(
    String ruta, {
    required Map<String, String> campos,
    required List<MultipartFormFile> archivos,
  }) => _enviarMultipart('POST', ruta, campos, archivos);

  /// PUT multipart/form-data, mismo contrato que [postMultipartForm]
  /// (p. ej. RF-19 `PUT /api/anuncios/{id}`).
  Future<Map<String, Object?>> putMultipartForm(
    String ruta, {
    required Map<String, String> campos,
    required List<MultipartFormFile> archivos,
  }) => _enviarMultipart('PUT', ruta, campos, archivos);

  /// PATCH, mismo contrato que [post].
  Future<Map<String, Object?>> patch(String ruta, {Object? cuerpo}) =>
      _enviar('PATCH', ruta, cuerpo);

  /// PUT, mismo contrato que [post] (p. ej. RF-05 `PUT /api/usuarios/{id}`).
  Future<Map<String, Object?>> put(String ruta, {Object? cuerpo}) =>
      _enviar('PUT', ruta, cuerpo);

  /// DELETE; la respuesta esperable es vacía. Un estado de error se lanza
  /// como [ApiError], igual que en el resto de los métodos.
  ///
  /// [cuerpo] opcional: se manda como JSON (p. ej. la baja del token de
  /// push, `DELETE /api/notificaciones/dispositivos {token}`).
  Future<void> delete(String ruta, {Object? cuerpo}) async {
    final respuesta = await _ejecutar(() async {
      if (cuerpo == null) {
        return _cliente.delete(_uri(ruta), headers: await _headers());
      }
      return _cliente.delete(
        _uri(ruta),
        headers: await _headersJson(),
        body: jsonEncode(cuerpo),
      );
    });
    _decodificado(respuesta);
  }

  // ----------------------------------------------------------------------

  /// Los envíos con archivos usan [_timeoutArchivos]: subir imágenes o videos
  /// tarda bastante más que una llamada JSON.
  Future<Map<String, Object?>> _enviarMultipart(
    String metodo,
    String ruta,
    Map<String, String> campos,
    List<MultipartFormFile> archivos,
  ) async {
    final respuesta = await _ejecutar(() async {
      final peticion = http.MultipartRequest(metodo, _uri(ruta));
      peticion.headers.addAll(await _headers());
      peticion.fields.addAll(campos);
      peticion.files.addAll(
        archivos.map(
          (archivo) => http.MultipartFile.fromBytes(
            archivo.nombreCampo,
            archivo.bytes,
            filename: archivo.nombreArchivo,
            contentType: switch (archivo.tipoContenido) {
              final tipo? => MediaType.parse(tipo),
              null => null,
            },
          ),
        ),
      );
      return http.Response.fromStream(await _cliente.send(peticion));
    }, timeout: _timeoutArchivos);
    return _decodificado(respuesta);
  }

  Future<Map<String, Object?>> _enviar(
    String metodo,
    String ruta,
    Object? cuerpo, {
    bool sinToken = false,
    Map<String, String>? encabezados,
  }) async {
    final respuesta = await _ejecutar(() async {
      final peticion = http.Request(metodo, _uri(ruta));
      peticion.headers.addAll(await _headersJson(sinToken: sinToken));
      if (encabezados != null) peticion.headers.addAll(encabezados);
      peticion.body = jsonEncode(cuerpo);
      return http.Response.fromStream(await _cliente.send(peticion));
    });
    return _decodificado(respuesta);
  }

  Future<http.Response> _ejecutar(
    Future<http.Response> Function() operacion, {
    Duration? timeout,
    bool segundoPlano = false,
  }) async {
    final estado = _estadoServidor;
    final avisarCarga = estado != null && !segundoPlano;
    if (avisarCarga) estado.iniciarPedido();
    try {
      if (estado != null) await estado.asegurarDespierto(_baseUrl);
      final respuesta = await operacion().timeout(timeout ?? _timeout);
      estado?.registrarContacto();
      return respuesta;
    } on TimeoutException {
      throw const ErrorConexion();
    } on ApiError {
      rethrow;
    } on Exception catch (e) {
      // incl. SocketException (nativo) y ClientException de http (web y nativo)
      throw ErrorConexion(e.toString());
    } finally {
      if (avisarCarga) estado.terminarPedido();
    }
  }

  Uri _uri(String ruta, [Map<String, String>? query]) {
    assert(
      ruta.startsWith('/'),
      'La ruta es relativa a la base, ej. /api/turnos',
    );
    final base = Uri.parse(_baseUrl);
    return base.replace(
      path: '${base.path}$ruta',
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  /// Con `sinToken: true` (rutas públicas, §7.1 del plan CU 1.1) envía SOLO
  /// `Accept` (+`Content-Type` si [conJson]), sin exigir token; en el resto,
  /// exactamente como siempre con el header `Authorization`.
  Future<Map<String, String>> _headers({
    bool conJson = false,
    bool sinToken = false,
  }) async {
    if (sinToken) {
      final publicos = {'Accept': 'application/json'};
      if (conJson) publicos['Content-Type'] = 'application/json';
      return publicos;
    }
    final token = await tokenProvider.obtenerToken();
    if (token == null || token.trim().isEmpty) {
      throw ErrorSesion();
    }
    final headers = {
      'Authorization': 'Bearer ${token.trim()}',
      'Accept': 'application/json',
    };
    if (conJson) headers['Content-Type'] = 'application/json';
    return headers;
  }

  Future<Map<String, String>> _headersJson({bool sinToken = false}) =>
      _headers(conJson: true, sinToken: sinToken);

  /// Decodifica la respuesta, o lanza el error tipado por status: el backend
  /// responde 401/403 con un reto Basic no JSON, y los controllers sin
  /// handler propio pueden responder 5xx sin ProblemDetail. En todos esos
  /// casos se clasifica igualmente por código de estado.
  Map<String, Object?> _decodificado(http.Response respuesta) {
    final status = respuesta.statusCode;
    if (status >= 200 && status < 300) {
      if (respuesta.bodyBytes.isEmpty) return const {};
      final json = _intentarJson(respuesta);
      if (json == null) {
        throw ErrorServidor(
          'La respuesta del servidor no tiene el formato esperado.',
          status,
        );
      }
      return json;
    }

    final json = _intentarJson(respuesta);
    final mensaje = json == null
        ? _mensajeGenerico(status)
        : traducirErrorBackend(
                json['codigo'] as String?,
                json['parametros'] as Map<String, Object?>?,
              ) ??
              (json['detail'] as String?) ??
              (json['title'] as String?) ??
              _mensajeGenerico(status);

    if (status == 401 || status == 403) throw ErrorSesion(mensaje, status);
    if (status == 404) throw ErrorNoEncontrado(mensaje, status);
    if (status == 409) throw ErrorConflicto(mensaje, status);
    if (status >= 500) throw ErrorServidor(mensaje, status);
    throw ErrorDatosInvalidos(mensaje, status);
  }

  String _mensajeGenerico(int status) {
    if (status == 401 || status == 403) return textosActuales.datSesionNoValidada;
    if (status == 404) return textosActuales.datRecursoNoEncontrado;
    if (status == 409) return textosActuales.datConflicto;
    if (status >= 500) return textosActuales.datProblemaServidor;
    return textosActuales.datDatosInvalidos;
  }

  Map<String, Object?>? _intentarJson(http.Response respuesta) {
    if (respuesta.bodyBytes.isEmpty) return null;
    try {
      final decodificado = jsonDecode(_textoUtf8(respuesta));
      if (decodificado is Map) return Map<String, Object?>.from(decodificado);
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Cuerpo de la respuesta decodificado SIEMPRE como UTF-8.
  ///
  /// `respuesta.body` usa el `charset` del `Content-Type` y, si falta,
  /// cae a Latin-1: los `ProblemDetail` del backend llegan como
  /// `application/problem+json` sin `charset`, y los acentos se veían como
  /// «mÃ©dico» o «contraseÃ±a». El backend (Spring) siempre responde en
  /// UTF-8, así que se decodifican los bytes directamente.
  static String _textoUtf8(http.Response respuesta) =>
      utf8.decode(respuesta.bodyBytes, allowMalformed: true);
}
