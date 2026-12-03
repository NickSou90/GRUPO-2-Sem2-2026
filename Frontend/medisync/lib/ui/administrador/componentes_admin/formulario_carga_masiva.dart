import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/csv_import_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../domain/models/reporte_importacion.dart';
import '../../estilos/app_theme.dart';
import '../../../l10n/idioma_app.dart';

class FormularioCargaMasiva extends StatefulWidget {
  const FormularioCargaMasiva({
    super.key,
    required this.columnasEsperadas,
    required this.tipo,
    required this.repositorio,
  });

  final String columnasEsperadas;
  final TipoImportacionCsv tipo;
  final CsvImportRepository repositorio;

  @override
  FormularioCargaMasivaState createState() => FormularioCargaMasivaState();
}

class FormularioCargaMasivaState extends State<FormularioCargaMasiva> {
  bool _seleccionando = false;
  bool _cargando = false;
  PlatformFile? _archivo;
  Uint8List? _archivoBytes;
  ReporteImportacion? _reporte;
  String? _error;

  Future<void> _seleccionarArchivo() async {
    setState(() => _seleccionando = true);
    try {
      final archivos = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (!mounted) return;
      if (archivos.isEmpty) return;

      final archivo = archivos.single;
      if (!archivo.name.toLowerCase().endsWith('.csv')) {
        setState(() => _error = textosActuales.admErrorLeerCsv);
        return;
      }
      final bytes = await archivo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _archivo = archivo;
        _archivoBytes = bytes;
        _reporte = null;
        _error = null;
      });
    } on PlatformException catch (exception) {
      setState(
        () => _error =
            textosActuales.admErrorSeleccionarCsv(exception.message ?? exception.code),
      );
    } finally {
      if (mounted) setState(() => _seleccionando = false);
    }
  }

  Future<void> importar() async {
    if (_cargando) return;
    final archivo = _archivo;
    final bytes = _archivoBytes;
    if (archivo == null || bytes == null) {
      setState(() => _error = textosActuales.admSeleccionaCsvAntes);
      return;
    }

    setState(() {
      _cargando = true;
      _reporte = null;
      _error = null;
    });
    try {
      final reporte = await widget.repositorio.importar(
        tipo: widget.tipo,
        nombreArchivo: archivo.name,
        bytes: bytes,
      );
      if (mounted) setState(() => _reporte = reporte);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void limpiar() {
    setState(() {
      _archivo = null;
      _archivoBytes = null;
      _reporte = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.espacioLg - 4),
        decoration: BoxDecoration(
          color: AppTheme.paleta(context).fondoCaja,
          borderRadius: BorderRadius.circular(AppTheme.radio),
          border: Border.all(color: AppTheme.paleta(context).borde),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
             Icon(
              Icons.upload_file_outlined,
              size: 44,
              color: AppTheme.paleta(context).primario,
            ),
            const SizedBox(height: AppTheme.espacioSm + 4),
            Text(
              textosActuales.admCargaMasivaCsv,
              textAlign: TextAlign.center,
              style: AppTheme.tituloCargaMasiva,
            ),
            const SizedBox(height: AppTheme.espacioXs + 2),
            Text(
              textosActuales.admColumnasCsv(widget.columnasEsperadas),
              textAlign: TextAlign.center,
              style: AppTheme.textoAyudaCampo,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            OutlinedButton.icon(
              onPressed: _seleccionando || _cargando
                  ? null
                  : _seleccionarArchivo,
              icon: const Icon(Icons.attach_file, size: 18),
              label: Text(textosActuales.admSeleccionarCsv),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.paleta(context).primario,
                side:  BorderSide(color: AppTheme.paleta(context).primario),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.espacioMd,
                  vertical: AppTheme.espacioSm + 4,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.espacioSm),
            Text(
              _archivo?.name ?? textosActuales.admNingunArchivo,
              textAlign: TextAlign.center,
              style: AppTheme.nombreArchivoCarga.copyWith(
                color: _archivo != null
                    ? AppTheme.colorConPaleta(context, AppTheme.exito)
                    : AppTheme.paleta(context).textoSecundario,
              ),
            ),
            if (_seleccionando || _cargando) ...[
              const SizedBox(height: AppTheme.espacioMd),
              const CircularProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.colorConPaleta(context, AppTheme.peligro),
                ),
              ),
            ],
            if (_reporte != null) ...[
              const SizedBox(height: AppTheme.espacioMd),
              _ReporteImportacionView(reporte: _reporte!),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReporteImportacionView extends StatelessWidget {
  const _ReporteImportacionView({required this.reporte});

  final ReporteImportacion reporte;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        textosActuales.admReporteCsv(reporte.totalFilas, reporte.filasDadasDeAlta, reporte.filasRechazadas),
        textAlign: TextAlign.center,
        style: AppTheme.etiquetaCampo,
      ),
      for (final rechazo in reporte.rechazos)
        Padding(
          padding: const EdgeInsets.only(top: AppTheme.espacioXs),
          child: Text(
            textosActuales.admFilaRechazada(rechazo.numeroFila, rechazo.motivo),
            style: TextStyle(
              color: AppTheme.colorConPaleta(context, AppTheme.peligro),
            ),
          ),
        ),
    ],
  );
}
