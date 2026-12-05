import 'package:flutter/material.dart';

import '../../../data/repositories/accesos_historia_clinica_repo.dart';
import '../../../data/repositories/auditoria_repo.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/agrupacion_auditoria.dart';
import '../../../domain/descripcion_auditoria.dart';
import '../../../domain/models/registro_auditoria.dart';
import '../../componentes/avatar_usuario.dart';
import '../../compartidas/accesos_historia/fila_acceso_historia.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';
import 'accesos_historia_clinica_view_model.dart';
import 'auditoria_view_model.dart';
import '../../../l10n/idioma_app.dart';

part 'accesos_historia_clinica_panel.dart';

/// Registro de auditoría del administrador: las acciones que hicieron los
/// usuarios (altas, modificaciones y bajas), filtrables por fecha, usuario
/// y tipo de usuario. Una segunda pestaña muestra los accesos a historias
/// clínicas (V19): quién las leyó y los intentos denegados.
class AuditoriaView extends StatefulWidget {
  const AuditoriaView({
    super.key,
    this.repositorio,
    this.sesion,
    this.modelo,
    this.repositorioAccesos,
  });

  final AuditoriaRepository? repositorio;

  /// Fuente de la pestaña de accesos; por defecto, HTTP con [sesion].
  final AccesosHistoriaClinicaRepository? repositorioAccesos;
  final SesionActual? sesion;

  /// Inyección para tests; por defecto se crea con [repositorio].
  final AuditoriaViewModel? modelo;

  @override
  State<AuditoriaView> createState() => _AuditoriaViewState();
}

class _AuditoriaViewState extends State<AuditoriaView> {
  late final AuditoriaViewModel _modelo;
  late final bool _modeloPropio;
  final _usuarioController = TextEditingController();

  /// Pestaña de accesos a historias clínicas (en vez de la de cambios).
  bool _verAccesos = false;

  @override
  void initState() {
    super.initState();
    _modeloPropio = widget.modelo == null;
    _modelo =
        widget.modelo ??
        AuditoriaViewModel(
          repositorio:
              widget.repositorio ??
              crearAuditoriaRepository(sesion: widget.sesion),
        );
    _modelo.cargar();
  }

  @override
  void dispose() {
    _usuarioController.dispose();
    if (_modeloPropio) _modelo.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha({required bool desde}) async {
    final filtro = _modelo.filtro;
    final hoy = DateUtils.dateOnly(DateTime.now());
    final actual = desde ? filtro.desde : filtro.hasta;
    final elegida = await showDatePicker(
      context: context,
      initialDate: actual ?? hoy,
      firstDate: DateTime(hoy.year - 10),
      lastDate: hoy,
      helpText: desde ? textosActuales.admDesdeElDia : textosActuales.admHastaElDia,
      cancelText: textosActuales.comunCancelar,
      confirmText: textosActuales.comunAceptar,
    );
    if (elegida == null) return;
    desde ? _modelo.elegirDesde(elegida) : _modelo.elegirHasta(elegida);
  }

  void _limpiar() {
    _usuarioController.clear();
    _modelo.limpiarFiltros();
  }

  @override
  Widget build(BuildContext context) {
    return SeccionAdminView(
      seccion: SeccionAdmin.auditoria,
      mostrarEncabezado: false,
      botonSubir: true,
      contenido: ListenableBuilder(
        listenable: _modelo,
        builder: (context, _) => Tarjeta(
          padding: const EdgeInsets.all(AppTheme.espacioLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                SeccionAdmin.auditoria.texto,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppTheme.espacioXs),
              Text(
                _verAccesos
                    ? textosActuales.admAccesosExplicacion
                    : textosActuales.admAuditoriaExplicacion,
                style: AppTheme.descripcionPagina,
              ),
              const SizedBox(height: AppTheme.espacioMd),
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<bool>(
                  key: const ValueKey('auditoria-pestanas'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.history_outlined),
                      label: Text(textosActuales.admAuditoriaCambios),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text(textosActuales.admAuditoriaAccesos),
                    ),
                  ],
                  selected: {_verAccesos},
                  onSelectionChanged: (seleccion) =>
                      setState(() => _verAccesos = seleccion.first),
                ),
              ),
              const SizedBox(height: AppTheme.espacioLg),
              if (_verAccesos)
                AccesosHistoriaClinicaPanel(
                  repositorio: widget.repositorioAccesos,
                  sesion: widget.sesion,
                )
              else ...[
                _filtros(),
                ..._resultados(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _filtros() {
    final filtro = _modelo.filtro;
    return LayoutBuilder(
      builder: (context, constraints) {
        final buscador = TextField(
          key: const ValueKey('filtro-auditoria-usuario'),
          controller: _usuarioController,
          decoration: InputDecoration(
            labelText: textosActuales.admUsuario,
            hintText: textosActuales.admUsuarioAyuda,
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: _modelo.cambiarUsuario,
        );
        final tipo = DropdownButtonFormField<String>(
          key: const ValueKey('filtro-auditoria-tipo'),
          isExpanded: true,
          initialValue: filtro.tipo?.name ?? 'todos',
          decoration: InputDecoration(labelText: textosActuales.pacTipoUsuario),
          items: [
            DropdownMenuItem(value: 'todos', child: Text(textosActuales.admTodos)),
            for (final opcion in TipoUsuarioAuditoria.values)
              DropdownMenuItem(value: opcion.name, child: Text(opcion.texto)),
          ],
          onChanged: (valor) => _modelo.elegirTipo(
            valor == null || valor == 'todos'
                ? null
                : TipoUsuarioAuditoria.values.byName(valor),
          ),
        );
        final desde = _CampoFecha(
          key: const ValueKey('filtro-auditoria-desde'),
          etiqueta: textosActuales.comunDesde,
          fecha: filtro.desde,
          onElegir: () => _elegirFecha(desde: true),
          onQuitar: () => _modelo.elegirDesde(null),
        );
        final hasta = _CampoFecha(
          key: const ValueKey('filtro-auditoria-hasta'),
          etiqueta: textosActuales.comunHasta,
          fecha: filtro.hasta,
          onElegir: () => _elegirFecha(desde: false),
          onQuitar: () => _modelo.elegirHasta(null),
        );
        final limpiar = Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('auditoria-limpiar-filtros'),
            onPressed: filtro.vacio ? null : _limpiar,
            child: Text(textosActuales.pacLimpiarFiltros),
          ),
        );

        if (constraints.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buscador,
              const SizedBox(height: AppTheme.espacioMd),
              tipo,
              const SizedBox(height: AppTheme.espacioMd),
              desde,
              const SizedBox(height: AppTheme.espacioMd),
              hasta,
              limpiar,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: buscador),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(flex: 2, child: tipo),
              ],
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: desde),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(child: hasta),
              ],
            ),
            limpiar,
          ],
        );
      },
    );
  }

  List<Widget> _resultados() {
    final modelo = _modelo;
    final error = modelo.error;
    return [
      if (error != null) ...[
        const SizedBox(height: AppTheme.espacioSm),
        _AvisoError(texto: error),
        if (modelo.registros.isEmpty) ...[
          const SizedBox(height: AppTheme.espacioMd),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: modelo.cargando ? null : modelo.cargar,
              icon: const Icon(Icons.refresh),
              label: Text(textosActuales.comunReintentar),
            ),
          ),
        ],
      ],
      if (modelo.cargando) ...[
        const SizedBox(height: AppTheme.espacioMd),
        const LinearProgressIndicator(),
      ],
      if (!modelo.cargando && (error == null || modelo.registros.isNotEmpty)) ...[
        const SizedBox(height: AppTheme.espacioMd),
        Text(
          textosActuales.admAccionesCantidad(modelo.total),
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(height: AppTheme.espacioSm),
        if (modelo.registros.isEmpty)
          Tarjeta(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: Text(
              modelo.filtro.vacio
                  ? textosActuales.admSinAcciones
                  : textosActuales.admSinAccionesFiltros,
            ),
          ),
        for (final dia in agruparAuditoria(modelo.registros)) ...[
          const SizedBox(height: AppTheme.espacioLg),
          Wrap(
            key: ValueKey('auditoria-dia-${_dia(dia.dia)}'),
            spacing: AppTheme.espacioSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tituloDiaAuditoria(dia.dia),
                style: AppTheme.estiloConPaleta(
                  context,
                  AppTheme.textoDiaAuditoria,
                ),
              ),
              Text(
                _cantidad(dia.personas.fold(0, (suma, p) => suma + p.registros.length)),
                style: AppTheme.estiloConPaleta(
                  context,
                  AppTheme.textoDatoAutorAuditoria,
                ),
              ),
            ],
          ),
          for (final persona in dia.personas) ...[
            const SizedBox(height: AppTheme.espacioSm),
            _TarjetaPersona(grupo: persona),
          ],
        ],
        if (modelo.hayMas) ...[
          const SizedBox(height: AppTheme.espacioMd),
          Center(
            child: modelo.cargandoMas
                ? const CircularProgressIndicator()
                : OutlinedButton(
                    key: const ValueKey('auditoria-cargar-mas'),
                    onPressed: modelo.cargarMas,
                    child: Text(textosActuales.admCargarMas),
                  ),
          ),
        ],
      ],
    ];
  }
}

/// Selector de un día con su botón para quitarlo.
class _CampoFecha extends StatelessWidget {
  const _CampoFecha({
    super.key,
    required this.etiqueta,
    required this.fecha,
    required this.onElegir,
    required this.onQuitar,
  });

  final String etiqueta;
  final DateTime? fecha;
  final VoidCallback onElegir;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final valor = fecha;
    return InkWell(
      onTap: onElegir,
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          suffixIcon: valor == null
              ? null
              : IconButton(
                  tooltip: textosActuales.admQuitarFecha(etiqueta),
                  icon: const Icon(Icons.close),
                  onPressed: onQuitar,
                ),
        ),
        child: Text(
          valor == null ? textosActuales.admCualquierDia : _dia(valor),
          style: valor == null ? AppTheme.textoAyudaCampo : null,
        ),
      ),
    );
  }
}

/// Las acciones de una persona en un día: cabecera con el autor y una fila
/// por acción con su hora.
class _TarjetaPersona extends StatelessWidget {
  const _TarjetaPersona({required this.grupo});

  final GrupoPersonaAuditoria grupo;

  @override
  Widget build(BuildContext context) {
    final autor = grupo.autor;
    final nombre = autorAuditoria(autor);
    final perfil = autor.esSistema ? textosActuales.admSistema : autor.actorPerfil?.texto;
    final cedula = autor.actorCedula;

    return Tarjeta(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabecera: foto + nombre, con CI, tipo y cantidad en la misma línea.
          Row(
            children: [
              if (autor.esSistema)
                Container(
                  width: AppTheme.radioAvatarAuditoria * 2,
                  height: AppTheme.radioAvatarAuditoria * 2,
                  decoration:  BoxDecoration(
                    color: AppTheme.paleta(context).primarioSuave,
                    shape: BoxShape.circle,
                  ),
                  child:  Icon(Icons.settings_outlined, color: AppTheme.paleta(context).primario),
                )
              else
                AvatarPersona(
                  key: ValueKey('avatar-auditoria-${grupo.clave}'),
                  url: autor.actorUrlFoto,
                  nombre: autor.actorNombre ?? '',
                  radio: AppTheme.radioAvatarAuditoria,
                ),
              const SizedBox(width: AppTheme.espacioMd),
              Expanded(
                child: Wrap(
                  spacing: AppTheme.espacioMd,
                  runSpacing: AppTheme.espacioXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      nombre,
                      style: AppTheme.estiloConPaleta(
                        context,
                        AppTheme.textoAutorAuditoria,
                      ),
                    ),
                    if (cedula != null)
                      Text(
                        textosActuales.medCiDato(cedula),
                        style: AppTheme.estiloConPaleta(
                          context,
                          AppTheme.textoDatoAutorAuditoria,
                        ),
                      ),
                    if (perfil != null) _Insignia(texto: perfil),
                    Text(
                      _cantidad(grupo.registros.length),
                      style: AppTheme.estiloConPaleta(
                        context,
                        AppTheme.textoDatoAutorAuditoria,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioSm),
          for (final registro in grupo.registros) ...[
            const Divider(height: 1),
            _FilaRegistro(
              key: ValueKey('registro-auditoria-${registro.id}'),
              registro: registro,
            ),
          ],
        ],
      ),
    );
  }
}

/// Una acción. En pantallas anchas va en una sola fila con columnas
/// alineadas (hora | acción | objeto | campos modificados); en angostas se
/// apila debajo de la hora.
class _FilaRegistro extends StatelessWidget {
  const _FilaRegistro({super.key, required this.registro});

  final RegistroAuditoria registro;

  @override
  Widget build(BuildContext context) {
    final (icono, color) = switch (registro.operacion) {
      OperacionAuditoria.alta => (
        Icons.add_circle_outline,
        AppTheme.colorConPaleta(context, AppTheme.exito),
      ),
      OperacionAuditoria.modificacion => (Icons.edit_outlined, AppTheme.paleta(context).primario),
      OperacionAuditoria.baja => (
        Icons.remove_circle_outline,
        AppTheme.colorConPaleta(context, AppTheme.peligro),
      ),
    };
    final cambios = cambiosAuditoria(registro);
    final hora = SizedBox(
      width: AppTheme.anchoHoraAuditoria,
      child: Text(
        horaAuditoria(registro.fecha),
        style: AppTheme.estiloConPaleta(context, AppTheme.textoHoraAuditoria),
      ),
    );
    final accion = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: color, size: 22),
        const SizedBox(width: AppTheme.espacioSm),
        Expanded(
          child: Text(
            accionAuditoria(registro),
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoAccionAuditoria,
            ),
          ),
        ),
      ],
    );
    final textoObjeto = objetoAuditoria(registro);
    final objeto = textoObjeto == null
        ? const SizedBox.shrink()
        : Text(
            textoObjeto,
            style: AppTheme.estiloConPaleta(
              context,
              AppTheme.textoObjetoAuditoria,
            ),
          );
    final listaCambios = Wrap(
      spacing: AppTheme.espacioSm,
      runSpacing: AppTheme.espacioXs,
      children: [for (final cambio in cambios) _Cambio(cambio: cambio)],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioSm + 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= AppTheme.anchoFilaAuditoria) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                hora,
                Expanded(flex: 3, child: accion),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(flex: 5, child: objeto),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(flex: 5, child: listaCambios),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              hora,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    accion,
                    if (textoObjeto != null) ...[
                      const SizedBox(height: AppTheme.espacioXs),
                      objeto,
                    ],
                    if (cambios.isNotEmpty) ...[
                      const SizedBox(height: AppTheme.espacioSm),
                      listaCambios,
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Campo modificado: «Estado: RESERVADO → CANCELADO».
class _Cambio extends StatelessWidget {
  const _Cambio({required this.cambio});

  final CambioAuditoria cambio;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm,
        vertical: AppTheme.espacioXs,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoCaja,
        border: Border.all(color: AppTheme.paleta(context).borde),
        borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      ),
      child: Text.rich(
        TextSpan(
          style: AppTheme.estiloConPaleta(
            context,
            AppTheme.textoCambioAuditoria,
          ),
          children: [
            TextSpan(
              text: '${cambio.campo}: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: '${cambio.antes} → ${cambio.despues}'),
          ],
        ),
      ),
    );
  }
}

class _Insignia extends StatelessWidget {
  const _Insignia({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.espacioSm + 2,
        vertical: AppTheme.espacioXs,
      ),
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).primarioSuave,
        borderRadius: BorderRadius.circular(AppTheme.radioInsignia),
      ),
      child: Text(
        texto,
        style: AppTheme.estiloConPaleta(
          context,
          AppTheme.textoInsigniaAuditoria,
        ),
      ),
    );
  }
}

String _cantidad(int cantidad) => textosActuales.admAccionesCorto(cantidad);

class _AvisoError extends StatelessWidget {
  const _AvisoError({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final oscuro = tema.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppTheme.espacioMd),
      decoration: BoxDecoration(
        color: oscuro
            ? tema.colorScheme.errorContainer
            : AppTheme.peligro.withValues(alpha: 0.16),
        border: Border.all(
          color: oscuro
              ? tema.colorScheme.error
              : AppTheme.peligro.withValues(alpha: 0.25),
        ),
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: oscuro
              ? tema.colorScheme.onErrorContainer
              : AppTheme.paleta(context).texto,
        ),
      ),
    );
  }
}

String _dos(int valor) => valor.toString().padLeft(2, '0');

String _dia(DateTime fecha) =>
    '${_dos(fecha.day)}/${_dos(fecha.month)}/${fecha.year}';
