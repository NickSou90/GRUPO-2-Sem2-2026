# Convenciones del frontend

Reglas que sigue el código actual de `Frontend/medisync/`. Aplican a cualquier
pantalla nueva o modificada.

## 1. Nada de datos inventados ni hardcodeados en las vistas

- Los datos del usuario, del paciente, de turnos y de catálogos salen de la
  sesión o de los repositorios, nunca de literales en la vista.
- Si un dato no llega del backend, se muestra un fallback explícito
  («Sin dato», `Especialidad #<id>`, etc.). No se inventa: por ejemplo, no
  se muestra «00:00 h» cuando el backend manda solo la fecha.
- Los datos de demostración viven en los repositorios mock, no en las vistas.
- Los textos de una pantalla se agrupan en su clase `Textos…` cuando la
  pantalla la tiene.

## 2. Estilos solo desde `AppTheme`

- Colores, radios, sombras, espaciados, anchos y tipografías se toman de
  [`lib/ui/estilos/app_theme.dart`](lib/ui/estilos/app_theme.dart) o de
  `Theme.of(context)`.
- No usar `Color(0x…)` en las vistas. Si falta un estilo, se agrega primero a
  `AppTheme` como constante pública y después se usa.
- `Colors.transparent` está permitido.

## 3. Patrón de las vistas de alta del administrador

Las altas de especialidades, pacientes, consultorios y usuarios comparten
[`componentes_admin/alta_admin.dart`](lib/ui/administrador/componentes_admin/alta_admin.dart):

- Tarjeta blanca centrada de ancho máximo `AppTheme.anchoTarjetaModal`, con
  título y subtítulo propios.
- Selector de modalidad «Alta individual» / «Carga masiva».
- Etiquetas con asterisco de obligatorio (`AppTheme.peligro`) y campos
  opcionales marcados como tales.
- Botones «Limpiar» (secundario) y «Confirmar alta» (primario), y un enlace al
  listado correspondiente.
- Las modalidades se alternan con `IndexedStack` para no perder lo escrito al
  cambiar de pestaña.

## 4. Responsividad sin desbordes

- Ninguna pantalla puede producir `RenderFlex overflowed`, desde 320 px hasta
  1280 px o más.
- Por debajo de `AppTheme.anchoTarjetaCompacta` (420 px), los botones de acción
  se apilan en columna y el padding de la tarjeta baja a `AppTheme.espacioMd`.
- En filas con texto variable, usar `Expanded`, `Flexible`, `FittedBox` o
  `Wrap`.

## 5. Encabezados sin duplicar

`PaginaContenido` y `SeccionAdminView` reciben `mostrarEncabezado` (por
defecto `true`). Si la vista ya muestra su título dentro de la tarjeta, se pasa
`mostrarEncabezado: false`.

## 6. Verificación antes de abrir un PR

Desde `Frontend\medisync`:

```powershell
flutter analyze   # sin errores ni warnings
flutter test      # todos los tests en verde
```
