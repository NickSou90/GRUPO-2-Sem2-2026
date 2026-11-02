-- =============================================================================
-- MediSync · datos de prueba integrales (BD de PRUEBAS, nunca producción)
-- Idempotente: borra y vuelve a crear solo lo marcado como QA
--   usuarios con email 'qa.%', especialidades 'QA %', consultorios con ubicacion 'QA %'.
-- Ejecutar: scripts/seed_pruebas.sh   (ver README en ese archivo)
-- Las cuentas de Supabase Auth para login se crean con scripts/seed_auth.sh
-- =============================================================================
begin;

-- ---------- limpieza de datos QA previos ----------
create temp table qa_usuarios on commit drop as select id from public.usuario where email like 'qa.%';
delete from public.notificacion where id_paciente in (select id from qa_usuarios);
update public.reserva_orden set id_pase = null
 where id_paciente in (select id from qa_usuarios)
    or id_turno in (select id from public.turno_semanal where id_medico in (select id from qa_usuarios));
delete from public.pase where id_paciente in (select id from qa_usuarios);
delete from public.consulta where id_reserva in (
    select id from public.reserva_orden
     where id_paciente in (select id from qa_usuarios)
        or id_turno in (select id from public.turno_semanal where id_medico in (select id from qa_usuarios)));
delete from public.reserva_orden
 where id_paciente in (select id from qa_usuarios)
    or id_turno in (select id from public.turno_semanal where id_medico in (select id from qa_usuarios));
delete from public.turno_semanal where id_medico in (select id from qa_usuarios);
delete from public.medico_especialidad where id_medico in (select id from qa_usuarios);
delete from public.anuncio where id_funcionario in (select id from qa_usuarios);
delete from public.usuario where id in (select id from qa_usuarios);
delete from public.especialidad where nombre like 'QA %';
delete from public.consultorio where ubicacion like 'QA %';

-- ---------- helpers ----------
create function pg_temp.mk_usuario(p_email text, p_ci text, p_nombre text, p_apellido text,
                                   p_genero text, p_tipo text, p_activo boolean default true,
                                   p_registrado boolean default true) returns bigint
language plpgsql as $$
declare v_id bigint;
begin
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, telefono, activo, tipo, domicilio)
    values (p_ci, p_nombre, p_apellido, p_email, p_genero, date '1980-01-01' + (p_ci::int % 9000), '099' || right(p_ci, 6),
            p_activo, p_tipo, 'Calle QA ' || right(p_ci, 3))
    returning id into v_id;
    if p_tipo = 'PACIENTE' then insert into public.paciente (id, registrado) values (v_id, p_registrado);
    elsif p_tipo = 'MEDICO' then insert into public.medico (id) values (v_id);
    elsif p_tipo = 'FUNCIONARIO' then insert into public.funcionario (id) values (v_id);
    else insert into public.administrador (id) values (v_id);
    end if;
    return v_id;
end $$;

create function pg_temp.uid(p_email text) returns bigint language sql as
$$ select id from public.usuario where email = p_email $$;
create function pg_temp.eid(p_nombre text) returns bigint language sql as
$$ select id from public.especialidad where nombre = p_nombre $$;
create function pg_temp.cid(p_numero int) returns bigint language sql as
$$ select id from public.consultorio where numero = p_numero and ubicacion like 'QA %' $$;

-- ---------- catálogo ----------
insert into public.especialidad (nombre, descripcion, requiere_pase) values
    ('QA Clínica Médica',   'Atención general de adultos',          false),
    ('QA Cardiología',      'Requiere pase de clínica médica',      true),
    ('QA Pediatría',        'Atención de niños y adolescentes',     false),
    ('QA Dermatología',     'Piel y anexos',                        false),
    ('QA Traumatología',    'Requiere pase',                        true),
    ('QA Neurología',       'Requiere pase',                        true);

insert into public.consultorio (numero, piso, ubicacion) values
    (201, 2, 'QA Ala norte'), (202, 2, 'QA Ala norte'), (203, 2, 'QA Ala sur'),
    (301, 3, 'QA Ala norte'), (302, 3, 'QA Ala sur'),  (303, 3, 'QA Ala sur'),
    (401, 4, 'QA Ala este'),  (402, 4, 'QA Ala este');

-- ---------- usuarios internos ----------
select pg_temp.mk_usuario('qa.admin@medisync.uy',      '90000001', 'Ada',     'QA Administradora', 'FEMENINO',  'ADMINISTRADOR');
select pg_temp.mk_usuario('qa.admin.baja@medisync.uy', '90000002', 'Abel',    'QA AdminBaja',      'MASCULINO', 'ADMINISTRADOR');
select pg_temp.mk_usuario('qa.func@medisync.uy',       '90000011', 'Fabiana', 'QA Funcionaria',    'FEMENINO',  'FUNCIONARIO');
select pg_temp.mk_usuario('qa.func.baja@medisync.uy',  '90000012', 'Federico','QA FuncBaja',       'MASCULINO', 'FUNCIONARIO');
select pg_temp.mk_usuario('qa.func.pend@medisync.uy',  '90000013', 'Flavia',  'QA FuncPendiente',  'OTRO',      'FUNCIONARIO', false);
select pg_temp.mk_usuario('qa.med1@medisync.uy',       '90000021', 'Mateo',   'QA Medico Uno',     'MASCULINO', 'MEDICO');
select pg_temp.mk_usuario('qa.med2@medisync.uy',       '90000022', 'Marta',   'QA Medico Dos',     'FEMENINO',  'MEDICO');
select pg_temp.mk_usuario('qa.med3@medisync.uy',       '90000023', 'Mario',   'QA Medico Tres',    'MASCULINO', 'MEDICO');
select pg_temp.mk_usuario('qa.med.baja@medisync.uy',   '90000024', 'Micaela', 'QA MedicoBaja',     'FEMENINO',  'MEDICO');

insert into public.medico_especialidad (id_medico, id_especialidad) values
    (pg_temp.uid('qa.med1@medisync.uy'), pg_temp.eid('QA Clínica Médica')),
    (pg_temp.uid('qa.med1@medisync.uy'), pg_temp.eid('QA Cardiología')),
    (pg_temp.uid('qa.med2@medisync.uy'), pg_temp.eid('QA Pediatría')),
    (pg_temp.uid('qa.med2@medisync.uy'), pg_temp.eid('QA Dermatología')),
    (pg_temp.uid('qa.med3@medisync.uy'), pg_temp.eid('QA Traumatología')),
    (pg_temp.uid('qa.med.baja@medisync.uy'), pg_temp.eid('QA Neurología'));

-- ---------- pacientes ----------
select pg_temp.mk_usuario('qa.pac01@example.com', '91000001', 'Paula',   'QA Paciente01', 'FEMENINO',  'PACIENTE');
select pg_temp.mk_usuario('qa.pac02@example.com', '91000002', 'Pablo',   'QA Paciente02', 'MASCULINO', 'PACIENTE');
select pg_temp.mk_usuario('qa.pac03@example.com', '91000003', 'Pilar',   'QA Paciente03', 'FEMENINO',  'PACIENTE');
select pg_temp.mk_usuario('qa.pac04@example.com', '91000004', 'Pedro',   'QA Paciente04', 'MASCULINO', 'PACIENTE');
select pg_temp.mk_usuario('qa.pac05@example.com', '91000005', 'Paz',     'QA Paciente05', 'OTRO',      'PACIENTE');
select pg_temp.mk_usuario('qa.pac06@example.com', '91000006', 'Pía',     'QA Paciente06', 'FEMENINO',  'PACIENTE');
select pg_temp.mk_usuario('qa.pac07@example.com', '91000007', 'Patricio','QA Paciente07', 'MASCULINO', 'PACIENTE');
select pg_temp.mk_usuario('qa.pac08@example.com', '91000008', 'Perla',   'QA Paciente08', 'FEMENINO',  'PACIENTE');
select pg_temp.mk_usuario('qa.pac.padron@example.com', '91000009', 'Pamela', 'QA PacientePadron', 'FEMENINO', 'PACIENTE', false, false);
select pg_temp.mk_usuario('qa.pac.baja@example.com',   '91000010', 'Bruno',  'QA PacienteBaja',  'MASCULINO', 'PACIENTE');
select pg_temp.mk_usuario('qa.pac.baja.auth@example.com', '91000011', 'Berta', 'QA PacienteBajaAuth', 'FEMENINO', 'PACIENTE');

-- ---------- turnos semanales (creados por qa.func) ----------
create function pg_temp.mk_turno(p_med text, p_esp text, p_cons int, p_dia text, p_ini time, p_fin time,
                                 p_cupos int, p_estado text, p_susp date default null) returns bigint
language sql as $$
    insert into public.turno_semanal (dia, hora_inicio, hora_fin, cantidad_cupos, estado, fecha_suspension,
                                      id_medico, id_especialidad, id_consultorio, id_funcionario)
    values (p_dia, p_ini, p_fin, p_cupos, p_estado, p_susp, pg_temp.uid(p_med), pg_temp.eid(p_esp),
            pg_temp.cid(p_cons), pg_temp.uid('qa.func@medisync.uy'))
    returning id $$;

select pg_temp.mk_turno('qa.med1@medisync.uy', 'QA Clínica Médica', 201, 'LUNES',     '09:00', '12:00', 10, 'HABILITADO');
select pg_temp.mk_turno('qa.med1@medisync.uy', 'QA Cardiología',    202, 'MIERCOLES', '14:00', '17:00',  6, 'HABILITADO');
select pg_temp.mk_turno('qa.med1@medisync.uy', 'QA Clínica Médica', 201, 'VIERNES',   '08:00', '11:00',  8, 'SUSPENDIDO_TEMPORAL', current_date + 14);
select pg_temp.mk_turno('qa.med2@medisync.uy', 'QA Pediatría',      301, 'MARTES',    '09:00', '12:00', 12, 'HABILITADO');
select pg_temp.mk_turno('qa.med2@medisync.uy', 'QA Dermatología',   301, 'JUEVES',    '09:00', '12:00',  5, 'SUSPENDIDO_PERMANENTE');
select pg_temp.mk_turno('qa.med2@medisync.uy', 'QA Pediatría',      202, 'MARTES',    '14:00', '17:00', 10, 'SUSPENDIDO_TEMPORAL', current_date + 7);
select pg_temp.mk_turno('qa.med3@medisync.uy', 'QA Traumatología',  401, 'LUNES',     '14:00', '18:00',  8, 'HABILITADO');
select pg_temp.mk_turno('qa.med3@medisync.uy', 'QA Traumatología',  402, 'JUEVES',    '14:00', '18:00',  8, 'SUSPENDIDO_PERMANENTE');
select pg_temp.mk_turno('qa.med.baja@medisync.uy', 'QA Neurología', 303, 'SABADO',    '09:00', '12:00',  6, 'HABILITADO');

-- ---------- reservas: todo el año en curso, varios estados ----------
-- fecha = primer día del mes con el día de la semana del turno; número de orden = 1..n por turno y fecha
create function pg_temp.fecha_turno(p_anio int, p_mes int, p_dia text) returns date language sql as $$
    select (make_date(p_anio, p_mes, 1)
            + (((array_position(array['LUNES','MARTES','MIERCOLES','JUEVES','VIERNES','SABADO','DOMINGO'], p_dia)
                 - extract(isodow from make_date(p_anio, p_mes, 1))::int + 7) % 7))::int) $$;

do $$
declare
    t record; m int; k int; v_anio int := extract(year from current_date)::int;
    v_fecha date; v_pac bigint; v_estado text; v_func bigint := pg_temp.uid('qa.func@medisync.uy');
    pacientes bigint[] := array(select id from public.usuario
        where email in ('qa.pac01@example.com','qa.pac02@example.com','qa.pac03@example.com','qa.pac04@example.com',
                        'qa.pac05@example.com','qa.pac06@example.com','qa.pac07@example.com','qa.pac08@example.com',
                        'qa.pac.baja@example.com') order by email);
    n int := 0;
begin
    for t in select ts.id, ts.dia, ts.hora_inicio, ts.cantidad_cupos
               from public.turno_semanal ts
              where ts.id_medico in (select id from public.usuario where email in
                    ('qa.med1@medisync.uy','qa.med2@medisync.uy','qa.med3@medisync.uy'))
                and ts.estado = 'HABILITADO' loop
        for m in 1..12 loop
            v_fecha := pg_temp.fecha_turno(v_anio, m, t.dia);
            -- 1 a 4 reservas por mes y turno (estacionalidad simple), estados variados
            for k in 1..(1 + (m + t.id::int) % 4) loop
                n := n + 1;
                v_pac := pacientes[1 + n % array_length(pacientes, 1)];
                v_estado := case when n % 7 = 0 then 'CANCELADO'
                                 when v_fecha < current_date and n % 2 = 0 then 'EMITIDO'
                                 else 'RESERVADO' end;
                insert into public.reserva_orden (fecha, hora, numero, estado, id_paciente, id_turno, id_funcionario)
                values (v_fecha, t.hora_inicio, k, v_estado, v_pac, t.id,
                        case when v_estado = 'EMITIDO' then v_func end);
            end loop;
        end loop;
    end loop;
end $$;

-- ---------- historia clínica de pac01 y pac.baja: consultas, pase y notificaciones ----------
do $$
declare
    p record; r_id bigint; c_id bigint; pase_id bigint;
begin
    for p in select id, email from public.usuario where email in ('qa.pac01@example.com', 'qa.pac.baja@example.com') loop
        -- dos reservas pasadas y emitidas -> consultas realizadas
        for r_id in select id from public.reserva_orden
                     where id_paciente = p.id and fecha < current_date and estado = 'EMITIDO' order by fecha limit 2 loop
            insert into public.consulta (motivo, diagnostico, tratamiento, instrucciones_seguimiento, id_reserva)
            values ('Control de rutina', 'Sin hallazgos', 'Reposo e hidratación', 'Volver en 30 días', r_id)
            returning id into c_id;
            insert into public.notificacion (mensaje, id_paciente, id_consulta)
            values ('Su consulta fue registrada en la historia clínica', p.id, c_id);
            pase_id := null;
        end loop;
        -- pase a Cardiología sobre la última consulta
        select co.id into c_id from public.consulta co
          join public.reserva_orden ro on ro.id = co.id_reserva where ro.id_paciente = p.id order by co.id desc limit 1;
        if c_id is not null then
            insert into public.pase (fecha_validez, estado, id_consulta, id_paciente, id_especialidad)
            values (current_date + 60, 'HABILITADO', c_id, p.id, pg_temp.eid('QA Cardiología'));
        end if;
        -- una notificación de reserva
        select id into r_id from public.reserva_orden where id_paciente = p.id and estado = 'RESERVADO' limit 1;
        if r_id is not null then
            insert into public.notificacion (mensaje, id_paciente, id_reserva)
            values ('Reserva confirmada', p.id, r_id);
        end if;
    end loop;
end $$;

-- un anuncio de la funcionaria
insert into public.anuncio (titulo, texto, id_funcionario)
values ('QA Anuncio de prueba', 'Anuncio generado por el seed de pruebas', pg_temp.uid('qa.func@medisync.uy'));

commit;

-- resumen
select 'usuarios QA' as dato, count(*) from public.usuario where email like 'qa.%'
union all select 'turnos QA', count(*) from public.turno_semanal t join public.usuario u on u.id = t.id_medico where u.email like 'qa.%'
union all select 'reservas QA', count(*) from public.reserva_orden r join public.usuario u on u.id = r.id_paciente where u.email like 'qa.%'
union all select 'consultas QA', count(*) from public.consulta c join public.reserva_orden r on r.id = c.id_reserva join public.usuario u on u.id = r.id_paciente where u.email like 'qa.%'
union all select 'pases QA', count(*) from public.pase p join public.usuario u on u.id = p.id_paciente where u.email like 'qa.%';
