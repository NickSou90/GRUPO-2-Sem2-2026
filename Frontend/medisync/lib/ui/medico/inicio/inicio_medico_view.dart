import 'package:flutter/material.dart';

import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';

class InicioMedicoView extends StatelessWidget {
  const InicioMedicoView({super.key});

  @override
  Widget build(BuildContext context) => const PaginaContenido(
    titulo: 'Inicio de médico',
    child: Tarjeta(
      child: Text(
        'Seleccioná una opción de la barra de navegación para continuar.',
      ),
    ),
  );
}
