/**
 * Provisión del mundo E2E (brief PW1 §5 + PW2 §5). Idempotente: se puede correr
 * las veces que haga falta; lo que ya existe se reutiliza o se corrige.
 *
 *   1. Cuentas de Supabase Auth de los 3 roles (email confirmado). Si en el .env
 *      no hay contraseña, se genera una fuerte y se guarda en el .env (no versionado).
 *   2. Filas de dominio: especialidad «E2E Medicina General» (sin pase), consultorio
 *      piso 9 nº 901 y los usuarios Pablo/Fernanda/Marcelo E2E ligados a su auth_id,
 *      con el dos-pasos apagado. La escritura va con actor de sistema (auditoría V5).
 *   3. Turno semanal VIERNES 09:00–12:00 del médico E2E, dado de alta POR API con la
 *      funcionaria E2E (así el backend calcula la capacidad y valida RN-03).
 *
 * Uso (desde Frontend/e2e-playwright, con el backend corriendo):
 *   npm run provisionar
 *
 * Lee SUPABASE_URL, SUPABASE_SECRET_KEY, DB_URL, DB_USER y DB_PASSWORD del .env de
 * esta carpeta o, si faltan, del .env del backend (../../Backend/medisync/.env).
 * NUNCA correrlo contra producción: crea datos de prueba.
 */
import { randomBytes } from 'node:crypto';
import { appendFileSync, existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import dotenv from 'dotenv';
import pg from 'pg';

const aqui = dirname(fileURLToPath(import.meta.url));
const envE2E = resolve(aqui, '..', '.env');
const envBackend = resolve(aqui, '..', '..', '..', 'Backend', 'medisync', '.env');

if (!existsSync(envE2E)) {
  appendFileSync(envE2E, readFileSync(resolve(aqui, '..', '.env.example'), 'utf8'));
  console.log('Se creó .env a partir de .env.example.');
}
dotenv.config({ path: envE2E, quiet: true });
const backend = existsSync(envBackend) ? dotenv.parse(readFileSync(envBackend)) : {};

function variable(nombre: string): string {
  const valor = process.env[nombre]?.trim() || backend[nombre]?.trim();
  if (!valor) throw new Error(`Falta ${nombre} (en el .env del E2E o en el del backend).`);
  return valor;
}

const SUPABASE_URL = variable('SUPABASE_URL').replace(/\/+$/, '');
const SECRET = variable('SUPABASE_SECRET_KEY');
const API = (process.env.API_BASE_URL?.trim() || 'http://localhost:8080').replace(/\/+$/, '');

interface Cuenta {
  rol: 'paciente' | 'funcionario' | 'medico';
  tipo: 'PACIENTE' | 'FUNCIONARIO' | 'MEDICO';
  email: string;
  password: string;
  ci: string;
  nombre: string;
  apellido: string;
}

function contrasena(rol: string): string {
  const clave = `E2E_${rol.toUpperCase()}_PASSWORD`;
  const actual = process.env[clave]?.trim();
  if (actual) return actual;
  const nueva = `E2e-${randomBytes(12).toString('base64url')}-9a`;
  appendFileSync(envE2E, `\n${clave}=${nueva}\n`);
  process.env[clave] = nueva;
  console.log(`Se generó ${clave} y se guardó en .env (no versionado).`);
  return nueva;
}

const cuentas: Cuenta[] = [
  { rol: 'paciente', tipo: 'PACIENTE', ci: '90000001', nombre: 'Pablo', apellido: 'E2E Paciente' },
  { rol: 'funcionario', tipo: 'FUNCIONARIO', ci: '90000002', nombre: 'Fernanda', apellido: 'E2E Funcionaria' },
  { rol: 'medico', tipo: 'MEDICO', ci: '90000003', nombre: 'Marcelo', apellido: 'E2E Medico' },
].map((c) => ({
  ...(c as Omit<Cuenta, 'email' | 'password'>),
  email: process.env[`E2E_${c.rol.toUpperCase()}_EMAIL`]?.trim() || `e2e-${c.rol}@medisync.uy`,
  password: contrasena(c.rol),
}));

// ------------------------------------------------------------------ 1. Supabase Auth

const adminHeaders = { apikey: SECRET, Authorization: `Bearer ${SECRET}`, 'Content-Type': 'application/json' };

async function buscarAuthPorEmail(email: string): Promise<string | undefined> {
  for (let pagina = 1; pagina <= 20; pagina++) {
    const resp = await fetch(`${SUPABASE_URL}/auth/v1/admin/users?page=${pagina}&per_page=200`, {
      headers: adminHeaders,
    });
    if (!resp.ok) throw new Error(`Supabase Auth (listar usuarios): HTTP ${resp.status} ${await resp.text()}`);
    const { users } = (await resp.json()) as { users: { id: string; email: string }[] };
    const usuario = users.find((u) => u.email?.toLowerCase() === email.toLowerCase());
    if (usuario) return usuario.id;
    if (users.length < 200) return undefined;
  }
  return undefined;
}

async function asegurarCuentaAuth(cuenta: Cuenta): Promise<string> {
  const existente = await buscarAuthPorEmail(cuenta.email);
  if (existente) {
    const resp = await fetch(`${SUPABASE_URL}/auth/v1/admin/users/${existente}`, {
      method: 'PUT',
      headers: adminHeaders,
      body: JSON.stringify({ password: cuenta.password, email_confirm: true }),
    });
    if (!resp.ok) throw new Error(`Supabase Auth (actualizar ${cuenta.email}): HTTP ${resp.status} ${await resp.text()}`);
    console.log(`Auth: ${cuenta.email} ya existía (contraseña sincronizada con el .env).`);
    return existente;
  }
  const resp = await fetch(`${SUPABASE_URL}/auth/v1/admin/users`, {
    method: 'POST',
    headers: adminHeaders,
    body: JSON.stringify({ email: cuenta.email, password: cuenta.password, email_confirm: true }),
  });
  if (!resp.ok) throw new Error(`Supabase Auth (crear ${cuenta.email}): HTTP ${resp.status} ${await resp.text()}`);
  const { id } = (await resp.json()) as { id: string };
  console.log(`Auth: ${cuenta.email} creada.`);
  return id;
}

// ------------------------------------------------------------------ 2. Filas de dominio

function conexion(): pg.ClientConfig {
  // jdbc:postgresql://host:5432/postgres?sslmode=require → host, puerto y base
  const url = new URL(variable('DB_URL').replace(/^jdbc:/, ''));
  return {
    host: url.hostname,
    port: Number(url.port || 5432),
    database: url.pathname.replace(/^\//, '') || 'postgres',
    user: variable('DB_USER'),
    password: variable('DB_PASSWORD'),
    ssl: { rejectUnauthorized: false },
  };
}

async function provisionarDominio(authIds: Map<string, string>) {
  const db = new pg.Client(conexion());
  await db.connect();
  try {
    await db.query('begin');
    await db.query("select set_config('app.actor_sistema', 'PROVISION_E2E', true)");

    const esp = await db.query<{ id: string }>(
      `insert into public.especialidad (nombre, descripcion, requiere_pase)
       values ('E2E Medicina General', 'Especialidad del mundo E2E (tests Playwright)', false)
       on conflict ((lower(nombre))) do update set requiere_pase = false
       returning id`,
    );
    const especialidadId = esp.rows[0].id;

    await db.query(
      `insert into public.consultorio (numero, piso, ubicacion) values (901, 9, 'Mundo E2E')
       on conflict (piso, numero) do nothing`,
    );

    for (const cuenta of cuentas) {
      const authId = authIds.get(cuenta.email)!;
      const previo = await db.query<{ id: string; tipo: string }>(
        'select id, tipo from public.usuario where lower(email) = lower($1)',
        [cuenta.email],
      );
      let usuarioId: string;
      if (previo.rowCount) {
        if (previo.rows[0].tipo !== cuenta.tipo) {
          throw new Error(`El correo ${cuenta.email} ya existe con perfil ${previo.rows[0].tipo}.`);
        }
        usuarioId = previo.rows[0].id;
        await db.query(
          `update public.usuario set auth_id = $2, ci = $3, nombre = $4, apellido = $5,
                  activo = true, dos_pasos_activo = false
            where id = $1`,
          [usuarioId, authId, cuenta.ci, cuenta.nombre, cuenta.apellido],
        );
      } else {
        const nuevo = await db.query<{ id: string }>(
          `insert into public.usuario (auth_id, ci, nombre, apellido, email, tipo, activo, dos_pasos_activo)
           values ($1, $2, $3, $4, $5, $6, true, false) returning id`,
          [authId, cuenta.ci, cuenta.nombre, cuenta.apellido, cuenta.email, cuenta.tipo],
        );
        usuarioId = nuevo.rows[0].id;
      }

      if (cuenta.tipo === 'PACIENTE') {
        // Sin correos de aviso: el dominio de las cuentas E2E no recibe mails.
        await db.query(
          `insert into public.paciente (id, registrado, notificaciones_email) values ($1, true, false)
           on conflict (id) do update set registrado = true, notificaciones_email = false`,
          [usuarioId],
        );
      } else if (cuenta.tipo === 'FUNCIONARIO') {
        await db.query('insert into public.funcionario (id) values ($1) on conflict (id) do nothing', [usuarioId]);
      } else {
        await db.query('insert into public.medico (id) values ($1) on conflict (id) do nothing', [usuarioId]);
        await db.query(
          `insert into public.medico_especialidad (id_medico, id_especialidad) values ($1, $2)
           on conflict do nothing`,
          [usuarioId, especialidadId],
        );
      }
      console.log(`Dominio: ${cuenta.nombre} ${cuenta.apellido} (${cuenta.tipo}) → usuario #${usuarioId}.`);
    }
    await db.query('commit');
  } catch (error) {
    await db.query('rollback');
    throw error;
  } finally {
    await db.end();
  }
}

// ------------------------------------------------------------------ 3. Turno VIERNES por API

async function login(cuenta: Cuenta) {
  const resp = await fetch(`${API}/api/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Canal': 'WEB' },
    body: JSON.stringify({ email: cuenta.email, password: cuenta.password }),
  });
  if (resp.status !== 200) throw new Error(`Login de ${cuenta.email}: HTTP ${resp.status} ${await resp.text()}`);
  return (await resp.json()) as { accessToken: string; usuarioId: string };
}

async function provisionarTurnoViernes() {
  const funcionaria = await login(cuentas.find((c) => c.rol === 'funcionario')!);
  const medico = await login(cuentas.find((c) => c.rol === 'medico')!);
  await login(cuentas.find((c) => c.rol === 'paciente')!);
  const auth = { Authorization: `Bearer ${funcionaria.accessToken}`, 'Content-Type': 'application/json' };

  for (const estado of ['HABILITADO', 'SUSPENDIDO_TEMPORAL']) {
    const resp = await fetch(`${API}/api/turnos/todos?estado=${estado}&tamano=100`, { headers: auth });
    const { contenido } = (await resp.json()) as {
      contenido: { id: number; medicoId: number; diaSemana: string; horaInicio: string }[];
    };
    const turno = contenido.find(
      (t) => t.medicoId === Number(medico.usuarioId) && t.diaSemana === 'VIERNES' && t.horaInicio === '09:00:00',
    );
    if (turno) {
      console.log(`Turno VIERNES 09:00–12:00 ya existe (#${turno.id}, ${estado}).`);
      return;
    }
  }

  const form = (await (await fetch(`${API}/api/turnos/formulario-alta`, { headers: auth })).json()) as {
    especialidades: { id: number; nombre: string }[];
    consultorios: { id: number; numero: number; piso: number }[];
  };
  const especialidadId = form.especialidades.find((e) => e.nombre === 'E2E Medicina General')?.id;
  const consultorioId = form.consultorios.find((c) => c.numero === 901 && c.piso === 9)?.id;
  const resp = await fetch(`${API}/api/turnos`, {
    method: 'POST',
    headers: auth,
    body: JSON.stringify({
      diaSemana: 'VIERNES',
      horaInicio: '09:00:00',
      horaFin: '12:00:00',
      medicoId: Number(medico.usuarioId),
      especialidadId,
      consultorioId,
    }),
  });
  if (resp.status !== 201) throw new Error(`Alta del turno VIERNES: HTTP ${resp.status} ${await resp.text()}`);
  const turno = (await resp.json()) as { id: number; capacidadMaxima: number };
  console.log(`Turno VIERNES 09:00–12:00 creado (#${turno.id}, ${turno.capacidadMaxima} números).`);
}

// ------------------------------------------------------------------ main

const authIds = new Map<string, string>();
for (const cuenta of cuentas) authIds.set(cuenta.email, await asegurarCuentaAuth(cuenta));
await provisionarDominio(authIds);
await provisionarTurnoViernes();
console.log('Mundo E2E listo.');
