-- =============================================================================
-- MediSync · V18 · La auditoría deja de copiar enfermedades y alergias
--
-- V14 instaló trg_auditoria en antecedente_paciente sin omitir columnas, así que
-- public.auditoria guardaba el nombre de cada enfermedad o alergia (dato de salud,
-- sensible según la Ley 18.331 art. 18) y el administrador lo veía desde
-- GET /api/auditoria aunque no atiende al paciente (Ley 18.335 art. 18).
--
-- Mismo criterio que consulta en V5: queda quién agregó o quitó un antecedente,
-- de qué tipo (ENFERMEDAD / ALERGIA), a qué paciente y cuándo, pero no cuál.
-- Ver docs/cumplimiento-normativo.md, punto 7.
-- =============================================================================

drop trigger trg_auditoria on public.antecedente_paciente;

create trigger trg_auditoria
    after insert or update or delete on public.antecedente_paciente
    for each row execute function public.auditar_cambio('nombre');

-- Registros ya guardados: se quita el nombre. public.auditoria no tiene trigger
-- (V5), así que este UPDATE no necesita actor ni genera registros nuevos.
update public.auditoria
   set datos_anteriores = datos_anteriores - 'nombre',
       datos_nuevos     = datos_nuevos - 'nombre'
 where esquema = 'public'
   and tabla = 'antecedente_paciente'
   and (datos_anteriores ? 'nombre' or datos_nuevos ? 'nombre');
