# Directivas para Agentes de IA - MediSync

Este documento contiene las directivas, lineamientos de diseño, convenciones arquitectónicas y reglas de negocio para cualquier agente de IA o desarrollador que continúe el trabajo en este repositorio.

---

## 1. Reglas Críticas y Directivas Principales

1. **NO hardcodear datos de prueba o usuario de los mockups:**
   - En las capturas o archivos HTML de referencia aparecen nombres de ejemplo (por ejemplo, «Carlos Gómez» en la barra de navegación o datos de ejemplo en tablas).
   - **NUNCA** hardcodear «Carlos Gómez» ni otros nombres ficticios. La información del usuario debe provenir dinámicamente de la sesión/navbar (`NavbarAdmin`, `AdminShell`, o el proveedor de autenticación correspondiente).

2. **Uso estricto de `AppTheme`:**
   - **TODOS** los estilos, colores, radios, sombras, espaciados y tipografías deben tomarse de `AppTheme` (`Frontend/medisync/lib/ui/estilos/app_theme.dart`).
   - **Prohibido usar colores o estilos hardcodeados** (evitar `Color(0xFF...)` directos en las vistas).
   - **Si un estilo necesario no existe en `AppTheme`:** se debe **añadir primero a `AppTheme`** como constante estática pública para que pueda ser reutilizado en otras vistas y módulos del sistema.

3. **Fidelidad a los Mockups HTML:**
   - La referencia visual se basa en los prototipos HTML institucionales de MediSync.
   - Las vistas de alta (Especialidades, Pacientes, Consultorios, Usuarios) siguen un patrón común:
     - Tarjeta blanca centrada (`AppTheme.superficie`, `AppTheme.radioTarjeta`, `AppTheme.sombraTarjeta`, ancho máximo `AppTheme.anchoTarjetaModal` = 580px).
     - Título centrado (`AppTheme.tituloTarjetaModal`) y subtítulo explicativo (`AppTheme.subtituloTarjetaModal`).
     - Selector de modalidad tipo *segmented pill* (`Alta Individual` / `Carga Masiva`).
     - Formulario con etiquetas claras, asteriscos de obligatoriedad (`AppTheme.peligro`), placeholders descriptivos y campos opcionales etiquetados.
     - Contenedores destacados para configuraciones especiales o switches (ej. `¿Requiere pase previo?` usando `AppTheme.fondoCaja` y `AppTheme.borde`).
     - Botones de acción inferiores: `Limpiar` (secundario con `AppTheme.bordeBotonSecundario`) y `Confirmar Alta` (primario azul con icono check).
     - Enlace inferior centrado para navegar al listado correspondiente (`Ver listado de...`).

4. **Preservación de Estado en Formularios:**
   - Cuando una vista ofrece modalidades alternables (como Individual vs. Carga Masiva), se debe utilizar `IndexedStack` (o controladores en el estado) para que el texto ingresado no se pierda al alternar entre pestañas.

5. **Responsividad Total (Sin RenderFlex Overflows):**
   - La aplicación debe funcionar sin ningún desbordamiento de píxeles (`RenderFlex overflowed...`) en todas las resoluciones soportadas: desde pantallas móviles angostas (320px) hasta monitores de escritorio (1280px+).
   - En pantallas pequeñas (`constraints.maxWidth < 420`), los botones de acción deben apilarse verticalmente en columna y los paddings de tarjeta deben reducirse a `AppTheme.espacioMd`.
   - Usar `FittedBox`, `Expanded` o `Flexible` en filas de texto o pestañas para garantizar que nunca desborden.

6. **Encabezados Limpios:**
   - `PaginaContenido` y `SeccionAdminView` tienen el parámetro booleano opcional `mostrarEncabezado` (por defecto `true`).
   - Cuando una vista ya implemente su propio título/subtítulo dentro de su tarjeta modal, se debe pasar `mostrarEncabezado: false` para evitar duplicar títulos en la parte superior exterior de la tarjeta.

---

## 2. Estructura y Arquitectura del Proyecto

- **Ruta del Frontend:** `Frontend/medisync/`
- **Punto de entrada:** `Frontend/medisync/lib/main.dart` -> `app.dart`
- **Rutas y Navegación:**
  - `lib/routing/`: Enrutamiento con `go_router`.
  - `lib/routing/rutas_admin.dart`: Rutas del rol Administrador conectadas mediante `AdminShell`.
  - `lib/ui/administrador/navegacion/admin_shell.dart`: Provee la `NavbarAdmin` compartida y el `Scaffold` base.
- **Vistas Administrativas:** `lib/ui/administrador/`
  - `alta_especialidades/alta_especialidades_view.dart`: Vista de Alta de Especialidades Médicas (modelo de referencia).
  - `alta_consultorios/`, `alta_pacientes/`, `alta_usuarios/`: Demás vistas de alta pendientes de actualizar al nuevo diseño.
  - `listado_especialidades/`, `listado_usuarios/`, `listado_consultorios/`: Listados y filtros.
  - `componentes_admin/`: Componentes reutilizables (`navbar_admin.dart`, `seccion_admin_view.dart`, `selector_csv.dart`).
- **Estilos globales:**
  - `lib/ui/estilos/app_theme.dart`: Design system completo de MediSync.

---

## 3. Catálogo de Tokens en `AppTheme`

A continuación se resumen los tokens clave para crear o extender interfaces:

| Token / Constante | Valor / Propósito |
| :--- | :--- |
| `AppTheme.fondo` | `#F5F8FB` - Fondo general de las páginas |
| `AppTheme.superficie` | `#FFFFFF` - Fondo de tarjetas y campos |
| `AppTheme.borde` | `#DCE5EF` - Borde sutil estándar |
| `AppTheme.primario` | `#1764BE` - Azul primario de marca |
| `AppTheme.texto` | `#19314F` - Texto principal oscuro |
| `AppTheme.textoSecundario` | `#607797` - Texto secundario y subtítulos |
| `AppTheme.textoAtenuado` | `#94A3B8` - Placeholders y etiquetas "Opcional" |
| `AppTheme.peligro` | `#DC2626` - Asteriscos obligatorios y errores |
| `AppTheme.exito` | `#198754` - Indicadores de éxito |
| `AppTheme.fondoControl` | `#F1F5F9` - Contenedor del selector de modalidad |
| `AppTheme.fondoCaja` | `#F8FAFC` - Contenedor destacado para switches / dropzones |
| `AppTheme.bordeBotonSecundario` | `#CBD5E1` - Borde del botón Limpiar |
| `AppTheme.textoBotonSecundario` | `#334155` - Texto del botón Limpiar |
| `AppTheme.radioTarjeta` | `16.0` - Radio de curvatura de tarjeta modal |
| `AppTheme.radioCampo` | `8.0` - Radio de curvatura de inputs y botones |
| `AppTheme.radio` | `10.0` - Radio estándar para contenedores |
| `AppTheme.anchoTarjetaModal` | `580.0` - Ancho máximo de tarjeta de formulario |
| `AppTheme.sombraTarjeta` | Sombra suave institucional de tarjeta |
| `AppTheme.sombraPestanaActiva` | Sombra de la pestaña seleccionada |
| `AppTheme.tituloTarjetaModal` | `TextStyle(fontSize: 24, fontWeight: bold, color: texto)` |
| `AppTheme.subtituloTarjetaModal` | `TextStyle(fontSize: 14, color: textoSecundario)` |
| `AppTheme.etiquetaCampo` | `TextStyle(fontSize: 14, fontWeight: w600, color: texto)` |
| `AppTheme.etiquetaOpcional` | `TextStyle(fontSize: 12, color: textoAtenuado)` |
| `AppTheme.textoAyudaCampo` | `TextStyle(fontSize: 12, color: textoSecundario)` |
| `AppTheme.textoPestanaActiva` | `TextStyle(fontSize: 14, fontWeight: w600, color: primario)` |
| `AppTheme.textoPestanaInactiva` | `TextStyle(fontSize: 14, fontWeight: w500, color: textoSecundario)` |

---

## 4. Comandos de Verificación Obligatorios

Antes de finalizar cualquier tarea o entregar cambios, es **mandatorio** ejecutar y verificar que ambos comandos finalicen sin errores (código de salida 0):

```sh
cd Frontend/medisync

# 1. Análisis estático (debe reportar 0 errores, 0 warnings y 0 deprecaciones)
flutter analyze

# 2. Suite de pruebas completa (debe pasar el 100% de los tests)
flutter test
```
