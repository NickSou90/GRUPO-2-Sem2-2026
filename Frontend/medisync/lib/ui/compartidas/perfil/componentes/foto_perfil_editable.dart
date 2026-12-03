import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/reglas_foto_perfil.dart';
import '../../../estilos/app_theme.dart';
import '../foto_perfil_view_model.dart';
import '../../../../l10n/idioma_app.dart';

/// Imagen elegida por el usuario, lista para subir.
typedef ImagenElegida = ({String nombreArchivo, Uint8List bytes});

/// Abre el selector y devuelve la imagen, `null` si se canceló, o lanza
/// [FotoNoValida]. Se inyecta en los tests (el selector real es nativo).
typedef SeleccionarFotoPerfil = Future<ImagenElegida?> Function();

/// La selección se descartó antes de subirla (p. ej. pesa más de 2 MB).
class FotoNoValida implements Exception {
  const FotoNoValida(this.mensaje);
  final String mensaje;
}

/// Selector real (web y Android): solo imágenes; mide el archivo antes de
/// leerlo para no cargar en memoria uno que igual se rechazaría.
Future<ImagenElegida?> seleccionarFotoConFilePicker() async {
  final archivos = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ReglasFotoPerfil.extensionesPermitidas,
  );
  if (archivos.isEmpty) return null;
  final archivo = archivos.first;
  final tamano = await archivo.length();
  if (tamano == null) {
    throw FotoNoValida(textosActuales.fotoNoSeLeyo(archivo.name));
  }
  final error = ReglasFotoPerfil.validarTamano(tamano);
  if (error != null) throw FotoNoValida(error);
  return (nombreArchivo: archivo.name, bytes: await archivo.readAsBytes());
}

/// Encabezado de «Mi perfil» con la foto editable.
///
/// Muestra la foto (o las [iniciales]) en un avatar con un botón de cámara
/// superpuesto, y al lado los botones «Subir/Cambiar foto» y «Eliminar»
/// (este último pide confirmación). [datos] arma el bloque de nombre y
/// correo de cada vista con la alineación que corresponde a la disposición. Con [centrado] (o en anchos menores a 420px) todo se apila
/// centrado, como en móvil.
class FotoPerfilEditable extends StatelessWidget {
  const FotoPerfilEditable({
    super.key,
    required this.modelo,
    required this.iniciales,
    required this.datos,
    this.seleccionar = seleccionarFotoConFilePicker,
    this.centrado = false,
  });

  final FotoPerfilViewModel modelo;
  final String iniciales;
  final Widget Function(TextAlign alineacion) datos;
  final SeleccionarFotoPerfil seleccionar;
  final bool centrado;

  Future<void> _elegirYSubir() async {
    if (modelo.ocupado) return;
    modelo.descartarMensajes();
    final ImagenElegida? imagen;
    try {
      imagen = await seleccionar();
    } on FotoNoValida catch (e) {
      modelo.informarError(e.mensaje);
      return;
    } on PlatformException catch (e) {
      modelo.informarError(
        switch (e.message) {
          final detalle? => textosActuales.fotoSelectorFalloDetalle(detalle),
          null => textosActuales.fotoSelectorFallo,
        },
      );
      return;
    }
    if (imagen == null) return;
    await modelo.subir(
      nombreArchivo: imagen.nombreArchivo,
      bytes: imagen.bytes,
    );
  }

  Future<void> _confirmarYEliminar(BuildContext context) async {
    if (modelo.ocupado) return;
    modelo.descartarMensajes();
    final esquema = Theme.of(context).colorScheme;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        icon: Icon(Icons.delete_outline, color: esquema.error),
        title: Text(context.textos.fotoEliminarPregunta),
        content: Text(context.textos.fotoEliminarExplicacion),
        actions: [
          TextButton(
            key: const Key('cancelar-eliminar-foto-perfil'),
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: Text(context.textos.comunCancelar),
          ),
          FilledButton(
            key: const Key('confirmar-eliminar-foto-perfil'),
            style: FilledButton.styleFrom(backgroundColor: esquema.error),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: Text(context.textos.comunEliminar),
          ),
        ],
      ),
    );
    if (confirmado ?? false) await modelo.eliminar();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: modelo,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final apilado = centrado || constraints.maxWidth < 420;
          final avatar = _AvatarFoto(
            modelo: modelo,
            iniciales: iniciales,
            onCamara: _elegirYSubir,
          );
          final detalle = <Widget>[
            datos(apilado ? TextAlign.center : TextAlign.start),
            const SizedBox(height: AppTheme.espacioMd),
            _acciones(context, apilado),
            const SizedBox(height: AppTheme.espacioSm),
            Text(
              ReglasFotoPerfil.textoFormatos,
              style: AppTheme.textoAyudaCampo,
              textAlign: apilado ? TextAlign.center : TextAlign.start,
            ),
            if (modelo.error case final error?)
              _Mensaje(
                key: const Key('error-foto-perfil'),
                texto: error,
                icono: Icons.error_outline,
                estilo: AppTheme.textoErrorCampo,
                centrado: apilado,
              ),
            if (modelo.exito case final exito?)
              _Mensaje(
                key: const Key('exito-foto-perfil'),
                texto: exito,
                icono: Icons.check_circle_outline,
                estilo: AppTheme.textoExitoCampo,
                centrado: apilado,
              ),
          ];

          if (apilado) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: avatar),
                const SizedBox(height: AppTheme.espacioMd),
                ...detalle,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(width: AppTheme.espacioLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: detalle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _acciones(BuildContext context, bool apilado) {
    final esquema = Theme.of(context).colorScheme;
    final subiendo = modelo.operacion == OperacionFotoPerfil.subiendo;
    final eliminando = modelo.operacion == OperacionFotoPerfil.eliminando;
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radioCampo),
    );
    return Wrap(
      alignment: apilado ? WrapAlignment.center : WrapAlignment.start,
      spacing: AppTheme.espacioSm,
      runSpacing: AppTheme.espacioSm,
      children: [
        FilledButton.tonalIcon(
          key: const Key('boton-subir-foto-perfil'),
          style: FilledButton.styleFrom(
            shape: forma,
            minimumSize: const Size(0, AppTheme.altoTapMinimo),
          ),
          onPressed: modelo.ocupado ? null : _elegirYSubir,
          icon: subiendo
              ? const _Girando()
              : Icon(
                  modelo.tieneFoto
                      ? Icons.photo_camera_outlined
                      : Icons.add_a_photo_outlined,
                ),
          label: Text(
            subiendo
                ? context.textos.fotoSubiendo
                : modelo.tieneFoto
                ? context.textos.fotoCambiar
                : context.textos.fotoSubir,
          ),
        ),
        if (modelo.tieneFoto)
          OutlinedButton.icon(
            key: const Key('boton-eliminar-foto-perfil'),
            style: OutlinedButton.styleFrom(
              foregroundColor: esquema.error,
              side: BorderSide(color: esquema.errorContainer),
              shape: forma,
              minimumSize: const Size(0, AppTheme.altoTapMinimo),
            ),
            onPressed: modelo.ocupado
                ? null
                : () => _confirmarYEliminar(context),
            icon: eliminando
                ? const _Girando()
                : const Icon(Icons.delete_outline),
            label: Text(
              eliminando
                  ? context.textos.fotoEliminando
                  : context.textos.comunEliminar,
            ),
          ),
      ],
    );
  }
}

/// Avatar circular con anillo, foto (o iniciales), velo de carga y el
/// botón de cámara superpuesto.
class _AvatarFoto extends StatelessWidget {
  const _AvatarFoto({
    required this.modelo,
    required this.iniciales,
    required this.onCamara,
  });

  final FotoPerfilViewModel modelo;
  final String iniciales;
  final VoidCallback onCamara;

  @override
  Widget build(BuildContext context) {
    const diametro = AppTheme.radioAvatarPerfil * 2;
    final textoIniciales = Center(
      child: Text(iniciales, style: AppTheme.textoInicialesAvatar),
    );
    final url = modelo.url;
    final trabajando =
        modelo.operacion == OperacionFotoPerfil.subiendo ||
        modelo.operacion == OperacionFotoPerfil.eliminando;

    return Semantics(
      label: modelo.tieneFoto
          ? context.textos.fotoDePerfil
          : context.textos.fotoSinFoto,
      image: true,
      child: SizedBox.square(
        dimension: diametro + AppTheme.grosorAnilloAvatar * 2,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.grosorAnilloAvatar),
              decoration:  BoxDecoration(
                color: AppTheme.paleta(context).superficie,
                shape: BoxShape.circle,
                boxShadow: AppTheme.sombraTarjeta,
              ),
              child: ClipOval(
                child: Container(
                  width: diametro,
                  height: diametro,
                  color: AppTheme.paleta(context).primarioSuave,
                  child: url == null
                      ? textoIniciales
                      : Image.network(
                          url,
                          key: const Key('imagen-foto-perfil'),
                          fit: BoxFit.cover,
                          width: diametro,
                          height: diametro,
                          errorBuilder: (_, _, _) => textoIniciales,
                        ),
                ),
              ),
            ),
            if (trabajando)
               Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(AppTheme.grosorAnilloAvatar),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTheme.veloAvatarOcupado,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.paleta(context).superficie,
                        semanticsLabel: context.textos.fotoProcesando,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: SizedBox.square(
                dimension: AppTheme.ladoBotonCamaraAvatar,
                child: IconButton.filled(
                  key: const Key('boton-camara-foto-perfil'),
                  tooltip: modelo.tieneFoto
                      ? context.textos.fotoCambiar
                      : context.textos.fotoSubir,
                  padding: EdgeInsets.zero,
                  iconSize: AppTheme.iconoTamanoCamaraAvatar,
                  style: IconButton.styleFrom(
                    side:  BorderSide(
                      color: AppTheme.paleta(context).superficie,
                      width: AppTheme.grosorAnilloAvatar,
                    ),
                  ),
                  onPressed: modelo.ocupado ? null : onCamara,
                  icon: const Icon(Icons.photo_camera),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({
    super.key,
    required this.texto,
    required this.icono,
    required this.estilo,
    required this.centrado,
  });

  final String texto;
  final IconData icono;
  final TextStyle estilo;
  final bool centrado;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppTheme.espacioSm),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: centrado
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        Icon(icono, size: AppTheme.iconoTamanoLugar, color: estilo.color),
        const SizedBox(width: AppTheme.espacioXs),
        Flexible(child: Text(texto, style: estilo)),
      ],
    ),
  );
}

class _Girando extends StatelessWidget {
  const _Girando();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: AppTheme.iconoTamanoCamaraAvatar,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}
