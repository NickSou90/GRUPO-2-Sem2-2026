import 'package:flutter/material.dart';

import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';

class InicioFuncionarioView extends StatelessWidget {
  const InicioFuncionarioView({super.key});

  @override
  Widget build(BuildContext context) => const PaginaContenido(
    titulo: 'Inicio de funcionario',
    child: Tarjeta(
      child: Text(
        'Seleccioná una opción de la barra de navegación para continuar.',
      ),
    ),
  );
}
