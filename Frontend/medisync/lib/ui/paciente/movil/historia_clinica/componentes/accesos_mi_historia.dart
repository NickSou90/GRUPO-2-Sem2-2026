import 'package:flutter/material.dart';

import '../../../../../data/repositories/accesos_historia_clinica_repo.dart';
import '../../../../../data/services/api_error.dart';
import '../../../../../domain/models/acceso_historia_clinica.dart';
import '../../../../../l10n/idioma_app.dart';
import '../../../../compartidas/accesos_historia/fila_acceso_historia.dart';
import '../../../../estilos/app_theme.dart';

/// Botón «Quién vio mi historia clínica» (V19, Ley 18.335): abre la lista de
/// médicos y funcionarios que abrieron la historia del paciente.
class BotonAccesosMiHistoria extends StatelessWidget {
  const BotonAccesosMiHistoria({super.key, required this.repositorio});

  final AccesosHistoriaClinicaRepository repositorio;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const ValueKey('boton-accesos-mi-historia'),
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => AccesosMiHistoriaDialogo(repositorio: repositorio),
        ),
        icon: const Icon(Icons.visibility_outlined),
        label: Text(textosActuales.pacQuienVioMiHistoria),
      ),
    );
  }
}

/// Lista paginada de quién consultó la historia del paciente (solo accesos
/// permitidos: los denegados los revisa el administrador).
class AccesosMiHistoriaDialogo extends StatefulWidget {
  const AccesosMiHistoriaDialogo({
    super.key,
    required this.repositorio,
    this.tamanoPagina = 20,
  });

  final AccesosHistoriaClinicaRepository repositorio;
  final int tamanoPagina;

  @override
  State<AccesosMiHistoriaDialogo> createState() =>
      _AccesosMiHistoriaDialogoState();
}

class _AccesosMiHistoriaDialogoState extends State<AccesosMiHistoriaDialogo> {
  List<AccesoHistoriaClinica> _accesos = const [];
  int _total = 0;
  int _paginas = 0;
  bool _cargando = true;
  String? _error;

  bool get _hayMas => _accesos.length < _total;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  /// Primera página, o la siguiente si [mas].
  Future<void> _cargar({bool mas = false}) async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final pagina = await widget.repositorio.listarMios(
        pagina: mas ? _paginas : 0,
        tamano: widget.tamanoPagina,
      );
      if (!mounted) return;
      setState(() {
        final vistos = {
          if (mas)
            for (final acceso in _accesos) acceso.id,
        };
        final nuevos = pagina.accesos
            .where((acceso) => !vistos.contains(acceso.id))
            .toList();
        _accesos = List.unmodifiable([if (mas) ..._accesos, ...nuevos]);
        _paginas = mas ? _paginas + 1 : 1;
        // sin nada nuevo se da por completo (no se piden páginas sin fin)
        _total = mas && nuevos.isEmpty ? _accesos.length : pagina.total;
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    return Dialog(
      key: const ValueKey('dialogo-accesos-mi-historia'),
      backgroundColor: paleta.superficie,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
      ),
      constraints: const BoxConstraints(
        maxWidth: AppTheme.anchoFormularioAmplio,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.espacioLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    textosActuales.pacQuienVioMiHistoria,
                    style: AppTheme.tituloTarjetaModal.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: textosActuales.comunCerrar,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Text(
              textosActuales.pacQuienVioExplicacion,
              style: AppTheme.textoAyudaCampo,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            if (_error case final error?) ...[
              Text(error, style: AppTheme.textoErrorFormulario),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _cargando
                      ? null
                      : () => _cargar(mas: _accesos.isNotEmpty),
                  icon: const Icon(Icons.refresh),
                  label: Text(textosActuales.comunReintentar),
                ),
              ),
            ],
            if (!_cargando && _error == null && _accesos.isEmpty)
              Text(textosActuales.pacSinAccesos),
            for (final (indice, acceso) in _accesos.indexed) ...[
              if (indice > 0) const Divider(height: 1),
              FilaAccesoHistoriaClinica(
                key: ValueKey('acceso-mi-historia-${acceso.id}'),
                acceso: acceso,
                mostrarPaciente: false,
                mostrarResultado: false,
              ),
            ],
            if (_cargando) ...[
              const SizedBox(height: AppTheme.espacioSm),
              const LinearProgressIndicator(),
            ] else if (_hayMas && _error == null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              Center(
                child: OutlinedButton(
                  key: const ValueKey('accesos-mi-historia-mas'),
                  onPressed: () => _cargar(mas: true),
                  child: Text(textosActuales.admCargarMas),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
