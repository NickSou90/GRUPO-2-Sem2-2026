import 'package:flutter/material.dart';

import '../../data/services/sesion_actual.dart';
import '../estilos/app_theme.dart';
import 'barra_navegacion.dart';
import '../../l10n/idioma_app.dart';

/// Nombre a mostrar en la barra: el de la sesión iniciada o, sin sesión
/// (tests, modo demo), el [porDefecto] del rol.
String nombreParaBarra(SesionActual? sesion, String porDefecto) {
  final nombre = sesion?.sesion?.nombreCompleto.trim() ?? '';
  return nombre.isEmpty ? porDefecto : nombre;
}

class AccionesUsuario extends StatelessWidget {
  const AccionesUsuario({
    super.key,
    required this.nombre,
    this.onVerPerfil,
    this.onCerrarSesion,
    this.avatar,
    this.compacta = false,
  });

  /// Nombre del usuario de la sesión (o el rol, sin sesión). Si es largo se
  /// recorta con «…» para no desbordar la barra.
  final String nombre;
  final VoidCallback? onVerPerfil;
  final VoidCallback? onCerrarSesion;

  /// Foto o iniciales del usuario (p. ej. `AvatarUsuario`), dentro del mismo
  /// botón que lleva a «Mi perfil».
  final Widget? avatar;

  /// La barra es angosta (menos de `AppTheme.anchoMovil`): la barra lo
  /// decide con su propio ancho, igual que la del administrador.
  final bool compacta;

  /// Ancho máximo del nombre: mismo criterio que la barra del administrador.
  double get _anchoMaximoNombre => compacta
      ? AppTheme.anchoMaximoNombreBarraAngosta
      : AppTheme.anchoMaximoNombreBarra;

  /// En barras angostas, con avatar, se muestra solo la foto: el nombre no
  /// entra junto al logo, el menú y «Cerrar sesión» (320px).
  bool get _soloAvatar => avatar != null && compacta;

  /// Ancho aproximado que ocupa en la barra: botón de perfil (con avatar)
  /// + cerrar sesión.
  double anchoEstimado(BuildContext context) {
    final anchoAvatar = avatar == null ? 0.0 : AppTheme.radioAvatarBarra * 2;
    if (_soloAvatar) {
      return anchoAvatar + AppTheme.espacioMd + kMinInteractiveDimension;
    }
    final anchoNombre = BarraNavegacion.anchoBoton(context, nombre);
    final maximo = _anchoMaximoNombre;
    return (anchoNombre < maximo ? anchoNombre : maximo) +
        (avatar == null ? 0 : anchoAvatar + AppTheme.espacioSm) +
        kMinInteractiveDimension;
  }

  @override
  Widget build(BuildContext context) {
    final texto = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: _anchoMaximoNombre),
      child: Text(
        nombre,
        key: const Key('nombre-usuario-barra'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: context.textos.cuentaVerMiPerfil,
          child: TextButton(
            key: const Key('boton-ver-perfil'),
            onPressed: onVerPerfil,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.paleta(context).primario,
              textStyle: AppTheme.estiloConPaleta(
                context,
                AppTheme.textoNavegacion,
              ),
            ),
            child: avatar == null
                ? texto
                : _soloAvatar
                ? avatar!
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      avatar!,
                      const SizedBox(width: AppTheme.espacioSm),
                      texto,
                    ],
                  ),
          ),
        ),
        IconButton(
          tooltip: context.textos.comunCerrarSesion,
          onPressed: onCerrarSesion,
          icon: const Icon(Icons.logout),
        ),
      ],
    );
  }
}
