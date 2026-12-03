import 'package:flutter/material.dart';

import '../../componentes/pagina_contenido.dart';
import '../../compartidas/novedades/lista_novedades.dart';
import '../../compartidas/novedades/novedades_view_model.dart';
import '../../../l10n/idioma_app.dart';

class NovedadesMedicoView extends StatelessWidget {
  const NovedadesMedicoView({super.key, required this.modelo});
  final NovedadesViewModel modelo;

  @override
  Widget build(BuildContext context) => PaginaContenido(
    titulo: textosActuales.pacNovedadesTitulo,
    child: ListaNovedades(modelo: modelo),
  );
}
