# Mundo E2E (tests Playwright)

Datos propios de los tests E2E de `Frontend/e2e-playwright/` (briefs PW1 §5 y PW2 §5).
Son **datos de prueba**: no se mezclan con los datos demo de `V2__seeds_demo.sql`, que
quedan para demostración manual y no tienen credenciales (`auth_id` vacío).

Las contraseñas **no** están en este documento: viven solo en el `.env` local de
`Frontend/e2e-playwright/` (no versionado).

## Cómo se provisiona

Una vez por entorno, con el backend corriendo, desde `Frontend/e2e-playwright/`:

```bash
npm run provisionar
```

El script (`scripts/provisionar-mundo-e2e.mts`) es **idempotente**:

1. Crea o actualiza las 3 cuentas en Supabase Auth (Admin API, email confirmado). Si el
   `.env` no tiene contraseña para un rol, genera una fuerte y la guarda en el `.env`.
2. Crea o corrige las filas de dominio en una sola transacción, con actor de sistema
   `PROVISION_E2E`, porque la auditoría de V5 rechaza escrituras sin actor.
3. Da de alta por API, con la funcionaria E2E, el turno VIERNES 09:00–12:00, para que el
   backend calcule la capacidad y valide los solapamientos (RN-03).

Toma `SUPABASE_URL`, `SUPABASE_SECRET_KEY`, `DB_URL`, `DB_USER` y `DB_PASSWORD` del `.env`
del E2E o, si faltan, del `.env` del backend. **Nunca correrlo contra producción.**

## Cuentas

| Rol | Nombre completo | Correo | CI |
|---|---|---|---|
| PACIENTE | Pablo E2E Paciente | `e2e-paciente@medisync.uy` | 90000001 |
| FUNCIONARIO | Fernanda E2E Funcionaria | `e2e-funcionario@medisync.uy` | 90000002 |
| MEDICO | Marcelo E2E Medico | `e2e-medico@medisync.uy` | 90000003 |

- Las tres tienen `activo = true` y `dos_pasos_activo = false`. Con el dos pasos activo,
  el login del arrange devolvería 202 y el harness fallaría con un aviso.
- El paciente tiene `registrado = true` y `notificaciones_email = false`, porque el dominio
  de las cuentas E2E no recibe correos.
- El médico tiene asignada la especialidad E2E.

## Datos maestros

- Especialidad **«E2E Medicina General»**, con `requiere_pase = false`. El prefijo la
  distingue de «Medicina General» demo.
- Consultorio E2E: piso **9**, número **901**, ubicación «Mundo E2E».
- Turno semanal **VIERNES 09:00–12:00** del médico E2E, en esa especialidad y consultorio
  (6 números). Lo usan PW1 T1 y PW2 T2.

Los tests nunca usan IDs fijos. Leen los IDs por API:

- el `usuarioId` del médico, con su login;
- la especialidad y el consultorio, con `GET /turnos/formulario-alta`;
- los turnos, con `GET /turnos/todos`, filtrando por **médico + día + hora de inicio**.

## Política del «turno del día» (PW2 §5.3)

La emisión de órdenes vale solo el mismo día de la reserva, y la consulta del médico lista
solo reservas **emitidas de hoy**. Por eso existe un turno E2E del **día corriente**:

- **Franja:** 14:00–20:30 (13 números). Comparte médico y consultorio con el turno VIERNES
  sin solaparse.
- **Creación:** la crea PW2 T1 **por UI**, porque ese es el CU 3.4.1 bajo test. Si ya
  existe, T1 solo verifica el listado (si quedó suspendido, lo habilita por API).
- **Acumulación:** con los días se juntan hasta 7 turnos «del día», uno por día de la
  semana. Son estado del mundo E2E y se reconocen por el nombre del médico. La base E2E es
  desechable por diseño. Como son del mismo médico y especialidad que el turno VIERNES,
  T2 no exige que la tarjeta del médico desaparezca del catálogo: exige que el próximo
  viernes no ofrezca ninguno de los horarios del turno VIERNES.

## Cuándo corre cada spec (cualquier día, cualquier hora)

Ningún spec depende del día de la semana. Lo que impone el reloj:

- **Medianoche:** cada spec fija «hoy» al arrancar. Si no llega a terminar antes de las
  00:00, espera a que pase (como mucho unos minutos) en vez de cruzarla a mitad de camino.
- **T3 reserva para hoy** la primera hora libre a ≥ 25 min de ahora (RN-06: la reserva y la
  emisión tienen que pasar antes de `hora − 15 min`). Usa el turno del día si tiene una hora
  a tiempo y el paciente no reservó en él hoy. Si no, usa un **turno de corrida** (ver abajo).
- **T3 se puede repetir el mismo día**, porque cada corrida usa un turno en el que el
  paciente todavía no tiene reserva hoy (el backend admite una sola por paciente, turno y
  fecha).
- **Entre las 22:35 y las 00:00** no hay ninguna hora de hoy que llegue a emitirse: los
  turnos van en punto o y media y terminan a más tardar 23:30, así que el último número del
  día es a las 23:00. T3 espera solo hasta las 00:00:30 y sigue.
- `E2E_MARGEN_RESERVA_MINUTOS` cambia el margen de 25 min (mínimo 20).

### Turnos de corrida

Son turnos de **30 min (un número)** del médico E2E, en la especialidad y el consultorio E2E.
T3 los ubica en la primera media hora libre de hoy, fuera del turno VIERNES y de la franja
del turno del día (que queda reservada para T1 aunque todavía no exista).

- **Reciclaje:** el backend no deja superponer turnos del mismo médico o consultorio en
  ningún estado (también cuentan los suspendidos), ni borrar turnos. Por eso T3 no crea uno
  nuevo por corrida: toma uno suspendido en el que el paciente no reservó hoy y lo habilita
  con cambios de día y franja (RF-22). Solo crea uno si todos se usaron hoy.
- **Al terminar** (también si el test falla), T3 lo suspende de forma permanente: queda
  fuera del catálogo del paciente y listo para reciclar.
- **Cantidad:** tantos como corridas de T3 haya habido en un mismo día, como máximo.

## Datos residuales

| Spec | Qué queda en la base | Estado |
|---|---|---|
| PW2 T1 | Turno del día | `HABILITADO` (se reutiliza) |
| PW2 T2 | Una reserva cancelada en el turno VIERNES | `CANCELADO` (el teardown la cancela). Si una corrida se corta antes, la próxima la cancela en la limpieza inicial |
| PW2 T3 | Reserva de hoy, consulta y pase a Cardiología | `EMITIDO` / consulta / pase `HABILITADO`. No hay DELETE de consultas ni pases. Mientras el pase siga vigente, cada corrida lo **renueva**: el backend conserva el mismo id y actualiza el vencimiento y la consulta (`OtorgadorDePases`). No se acumulan pases |
| PW2 T3 | Turno de corrida | `SUSPENDIDO_PERMANENTE` (se recicla en la próxima corrida) |

Los textos libres que persisten (los 4 campos de la consulta) llevan el sello `runId` de
la corrida. Cada spec imprime en el log los IDs que dejó (`[E2E runId …]`).
