import 'package:flutter/material.dart';

import '../../../domain/models/catalogos.dart';
import '../../componentes/pagina_contenido.dart';
import '../../componentes/tarjeta.dart';

class PerfilView extends StatelessWidget {
  const PerfilView({super.key, this.usuario});

  final Usuario? usuario;

  @override
  Widget build(BuildContext context) {
    final datos = usuario;
    return PaginaContenido(
      titulo: 'Mi perfil',
      child: Tarjeta(
        child: datos == null
            ? const Text('No hay información personal disponible.')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final campo in [
                    ('Nombre', datos.nombre),
                    ('Apellido', datos.apellido),
                    ('Cédula', datos.cedula),
                    ('Correo electrónico', datos.email),
                    if (datos.genero != null) ('Género', datos.genero!),
                    ('Tipo de usuario', datos.perfil.texto),
                  ])
                    ListTile(title: Text(campo.$1), subtitle: Text(campo.$2)),
                ],
              ),
      ),
    );
  }
}
