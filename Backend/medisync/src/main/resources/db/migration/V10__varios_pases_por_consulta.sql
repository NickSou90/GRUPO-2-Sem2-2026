-- =============================================================================
-- Una consulta puede originar varios pases (CU 5.1 / CU 5.2): en la misma
-- consulta el médico puede renovar el pase de su especialidad y derivar a otras.
-- V1 declaró pase.id_consulta como unique (un pase por consulta); se quita esa
-- restricción y queda un índice común para buscar los pases de una consulta.
-- =============================================================================

do $$
declare
    restriccion record;
begin
    for restriccion in
        select con.conname
        from pg_constraint con
        join pg_attribute att on att.attrelid = con.conrelid and att.attnum = any (con.conkey)
        where con.conrelid = 'public.pase'::regclass
          and con.contype = 'u'
          and array_length(con.conkey, 1) = 1
          and att.attname = 'id_consulta'
    loop
        execute format('alter table public.pase drop constraint %I', restriccion.conname);
    end loop;
end
$$;

create index if not exists pase_consulta_idx on public.pase (id_consulta);
