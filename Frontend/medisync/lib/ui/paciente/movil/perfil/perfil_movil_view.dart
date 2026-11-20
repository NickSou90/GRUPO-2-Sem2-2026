import 'package:flutter/material.dart';

import '../../../../data/repositories/cuenta_repo.dart';
import '../../../../data/repositories/cuenta_repo_http.dart';
import '../../../../data/repositories/foto_perfil_repo.dart';
import '../../../../data/repositories/foto_perfil_repo_http.dart';
import '../../../../data/repositories/perfil_repo.dart';
import '../../../../data/repositories/perfil_repo_http.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/sesion_actual.dart';
import '../../../../domain/models/datos_perfil.dart';
import '../../../../domain/models/sesion.dart';
import '../../../compartidas/iniciar_sesion/componentes/banner_error_sesion.dart';
import '../../../compartidas/perfil/cambiar_password_view.dart';
import '../../../compartidas/perfil/componentes/foto_perfil_editable.dart';
import '../../../compartidas/perfil/componentes/preferencia_correo.dart';
import '../../../compartidas/perfil/foto_perfil_view_model.dart';
import '../../../compartidas/perfil/perfil_view.dart'
    show textoPerfil, textoSinEspecificar;
import '../../../compartidas/perfil/perfil_view_model.dart';
import '../../../componentes/banner_mensaje.dart';
import '../../../componentes/boton_principal.dart';
import '../../../componentes/campo_clave.dart';
import '../../../estilos/app_theme.dart';

/// RF-05 + RF-03 en móvil — «Mi perfil» del paciente (pestaña «Perfil»).
///
/// Misma lógica que la web (`PerfilView`): REUSA `PerfilViewModel` (GET
/// /api/usuarios/perfil y PUT /api/usuarios/{id}) y, para RF-03, el
/// formulario `CambiarPasswordView` en una hoja inferior en lugar del
/// pop-up de escritorio. Solo cambia la presentación: una columna, tarjetas
/// a ancho completo y botones de 48px. El título vive en la cabecera del
/// shell móvil, así que la vista no repite encabezado.
///
/// Los repos inyectados son para tests; si no, se usan los HTTP reales con
/// el JWT de [sesion].
class PerfilMovilView extends StatefulWidget {
  const PerfilMovilView({
    super.key,
    this.sesion,
    this.repositorioPerfil,
    this.repositorioCuenta,
    this.repositorioFoto,
    this.seleccionarFoto = seleccionarFotoConFilePicker,
  });

  final SesionActual? sesion;
  final PerfilRepo? repositorioPerfil;
  final CuentaRepo? repositorioCuenta;
  final FotoPerfilRepo? repositorioFoto;
  final SeleccionarFotoPerfil seleccionarFoto;

  @override
  State<PerfilMovilView> createState() => _PerfilMovilViewState();
}

class _PerfilMovilViewState extends State<PerfilMovilView> {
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

  final _telefono = TextEditingController();
  final _domicilio = TextEditingController();
  Genero? _genero;
  bool? _notificacionesEmail;

  bool get _esPaciente => widget.sesion?.sesion?.perfil == Perfil.PACIENTE;

  /// Recrea el desplegable de género (su `initialValue` solo se lee al
  /// construirse) cada vez que se resincronizan los campos.
  int _revision = 0;

  /// Los datos de contacto se muestran en solo lectura hasta «Modificar
  /// información» (mismo flujo que la web).
  bool _editando = false;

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

  void _modificar() {
    _modelo.descartarMensajes();
    _sincronizarCampos();
    setState(() => _editando = true);
  }

  void _cancelarEdicion() {
    FocusScope.of(context).unfocus();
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

  Future<void> _cambiarPassword() async {
    final cambiada = await mostrarCambiarPasswordMovil(
      context,
      repositorio: widget.repositorioCuenta ?? CuentaRepoHttp(api: _api),
    );
    if (!cambiada || !mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text(textoPasswordActualizada)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioMd,
        AppTheme.espacioLg,
      ),
      child: ListenableBuilder(
        listenable: _modelo,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TarjetaMovil(child: _datosPersonales()),
            const SizedBox(height: AppTheme.espacioEntreSeccionesMovil),
            _TarjetaMovil(child: _seguridad()),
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
            _BotonAnchoCompleto(
              child: BotonSecundario(
                key: const Key('boton-reintentar-perfil-movil'),
                texto: 'Reintentar',
                icono: Icons.refresh,
                onPressed: () =>
                    _modelo.cargar().then((_) => _sincronizarCampos()),
              ),
            ),
          ],
        );
      case EstadoCargaPerfil.listo:
        return _contenido(_modelo.perfil!);
    }
  }

  Widget _contenido(DatosPerfil perfil) {
    final perfilSesion = widget.sesion?.sesion?.perfil;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _encabezado(perfil, perfilSesion),
        const SizedBox(height: AppTheme.espacioLg),
        const Text('Datos de la cuenta', style: AppTheme.tituloSeccionMovil),
        const SizedBox(height: AppTheme.espacioXs),
        const Text(
          'Estos datos los gestiona la institución y no se pueden editar.',
          style: AppTheme.textoAyudaCampo,
        ),
        const SizedBox(height: AppTheme.espacioMd),
        _apilar([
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
        const Divider(height: 1),
        const SizedBox(height: AppTheme.espacioLg),
        const Text('Datos de contacto', style: AppTheme.tituloSeccionMovil),
        const SizedBox(height: AppTheme.espacioMd),
        if (_modelo.banner case final banner?) ...[
          BannerErrorSesion(mensaje: banner),
          const SizedBox(height: AppTheme.espacioMd),
        ],
        if (_modelo.exito case final exito?) ...[
          BannerMensaje(tipo: TipoBanner.exito, texto: exito),
          const SizedBox(height: AppTheme.espacioMd),
        ],
        if (_editando) _edicionContacto() else _contacto(perfil),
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
      centrado: true,
      datos: (alineacion) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${perfil.nombre} ${perfil.apellido}',
            style: AppTheme.tituloSeccionMovil,
            textAlign: alineacion,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (perfilSesion != null)
            Text(
              textoPerfil(perfilSesion),
              style: AppTheme.textoAyudaCampo,
              textAlign: alineacion,
            ),
          Text(
            perfil.email,
            style: AppTheme.textoAyudaCampo,
            textAlign: alineacion,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Datos de contacto en solo lectura + «Modificar información».
  Widget _contacto(DatosPerfil perfil) {
    String valor(String? dato) =>
        dato == null || dato.trim().isEmpty ? textoSinEspecificar : dato;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _apilar([
          _DatoFijo(etiqueta: 'Teléfono', valor: valor(perfil.telefono)),
          _DatoFijo(etiqueta: 'Género', valor: valor(perfil.genero?.texto)),
          _DatoFijo(etiqueta: 'Domicilio', valor: valor(perfil.domicilio)),
        ]),
        if (_esPaciente && perfil.notificacionesEmail != null) ...[
          const SizedBox(height: AppTheme.espacioMd),
          PreferenciaCorreo(habilitada: perfil.notificacionesEmail!),
        ],
        const SizedBox(height: AppTheme.espacioLg),
        _BotonAnchoCompleto(
          child: BotonSecundario(
            key: const Key('boton-modificar-perfil-movil'),
            texto: 'Modificar información',
            icono: Icons.edit_outlined,
            onPressed: _modificar,
          ),
        ),
      ],
    );
  }

  /// Formulario de edición (teléfono, género y domicilio, todos opcionales).
  Widget _edicionContacto() {
    final deshabilitado = _modelo.guardando;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CampoEditable(
          etiqueta: 'Teléfono',
          child: TextField(
            key: const Key('campo-perfil-telefono-movil'),
            controller: _telefono,
            enabled: !deshabilitado,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            maxLength: DatosPerfil.largoMaximoTelefono,
            autofillHints: const [AutofillHints.telephoneNumber],
            onChanged: (_) => _modelo.descartarMensajes(),
            decoration: const InputDecoration(
              hintText: 'Ej. 099 123 456',
              prefixIcon: Icon(Icons.phone_outlined),
              counterText: '',
              constraints: BoxConstraints(minHeight: AppTheme.altoTapMinimo),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.espacioMd),
        _CampoEditable(
          etiqueta: 'Género',
          child: DropdownButtonFormField<Genero>(
            key: ValueKey('campo-perfil-genero-movil-$_revision'),
            initialValue: _genero,
            isExpanded: true,
            hint: const Text('Seleccioná una opción'),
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
        const SizedBox(height: AppTheme.espacioMd),
        _CampoEditable(
          etiqueta: 'Domicilio',
          child: TextField(
            key: const Key('campo-perfil-domicilio-movil'),
            controller: _domicilio,
            enabled: !deshabilitado,
            keyboardType: TextInputType.streetAddress,
            textInputAction: TextInputAction.done,
            maxLength: DatosPerfil.largoMaximoDomicilio,
            autofillHints: const [AutofillHints.fullStreetAddress],
            onChanged: (_) => _modelo.descartarMensajes(),
            onSubmitted: (_) => _guardar(),
            decoration: const InputDecoration(
              hintText: 'Calle, número, apartamento, ciudad',
              prefixIcon: Icon(Icons.home_outlined),
              counterText: '',
              constraints: BoxConstraints(minHeight: AppTheme.altoTapMinimo),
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
        _BotonAnchoCompleto(
          child: BotonPrincipal(
            key: const Key('boton-guardar-perfil-movil'),
            texto: 'Guardar cambios',
            icono: Icons.check,
            cargando: deshabilitado,
            onPressed: _guardar,
          ),
        ),
        const SizedBox(height: AppTheme.espacioSm),
        _BotonAnchoCompleto(
          child: BotonSecundario(
            key: const Key('boton-cancelar-perfil-movil'),
            texto: 'Cancelar',
            onPressed: deshabilitado ? null : _cancelarEdicion,
          ),
        ),
      ],
    );
  }

  Widget _seguridad() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Seguridad', style: AppTheme.tituloSeccionMovil),
      const SizedBox(height: AppTheme.espacioXs),
      const Text(
        'Actualizá la contraseña con la que iniciás sesión.',
        style: AppTheme.textoAyudaCampo,
      ),
      const SizedBox(height: AppTheme.espacioMd),
      _BotonAnchoCompleto(
        child: BotonSecundario(
          key: const Key('boton-cambiar-password-movil'),
          texto: 'Cambiar contraseña',
          icono: Icons.lock_reset,
          onPressed: _cambiarPassword,
        ),
      ),
    ],
  );

  /// Una columna con separación uniforme (sin grilla: el frame móvil es
  /// angosto y así nunca desborda en 320px).
  Widget _apilar(List<Widget> hijos) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < hijos.length; i++) ...[
        if (i > 0) const SizedBox(height: AppTheme.espacioSm),
        hijos[i],
      ],
    ],
  );
}

/// RF-03 en móvil — abre `CambiarPasswordView` (el mismo formulario de la
/// web) en una hoja inferior que acompaña al teclado. Devuelve `true` si la
/// contraseña se cambió (el llamador muestra la confirmación).
Future<bool> mostrarCambiarPasswordMovil(
  BuildContext context, {
  required CuentaRepo repositorio,
}) async {
  final cambiada = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppTheme.superficie,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.radioTarjeta),
      ),
    ),
    builder: (hojaContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(hojaContext).bottom,
      ),
      child: SingleChildScrollView(
        child: CambiarPasswordView(
          repositorio: repositorio,
          onCerrar: (exito) => Navigator.of(hojaContext).pop(exito),
        ),
      ),
    ),
  );
  return cambiada ?? false;
}

/// Tarjeta blanca del contenido móvil (borde + radio + sombra de la casa).
class _TarjetaMovil extends StatelessWidget {
  const _TarjetaMovil({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.espacioMd),
    decoration: BoxDecoration(
      color: AppTheme.superficie,
      borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
      border: Border.all(color: AppTheme.borde),
      boxShadow: AppTheme.sombraTarjeta,
    ),
    child: child,
  );
}

/// Botón a ancho completo con el objetivo táctil mínimo de 48px.
class _BotonAnchoCompleto extends StatelessWidget {
  const _BotonAnchoCompleto({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppTheme.altoTapMinimo),
    child: child,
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
