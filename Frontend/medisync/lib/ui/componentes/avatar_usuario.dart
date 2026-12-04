import 'package:flutter/material.dart';

import '../../data/repositories/foto_perfil_repo.dart';
import '../../data/repositories/foto_perfil_repo_http.dart';
import '../../data/services/api_client.dart';
import '../../data/services/sesion_actual.dart';
import '../estilos/app_theme.dart';
import '../../l10n/idioma_app.dart';

/// Iniciales de un nombre («Ana María Prueba» → «AP»): primera letra del
/// primer y del último término. Vacío si no hay nombre.
String inicialesDe(String nombre) {
  final partes = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((parte) => parte.isNotEmpty)
      .toList();
  if (partes.isEmpty) return '';
  final primera = partes.first[0];
  final ultima = partes.length > 1 ? partes.last[0] : '';
  return (primera + ultima).toUpperCase();
}

/// Avatar circular del usuario de la sesión para las barras de navegación.
///
/// Muestra la foto de perfil si la tiene; si no, sus iniciales (y, sin
/// sesión, un ícono de persona). La foto se guarda en [SesionActual]: la
/// primera barra que se monta la consulta y las demás reusan el valor, y
/// «Mi perfil» la actualiza al subirla o eliminarla.
class AvatarUsuario extends StatefulWidget {
  const AvatarUsuario({
    super.key,
    required this.sesion,
    this.radio = AppTheme.radioAvatarBarra,
    this.repositorio,
  });

  final SesionActual? sesion;
  final double radio;

  /// Para tests; si no, se usa el repo HTTP con el JWT de [sesion].
  final FotoPerfilRepo? repositorio;

  @override
  State<AvatarUsuario> createState() => _AvatarUsuarioState();
}

class _AvatarUsuarioState extends State<AvatarUsuario> {
  @override
  void initState() {
    super.initState();
    _cargarSiFalta();
  }

  @override
  void didUpdateWidget(AvatarUsuario anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(anterior.sesion, widget.sesion)) _cargarSiFalta();
  }

  void _cargarSiFalta() {
    final sesion = widget.sesion;
    if (sesion == null || sesion.sesion == null) return;
    if (sesion.fotoPerfilConocida) return;
    final repositorio =
        widget.repositorio ??
        FotoPerfilRepoHttp(
          api: ApiClient(tokenProvider: TokenProviderSesion(sesion)),
        );
    sesion.cargarFotoPerfilSiFalta(repositorio.obtenerUrl);
  }

  @override
  Widget build(BuildContext context) {
    final sesion = widget.sesion;
    if (sesion == null) return _avatar(url: null, nombre: '');
    return ListenableBuilder(
      listenable: sesion,
      builder: (context, _) => _avatar(
        url: sesion.urlFotoPerfil,
        nombre: sesion.sesion?.nombreCompleto ?? '',
      ),
    );
  }

  Widget _avatar({required String? url, required String nombre}) =>
      AvatarPersona(
        url: url,
        nombre: nombre,
        radio: widget.radio,
        claveContenedor: const Key('avatar-usuario'),
        claveImagen: const Key('imagen-avatar-usuario'),
      );
}

/// Avatar circular de cualquier persona de un listado (paciente, médico,
/// usuario): su foto de perfil si [url] no es nula; si no (o si la imagen no
/// carga), sus iniciales; sin nombre, un ícono de persona.
///
/// Las URLs que manda el backend son firmadas y duran pocos minutos: alcanzan
/// para mostrar el listado recién pedido (la imagen queda en caché).
class AvatarPersona extends StatelessWidget {
  const AvatarPersona({
    super.key,
    required this.url,
    required this.nombre,
    this.radio = AppTheme.radioAvatarBarra,
    this.claveContenedor = const Key('avatar-persona'),
    this.claveImagen = const Key('imagen-avatar-persona'),
  });

  final String? url;
  final String nombre;
  final double radio;
  final Key claveContenedor;
  final Key claveImagen;

  @override
  Widget build(BuildContext context) {
    final iniciales = inicialesDe(nombre);
    final sinFoto = Center(
      child: iniciales.isEmpty
          ? Icon(Icons.person_outline, size: radio, color: AppTheme.paleta(context).primario)
          : Text(
              iniciales,
              style: AppTheme.textoInicialesBarra.copyWith(
                fontSize: radio * 0.8,
              ),
            ),
    );
    final url = this.url;
    return Semantics(
      label: url == null
          ? (nombre.trim().isEmpty ? context.textos.fotoSinFoto : nombre)
          : nombre.trim().isEmpty
          ? context.textos.fotoDePerfil
          : context.textos.avatarFotoDe(nombre),
      image: true,
      child: ExcludeSemantics(
        child: ClipOval(
          child: Container(
            key: claveContenedor,
            width: radio * 2,
            height: radio * 2,
            color: AppTheme.paleta(context).primarioSuave,
            child: url == null
                ? sinFoto
                : Image.network(
                    url,
                    key: claveImagen,
                    fit: BoxFit.cover,
                    width: radio * 2,
                    height: radio * 2,
                    errorBuilder: (_, _, _) => sinFoto,
                  ),
          ),
        ),
      ),
    );
  }
}
