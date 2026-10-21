/**
 * Manejo transversal de errores de la API REST de MediSync (día 0 —
 * soporte a los CU de los briefs P1–P4 del sprint 1).
 *
 * <p><b>Decisión D11 (informes 008/009):</b> el manejo de errores es una
 * pieza transversal y vive en su propio paquete {@code global/} — separado
 * de {@code controller/} — como un único
 * {@link com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler}
 * {@code @RestControllerAdvice} para toda la API.</p>
 *
 * <p><b>Forma de toda respuesta de error (RFC 7807, RNF-09):</b></p>
 * <ul>
 *   <li>{@code type}: {@code https://medisync.com/errors/<slug>} — el slug
 *   se deriva por un único mecanismo del nombre de la clase sin el sufijo
 *   {@code Exception}, en kebab-case (ej.: {@code CapacidadTurnoAgotadaException}
 *   → {@code capacidad-turno-agotada}), con un override puntual documentado:
 *   {@code AccessDeniedException} → {@code acceso-prohibido}, unificado con
 *   el {@code AccessDeniedHandler} de la cadena de seguridad (paquete
 *   {@code config/}) para que el 403 de rol insuficiente tenga un solo
 *   {@code type} venga de la cadena o de un controller/service; el catch-all
 *   500 usa el slug fijo {@code error-interno} (no expone el nombre de la
 *   clase real);</li>
 *   <li>{@code title}: fijo por familia HTTP;</li>
 *   <li>{@code detail}: el mensaje ORIGINAL de la excepción de negocio — el
 *   handler NO reescribe textos (excepciones deliberadas, documentadas: el
 *   catch-all 500 usa el texto genérico {@code "Error interno del servidor."}
 *   — nunca el mensaje real ni stack — y
 *   {@code HttpMessageNotReadableException} usa un texto fijo porque el
 *   mensaje default de Jackson no es útil para el consumidor);</li>
 *   <li>{@code instance}: el URI del request, con un único mecanismo para
 *   todos ({@code HttpServletRequest} inyectado en cada handler);</li>
 *   <li>logging: {@code warn} para 400–409 (negocio, con nombre de clase +
 *   mensaje; no son fallas del servidor), {@code error} para 500 y 502 (el
 *   stack de un 500 se loguea en el server log, jamás en el response); nada
 *   de logs INFO.</li>
 * </ul>
 *
 * <p><b>Decisiones de mapeo</b> (fuente: plan día 0 §2.2 + extensiones
 * propias del mismo criterio):</p>
 * <ul>
 *   <li><b>409</b> incluye, además de las familias del plan,
 *   {@code CuentaYaRegistradaException}, {@code ConsultaYaRealizadaException}
 *   y {@code PaseRequeridoException}: conflictos de negocio por estado ya
 *   existente (mismo criterio que las {@code *DuplicadaException});</li>
 *   <li><b>403</b> mapea, además de {@code CuentaNoActivadaException} y
 *   {@code CuentaDadaDeBajaException}, la
 *   {@code org.springframework.security.access.AccessDeniedException} de
 *   Spring Security (rol insuficiente): declarada específicamente para que
 *   el catch-all no se la trague (el mapping específico gana siempre al
 *   genérico);</li>
 *   <li><b>502</b> para {@code FallaServicioAuthException}: falló el
 *   proveedor externo (Supabase) — no es un error interno del servidor;</li>
 *   <li>las bases de subsistema ({@code AuthException},
 *   {@code UsuarioException}, {@code ReservaException},
 *   {@code TurnoException}, {@code HistoriaClinicaException},
 *   {@code CatalogoException}) NO se mapean directo: con las familias
 *   anteriores queda mapeada TODA clase concreta de {@code exception/};
 *   si aparece una nueva sin mapeo, cae al catch-all 500 con este mismo
 *   formato;</li>
 *   <li><b>framework</b>: {@code NoResourceFoundException} (ruta inexistente
 *   de Spring MVC) se mapea a 404 {@code "Recurso no encontrado"} para que
 *   el catch-all no la convierta en 500;
 *   {@code MethodArgumentNotValidException} (@Valid) produce el
 *   {@code detail} con el formato único {@code "El campo 'x': mensaje"} y
 *   las extensiones RFC 9525 {@code campo} (primer campo con error) y
 *   {@code errores} (lista {@code "campo: mensaje"}); el detalle del campo
 *   lo aporta el DTO dueño del campo (mensajes en español, RNF-09).</li>
 * </ul>
 *
 * <p>Las excepciones lanzadas DENTRO de un filtro de seguridad no pasan por
 * este advice (los filtros no son handlers): el filtro JWT del paquete
 * {@code config/} escribe sus propios 401 {@code ProblemDetail} — ver el
 * {@code package-info} de ese paquete.</p>
 */
package com.grupo2_sem2_2026.medisync.global;
