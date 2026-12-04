import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/funcionario/novedades/reglas_archivos_novedad.dart';

const _mb = 1024 * 1024;

void main() {
  group('validarArchivo', () {
    test(
      'acepta videos MP4 y WEBM de hasta 50 MB, sin importar mayúsculas',
      () {
        for (final nombre in ['campania.mp4', 'CLIP.MP4', 'aviso.webm']) {
          expect(
            ReglasArchivosNovedad.validarArchivo(nombre, 50 * _mb),
            isNull,
            reason: nombre,
          );
        }
      },
    );

    test('rechaza un video de más de 50 MB', () {
      expect(
        ReglasArchivosNovedad.validarArchivo('largo.mp4', 50 * _mb + 1),
        'Cada video puede pesar hasta 50 MB.',
      );
    });

    test('las imágenes siguen con su límite de 5 MB', () {
      expect(ReglasArchivosNovedad.validarArchivo('foto.jpg', 5 * _mb), isNull);
      expect(
        ReglasArchivosNovedad.validarArchivo('foto.png', 5 * _mb + 1),
        'Cada imagen puede pesar hasta 5 MB.',
      );
    });

    test('rechaza formatos no admitidos (incluido .mov)', () {
      for (final nombre in ['video.mov', 'documento.pdf', 'sin_extension']) {
        expect(
          ReglasArchivosNovedad.validarArchivo(nombre, 1),
          'Selecciona imágenes JPG, PNG o WEBP, o videos MP4 o WEBM.',
          reason: nombre,
        );
      }
    });
  });

  test('esVideo reconoce la extensión', () {
    expect(ReglasArchivosNovedad.esVideo('a.mp4'), isTrue);
    expect(ReglasArchivosNovedad.esVideo('a.webm'), isTrue);
    expect(ReglasArchivosNovedad.esVideo('a.jpg'), isFalse);
  });

  group('validarTanda', () {
    test('cuenta los archivos que la novedad ya tiene', () {
      expect(
        ReglasArchivosNovedad.validarTanda(
          archivos: [
            (nombreArchivo: 'a.jpg', tamano: 1),
            (nombreArchivo: 'b.mp4', tamano: 1),
          ],
          cantidadActual: 4,
          bytesNuevosActuales: 0,
        ),
        'La novedad admite hasta 5 archivos.',
      );
    });

    test('avisa antes de superar los 100 MB del envío', () {
      // ya hay un video nuevo de 50 MB; otro igual supera el tope del envío
      expect(
        ReglasArchivosNovedad.validarTanda(
          archivos: [(nombreArchivo: 'b.mp4', tamano: 50 * _mb)],
          cantidadActual: 1,
          bytesNuevosActuales: 50 * _mb,
        ),
        startsWith('Los archivos nuevos no pueden superar los 100 MB'),
      );
    });

    test('una tanda válida de fotos y un video pasa', () {
      expect(
        ReglasArchivosNovedad.validarTanda(
          archivos: [
            (nombreArchivo: 'a.jpg', tamano: 2 * _mb),
            (nombreArchivo: 'b.mp4', tamano: 40 * _mb),
          ],
          cantidadActual: 1,
          bytesNuevosActuales: 0,
        ),
        isNull,
      );
    });
  });
}
