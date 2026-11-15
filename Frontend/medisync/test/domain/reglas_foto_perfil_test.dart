import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/reglas_foto_perfil.dart';

Uint8List _bytes(List<int> valores) => Uint8List.fromList(valores);

void main() {
  group('detectarTipo (por firma, no por extensión)', () {
    test('JPG', () {
      expect(
        ReglasFotoPerfil.detectarTipo(_bytes([0xFF, 0xD8, 0xFF, 0xE0, 0])),
        'image/jpeg',
      );
    });

    test('PNG', () {
      expect(
        ReglasFotoPerfil.detectarTipo(
          _bytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]),
        ),
        'image/png',
      );
    });

    test('WEBP (RIFF....WEBP)', () {
      expect(
        ReglasFotoPerfil.detectarTipo(
          _bytes([...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WEBPVP8 '.codeUnits]),
        ),
        'image/webp',
      );
    });

    test('otro formato o contenido demasiado corto → null', () {
      expect(ReglasFotoPerfil.detectarTipo(_bytes('GIF89a'.codeUnits)), isNull);
      expect(
        ReglasFotoPerfil.detectarTipo(_bytes([...'RIFF'.codeUnits])),
        isNull,
      );
      expect(ReglasFotoPerfil.detectarTipo(_bytes([0xFF, 0xD8])), isNull);
    });
  });

  group('validarTamano', () {
    test('vacío → error', () {
      expect(ReglasFotoPerfil.validarTamano(0), ReglasFotoPerfil.errorVacia);
    });

    test('justo 2 MiB se acepta; un byte más no', () {
      expect(
        ReglasFotoPerfil.validarTamano(ReglasFotoPerfil.tamanoMaximo),
        isNull,
      );
      expect(
        ReglasFotoPerfil.validarTamano(ReglasFotoPerfil.tamanoMaximo + 1),
        ReglasFotoPerfil.errorTamano,
      );
    });
  });
}
