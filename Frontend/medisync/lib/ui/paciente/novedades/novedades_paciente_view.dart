import 'package:flutter/material.dart';

import '../../compartidas/novedades/grilla_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../componentes/pagina_contenido.dart';
import '../../../l10n/idioma_app.dart';

/// «Novedades» del paciente en WEB (sección de la barra superior): la
/// cartelera institucional en tarjetas (portada, fecha, resumen y «Leer
/// más» con la novedad completa), la misma plantilla de la página de
/// inicio pública. Antes estaba en el inicio del paciente.
///
/// Recarga la cartelera al entrar (el modelo es el compartido de la app).
class NovedadesPacienteView extends StatefulWidget {
  const NovedadesPacienteView({super.key, required this.modelo});

  final NovedadesViewModel modelo;

  static String get titulo => textosActuales.pacNovedadesTitulo;
  static String get descripcion => textosActuales.pacNovedadesSubtitulo;

  @override
  State<NovedadesPacienteView> createState() => _NovedadesPacienteViewState();
}

class _NovedadesPacienteViewState extends State<NovedadesPacienteView> {
  @override
  void initState() {
    super.initState();
    // Tras el primer frame: `cargar` notifica a otros oyentes del modelo
    // compartido y no puede hacerlo en plena construcción.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.modelo.cargar();
    });
  }

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: NovedadesPacienteView.titulo,
    descripcion: NovedadesPacienteView.descripcion,
    child: GrillaNovedades(modelo: widget.modelo),
  );
}
