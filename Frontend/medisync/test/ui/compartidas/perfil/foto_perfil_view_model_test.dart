import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/reglas_foto_perfil.dart';
import 'package:medisync/ui/compartidas/perfil/foto_perfil_view_model.dart';

import '../../../support/foto_perfil_repo_fake.dart';

void main() {
  test('cargar trae la URL; sin foto queda null', () async {
    final conFoto = FotoPerfilViewModel(
      repositorio: FotoPerfilRepoFake(url: 'https://storage/a.png'),
    );
    await conFoto.cargar();
    expect(conFoto.url, 'https://storage/a.png');
    expect(conFoto.tieneFoto, isTrue);

    final sinFoto = FotoPerfilViewModel(repositorio: FotoPerfilRepoFake());
    await sinFoto.cargar();
    expect(sinFoto.tieneFoto, isFalse);
    expect(sinFoto.ocupado, isFalse);
  });

  test(
    'si falla la carga inicial se muestran las iniciales sin error',
    () async {
      final modelo = FotoPerfilViewModel(
        repositorio: FotoPerfilRepoFake(
          errorAlObtener: const ErrorServidor('Storage caído', 502),
        ),
      );
      await modelo.cargar();

      expect(modelo.tieneFoto, isFalse);
      expect(modelo.error, isNull);
    },
  );

  test(
    'subir manda el tipo detectado por firma y guarda la URL nueva',
    () async {
      final repo = FotoPerfilRepoFake();
      final modelo = FotoPerfilViewModel(repositorio: repo);

      final ok = await modelo.subir(
        nombreArchivo: 'yo.png',
        bytes: pngDePrueba,
      );

      expect(ok, isTrue);
      expect(repo.cargas.single.tipo, 'image/png');
      expect(modelo.url, contains('yo.png'));
      expect(modelo.exito, FotoPerfilViewModel.textoSubida);
      expect(modelo.ocupado, isFalse);
    },
  );

  test('subir rechaza en el cliente un archivo que no es imagen', () async {
    final repo = FotoPerfilRepoFake();
    final modelo = FotoPerfilViewModel(repositorio: repo);

    final ok = await modelo.subir(
      nombreArchivo: 'virus.png',
      bytes: Uint8List.fromList('no soy una imagen'.codeUnits),
    );

    expect(ok, isFalse);
    expect(repo.cargas, isEmpty);
    expect(modelo.error, ReglasFotoPerfil.errorFormato);
  });

  test(
    'subir muestra el mensaje del backend y conserva la foto anterior',
    () async {
      final repo = FotoPerfilRepoFake(
        url: 'https://storage/vieja.png',
        errorAlCargar: const ErrorServidor('No se pudo guardar la foto.', 502),
      );
      final modelo = FotoPerfilViewModel(repositorio: repo);
      await modelo.cargar();

      final ok = await modelo.subir(
        nombreArchivo: 'yo.png',
        bytes: pngDePrueba,
      );

      expect(ok, isFalse);
      expect(modelo.error, 'No se pudo guardar la foto.');
      expect(modelo.url, 'https://storage/vieja.png');
    },
  );

  test(
    'avisa la carga y cada cambio (para las barras de navegación)',
    () async {
      final cargadas = <String?>[];
      final cambios = <String?>[];
      final repo = FotoPerfilRepoFake(url: 'https://storage/a.png');
      final modelo = FotoPerfilViewModel(
        repositorio: repo,
        alCargar: cargadas.add,
        alCambiar: cambios.add,
      );

      await modelo.cargar();
      await modelo.subir(nombreArchivo: 'yo.png', bytes: pngDePrueba);
      await modelo.eliminar();
      // un error no avisa nada
      repo.errorAlCargar = const ErrorServidor('x', 502);
      await modelo.subir(nombreArchivo: 'yo.png', bytes: pngDePrueba);

      expect(cargadas, ['https://storage/a.png']);
      expect(cambios, [contains('yo.png'), isNull]);
    },
  );

  test(
    'eliminar borra la URL; si falla, la conserva y muestra el error',
    () async {
      final repo = FotoPerfilRepoFake(url: 'https://storage/a.png');
      final modelo = FotoPerfilViewModel(repositorio: repo);
      await modelo.cargar();

      repo.errorAlEliminar = const ErrorServidor('Falló Storage.', 502);
      expect(await modelo.eliminar(), isFalse);
      expect(modelo.tieneFoto, isTrue);
      expect(modelo.error, 'Falló Storage.');

      repo.errorAlEliminar = null;
      expect(await modelo.eliminar(), isTrue);
      expect(modelo.tieneFoto, isFalse);
      expect(modelo.exito, FotoPerfilViewModel.textoEliminada);
      expect(modelo.error, isNull);
    },
  );
}
