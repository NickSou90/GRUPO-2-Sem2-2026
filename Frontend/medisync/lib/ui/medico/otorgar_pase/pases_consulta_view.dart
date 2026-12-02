import 'package:flutter/material.dart';

import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/pase_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogos.dart';
import '../../../domain/models/pase_consulta.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes/seccion_pases.dart';
import '../turnos/agenda_medica.dart' show DateUtilsAgenda;

/// Consulta elegida en «Otorgar pase» (CU 5.2): muestra sus datos clínicos,
/// que no se pueden modificar, y los pases que ya originó. Se le pueden
/// agregar más pases, que se guardan todos juntos con «Confirmar pases».
class PasesConsultaView extends StatefulWidget {
  const PasesConsultaView({
    super.key,
    required this.consulta,
    required this.repositorio,
    required this.onVolver,
    this.onActualizada,
    this.especialidades,
    this.repositorioEspecialidades,
    this.sesion,
    this.hoy,
  });

  final ConsultaRealizada consulta;
  final PaseRepository repositorio;
  final VoidCallback onVolver;

  /// Avisa la consulta con la nueva cantidad de pases tras confirmar.
  final ValueChanged<ConsultaRealizada>? onActualizada;

  final List<Especialidad>? especialidades;
  final EspecialidadRepository? repositorioEspecialidades;
  final SesionActual? sesion;

  /// Reloj para tests; null → hoy.
  final DateTime? hoy;

  static const titulo = 'Agregar pases a la consulta';

  @override
  State<PasesConsultaView> createState() => _PasesConsultaViewState();
}

class _PasesConsultaViewState extends State<PasesConsultaView> {
  List<PaseDeConsulta> _otorgados = const [];
  List<PaseSolicitado> _pendientes = const [];
  bool _cargando = true;
  String? _errorCarga;
  bool _guardando = false;
  (TipoBanner, String)? _banner;

  ConsultaRealizada get _consulta => widget.consulta;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final pases = await widget.repositorio.listarDeConsulta(
        _consulta.consultaId,
      );
      if (mounted) setState(() => _otorgados = pases);
    } on ApiError catch (error) {
      if (mounted) setState(() => _errorCarga = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorCarga = error.message);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _confirmar() async {
    if (_guardando || _pendientes.isEmpty) return;
    final cantidad = _pendientes.length;
    setState(() {
      _guardando = true;
      _banner = null;
    });
    try {
      final pases = await widget.repositorio.agregar(
        _consulta.consultaId,
        _pendientes,
      );
      if (!mounted) return;
      setState(() {
        _otorgados = pases;
        _pendientes = const [];
        _banner = (
          TipoBanner.exito,
          cantidad == 1 ? 'Se otorgó 1 pase.' : 'Se otorgaron $cantidad pases.',
        );
      });
      widget.onActualizada?.call(_consulta.conCantidadPases(pases.length));
    } on ApiError catch (error) {
      if (mounted) {
        setState(() => _banner = (TipoBanner.error, error.mensajeDeBackend));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _banner = (
            TipoBanner.error,
            'No se pudieron otorgar los pases. Inténtalo de nuevo.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final padding = EdgeInsets.all(
        constraints.maxWidth < AppTheme.anchoMovil
            ? AppTheme.espacioMd
            : AppTheme.espacioLg,
      );
      return SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.anchoFormularioAmplio,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppTheme.espacioLg,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _guardando ? null : widget.onVolver,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Volver a «Otorgar pase»'),
                  ),
                ),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppTheme.espacioXs,
                  children: [
                    Text('MÉDICO · PASES', style: AppTheme.migaCategoria),
                    Text(
                      PasesConsultaView.titulo,
                      style: AppTheme.tituloPagina,
                    ),
                    Text(
                      'Los datos de la consulta no se pueden modificar; '
                      'solo puedes agregarle pases.',
                      style: AppTheme.descripcionPagina,
                    ),
                  ],
                ),
                _paciente(),
                if (_banner case final banner?)
                  BannerMensaje(tipo: banner.$1, texto: banner.$2),
                _datosClinicos(padding),
                Tarjeta(padding: padding, child: _pases()),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _paciente() => Tarjeta(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioXs,
      children: [
        Row(
          children: [
            AvatarPersona(
              url: _consulta.urlFotoPaciente,
              nombre: _consulta.nombrePaciente,
              radio: AppTheme.radioAvatarLista,
            ),
            const SizedBox(width: AppTheme.espacioSm),
            Expanded(
              child: Text(
                _consulta.nombrePaciente,
                style: AppTheme.etiquetaCampo,
              ),
            ),
          ],
        ),
        Text(
          'Cédula: ${_consulta.cedulaPaciente}',
          style: AppTheme.textoAyudaCampo,
        ),
        Text(
          '${DateUtilsAgenda.fechaCorta(_consulta.fecha)}'
          '${_consulta.hora == null ? '' : ' · ${_consulta.hora}'}'
          ' · ${_consulta.especialidad}',
          style: AppTheme.textoAyudaCampo,
        ),
      ],
    ),
  );

  Widget _datosClinicos(EdgeInsets padding) => Tarjeta(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioMd,
      children: [
        const Text('Datos de la consulta', style: AppTheme.tituloSeccion),
        const Divider(),
        _DatoClinico('Motivo de la consulta', _consulta.motivo),
        _DatoClinico('Diagnóstico', _consulta.diagnostico),
        _DatoClinico('Tratamiento indicado', _consulta.tratamiento),
        _DatoClinico('Instrucciones de seguimiento', _consulta.seguimiento),
        if (_consulta.otrosDatos case final otros?)
          _DatoClinico('Otros datos u observaciones', otros),
      ],
    ),
  );

  Widget _pases() {
    if (_cargando) return const LinearProgressIndicator();
    if (_errorCarga != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_errorCarga!, style: AppTheme.textoErrorCampo),
          TextButton.icon(
            key: const Key('pases-consulta-reintentar'),
            onPressed: _cargar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.espacioLg,
      children: [
        SeccionPases(
          especialidadConsultaId: _consulta.especialidadId,
          otorgados: _otorgados,
          pendientes: _pendientes,
          onCambiar: (pases) => setState(() {
            _pendientes = pases;
            if (_banner?.$1 == TipoBanner.exito) _banner = null;
          }),
          habilitado: !_guardando && _consulta.admitePases,
          descripcion: _consulta.admitePases
              ? 'Pases que originó la consulta. Puedes agregar más (hasta '
                    '$diasParaOtorgarPases días después de la consulta): uno '
                    'a la especialidad de la consulta es una renovación; a '
                    'otra, una derivación.'
              : 'Pases que originó la consulta. Pasaron más de '
                    '$diasParaOtorgarPases días desde la consulta: ya no se '
                    'le pueden agregar pases.',
          especialidades: widget.especialidades,
          repositorioEspecialidades: widget.repositorioEspecialidades,
          sesion: widget.sesion,
          hoy: widget.hoy,
        ),
        if (_consulta.admitePases) ...[
          const Divider(),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const Key('confirmar-pases'),
              onPressed: _guardando || _pendientes.isEmpty ? null : _confirmar,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                _guardando ? 'Otorgando pases…' : 'Confirmar pases',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DatoClinico extends StatelessWidget {
  const _DatoClinico(this.etiqueta, this.texto);

  final String etiqueta;
  final String texto;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppTheme.espacioXs,
    children: [
      Text(etiqueta, style: AppTheme.etiquetaCampo),
      DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.paleta(context).fondoControl,
          border: Border.all(color: AppTheme.paleta(context).borde),
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.espacioSm),
          child: SelectableText(
            texto.trim().isEmpty ? '—' : texto,
            style: AppTheme.textoAyudaCampo,
          ),
        ),
      ),
    ],
  );
}
