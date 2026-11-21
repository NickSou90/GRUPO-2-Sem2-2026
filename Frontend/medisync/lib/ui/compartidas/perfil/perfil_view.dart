import 'package:flutter/material.dart';

import '../../../data/repositories/dos_pasos_repo.dart';
import '../../../data/repositories/foto_perfil_repo.dart';
import '../../../data/repositories/foto_perfil_repo_http.dart';
import '../../../data/repositories/perfil_repo.dart';
import '../../../data/repositories/perfil_repo_http.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../domain/models/datos_perfil.dart';
import '../../../domain/models/sesion.dart';
import '../../componentes/banner_mensaje.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';
import '../../estilos/app_theme.dart';
import '../iniciar_sesion/componentes/banner_error_sesion.dart';
import 'componentes/foto_perfil_editable.dart';
import 'componentes/preferencia_correo.dart';
import 'componentes/seccion_dos_pasos.dart';
import 'foto_perfil_view_model.dart';
import 'perfil_view_model.dart';

/// Valor que se muestra para un dato de contacto vacío.
const textoSinEspecificar = 'Sin especificar';

String textoPerfil(Perfil perfil) => switch (perfil) {
  Perfil.PACIENTE => 'Paciente',
  Perfil.MEDICO => 'Médico',
  Perfil.FUNCIONARIO => 'Funcionario',
  Perfil.ADMINISTRADOR => 'Administrador',
};

/// Perfil del usuario autenticado, compartido por los cuatro roles.
///
/// RF-05: muestra los datos personales (GET /api/usuarios/perfil) y permite
/// editar teléfono, domicilio y género (PUT /api/usuarios/{id}).
/// RF-03 («Cambiar contraseña») está en el menú de la cuenta de la barra
/// ([BarraPanel]), no en esta pantalla.
/// Los repos inyectados son para tests; si no, se usan los HTTP reales con el
/// JWT de [sesion].
class PerfilView extends StatefulWidget {
  const PerfilView({
    super.key,
    this.sesion,
    this.repositorioPerfil,
    this.repositorioFoto,
    this.repositorioDosPasos,
    this.seleccionarFoto = seleccionarFotoConFilePicker,
  });

  final SesionActual? sesion;
  final PerfilRepo? repositorioPerfil;
  final FotoPerfilRepo? repositorioFoto;

  /// Sección «Seguridad» (verificación en dos pasos). Sin inyectar, usa el
  /// repo HTTP real solo cuando tampoco se inyectó [repositorioPerfil] (la
  /// app real); los tests que inyectan solo el perfil no la muestran.
  final DosPasosRepo? repositorioDosPasos;
  final SeleccionarFotoPerfil seleccionarFoto;

  @override
  State<PerfilView> createState() => _PerfilViewState();
}

class _PerfilViewState extends State<PerfilView> {
  late final ApiClient _api = ApiClient(
    tokenProvider: TokenProviderSesion(widget.sesion ?? SesionActual()),
  );
  late final PerfilViewModel _modelo = PerfilViewModel(
    repositorio: widget.repositorioPerfil ?? PerfilRepoHttp(api: _api),
    usuarioId: widget.sesion?.sesion?.usuarioId,
  );
  late final FotoPerfilViewModel _foto = FotoPerfilViewModel(
    repositorio: widget.repositorioFoto ?? FotoPerfilRepoHttp(api: _api),
    // comparte la foto con las barras de navegación
    alCargar: widget.sesion?.sincronizarFotoPerfil,
    alCambiar: widget.sesion?.asignarFotoPerfil,
  );
  late final DosPasosRepo? _dosPasos =
      widget.repositorioDosPasos ??
      (widget.repositorioPerfil == null ? DosPasosRepoHttp(api: _api) : null);

  final _telefono = TextEditingController();
  final _domicilio = TextEditingController();
  Genero? _genero;
  bool? _notificacionesEmail;

  bool get _esPaciente => widget.sesion?.sesion?.perfil == Perfil.PACIENTE;

  /// Cambia al recargar o descartar: recrea el desplegable de género, cuyo
  /// `initialValue` solo se lee al construirse.
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _modelo.cargar().then((_) => _sincronizarCampos());
    _foto.cargar();
  }

  @override
  void dispose() {
    _modelo.dispose();
    _foto.dispose();
    _telefono.dispose();
    _domicilio.dispose();
    super.dispose();
  }

  void _sincronizarCampos() {
    final perfil = _modelo.perfil;
    if (!mounted || perfil == null) return;
    setState(() {
      _telefono.text = perfil.telefono ?? '';
      _domicilio.text = perfil.domicilio ?? '';
      _genero = perfil.genero;
      _notificacionesEmail = perfil.notificacionesEmail;
      _revision++;
    });
  }

  /// Los datos de contacto se muestran compactos (solo lectura) hasta que el
  /// usuario elige «Modificar información».
  bool _editando = false;

  void _modificar() {
    _modelo.descartarMensajes();
    _sincronizarCampos();
    setState(() => _editando = true);
  }

  /// «Cancelar»: descarta lo escrito y vuelve a la vista compacta.
  void _cancelarEdicion() {
    _modelo.descartarMensajes();
    _sincronizarCampos();
    setState(() => _editando = false);
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    final guardado = await _modelo.guardar(
      telefono: _telefono.text,
      domicilio: _domicilio.text,
      genero: _genero,
      notificacionesEmail: _esPaciente ? _notificacionesEmail : null,
    );
    if (!guardado) return;
    _sincronizarCampos();
    if (mounted) setState(() => _editando = false);
  }

  @override
  Widget build(BuildContext context) {
    return PaginaContenido(
      titulo: 'Mi perfil',
      descripcion: 'Consulte y actualice sus datos personales.',
      child: ListenableBuilder(
        listenable: _modelo,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tarjeta(child: _datosPersonales()),
            if (_dosPasos case final repositorio?) ...[
              const SizedBox(height: AppTheme.espacioLg),
              Tarjeta(child: SeccionDosPasos(repositorio: repositorio)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _datosPersonales() {
    switch (_modelo.carga) {
      case EstadoCargaPerfil.cargando:
        return const Padding(
          padding: EdgeInsets.all(AppTheme.espacioLg),
          child: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Cargando perfil'),
          ),
        );
      case EstadoCargaPerfil.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BannerErrorSesion(
              mensaje: _modelo.errorCarga ?? 'No se pudo cargar el perfil.',
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: BotonSecundario(
                texto: 'Reintentar',
                onPressed: () =>
                    _modelo.cargar().then((_) => _sincronizarCampos()),
              ),
            ),
          ],
        );
      case EstadoCargaPerfil.listo:
        return _formulario(_modelo.perfil!);
    }
  }

  Widget _formulario(DatosPerfil perfil) {
    final perfilSesion = widget.sesion?.sesion?.perfil;
    final deshabilitado = _modelo.guardando;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _encabezado(perfil, perfilSesion),
        const SizedBox(height: AppTheme.espacioLg),
        const Text('Datos de la cuenta', style: AppTheme.tituloSeccion),
        const SizedBox(height: AppTheme.espacioXs),
        const Text(
          'Estos datos los gestiona la institución y no se pueden editar.',
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(height: AppTheme.espacioMd),
        _grilla([
          _DatoFijo(etiqueta: 'Nombre', valor: perfil.nombre),
          _DatoFijo(etiqueta: 'Apellido', valor: perfil.apellido),
          _DatoFijo(etiqueta: 'Correo electrónico', valor: perfil.email),
          if (perfilSesion != null)
            _DatoFijo(
              etiqueta: 'Tipo de usuario',
              valor: textoPerfil(perfilSesion),
            ),
        ]),
        const SizedBox(height: AppTheme.espacioLg),
        const Divider(color: AppTheme.borde, height: 1),
        const SizedBox(height: AppTheme.espacioLg),
        const Text('Datos de contacto', style: AppTheme.tituloSeccion),
        const SizedBox(height: AppTheme.espacioMd),
        if (_modelo.banner != null) ...[
          BannerErrorSesion(mensaje: _modelo.banner!),
          const SizedBox(height: AppTheme.espacioMd),
        ],
        if (_modelo.exito != null) ...[
          BannerMensaje(tipo: TipoBanner.exito, texto: _modelo.exito!),
          const SizedBox(height: AppTheme.espacioMd),
        ],
        if (_editando) _edicionContacto(deshabilitado) else _contacto(perfil),
      ],
    );
  }

  /// Vista compacta (solo lectura) de los datos de contacto.
  Widget _contacto(DatosPerfil perfil) {
    String valor(String? dato) =>
        dato == null || dato.trim().isEmpty ? textoSinEspecificar : dato;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _grilla([
          _DatoFijo(etiqueta: 'Teléfono', valor: valor(perfil.telefono)),
          _DatoFijo(etiqueta: 'Género', valor: valor(perfil.genero?.texto)),
        ]),
        const SizedBox(height: AppTheme.espacioMd),
        _DatoFijo(etiqueta: 'Domicilio', valor: valor(perfil.domicilio)),
        if (_esPaciente && perfil.notificacionesEmail != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          PreferenciaCorreo(habilitada: perfil.notificacionesEmail!),
        ],
        const SizedBox(height: AppTheme.espacioLg),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: BotonSecundario(
            key: const Key('boton-modificar-perfil'),
            texto: 'Modificar información',
            icono: Icons.edit_outlined,
            onPressed: _modificar,
          ),
        ),
      ],
    );
  }

  /// Formulario de edición: solo se muestra tras «Modificar información».
  Widget _edicionContacto(bool deshabilitado) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _grilla([
          _CampoEditable(
            etiqueta: 'Teléfono',
            child: TextField(
              key: const Key('campo-perfil-telefono'),
              controller: _telefono,
              enabled: !deshabilitado,
              keyboardType: TextInputType.phone,
              maxLength: DatosPerfil.largoMaximoTelefono,
              autofillHints: const [AutofillHints.telephoneNumber],
              onChanged: (_) => _modelo.descartarMensajes(),
              decoration: const InputDecoration(
                hintText: 'Ej. 099 123 456',
                prefixIcon: Icon(Icons.phone_outlined),
                counterText: '',
              ),
            ),
          ),
          _CampoEditable(
            etiqueta: 'Género',
            child: DropdownButtonFormField<Genero>(
              key: ValueKey('campo-perfil-genero-$_revision'),
              initialValue: _genero,
              isExpanded: true,
              hint: const Text('Seleccione una opción'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: [
                for (final genero in Genero.values)
                  DropdownMenuItem(value: genero, child: Text(genero.texto)),
              ],
              onChanged: deshabilitado
                  ? null
                  : (valor) {
                      _modelo.descartarMensajes();
                      setState(() => _genero = valor);
                    },
            ),
          ),
        ]),
        const SizedBox(height: AppTheme.espacioMd),
        _CampoEditable(
          etiqueta: 'Domicilio',
          child: TextField(
            key: const Key('campo-perfil-domicilio'),
            controller: _domicilio,
            enabled: !deshabilitado,
            keyboardType: TextInputType.streetAddress,
            maxLength: DatosPerfil.largoMaximoDomicilio,
            autofillHints: const [AutofillHints.fullStreetAddress],
            onChanged: (_) => _modelo.descartarMensajes(),
            decoration: const InputDecoration(
              hintText: 'Calle, número, apartamento, ciudad',
              prefixIcon: Icon(Icons.home_outlined),
              counterText: '',
            ),
          ),
        ),
        if (_esPaciente && _notificacionesEmail != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          PreferenciaCorreo(
            habilitada: _notificacionesEmail!,
            editando: true,
            onChanged: deshabilitado
                ? null
                : (valor) {
                    _modelo.descartarMensajes();
                    setState(() => _notificacionesEmail = valor);
                  },
          ),
        ],
        const SizedBox(height: AppTheme.espacioLg),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.anchoFormulario,
            ),
            child: AccionesFormulario(
              secundaria: BotonSecundario(
                texto: 'Cancelar',
                onPressed: deshabilitado ? null : _cancelarEdicion,
              ),
              principal: BotonPrincipal(
                key: const Key('boton-guardar-perfil'),
                texto: 'Guardar cambios',
                icono: Icons.check,
                cargando: deshabilitado,
                onPressed: _guardar,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _encabezado(DatosPerfil perfil, Perfil? perfilSesion) {
    final iniciales = [perfil.nombre, perfil.apellido]
        .where((parte) => parte.trim().isNotEmpty)
        .map((parte) => parte.trim()[0].toUpperCase())
        .join();
    return FotoPerfilEditable(
      modelo: _foto,
      iniciales: iniciales,
      seleccionar: widget.seleccionarFoto,
      datos: (alineacion) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${perfil.nombre} ${perfil.apellido}',
            style: AppTheme.tituloTarjetaModal,
            textAlign: alineacion,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            perfilSesion == null
                ? perfil.email
                : '${textoPerfil(perfilSesion)} · ${perfil.email}',
            style: AppTheme.subtituloTarjetaModal,
            textAlign: alineacion,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Dos columnas en pantallas anchas; una sola en angostas (sin overflow).
  Widget _grilla(List<Widget> hijos) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 560) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < hijos.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTheme.espacioMd),
              hijos[i],
            ],
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < hijos.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppTheme.espacioMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: hijos[i]),
                const SizedBox(width: AppTheme.espacioMd),
                Expanded(
                  child: i + 1 < hijos.length
                      ? hijos[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
}

class _DatoFijo extends StatelessWidget {
  const _DatoFijo({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioMd - AppTheme.espacioXs),
    decoration: BoxDecoration(
      color: AppTheme.fondoCampoBloqueado,
      border: Border.all(color: AppTheme.bordeCampoBloqueado),
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: AppTheme.textoAyudaCampo),
        const SizedBox(height: AppTheme.espacioXs),
        SelectableText(valor, style: AppTheme.textoCampoBloqueado),
      ],
    ),
  );
}

class _CampoEditable extends StatelessWidget {
  const _CampoEditable({required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(etiqueta, style: AppTheme.etiquetaCampo)),
          const Text('Opcional', style: AppTheme.etiquetaOpcional),
        ],
      ),
      const SizedBox(height: AppTheme.espacioSm),
      child,
    ],
  );
}
