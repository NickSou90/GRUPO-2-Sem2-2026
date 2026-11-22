import 'package:flutter/material.dart';

import '../../../routing/ruta_app.dart';

enum SeccionAdmin {
  inicio(
    texto: 'Inicio',
    descripcion: 'Módulos y funciones disponibles para administración.',
    icono: Icons.home_outlined,
    ruta: RutaApp.administrador,
  ),
  altaConsultorios(
    texto: 'Alta de Consultorios',
    descripcion: 'Registre un consultorio indicando su número y el piso en el que se encuentra.',
    icono: Icons.meeting_room_outlined,
    ruta: RutaApp.adminAltaConsultorios,
  ),
  altaEspecialidades(
    texto: 'Alta de Especialidades Médicas',
    descripcion:
        'Incorpora nuevas especialidades de forma individual o masiva.',
    icono: Icons.add_box_outlined,
    ruta: RutaApp.adminAltaEspecialidades,
  ),
  altaPacientes(
    texto: 'Alta de Pacientes',
    descripcion: 'Incorpora pacientes al padrón para habilitar su registro.',
    icono: Icons.person_add_alt_outlined,
    ruta: RutaApp.adminAltaPacientes,
  ),
  altaUsuarios(
    texto: 'Alta de Usuarios',
    descripcion: 'Cree cuentas para administradores, funcionarios y médicos.',
    icono: Icons.group_outlined,
    ruta: RutaApp.adminAltaUsuarios,
  ),
  listadoEspecialidades(
    texto: 'Listado de Especialidades Médicas',
    descripcion:
        'Consulta las especialidades y modifica el requisito de pase previo.',
    icono: Icons.medical_information_outlined,
    ruta: RutaApp.adminListadoEspecialidades,
  ),
  listadoUsuarios(
    texto: 'Listado de Usuarios',
    descripcion: 'Consulta usuarios, combina filtros de género, nombre, cédula y tipo, y ordena los resultados.',
    icono: Icons.contacts_outlined,
    ruta: RutaApp.adminListadoUsuarios,
  ),
  listadoConsultorios(
    texto: 'Listado de Consultorios',
    descripcion: 'Consulte los consultorios por piso, ID y número, y ordene los resultados.',
    icono: Icons.meeting_room_outlined,
    ruta: RutaApp.adminListadoConsultorios,
  ),
  estadisticas(
    texto: 'Estadísticas',
    descripcion:
        'Consulta las cantidades de reservas por mes para un mes o período.',
    icono: Icons.bar_chart_outlined,
    ruta: RutaApp.adminEstadisticas,
  ),
  auditoria(
    texto: 'Registro de Auditoría',
    descripcion:
        'Consulte las acciones de los usuarios y filtre por fecha, usuario y tipo de usuario.',
    icono: Icons.history_outlined,
    ruta: RutaApp.adminAuditoria,
  ),
  novedades(
    texto: 'Ver novedades',
    descripcion: 'Consulte los avisos y novedades de la institución.',
    icono: Icons.campaign_outlined,
    ruta: RutaApp.adminNovedades,
  ),
  perfil(
    texto: 'Mi perfil',
    descripcion: 'Información personal disponible.',
    icono: Icons.person_outline,
    ruta: RutaApp.adminPerfil,
  );

  const SeccionAdmin({
    required this.texto,
    required this.descripcion,
    required this.icono,
    required this.ruta,
  });

  final String texto;
  final String descripcion;
  final IconData icono;
  final RutaApp ruta;
}
