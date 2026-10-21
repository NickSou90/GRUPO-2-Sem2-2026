import 'package:flutter/material.dart';

import '../../estilos/app_theme.dart';
import 'selector_csv.dart';

class FormularioCargaMasiva extends StatelessWidget {
  const FormularioCargaMasiva({
    super.key,
    required this.columnasEsperadas,
    required this.nombreArchivo,
    required this.onArchivoSeleccionado,
  });

  final String columnasEsperadas;
  final String? nombreArchivo;
  final ValueChanged<String> onArchivoSeleccionado;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.espacioLg - 4),
        decoration: BoxDecoration(
          color: AppTheme.fondoCaja,
          borderRadius: BorderRadius.circular(AppTheme.radio),
          border: Border.all(color: AppTheme.borde),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.upload_file_outlined,
              size: 44,
              color: AppTheme.primario,
            ),
            const SizedBox(height: AppTheme.espacioSm + 4),
            const Text(
              'Carga masiva mediante archivo CSV',
              textAlign: TextAlign.center,
              style: AppTheme.tituloCargaMasiva,
            ),
            const SizedBox(height: AppTheme.espacioXs + 2),
            Text(
              'El archivo debe incluir las columnas: $columnasEsperadas',
              textAlign: TextAlign.center,
              style: AppTheme.textoAyudaCampo,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            OutlinedButton.icon(
              onPressed: seleccionCsvDisponible
                  ? () => seleccionarCsv(onArchivoSeleccionado)
                  : null,
              icon: const Icon(Icons.attach_file, size: 18),
              label: const Text('Seleccionar archivo CSV'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primario,
                side: const BorderSide(color: AppTheme.primario),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioMd,
                  vertical: AppTheme.espacioSm + 4,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.espacioSm),
            Text(
              nombreArchivo ?? 'Ningún archivo seleccionado',
              textAlign: TextAlign.center,
              style: AppTheme.nombreArchivoCarga.copyWith(
                color: nombreArchivo != null
                    ? AppTheme.exito
                    : AppTheme.textoSecundario,
              ),
            ),
            if (!seleccionCsvDisponible) ...[
              const SizedBox(height: AppTheme.espacioSm + 2),
              const Text(
                'La selección de archivos está disponible en la versión web.',
                textAlign: TextAlign.center,
                style: AppTheme.textoAyudaCampo,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
