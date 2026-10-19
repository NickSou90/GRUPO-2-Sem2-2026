-- =============================================================================
-- MediSync · V2 · Datos mínimos de demostración
-- Sirven para probar los CU del sprint 1 contra datos reales.
-- Los ids no se fijan a mano: se obtienen con RETURNING o por claves naturales
-- (email, nombre, piso + número), así las secuencias identity quedan bien.
-- Ningún usuario tiene auth_id: las cuentas de Supabase Auth se crean con los
-- flujos de alta/registro (el paciente queda en el padrón, sin registrar).
-- El dominio institucional de los correos internos es provisorio (RN-07).
-- =============================================================================

-- Especialidades
insert into public.especialidad (nombre, descripcion, requiere_pase) values
    ('Medicina General', 'Especialidad de demostración sin pase previo', false),
    ('Cardiología',      'Especialidad de demostración con pase previo', true);

-- Consultorios
insert into public.consultorio (numero, piso) values
    (1, 1),
    (2, 1);

-- Usuarios: uno por perfil interno y un paciente del padrón
with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, telefono, tipo)
    values ('10000001', 'Ana', 'Demo Funcionario', 'funcionario.demo@medisync.uy', 'FEMENINO', '1990-03-15', '099000001', 'FUNCIONARIO')
    returning id
)
insert into public.funcionario (id) select id from nuevo;

with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, telefono, tipo)
    values ('10000002', 'Bruno', 'Demo Medico', 'medico.demo@medisync.uy', 'MASCULINO', '1982-07-02', '099000002', 'MEDICO')
    returning id
)
insert into public.medico (id) select id from nuevo;

with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, telefono, tipo)
    values ('10000003', 'Carla', 'Demo Administrador', 'admin.demo@medisync.uy', 'FEMENINO', '1985-11-20', '099000003', 'ADMINISTRADOR')
    returning id
)
insert into public.administrador (id) select id from nuevo;

with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, domicilio, telefono, tipo)
    values ('10000004', 'Diego', 'Demo Paciente', 'paciente.demo@example.com', 'MASCULINO', '1995-05-09', 'Av. Demo 1234', '099000004', 'PACIENTE')
    returning id
)
insert into public.paciente (id, registrado) select id, false from nuevo;

-- El médico tiene las dos especialidades
insert into public.medico_especialidad (id_medico, id_especialidad)
select u.id, e.id
from public.usuario u
cross join public.especialidad e
where u.email = 'medico.demo@medisync.uy';

-- Turnos semanales del médico, configurados por la funcionaria
insert into public.turno_semanal
    (dia, hora_inicio, hora_fin, cantidad_cupos, id_medico, id_especialidad, id_consultorio, id_funcionario)
select t.dia, t.hora_inicio, t.hora_fin, t.cupos, m.id, e.id, c.id, f.id
from (values
        ('LUNES',     time '09:00', time '12:00', 10, 'Medicina General', 1),
        ('MIERCOLES', time '14:00', time '17:00',  6, 'Cardiología',      2)
     ) as t (dia, hora_inicio, hora_fin, cupos, especialidad, numero_consultorio)
join public.especialidad e on e.nombre = t.especialidad
join public.consultorio  c on c.piso = 1 and c.numero = t.numero_consultorio
join public.usuario      m on m.email = 'medico.demo@medisync.uy'
join public.usuario      f on f.email = 'funcionario.demo@medisync.uy';
