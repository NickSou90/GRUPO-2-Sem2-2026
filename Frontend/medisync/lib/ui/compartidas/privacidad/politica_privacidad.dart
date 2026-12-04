import 'package:flutter/material.dart';

import '../../../data/repositories/privacidad_repo.dart';
import '../../../data/services/sesion_actual.dart';
import '../../../l10n/fechas.dart';
import '../../../l10n/idioma_app.dart';
import '../../componentes/boton_principal.dart';
import '../../componentes/campo_clave.dart';
import '../../estilos/app_theme.dart';

/// Versión de la política que muestra la app. Debe coincidir con
/// `PoliticaPrivacidad.VERSION_VIGENTE` del backend: si cambia el texto, se
/// cambian las dos y los pacientes la vuelven a aceptar al entrar.
const versionPoliticaPrivacidad = '2026-12-04';

/// Abre el texto completo de la política de privacidad (Ley 18.331, art. 13).
Future<void> mostrarPoliticaPrivacidad(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => const _DialogoPolitica(),
  );
}

class _DialogoPolitica extends StatelessWidget {
  const _DialogoPolitica();

  @override
  Widget build(BuildContext context) {
    final paleta = AppTheme.paleta(context);
    final textos = context.textos;
    final secciones = [
      (textos.privSecResponsableTitulo, textos.privSecResponsableTexto),
      (textos.privSecDatosTitulo, textos.privSecDatosTexto),
      (textos.privSecFinesTitulo, textos.privSecFinesTexto),
      (textos.privSecAccesoTitulo, textos.privSecAccesoTexto),
      (textos.privSecExteriorTitulo, textos.privSecExteriorTexto),
      (textos.privSecConservacionTitulo, textos.privSecConservacionTexto),
      (textos.privSecDerechosTitulo, textos.privSecDerechosTexto),
      (textos.privSecSeguridadTitulo, textos.privSecSeguridadTexto),
      (textos.privSecCambiosTitulo, textos.privSecCambiosTexto),
      (textos.privSecConsentimientoTitulo, textos.privSecConsentimientoTexto),
    ];
    return Dialog(
      key: const ValueKey('dialogo-politica-privacidad'),
      backgroundColor: paleta.superficie,
      insetPadding: const EdgeInsets.all(AppTheme.espacioMd),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
      ),
      constraints: const BoxConstraints(maxWidth: AppTheme.anchoTarjetaModal),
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
                    textos.privTitulo,
                    style: AppTheme.tituloTarjetaModal.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: textos.comunCerrar,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Text(
              textos.privVigenteDesde(
                fechaLargaTexto(DateTime.parse(versionPoliticaPrivacidad)),
              ),
              style: AppTheme.textoAyudaCampo,
            ),
            const SizedBox(height: AppTheme.espacioMd),
            Text(textos.privIntro),
            for (final (titulo, texto) in secciones) ...[
              const SizedBox(height: AppTheme.espacioMd),
              Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: AppTheme.espacioXs),
              Text(texto),
            ],
          ],
        ),
      ),
    );
  }
}

/// Casilla «Leí y acepto la política de privacidad» del registro: el enlace
/// abre el texto completo. [error] se muestra debajo (validación del
/// formulario web).
class CasillaPoliticaPrivacidad extends StatelessWidget {
  const CasillaPoliticaPrivacidad({
    super.key,
    required this.valor,
    required this.onChanged,
    this.error,
  });

  final bool valor;

  /// `null` deshabilita la casilla (mientras se envía el registro).
  final ValueChanged<bool>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textos = context.textos;
    final colorEnlace = AppTheme.paleta(context).primario;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Checkbox(
              key: const ValueKey('casilla-politica-privacidad'),
              value: valor,
              onChanged: onChanged == null
                  ? null
                  : (nuevo) => onChanged!(nuevo ?? false),
            ),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${textos.privAceptoLa} '),
                  InkWell(
                    key: const ValueKey('enlace-politica-privacidad'),
                    onTap: () => mostrarPoliticaPrivacidad(context),
                    child: Text(
                      textos.privEnlace,
                      style: TextStyle(
                        color: colorEnlace,
                        decoration: TextDecoration.underline,
                        decorationColor: colorEnlace,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: AppTheme.espacioSm),
            child: Text(error!, style: AppTheme.textoErrorFormulario),
          ),
      ],
    );
  }
}

/// Envuelve el portal del paciente: si tiene una cuenta anterior a la
/// política vigente (o la política cambió), le pide aceptarla antes de seguir.
/// No se puede cerrar sin aceptar; la otra salida es cerrar sesión.
///
/// Si la consulta falla (sin conexión, backend caído) no bloquea el portal: se
/// vuelve a preguntar la próxima vez que entre.
class AvisoPoliticaPrivacidad extends StatefulWidget {
  const AvisoPoliticaPrivacidad({
    super.key,
    required this.sesion,
    required this.alCerrarSesion,
    required this.child,
    this.repositorio,
  });

  final SesionActual? sesion;

  /// Para tests; si no viene se arma con la sesión al montar (el router se
  /// construye antes del login, así que no puede armarse antes).
  final PrivacidadRepo? repositorio;
  final VoidCallback alCerrarSesion;
  final Widget child;

  @override
  State<AvisoPoliticaPrivacidad> createState() =>
      _AvisoPoliticaPrivacidadState();
}

class _AvisoPoliticaPrivacidadState extends State<AvisoPoliticaPrivacidad> {
  PrivacidadRepo? _repo;
  bool _pendiente = false;
  bool _aceptando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repositorio ?? crearPrivacidadRepo(widget.sesion);
    _consultar();
  }

  Future<void> _consultar() async {
    final repo = _repo;
    if (repo == null) return;
    try {
      final pendiente = await repo.aceptacionPendiente();
      if (mounted && pendiente) setState(() => _pendiente = true);
    } on Exception {
      // Sin respuesta no se bloquea al paciente; se reintenta al volver a entrar.
    }
  }

  Future<void> _aceptar() async {
    final repo = _repo;
    if (repo == null || _aceptando) return;
    setState(() {
      _aceptando = true;
      _error = null;
    });
    try {
      await repo.aceptar();
      if (mounted) setState(() => _pendiente = false);
    } on Exception {
      if (mounted) setState(() => _error = context.textos.privErrorAceptar);
    } finally {
      if (mounted) setState(() => _aceptando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_pendiente) return widget.child;
    final textos = context.textos;
    final paleta = AppTheme.paleta(context);
    return Stack(
      children: [
        // El portal queda detrás, sin poder usarse hasta aceptar.
        ExcludeSemantics(child: AbsorbPointer(child: widget.child)),
        const ModalBarrier(dismissible: false, color: Colors.black54),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.espacioMd),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.anchoTarjetaModal,
              ),
              child: Material(
                key: const ValueKey('aviso-politica-privacidad'),
                color: paleta.superficie,
                borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.espacioLg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        textos.privAvisoTitulo,
                        style: AppTheme.tituloTarjetaModal.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                      const SizedBox(height: AppTheme.espacioSm),
                      Text(textos.privAvisoTexto),
                      const SizedBox(height: AppTheme.espacioMd),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const ValueKey('leer-politica-privacidad'),
                          onPressed: () => mostrarPoliticaPrivacidad(context),
                          icon: const Icon(Icons.description_outlined),
                          label: Text(textos.privLeer),
                        ),
                      ),
                      if (_error != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: AppTheme.textoErrorFormulario,
                          ),
                        ),
                      const SizedBox(height: AppTheme.espacioMd),
                      BotonPrincipal(
                        key: const ValueKey('aceptar-politica-privacidad'),
                        texto: textos.privAcepto,
                        cargando: _aceptando,
                        onPressed: _aceptando ? null : _aceptar,
                      ),
                      const SizedBox(height: AppTheme.espacioSm),
                      BotonSecundario(
                        key: const ValueKey(
                          'cerrar-sesion-politica-privacidad',
                        ),
                        texto: textos.comunCerrarSesion,
                        onPressed: _aceptando ? null : widget.alCerrarSesion,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
