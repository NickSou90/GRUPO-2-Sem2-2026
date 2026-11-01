/**
 * Configuración transversal de seguridad de la API REST de MediSync
 * (día 0 — soporte a los CU de los briefs P1–P4 del sprint 1).
 *
 * <p><b>Decisión D11 (informes 008/009):</b> las piezas transversales viven
 * en paquetes propios — {@code config/} para la infraestructura de seguridad
 * y {@code global/} para el manejo de errores — separadas de
 * {@code controller/}, que queda solo para los módulos de los CU.</p>
 *
 * <p>Decisiones de diseño de este paquete:</p>
 * <ul>
 *   <li><b>CSRF disabled:</b> la API es REST stateless — el token viaja en el
 *   header {@code Authorization: Bearer} de cada request
 *   ({@code SessionCreationPolicy.STATELESS}); no hay sesión de servidor ni
 *   cookies de sesión, por lo que el vector de CSRF no aplica.</li>
 *   <li><b>CORS:</b> en desarrollo se permite {@code http://localhost:3000};
 *   en producción la lista de orígenes se toma de la variable de entorno
 *   {@code MEDISYNC_CORS_ORIGINS} (separada por comas). Métodos permitidos
 *   GET/POST/PUT/PATCH/DELETE/OPTIONS, headers {@code *} (incluye
 *   Authorization) y sin credenciales.</li>
 *   <li><b>Prefijo de la API:</b> constante centralizada
 *   {@link com.grupo2_sem2_2026.medisync.config.WebSecurityConfig#API_PREFIX}
 *   (deuda: P2 decide el día 1 si pasa a {@code /api/v1}; el cambio se hace
 *   en un solo lugar).</li>
 *   <li><b>Roles por ruta:</b> tomados del contrato (informe 006, 8/10/2026)
 *   con overlay del plan del día 0; confirmación final pendiente de P2
 *   (deuda). La regla fina de pertenencia de cada dato (ej. PUT de su propio
 *   perfil) es del service, no de la cadena.</li>
 *   <li><b>Autenticación:</b> la hace el resource server de Spring Security
 *   dentro de la cadena, una sola vez por request: verifica el JWT de
 *   Supabase ({@code SupabaseJwtConfig}) y {@code SesionJwtAuthenticationConverter}
 *   arma la sesión con el perfil de la tabla {@code usuario}.</li>
 *   <li><b>Principal de la autenticación:</b> la cadena usa el
 *   {@link com.grupo2_sem2_2026.medisync.dto.SesionDTO} completo como
 *   principal (mínimo razonable: ya contiene el {@code usuarioId} y evita
 *   que los controllers re-decodifiquen el token para leer perfil o
 *   nombre).</li>
 *   <li><b>Serialización de los errores de la cadena (RFC 7807):</b> una
 *   única vía — {@code RespuestaErrorSeguridad.escribir}, usado por el
 *   {@code AuthenticationEntryPoint} de la config (401 sin token, con token
 *   vencido o inválido) y por el {@code AccessDeniedHandler} de la config
 *   (403 por rol insuficiente en la matriz de rutas). El helper usa
 *   un {@code ObjectMapper} estático de Jackson 3 (inmutable y thread-safe)
 *   construido con el {@code ProblemDetailJacksonMixin} de Spring: nunca se
 *   escribe el JSON "a mano" ni se triplica la serialización. La
 *   {@code AccessDeniedException} lanzada FUERA de la cadena (desde
 *   controllers/services) la cubre el {@code GlobalExceptionHandler}
 *   (paquete {@code global/}), con el mismo título por familia.</li>
 * </ul>
 */
package com.grupo2_sem2_2026.medisync.config;
