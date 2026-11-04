# Módulos del funcionario

El inicio del funcionario presenta cada módulo en una tarjeta y permite abrirlo
desde la barra superior o desde el inicio. La navegación y las rutas se definen
en `componentes/navbar_funcionario.dart` y `routing/ruta_app.dart`.

## Habilitar turno

`habilitar_turno/` lista los turnos suspendidos temporalmente de los consultorios
disponibles para el funcionario. Se puede conservar o cambiar el día y la franja
semanal antes de habilitar. El repositorio consulta las páginas de turnos por
consultorio y envía la habilitación a `POST /api/turnos/{id}/habilitacion`.
El backend vuelve a validar los conflictos de médico y consultorio de RN-03; si
hay solapamiento, la interfaz conserva el turno y muestra el error recibido.

La vista está en `habilitar_turno/habilitar_turno_view.dart` y la lógica de
estado en `habilitar_turno/habilitar_turno_view_model.dart`.

## Turnos por consultorio

`turnos_consultorio/` permite filtrar los consultorios por nombre o ubicación y
piso antes de seleccionarlos, y filtrar los turnos por día semanal. Las tarjetas
de resultados muestran la especialidad, el nombre del consultorio y el nombre
completo del médico. El repositorio consulta todas las páginas del listado existente en
`GET /api/turnos?consultorioId=...`; el filtro por día se aplica sobre el
conjunto recibido porque el endpoint no expone ese parámetro. Se muestran los
turnos en todos sus estados.
