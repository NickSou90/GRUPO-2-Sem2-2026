import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/csv_import_repo.dart';
import '../../../data/repositories/especialidad_repo.dart';
import '../../../data/repositories/usuario_repo.dart';
import '../../../data/services/api_error.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/catalogos.dart';
import '../../../routing/ruta_app.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/etiqueta_campo_requerida.dart';
import '../../estilos/app_theme.dart';
import '../componentes_admin/formulario_carga_masiva.dart';
import '../componentes_admin/panel_ultimos_registros.dart';
import '../componentes_admin/seccion_admin_view.dart';
import '../navegacion/seccion_admin.dart';
import '../../../l10n/idioma_app.dart';

enum _MetodoRegistroU { individual, masivo }

class AltaUsuariosView extends StatefulWidget {
  const AltaUsuariosView({
    super.key,
    this.repositorioCsv,
    this.repositorio,
    this.repositorioEspecialidades,
    this.sesion,
  });

  final CsvImportRepository? repositorioCsv;
  final UsuarioRepository? repositorio;
  final EspecialidadRepository? repositorioEspecialidades;
  final SesionActual? sesion;

  @override
  State<AltaUsuariosView> createState() => _AltaUsuariosViewState();
}

class _AltaUsuariosViewState extends State<AltaUsuariosView> {
  final _formKey = GlobalKey<FormState>();
  final _cedulaController = TextEditingController();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _emailController = TextEditingController();
  final _csvFormKey = GlobalKey<FormularioCargaMasivaState>();

  late final CsvImportRepository _repositorioCsv =
      widget.repositorioCsv ?? crearCsvImportRepository(sesion: widget.sesion);
  late final UsuarioRepository _repositorio =
      widget.repositorio ?? crearUsuarioRepository(sesion: widget.sesion);
  late final EspecialidadRepository _repositorioEspecialidades =
      widget.repositorioEspecialidades ??
      crearEspecialidadRepository(sesion: widget.sesion);
  _MetodoRegistroU _metodo = _MetodoRegistroU.individual;
  Perfil _perfilSeleccionado = Perfil.medico;
  List<Especialidad> _especialidades = [];
  int? _especialidadSeleccionada;
  bool _cargandoEspecialidades = false;
  bool _guardando = false;

  /// Sube tras cada alta para que el panel de últimos registros recargue.
  int _versionUltimos = 0;
  (TipoBanner, String)? _banner;

  @override
  void initState() {
    super.initState();
    _cargarEspecialidades();
  }

  Future<void> _cargarEspecialidades() async {
    setState(() => _cargandoEspecialidades = true);
    try {
      final lista = await _repositorioEspecialidades.listar();
      if (!mounted) return;
      setState(() {
        _especialidades = lista;
        if (lista.isNotEmpty && _especialidadSeleccionada == null) {
          _especialidadSeleccionada = lista.first.id;
        }
      });
    } catch (_) {
      // Si falla, el select no tendrá opciones y el usuario podrá reintentar
    } finally {
      if (mounted) setState(() => _cargandoEspecialidades = false);
    }
  }

  @override
  void dispose() {
    _cedulaController.dispose();
    _nombreController.dispose();
    _apellidoController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _limpiar({bool limpiarBanner = true}) {
    _csvFormKey.currentState?.limpiar();
    setState(() {
      _cedulaController.clear();
      _nombreController.clear();
      _apellidoController.clear();
      _emailController.clear();
      _perfilSeleccionado = Perfil.medico;
      if (_especialidades.isNotEmpty) {
        _especialidadSeleccionada = _especialidades.first.id;
      } else {
        _especialidadSeleccionada = null;
      }
      if (limpiarBanner) {
        _banner = null;
      }
    });
    _formKey.currentState?.reset();
  }

  Future<void> _confirmarAlta() async {
    if (_metodo == _MetodoRegistroU.individual) {
      if (!_formKey.currentState!.validate()) return;
      setState(() {
        _guardando = true;
        _banner = null;
      });
      try {
        final nombre = _nombreController.text.trim();
        final apellido = _apellidoController.text.trim();
        final cedula = _cedulaController.text.trim();
        final email = _emailController.text.trim();
        final especialidadId = _perfilSeleccionado == Perfil.medico
            ? _especialidadSeleccionada
            : null;

        final nuevoUsuario = await _repositorio.darAlta(
          perfil: _perfilSeleccionado,
          cedula: cedula,
          nombre: nombre,
          apellido: apellido,
          email: email,
          especialidadId: especialidadId,
        );

        if (!mounted) return;
        setState(() {
          _versionUltimos++;
          _banner = (
            TipoBanner.exito,
            textosActuales.admUsuarioRegistrado(nuevoUsuario.nombre, nuevoUsuario.apellido, nuevoUsuario.perfil.texto),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              textosActuales.admUsuarioRegistrado(nuevoUsuario.nombre, nuevoUsuario.apellido, nuevoUsuario.perfil.texto),
            ),
            backgroundColor: AppTheme.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _limpiar(limpiarBanner: false);
      } on ApiError catch (error) {
        if (!mounted) return;
        setState(() {
          _banner = (TipoBanner.error, error.mensajeDeBackend);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.mensajeDeBackend),
            backgroundColor: AppTheme.peligro,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (error) {
        if (!mounted) return;
        final mensaje =
            textosActuales.admErrorRegistrarUsuario(error);
        setState(() {
          _banner = (TipoBanner.error, mensaje);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensaje),
            backgroundColor: AppTheme.peligro,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _guardando = false;
          });
        }
      }
    } else {
      await _csvFormKey.currentState?.importar();
      if (mounted) setState(() => _versionUltimos++);
    }
  }

  Widget _selectorMetodo() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.paleta(context).fondoControl,
        borderRadius: BorderRadius.circular(AppTheme.radio),
      ),
      padding: const EdgeInsets.all(AppTheme.espacioXs),
      child: Row(
        children: [
          Expanded(
            child: _opcionMetodo(
              _MetodoRegistroU.individual,
              Icons.add_circle_outline,
              textosActuales.admAltaIndividual,
            ),
          ),
          Expanded(
            child: _opcionMetodo(
              _MetodoRegistroU.masivo,
              Icons.description_outlined,
              textosActuales.admCargaMasiva,
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcionMetodo(_MetodoRegistroU metodo, IconData icono, String titulo) {
    final sel = _metodo == metodo;
    return InkWell(
      onTap: () => setState(() => _metodo = metodo),
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          vertical: AppTheme.espacioSm + 2,
          horizontal: AppTheme.espacioSm,
        ),
        decoration: BoxDecoration(
          color: sel ? AppTheme.paleta(context).superficie : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          border: sel ? Border.all(color: AppTheme.paleta(context).borde) : null,
          boxShadow: sel ? AppTheme.sombraPestanaActiva : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icono,
                size: 18,
                color: sel ? AppTheme.paleta(context).primario : AppTheme.paleta(context).textoSecundario,
              ),
              const SizedBox(width: AppTheme.espacioSm),
              Text(
                titulo,
                style: sel
                    ? AppTheme.estiloConPaleta(
                        context,
                        AppTheme.textoPestanaActiva,
                      )
                    : AppTheme.textoPestanaInactiva,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formularioIndividual() {
    final bordeEstilo = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.paleta(context).borde),
    );
    final focusBorde = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppTheme.radioCampo)),
      borderSide: BorderSide(color: AppTheme.paleta(context).primario, width: 1.5),
    );

    const perfilesDisponibles = [
      Perfil.medico,
      Perfil.funcionario,
      Perfil.administrador,
    ];

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            textosActuales.admCamposObligatorios,
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioMd),
          // Nombre + Apellido en fila
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EtiquetaCampoRequerida(texto: textosActuales.comunNombre),
                    const SizedBox(height: AppTheme.espacioSm),
                    TextFormField(
                      controller: _nombreController,
                      decoration:  InputDecoration(
                        hintText: textosActuales.comunNombre,
                        hintStyle: TextStyle(
                          color: AppTheme.paleta(context).textoAtenuado,
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: AppTheme.paleta(context).superficie,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppTheme.espacioMd - 2,
                          vertical: AppTheme.espacioSm + 4,
                        ),
                        border: bordeEstilo,
                        enabledBorder: bordeEstilo,
                        focusedBorder: focusBorde,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? textosActuales.admObligatorio
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.espacioMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EtiquetaCampoRequerida(texto: textosActuales.comunApellido),
                    const SizedBox(height: AppTheme.espacioSm),
                    TextFormField(
                      controller: _apellidoController,
                      decoration:  InputDecoration(
                        hintText: textosActuales.comunApellido,
                        hintStyle: TextStyle(
                          color: AppTheme.paleta(context).textoAtenuado,
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: AppTheme.paleta(context).superficie,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppTheme.espacioMd - 2,
                          vertical: AppTheme.espacioSm + 4,
                        ),
                        border: bordeEstilo,
                        enabledBorder: bordeEstilo,
                        focusedBorder: focusBorde,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? textosActuales.admObligatorio
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioMd),
          // Cédula
          EtiquetaCampoRequerida(texto: textosActuales.pacCedula),
          const SizedBox(height: AppTheme.espacioSm),
          TextFormField(
            controller: _cedulaController,
            keyboardType: TextInputType.text,
            decoration:  InputDecoration(
              hintText: textosActuales.medCedulaEjemplo,
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: focusBorde,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return textosActuales.admCedulaObligatoria;
              }
              final soloDigitos = v.replaceAll(RegExp(r'[^0-9]'), '');
              if (soloDigitos.length < 7 || soloDigitos.length > 8) {
                return textosActuales.medCedulaDigitos;
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.espacioMd),
          // Correo electrónico
          EtiquetaCampoRequerida(texto: textosActuales.comunCorreoElectronico),
          const SizedBox(height: AppTheme.espacioSm),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration:  InputDecoration(
              hintText: 'nombre@matute.uk',
              hintStyle: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
              filled: true,
              fillColor: AppTheme.paleta(context).superficie,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.espacioMd - 2,
                vertical: AppTheme.espacioSm + 4,
              ),
              border: bordeEstilo,
              enabledBorder: bordeEstilo,
              focusedBorder: focusBorde,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return textosActuales.admCorreoObligatorio;
              }
              if (!v.contains('@')) {
                return textosActuales.admCorreoInvalido;
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.espacioXs),
          Text(
            textosActuales.admDominioInstitucional,
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioLg - 4),
          // Selector de perfil
          EtiquetaCampoRequerida(texto: textosActuales.admPerfilUsuario),
          const SizedBox(height: AppTheme.espacioSm),
          Text(
            textosActuales.admPerfilUsuarioAyuda,
            style: AppTheme.textoAyudaCampo,
          ),
          const SizedBox(height: AppTheme.espacioSm + 4),
          Container(
            padding: const EdgeInsets.all(AppTheme.espacioXs),
            decoration: BoxDecoration(
              color: AppTheme.paleta(context).fondoControl,
              borderRadius: BorderRadius.circular(AppTheme.radio),
            ),
            child: Row(
              children: [
                for (final perfil in perfilesDisponibles)
                  Expanded(child: _opcionPerfil(perfil)),
              ],
            ),
          ),
          // Si el perfil es Médico, selector de especialidad
          if (_perfilSeleccionado == Perfil.medico) ...[
            const SizedBox(height: AppTheme.espacioMd),
            EtiquetaCampoRequerida(texto: textosActuales.admEspecialidadMedica),
            const SizedBox(height: AppTheme.espacioSm),
            if (_cargandoEspecialidades)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppTheme.espacioSm),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _especialidadSeleccionada,
                isExpanded: true,
                decoration:  InputDecoration(
                  filled: true,
                  fillColor: AppTheme.paleta(context).superficie,
                  border: bordeEstilo,
                  enabledBorder: bordeEstilo,
                  focusedBorder: focusBorde,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppTheme.espacioMd - 2,
                    vertical: AppTheme.espacioSm + 4,
                  ),
                ),
                hint:  Text(
                  textosActuales.pacSeleccionarEspecialidad,
                  style: TextStyle(color: AppTheme.paleta(context).textoAtenuado, fontSize: 14),
                ),
                items: [
                  for (final esp in _especialidades)
                    DropdownMenuItem(
                      value: esp.id,
                      child: Text(esp.nombre, style: AppTheme.etiquetaCampo),
                    ),
                ],
                onChanged: (val) =>
                    setState(() => _especialidadSeleccionada = val),
                validator: (val) {
                  if (_perfilSeleccionado == Perfil.medico && val == null) {
                    return textosActuales.admEspecialidadObligatoriaMedico;
                  }
                  return null;
                },
              ),
          ],
        ],
      ),
    );
  }

  Widget _opcionPerfil(Perfil perfil) {
    final sel = _perfilSeleccionado == perfil;
    return InkWell(
      onTap: () => setState(() => _perfilSeleccionado = perfil),
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          vertical: AppTheme.espacioSm + 2,
          horizontal: AppTheme.espacioSm,
        ),
        decoration: BoxDecoration(
          color: sel ? AppTheme.paleta(context).superficie : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
          border: sel ? Border.all(color: AppTheme.paleta(context).borde) : null,
          boxShadow: sel ? AppTheme.sombraPestanaActiva : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            perfil.texto,
            textAlign: TextAlign.center,
            style: sel
                ? AppTheme.estiloConPaleta(
                    context,
                    AppTheme.textoPestanaActiva,
                  )
                : AppTheme.textoPestanaInactiva,
          ),
        ),
      ),
    );
  }

  Widget _formularioMasivo() {
    return FormularioCargaMasiva(
      key: _csvFormKey,
      tipo: TipoImportacionCsv.usuario,
      repositorio: _repositorioCsv,
      columnasEsperadas: 'perfil,cedula,nombre,apellido,email,especialidad',
    );
  }

  Widget _botonesAccion(bool esCompacto) {
    final botonLimpiar = OutlinedButton(
      onPressed: _guardando ? null : () => _limpiar(),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.colorConPaleta(
          context,
          AppTheme.textoBotonSecundario,
        ),
        backgroundColor: AppTheme.paleta(context).superficie,
        side: const BorderSide(color: AppTheme.bordeBotonSecundario),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
      ),
      child: Text(
        textosActuales.comunLimpiar,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );

    final botonConfirmar = FilledButton.icon(
      onPressed: _guardando ? null : _confirmarAlta,
      icon: _guardando
          ?  SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.paleta(context).superficie,
              ),
            )
          : Icon(
              _metodo == _MetodoRegistroU.individual
                  ? Icons.check
                  : Icons.upload_file,
              size: 18,
            ),
      label: Text(
        _guardando
            ? textosActuales.admGuardando
            : (_metodo == _MetodoRegistroU.individual
                  ? textosActuales.admConfirmarAlta
                  : textosActuales.admImportarCsv),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.paleta(context).primario,
        foregroundColor: AppTheme.paleta(context).superficie,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radioCampo),
        ),
      ),
    );

    if (esCompacto) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          botonConfirmar,
          const SizedBox(height: AppTheme.espacioSm + 2),
          botonLimpiar,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: botonLimpiar),
        const SizedBox(width: AppTheme.espacioMd),
        Expanded(child: botonConfirmar),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SeccionAdminView(
      seccion: SeccionAdmin.altaUsuarios,
      mostrarEncabezado: false,
      contenido: DisposicionAlta(
        formulario: LayoutBuilder(
          builder: (context, constraints) {
            final esCompacto = constraints.maxWidth < 420;
            final paddingH = esCompacto
                ? AppTheme.espacioMd
                : AppTheme.espacioXl + 4;
            final paddingV = esCompacto
                ? AppTheme.espacioLg - 4
                : AppTheme.espacioXl + 4;

            return ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoTarjetaModal,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.paleta(context).superficie,
                  borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                  border: Border.all(color: AppTheme.paleta(context).borde),
                  boxShadow: AppTheme.sombraTarjeta,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: paddingH,
                  vertical: paddingV,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      textosActuales.admAltaUsuarios,
                      textAlign: TextAlign.center,
                      style: AppTheme.tituloTarjetaModal,
                    ),
                    const SizedBox(height: AppTheme.espacioXs + 2),
                    Text(
                      textosActuales.admAltaUsuariosExplicacion,
                      textAlign: TextAlign.center,
                      style: AppTheme.subtituloTarjetaModal,
                    ),
                    if (_banner case final banner?) ...[
                      const SizedBox(height: AppTheme.espacioLg),
                      BannerMensaje(tipo: banner.$1, texto: banner.$2),
                    ],
                    const SizedBox(height: AppTheme.espacioLg),
                    _selectorMetodo(),
                    const SizedBox(height: AppTheme.espacioLg),
                    IndexedStack(
                      alignment: Alignment.center,
                      index: _metodo == _MetodoRegistroU.individual ? 0 : 1,
                      children: [_formularioIndividual(), _formularioMasivo()],
                    ),
                    const SizedBox(height: AppTheme.espacioLg),
                    _botonesAccion(esCompacto),
                    const SizedBox(height: AppTheme.espacioMd),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          context.goNamed(RutaApp.adminListadoUsuarios.name);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.paleta(context).primario,
                        ),
                        child: Text(
                          textosActuales.admVerListadoUsuarios,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        panel: PanelUltimosRegistros(
          titulo: textosActuales.admUltimosUsuarios,
          textoVacio: textosActuales.admSinUsuarios,
          version: _versionUltimos,
          onVerListado: () =>
              context.goNamed(RutaApp.adminListadoUsuarios.name),
          cargar: () async {
            final usuarios = [
              for (final u in await _repositorio.listar())
                if (u.perfil != Perfil.paciente) u,
            ]..sort((a, b) => b.id.compareTo(a.id));
            return [
              for (final u in usuarios)
                (
                  titulo: '${u.nombre} ${u.apellido}',
                  detalle: u.perfil.texto,
                  etiqueta: estadoLegible(u.estado),
                ),
            ];
          },
        ),
      ),
    );
  }
}
