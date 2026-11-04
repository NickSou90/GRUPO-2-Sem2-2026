# Contexto y Directivas del Proyecto MediSync

> Consulta el documento maestro completo en [AGENTS.md](file:///c:/Users/Usuario/Documents/GitHub/GRUPO-2-Sem2-2026/AGENTS.md).

## Resumen de Directivas Clave:

1. **NO hardcodear el usuario «Carlos Gómez»:** En las maquetas HTML aparece «Carlos Gómez» como dato de muestra en la barra de navegación; en la aplicación en Flutter no debe hardcodearse ningún nombre ficticio, la información debe ser dinámica.
2. **Uso y expansión de `AppTheme`:** Todos los estilos, colores, sombras, radios y tipografías deben provenir de `lib/ui/estilos/app_theme.dart`. Si se requiere un nuevo estilo, debe agregarse allí para reutilizarse en otros módulos.
3. **Fidelidad al prototipo visual:** Tarjetas blancas centradas (580px máx), selector de modalidad (Alta Individual / Carga Masiva), switch explicativo, botones `Limpiar` y `Confirmar Alta`, y enlace inferior de navegación al listado.
4. **Responsividad (320px a 1280px+):** Sin desbordamientos de RenderFlex en pantallas móviles o de escritorio.
5. **Verificación continua:** Siempre verificar con `flutter analyze` (0 errores) y `flutter test` (100% aprobado).
