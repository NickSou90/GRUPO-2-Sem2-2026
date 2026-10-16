/**
 * Excepciones de dominio de MediSync (firmas.md, §1 a §11).
 *
 * <p><b>Estructura (día 0):</b> bases por subsistema — {@code AuthException},
 * {@code UsuarioException}, {@code ReservaException}, {@code TurnoException},
 * {@code HistoriaClinicaException}, {@code CatalogoException} — de las que
 * cuelgan las específicas de cada servicio; y compartidas que no se
 * re-parentan a ninguna base porque las lanzan varios subsistemas
 * ({@code DatosInvalidosException}, {@code AccesoNoAutorizadoException},
 * {@code ArchivoInvalidoException}, {@code TurnoInexistenteException},
 * {@code EspecialidadInexistenteException}, {@code PacienteInexistenteException},
 * {@code TokenInvalidoException}, {@code TokenExpiradoException}).</p>
 *
 * <p>Un {@code @ControllerAdvice} global las mapea a respuestas HTTP con
 * mensajes descriptivos (RNF-09).</p>
 */
package com.grupo2_sem2_2026.medisync.exception;
