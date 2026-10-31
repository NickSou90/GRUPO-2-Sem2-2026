-- =============================================================================
-- MediSync · V3 · Ubicación del consultorio
-- El CU 3.4 (Alta de Consultorios) expone "ubicacion" en AltaConsultorioRequest
-- y ConsultorioDTO, y la entidad Consultorio la mapea desde el PR #11; la tabla
-- no la tenía y Hibernate (ddl-auto=validate) no dejaba arrancar la aplicación.
-- La columna no está en el Documento de Modelo de Datos §3.2: ver D-023 en
-- deudas.md. Opcional, máximo 100 caracteres (mismo límite que valida
-- CatalogoService.darAltaConsultorio).
-- =============================================================================

alter table public.consultorio
    add column ubicacion varchar(100);
