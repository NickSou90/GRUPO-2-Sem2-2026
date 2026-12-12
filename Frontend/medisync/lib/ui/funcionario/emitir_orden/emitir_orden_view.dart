import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/orden_emision_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/orden_emision.dart';
import '../../componentes/avatar_usuario.dart';
import '../../componentes/selector_orden.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import 'descargador_pdf.dart';
import '../../../l10n/idioma_app.dart';
import '../../../l10n/fechas.dart' show fechaLargaTexto;

class EmitirOrdenView extends StatefulWidget {
  const EmitirOrdenView({
    super.key,
    this.repositorio,
    this.descargadorPdf,
    this.sesion,
  });

  final OrdenEmisionRepository? repositorio;
  final Future<void> Function(String nombreArchivo, Uint8List bytes)?
  descargadorPdf;

  /// Sesión iniciada del app (CU 1.1): fuente del token del repo HTTP.
  /// `null` en tests aislados (inyectan su repo por constructor).
  final SesionActual? sesion;

  @override
  State<EmitirOrdenView> createState() => _EmitirOrdenViewState();
}

class _EmitirOrdenViewState extends State<EmitirOrdenView> {
  final _nombreController = TextEditingController();
  final _cedulaController = TextEditingController();
  final _medicoController = TextEditingController();
  final _identificadorController = TextEditingController();
  OrdenEmisionRepository? _repositorio;
  OrdenEmisionRepository get _repo => _repositorio ??=
      widget.repositorio ?? crearOrdenEmisionRepository(sesion: widget.sesion);

  List<ReservaParaEmision> _reservas = const [];
  final _emisionesEnCurso = <int>{};
  int _pagina = 0;
  int _totalElementos = 0;
  OrdenReservasEmision _orden = OrdenReservasEmision.hora;
  bool _ascendente = true;
  bool _buscando = false;
  String? _error;
  String? _mensaje;
  DateTime _ahora = DateTime.now();
  Timer? _timerEstadoEmision;

  @override
  void initState() {
    super.initState();
    _timerEstadoEmision = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _ahora = DateTime.now());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _buscar();
    });
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _cedulaController.dispose();
    _medicoController.dispose();
    _identificadorController.dispose();
    _timerEstadoEmision?.cancel();
    super.dispose();
  }

  Future<void> _buscar({bool siguientePagina = false}) async {
    if (_buscando) return;
    final cedulaIngresada = _cedulaController.text.trim();
    final cedula = cedulaIngresada.replaceAll(RegExp(r'\D'), '');
    if (cedulaIngresada.isNotEmpty && cedula.isEmpty) {
      setState(() => _error = textosActuales.funCedulaConNumeros);
      return;
    }
    final identificadorIngresado = _identificadorController.text.trim();
    final identificador = identificadorIngresado.isEmpty
        ? null
        : int.tryParse(identificadorIngresado);
    if (identificadorIngresado.isNotEmpty &&
        (identificador == null || identificador <= 0)) {
      setState(() => _error = textosActuales.funIdReservaInvalido);
      return;
    }
    final pagina = siguientePagina ? _pagina + 1 : 0;
    setState(() {
      _buscando = true;
      _error = null;
      _mensaje = null;
      if (!siguientePagina) {
        _reservas = const [];
        _totalElementos = 0;
      }
    });
    try {
      final resultado = await _repo.buscarReservas(
        identificador: identificador,
        nombre: _nombreController.text,
        cedula: cedula,
        medico: _medicoController.text,
        orden: _orden,
        ascendente: _ascendente,
        pagina: pagina,
      );
      if (!mounted) return;
      setState(() {
        _ahora = DateTime.now();
        _pagina = resultado.pagina;
        _totalElementos = resultado.totalElementos;
        _reservas = [if (siguientePagina) ..._reservas, ...resultado.reservas];
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  Future<void> _emitir(ReservaParaEmision reserva) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(textosActuales.funEmitirOrden),
        content: Text(
          textosActuales.funConfirmarEmision(reserva.paciente, reserva.especialidad),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(textosActuales.comunCancelar),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(textosActuales.funEmitirOrden),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() {
      _emisionesEnCurso.add(reserva.identificador);
      _error = null;
      _mensaje = null;
    });
    try {
      final orden = await _repo.emitir(reserva.identificador);
      if (!mounted) return;
      setState(() {
        _reservas = _reservas
            .where((item) => item.identificador != orden.reservaId)
            .toList(growable: false);
        if (_totalElementos > 0) _totalElementos--;
        _mensaje = textosActuales.funOrdenEmitidaPreparando;
      });

      try {
        await (widget.descargadorPdf ?? descargarPdf)(
          orden.nombreArchivo,
          orden.pdf,
        );
        if (mounted) {
          setState(() => _mensaje = textosActuales.funOrdenEmitidaDescargada);
        }
      } on UnsupportedError catch (error) {
        if (mounted) {
          setState(
            () => _error =
                textosActuales.funPdfNoPermitido(error),
          );
        }
      } on Exception catch (error) {
        if (mounted) {
          setState(
            () => _error =
                textosActuales.funPdfNoDescargado(error),
          );
        }
      }
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.mensajeDeBackend);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) {
        setState(() => _emisionesEnCurso.remove(reserva.identificador));
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppTheme.espacioLg),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              textosActuales.funEtiquetaVentanilla,
              style: AppTheme.migaCategoria,
            ),
            const SizedBox(height: AppTheme.espacioXs),
            Text(
              textosActuales.funEmitirOrden,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: AppTheme.espacioSm),
            Text(
              textosActuales.funEmitirOrdenExplicacion,
              style: AppTheme.descripcionPagina,
            ),
            const SizedBox(height: AppTheme.espacioLg),
            _tarjetaBusqueda(),
            const SizedBox(height: AppTheme.espacioMd),
            if (_mensaje != null) _Aviso(texto: _mensaje!, esError: false),
            if (_error != null) ...[
              const SizedBox(height: AppTheme.espacioSm),
              _Aviso(texto: _error!, esError: true),
            ],
            if (_buscando) ...[
              const SizedBox(height: AppTheme.espacioMd),
              const LinearProgressIndicator(),
            ],
            if (_reservas.isNotEmpty || (!_buscando && _error == null)) ...[
              const SizedBox(height: AppTheme.espacioMd),
              _resultados(),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _tarjetaBusqueda() => Tarjeta(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(textosActuales.funBuscarReservasHoy, style: AppTheme.tituloSeccion),
        const SizedBox(height: AppTheme.espacioMd),
        LayoutBuilder(
          builder: (context, constraints) {
            final compacto = constraints.maxWidth < 560;
            final idReserva = TextField(
              controller: _identificadorController,
              enabled: !_buscando,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: textosActuales.funIdReserva,
                prefixIcon: Icon(Icons.confirmation_number_outlined),
              ),
            );
            final nombre = TextField(
              controller: _nombreController,
              enabled: !_buscando,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              decoration: InputDecoration(
                labelText: textosActuales.funNombrePaciente,
                prefixIcon: Icon(Icons.person_outline),
              ),
            );
            final cedula = TextField(
              controller: _cedulaController,
              enabled: !_buscando,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              decoration: InputDecoration(
                labelText: textosActuales.pacCedula,
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            );
            final medico = TextField(
              controller: _medicoController,
              enabled: !_buscando,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              decoration: InputDecoration(
                labelText: textosActuales.rolMedico,
                prefixIcon: Icon(Icons.medical_services_outlined),
              ),
            );
            if (compacto) {
              return Column(
                children: [
                  idReserva,
                  const SizedBox(height: AppTheme.espacioSm),
                  nombre,
                  const SizedBox(height: AppTheme.espacioSm),
                  cedula,
                  const SizedBox(height: AppTheme.espacioSm),
                  medico,
                  const SizedBox(height: AppTheme.espacioSm),
                  _botonBuscar(),
                ],
              );
            }
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: idReserva),
                    const SizedBox(width: AppTheme.espacioSm),
                    Expanded(child: nombre),
                  ],
                ),
                const SizedBox(height: AppTheme.espacioSm),
                Row(
                  children: [
                    Expanded(child: cedula),
                    const SizedBox(width: AppTheme.espacioSm),
                    Expanded(child: medico),
                  ],
                ),
                const SizedBox(height: AppTheme.espacioSm),
                Row(children: [const Spacer(), _botonBuscar()]),
              ],
            );
          },
        ),
        const SizedBox(height: AppTheme.espacioMd),
        SelectorOrden(
          clave: 'emitir-orden-orden',
          campos: {
            OrdenReservasEmision.hora.name: textosActuales.funHorario,
            OrdenReservasEmision.paciente.name: textosActuales.rolPaciente,
            OrdenReservasEmision.medico.name: textosActuales.rolMedico,
          },
          campo: _orden.name,
          ascendente: _ascendente,
          onCambio: _cambiarOrden,
        ),
      ],
    ),
  );

  void _cambiarOrden(String campo, bool ascendente) {
    setState(() {
      _orden = OrdenReservasEmision.values.byName(campo);
      _ascendente = ascendente;
    });
    _buscar();
  }

  Widget _botonBuscar() => FilledButton.icon(
    onPressed: _buscando ? null : _buscar,
    icon: const Icon(Icons.search),
    label: Text(textosActuales.funBuscarReservas),
  );

  Widget _resultados() {
    final mostradas = _reservas.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          textosActuales.funReservasEncontradas(
            mostradas,
            _totalElementos,
            mostradas,
          ),
          style: AppTheme.tituloSeccion,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        if (_reservas.isEmpty && _error == null)
          Tarjeta(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: Text(
              textosActuales.funSinReservasPendientes,
            ),
          ),
        for (final reserva in _reservas) ...[
          const SizedBox(height: AppTheme.espacioSm),
          _TarjetaReserva(
            reserva: reserva,
            ahora: _ahora,
            cargando: _emisionesEnCurso.contains(reserva.identificador),
            onEmitir: () => _emitir(reserva),
          ),
        ],
        if (mostradas < _totalElementos) ...[
          const SizedBox(height: AppTheme.espacioMd),
          OutlinedButton(
            onPressed: _buscando ? null : () => _buscar(siguientePagina: true),
            child: Text(textosActuales.funCargarMasReservas),
          ),
        ],
      ],
    );
  }
}

class _TarjetaReserva extends StatelessWidget {
  const _TarjetaReserva({
    required this.reserva,
    required this.ahora,
    required this.cargando,
    required this.onEmitir,
  });

  final ReservaParaEmision reserva;
  final DateTime ahora;
  final bool cargando;
  final VoidCallback onEmitir;

  @override
  Widget build(BuildContext context) {
    final puedeEmitir = reserva.puedeEmitirseEn(ahora);
    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  textosActuales.funReservaEncontrada(reserva.identificador),
                  style: AppTheme.tituloSeccion,
                ),
              ),
              _EstadoReserva(estado: reserva.estado, puedeEmitir: puedeEmitir),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final compacto = constraints.maxWidth < 480;
              final datos = [
                _DatoReserva(
                  etiqueta: textosActuales.rolPaciente,
                  valor: reserva.paciente,
                  avatar: AvatarPersona(
                    key: const Key('avatar-paciente-orden'),
                    url: reserva.urlFotoPaciente,
                    nombre: reserva.paciente,
                    radio: AppTheme.radioAvatarListaChico,
                  ),
                ),
                _DatoReserva(
                  etiqueta: textosActuales.pacCedula,
                  valor: _formatearCedula(reserva.cedula),
                ),
                _DatoReserva(
                  etiqueta: textosActuales.comunEspecialidad,
                  valor: reserva.especialidad,
                ),
                _DatoReserva(
                  etiqueta: textosActuales.rolMedico,
                  valor: reserva.medico,
                  avatar: AvatarPersona(
                    key: const Key('avatar-medico-orden'),
                    url: reserva.urlFotoMedico,
                    nombre: reserva.medico,
                    radio: AppTheme.radioAvatarListaChico,
                  ),
                ),
                _DatoReserva(
                  etiqueta: textosActuales.pacFechaYHoraEtiqueta,
                  valor: _fechaYHora(reserva.fecha, reserva.hora),
                ),
                _DatoReserva(
                  etiqueta: textosActuales.comunConsultorio,
                  valor: reserva.consultorio,
                ),
                _DatoReserva(etiqueta: textosActuales.funNumero, valor: '${reserva.numero}'),
              ];
              if (compacto) {
                return Column(
                  children: [
                    for (final dato in datos) ...[
                      dato,
                      const SizedBox(height: AppTheme.espacioSm),
                    ],
                  ],
                );
              }
              return Wrap(
                spacing: AppTheme.espacioMd,
                runSpacing: AppTheme.espacioMd,
                children: [
                  for (final dato in datos)
                    SizedBox(
                      width: (constraints.maxWidth - AppTheme.espacioMd) / 2,
                      child: dato,
                    ),
                ],
              );
            },
          ),
          const Divider(height: AppTheme.espacioLg * 2),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: cargando || !puedeEmitir ? null : onEmitir,
              icon: cargando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                puedeEmitir ? textosActuales.funEmitirDescargar : textosActuales.funEmisionExpirada,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DatoReserva extends StatelessWidget {
  const _DatoReserva({
    required this.etiqueta,
    required this.valor,
    this.avatar,
  });

  final String etiqueta;
  final String valor;

  /// Foto de la persona (paciente o médico) a la izquierda del valor.
  final Widget? avatar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(etiqueta, style: AppTheme.textoAyudaCampo),
      const SizedBox(height: AppTheme.espacioXs),
      if (avatar == null)
        Text(valor, style: AppTheme.etiquetaCampo)
      else
        Row(
          children: [
            avatar!,
            const SizedBox(width: AppTheme.espacioSm),
            Expanded(child: Text(valor, style: AppTheme.etiquetaCampo)),
          ],
        ),
    ],
  );
}

class _EstadoReserva extends StatelessWidget {
  const _EstadoReserva({required this.estado, required this.puedeEmitir});

  final String estado;
  final bool puedeEmitir;

  @override
  Widget build(BuildContext context) {
    final pendiente = estado == 'RESERVADO' && puedeEmitir;
    final expirado = estado == 'RESERVADO' && !puedeEmitir;
    final color = expirado
        ? AppTheme.peligro
        : pendiente
        ? AppTheme.exito
        : AppTheme.paleta(context).primario;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.espacioSm,
          vertical: AppTheme.espacioXs,
        ),
        child: Text(
          pendiente
              ? textosActuales.funListaParaEmitir
              : expirado
              ? textosActuales.funExpiroEmision
              : estado,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, required this.esError});

  final String texto;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final color = esError ? AppTheme.peligro : AppTheme.exito;
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      child: Text(texto, style:  TextStyle(color: AppTheme.paleta(context).texto)),
    );
  }
}

String _formatearCedula(String cedula) {
  final digitos = cedula.replaceAll(RegExp(r'\D'), '');
  if (digitos.length < 2) return cedula;
  final cuerpo = digitos.substring(0, digitos.length - 1);
  final digitoVerificador = digitos.substring(digitos.length - 1);
  final conSeparadores = cuerpo.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '$conSeparadores-$digitoVerificador';
}

String _fechaYHora(String fecha, String hora) {
  final fechaParseada = DateTime.tryParse(fecha);
  if (fechaParseada == null) return textosActuales.funFechaALas(fecha, hora);
  final horaCorta = hora.length >= 5 ? hora.substring(0, 5) : hora;
  return textosActuales.funFechaALas(
    fechaLargaTexto(fechaParseada),
    horaCorta,
  );
}
