# Mundo E2E — cuentas y datos de los tests Playwright (PW1 / PW2)

Los E2E de `Frontend/e2e-playwright/` corren contra un **backend de staging con BD E2E dedicada**. Esta página documenta qué hay que provisionar, una sola vez, para que corran. **No contiene contraseñas:** se cargan en el `.env` de cada máquina, que está ignorado por git.

> **Las cuentas demo de `V2__seeds_demo.sql` no se tocan.** Ana, Bruno, Carla y Diego «Demo» son estado de demostración manual: no tienen `auth_id` ni credenciales, y los E2E no los usan.

## 1. Cuentas en Supabase Auth

Se crean desde el dashboard de Supabase (Authentication → Add user) o con la Admin API, con `email_confirm: true`:

| Rol | Email | Variable de contraseña en `.env` |
|---|---|---|
| PACIENTE | `e2e-paciente@medisync.uy` | `E2E_PACIENTE_PASSWORD` |
| FUNCIONARIO | `e2e-funcionario@medisync.uy` | `E2E_FUNCIONARIO_PASSWORD` |
| MEDICO | `e2e-medico@medisync.uy` | `E2E_MEDICO_PASSWORD` |

Las contraseñas se comparten por un canal privado del grupo, nunca en el repo.

## 2. Filas de dominio

Los nombres son estables y llevan «E2E» para no confundirse con los datos demo. Los ids no se fijan a mano: se resuelven por claves naturales, igual que en V2.

| Dato | Valor |
|---|---|
| Paciente | **Pablo E2E Paciente**, CI `90000001`, `registrado = true` |
| Funcionaria | **Fernanda E2E Funcionaria**, CI `90000002` |
| Médico | **Marcelo E2E Medico**, CI `90000003`, con la especialidad E2E |
| Especialidad | **E2E Medicina General**, `requiere_pase = false` |
| Consultorio | piso `9`, número `901` |
| Turno semanal | **VIERNES 09:00–12:00**, del médico E2E en esa especialidad y consultorio |

En las tres cuentas, el dos-pasos queda **desactivado** (`dos_pasos_activo = false`, que es el valor por defecto). Si el login por API devuelve 202 (`requiereCodigo`), el harness corta la corrida y remite a esta página.

### SQL de provisión (plantilla)

Correr sobre la BD del staging E2E **después** de crear las cuentas de Auth. El script liga `auth_id` buscando por email en `auth.users`.

```sql
-- Especialidad y consultorio E2E
insert into public.especialidad (nombre, descripcion, requiere_pase)
values ('E2E Medicina General', 'Especialidad exclusiva de los tests E2E', false);

insert into public.consultorio (numero, piso, ubicacion) values (901, 9, 'E2E');

-- Usuarios E2E ligados a Supabase Auth
with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, telefono, tipo, auth_id)
    select '90000002', 'Fernanda', 'E2E Funcionaria', 'e2e-funcionario@medisync.uy', 'FEMENINO', '1990-01-01', '099900002', 'FUNCIONARIO', au.id
    from auth.users au where au.email = 'e2e-funcionario@medisync.uy'
    returning id
)
insert into public.funcionario (id) select id from nuevo;

with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, telefono, tipo, auth_id)
    select '90000003', 'Marcelo', 'E2E Medico', 'e2e-medico@medisync.uy', 'MASCULINO', '1980-01-01', '099900003', 'MEDICO', au.id
    from auth.users au where au.email = 'e2e-medico@medisync.uy'
    returning id
)
insert into public.medico (id) select id from nuevo;

with nuevo as (
    insert into public.usuario (ci, nombre, apellido, email, genero, fecha_nacimiento, domicilio, telefono, tipo, auth_id)
    select '90000001', 'Pablo', 'E2E Paciente', 'e2e-paciente@medisync.uy', 'MASCULINO', '1995-01-01', 'Calle E2E 1', '099900001', 'PACIENTE', au.id
    from auth.users au where au.email = 'e2e-paciente@medisync.uy'
    returning id
)
insert into public.paciente (id, registrado) select id, true from nuevo;

-- El médico E2E atiende la especialidad E2E
insert into public.medico_especialidad (id_medico, id_especialidad)
select u.id, e.id
from public.usuario u, public.especialidad e
where u.email = 'e2e-medico@medisync.uy' and e.nombre = 'E2E Medicina General';

-- Turno semanal E2E: VIERNES 09:00–12:00 (1 número cada 30 min = 6 cupos)
insert into public.turno_semanal
    (dia, hora_inicio, hora_fin, cantidad_cupos, id_medico, id_especialidad, id_consultorio, id_funcionario)
select 'VIERNES', time '09:00', time '12:00', 6, m.id, e.id, c.id, f.id
from public.usuario m, public.especialidad e, public.consultorio c, public.usuario f
where m.email = 'e2e-medico@medisync.uy'
  and e.nombre = 'E2E Medicina General'
  and c.piso = 9 and c.numero = 901
  and f.email = 'e2e-funcionario@medisync.uy';
```

> El script es una plantilla: revisá las columnas contra las migraciones vigentes (`Backend/medisync/src/main/resources/db/migration/`) antes de correrlo. También se puede crear el turno desde la UI del funcionario E2E (CU 4.1). En ese caso el backend calcula `capacidadMaxima` solo.

## 3. Cómo encuentran estos datos los tests

Los tests no tienen ningún id escrito a mano. En cada corrida, el arrange resuelve todo por API:

1. Login por API de los tres roles: `POST /api/auth/login` con el header `X-Canal: WEB`.
2. El `usuarioId` del médico E2E sale de `GET /api/auth/session` con su token.
3. El turno E2E se busca en `GET /api/turnos/todos?estado=HABILITADO&tamano=100`, con el token del FUNCIONARIO. Tiene que coincidir en `medicoId`, `diaSemana = VIERNES` y `horaInicio = 09:00`.
4. La agenda se pide con `GET /api/turnos/agenda?turnoIds=<id>&desde=<hoy>&hasta=<hoy+27>`. Se elige el último día y la última hora libres.

## 4. Verificación del M1

- El login por API de los tres roles devuelve **200**.
- `GET /turnos/todos` con el token del funcionario incluye el turno E2E.
- T1 corre en verde **dos veces seguidas**. Cada corrida cancela su reserva, y si una corrida se corta, la siguiente limpia lo que quedó.
