import { entorno, MUNDO, runId, type Rol } from './e2e_env';

/**
 * Cliente HTTP del arrange/teardown: habla con el backend real (sin dobles de red).
 * Login por API = arrange; el login del Act es siempre por UI (e2e_ui.ts).
 */

// ---------------------------------------------------------------- tipos (contratos)

export type DiaSemana = 'LUNES' | 'MARTES' | 'MIERCOLES' | 'JUEVES' | 'VIERNES' | 'SABADO' | 'DOMINGO';
export type EstadoTurno = 'HABILITADO' | 'SUSPENDIDO_TEMPORAL' | 'SUSPENDIDO_PERMANENTE';
export type EstadoReserva = 'RESERVADO' | 'EMITIDO' | 'EXPIRADO' | 'CANCELADO';

export interface SesionDTO {
  accessToken: string;
  refreshToken: string | null;
  usuarioId: string;
  email: string;
  nombreCompleto: string;
  perfil: 'PACIENTE' | 'MEDICO' | 'FUNCIONARIO' | 'ADMINISTRADOR';
}

export interface PagedResponse<T> {
  contenido: T[];
  pagina: number;
  tamano: number;
  totalElementos: number;
}

export interface TurnoDTO {
  id: number;
  diaSemana: DiaSemana;
  horaInicio: string; // "HH:mm:ss"
  horaFin: string;
  medicoId: number;
  especialidadId: number;
  consultorioId: number;
  capacidadMaxima: number;
  estado: EstadoTurno;
  horasDisponibles: string[];
  nombreMedico?: string;
}

export interface AgendaTurnoDTO {
  turnoId: number;
  dias: { fecha: string; horasDisponibles: string[] }[];
}

export interface ReservaDTO {
  id: number;
  pacienteId: number;
  medicoId: number;
  especialidadId: number;
  turnoId: number;
  fecha: string;
  numeroEnTurno: number;
  estado: EstadoReserva;
}

export interface ReservaDetalleDTO {
  id: number;
  estado: EstadoReserva;
  fecha: string;
  hora: string | null;
  numeroEnTurno: number;
  turnoId: number;
  medico: { id: number; nombre: string; apellido: string } | null;
  especialidad: { id: number; nombre: string; requierePase: boolean } | null;
  consultorio: { id: number; numero: number; piso: number } | null;
  pase: { id: number; fechaVencimiento: string } | null;
}

export interface PreviewSuspensionDTO {
  turno: TurnoDTO;
  tipo: 'TEMPORAL' | 'PERMANENTE';
  fechaEntradaEnVigor: string;
  reservasAfectadas: unknown[];
  huellaReservasConfirmadas: string;
}

export interface ConsultaRealizadaDTO {
  consultaId: number;
  reservaId: number;
  fecha: string;
  hora: string;
  cedulaPaciente: string;
  especialidad: string;
  motivoConsulta: string;
  cantidadPases: number;
}

export interface PasePacienteDTO {
  id: number;
  especialidad: { id: number; nombre: string; requierePase: boolean };
  fechaVencimiento: string;
  estado: 'HABILITADO' | 'EN_USO' | 'CONSUMIDO';
  vigente: boolean;
  medico: string;
}

export interface DatosFormularioAltaDTO {
  especialidades: { id: number; nombre: string }[];
  consultorios: { id: number; numero: number; piso: number }[];
  medicos: { id: number; nombre: string; apellido: string }[];
}

// ---------------------------------------------------------------- errores

/** Error del backend en formato RFC 7807, con el `detail` en español. */
export class ErrorBackend extends Error {
  constructor(
    readonly status: number,
    readonly detail: string,
    paso: string,
  ) {
    super(`[runId ${runId}] ${paso} falló: HTTP ${status} — ${detail}`);
  }
}

// ---------------------------------------------------------------- cliente

export class ClienteApi {
  private constructor(
    readonly rol: Rol,
    readonly sesion: SesionDTO,
  ) {}

  get token() {
    return this.sesion.accessToken;
  }

  get usuarioId() {
    return Number(this.sesion.usuarioId);
  }

  /** `POST /api/auth/login` con las credenciales del rol (canal WEB). */
  static async ingresar(rol: Rol): Promise<ClienteApi> {
    const { email, password } = entorno().cuentas[rol];
    const resp = await fetch(`${entorno().apiBaseUrl}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'X-Canal': 'WEB' },
      body: JSON.stringify({ email, password }),
    });
    if (resp.status === 202) {
      throw new Error(
        `[runId ${runId}] La cuenta E2E «${rol}» tiene la verificación en dos pasos activa. ` +
          'Desactivala (dos_pasos_activo = false, ver docs/briefs/e2e-cuentas.md).',
      );
    }
    if (resp.status !== 200) {
      throw new ErrorBackend(resp.status, await leerDetalle(resp), `Login por API de «${rol}»`);
    }
    return new ClienteApi(rol, (await resp.json()) as SesionDTO);
  }

  async pedir<T>(
    metodo: 'GET' | 'POST' | 'PUT' | 'DELETE',
    ruta: string,
    opciones: { body?: unknown; bodyCrudo?: string; esperado?: number[]; paso?: string } = {},
  ): Promise<T> {
    const headers: Record<string, string> = { Authorization: `Bearer ${this.token}` };
    let body: string | undefined;
    if (opciones.bodyCrudo !== undefined) {
      headers['Content-Type'] = 'application/json';
      body = opciones.bodyCrudo;
    } else if (opciones.body !== undefined) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(opciones.body);
    }
    const resp = await fetch(`${entorno().apiBaseUrl}/api${ruta}`, { method: metodo, headers, body });
    const esperado = opciones.esperado ?? [200, 201, 204];
    if (!esperado.includes(resp.status)) {
      throw new ErrorBackend(resp.status, await leerDetalle(resp), opciones.paso ?? `${metodo} /api${ruta}`);
    }
    const texto = await resp.text();
    return (texto ? JSON.parse(texto) : undefined) as T;
  }

  // ------------------------------------------------------------ turnos

  /** Todos los turnos en un estado (recorre las páginas: el backend admite hasta 100 por página). */
  async turnosPorEstado(estado: EstadoTurno): Promise<TurnoDTO[]> {
    const turnos: TurnoDTO[] = [];
    for (let numero = 0; ; numero++) {
      const pagina = await this.pedir<PagedResponse<TurnoDTO>>(
        'GET',
        `/turnos/todos?estado=${estado}&pagina=${numero}&tamano=100&orden=id,asc`,
      );
      turnos.push(...pagina.contenido);
      if (pagina.contenido.length < 100) return turnos;
    }
  }

  /** Todos los turnos, en cualquier estado. */
  async turnosTodos(): Promise<TurnoDTO[]> {
    const porEstado = await Promise.all(
      (['HABILITADO', 'SUSPENDIDO_TEMPORAL', 'SUSPENDIDO_PERMANENTE'] as const).map((e) => this.turnosPorEstado(e)),
    );
    return porEstado.flat();
  }

  async turnosHabilitados(): Promise<TurnoDTO[]> {
    const pagina = await this.pedir<PagedResponse<TurnoDTO>>(
      'GET',
      '/turnos/habilitados?pagina=0&tamano=100&orden=id,asc',
    );
    return pagina.contenido;
  }

  formularioAlta() {
    return this.pedir<DatosFormularioAltaDTO>('GET', '/turnos/formulario-alta');
  }

  darAltaTurno(datos: {
    diaSemana: DiaSemana;
    horaInicio: string;
    horaFin: string;
    medicoId: number;
    especialidadId: number;
    consultorioId: number;
  }) {
    return this.pedir<TurnoDTO>('POST', '/turnos', { body: datos, esperado: [201], paso: 'Alta de turno por API' });
  }

  previsualizarSuspension(turnoId: number, tipo: 'TEMPORAL' | 'PERMANENTE' = 'TEMPORAL') {
    return this.pedir<PreviewSuspensionDTO>('POST', `/turnos/${turnoId}/suspension/previsualizar`, {
      bodyCrudo: `"${tipo}"`,
    });
  }

  /** RF-21 por API: previsualiza y confirma con la fecha y la huella del preview. */
  async suspenderTurno(turnoId: number, tipo: 'TEMPORAL' | 'PERMANENTE') {
    const preview = await this.previsualizarSuspension(turnoId, tipo);
    return this.pedir<TurnoDTO>('POST', `/turnos/${turnoId}/suspension/confirmar`, {
      body: {
        turnoId,
        tipo,
        fechaEnVigorConfirmada: preview.fechaEntradaEnVigor,
        huellaReservasConfirmadas: preview.huellaReservasConfirmadas,
      },
      esperado: [200],
      paso: `Suspender (${tipo}) el turno #${turnoId}`,
    });
  }

  /**
   * RF-22 por API. Sin `cambios` (body omitido) conserva día y franja; con `cambios`
   * mueve el turno (el backend revalida que no se superponga con otro).
   */
  habilitarTurno(turnoId: number, cambios?: { diaSemana: DiaSemana; horaInicio: string; horaFin: string }) {
    return this.pedir<TurnoDTO>('POST', `/turnos/${turnoId}/habilitacion`, {
      body: cambios,
      esperado: [200],
      paso: `Habilitar turno #${turnoId}`,
    });
  }

  agenda(turnoId: number, desde: string, hasta: string) {
    return this.pedir<AgendaTurnoDTO[]>('GET', `/turnos/agenda?turnoIds=${turnoId}&desde=${desde}&hasta=${hasta}`);
  }

  // ------------------------------------------------------------ reservas

  async misReservas(): Promise<ReservaDetalleDTO[]> {
    const pagina = await this.pedir<PagedResponse<ReservaDetalleDTO>>('GET', '/reservas?orden=DESC&tamano=100');
    return pagina.contenido;
  }

  reservar(turnoId: number, fecha: string, hora: string) {
    return this.pedir<ReservaDTO>('POST', '/reservas', {
      body: { turnoId, fecha, hora },
      esperado: [201],
      paso: `Reserva por API (turno #${turnoId}, ${fecha} ${hora})`,
    });
  }

  reserva(id: number) {
    return this.pedir<ReservaDetalleDTO>('GET', `/reservas/${id}`);
  }

  cancelarReserva(id: number) {
    return this.pedir<void>('DELETE', `/reservas/${id}`, { esperado: [204], paso: `Cancelar reserva #${id}` });
  }

  // ------------------------------------------------------------ consultas y pases

  async consultasRealizadas(cedula: string): Promise<ConsultaRealizadaDTO[]> {
    const pagina = await this.pedir<PagedResponse<ConsultaRealizadaDTO>>(
      'GET',
      `/consultas/realizadas?paciente=${encodeURIComponent(cedula)}&tamano=100`,
    );
    return pagina.contenido;
  }

  misPases() {
    return this.pedir<PasePacienteDTO[]>('GET', '/pases');
  }
}

async function leerDetalle(resp: Response): Promise<string> {
  const texto = await resp.text().catch(() => '');
  try {
    const json = JSON.parse(texto) as { detail?: string; title?: string };
    return json.detail ?? json.title ?? texto;
  } catch {
    return texto || resp.statusText;
  }
}

// ---------------------------------------------------------------- wake-up

/** Sondea `GET /api/anuncios` (público) hasta 200, con hasta 120 s de espera. */
export async function despertarBackend(timeoutMs = 120_000): Promise<void> {
  const limite = Date.now() + timeoutMs;
  let ultimo = '';
  while (Date.now() < limite) {
    try {
      const resp = await fetch(`${entorno().apiBaseUrl}/api/anuncios`);
      if (resp.status === 200) return;
      ultimo = `HTTP ${resp.status}`;
    } catch (error) {
      ultimo = (error as Error).message;
    }
    await new Promise((r) => setTimeout(r, 3_000));
  }
  throw new Error(
    `[runId ${runId}] El backend no respondió en ${entorno().apiBaseUrl}/api/anuncios en ${timeoutMs / 1000} s (${ultimo}).`,
  );
}

// ---------------------------------------------------------------- fechas (reloj de Montevideo)

const ZONA = 'America/Montevideo';
const DIAS: DiaSemana[] = ['DOMINGO', 'LUNES', 'MARTES', 'MIERCOLES', 'JUEVES', 'VIERNES', 'SABADO'];

/** Fecha y hora actuales en Montevideo (el reloj del backend). */
export function ahoraMontevideo(): {
  fecha: string;
  hora: string;
  minutos: number;
  segundos: number;
  diaSemana: DiaSemana;
} {
  const partes = Object.fromEntries(
    new Intl.DateTimeFormat('en-CA', {
      timeZone: ZONA,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      hourCycle: 'h23',
    })
      .formatToParts(new Date())
      .map((p) => [p.type, p.value]),
  );
  const fecha = `${partes.year}-${partes.month}-${partes.day}`;
  return {
    fecha,
    hora: `${partes.hour}:${partes.minute}`,
    minutos: Number(partes.hour) * 60 + Number(partes.minute),
    segundos: Number(partes.second),
    diaSemana: diaSemanaDe(fecha),
  };
}

export function diaSemanaDe(fechaIso: string): DiaSemana {
  const [a, m, d] = fechaIso.split('-').map(Number);
  return DIAS[new Date(Date.UTC(a, m - 1, d)).getUTCDay()];
}

export function sumarDias(fechaIso: string, dias: number): string {
  const [a, m, d] = fechaIso.split('-').map(Number);
  return new Date(Date.UTC(a, m - 1, d + dias)).toISOString().slice(0, 10);
}

export function minutosDe(hora: string): number {
  const [h, m] = hora.split(':').map(Number);
  return h * 60 + m;
}

/** "HH:mm:ss" o "HH:mm" → "HH:mm". */
export function horaCorta(hora: string): string {
  return hora.slice(0, 5);
}

const MESES = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const DIAS_TEXTO = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];

/** "2026-12-04" → "4 de diciembre de 2026". */
export function fechaLarga(fechaIso: string): string {
  const [a, m, d] = fechaIso.split('-').map(Number);
  return `${d} de ${MESES[m - 1]} de ${a}`;
}

/** "2026-12-04" → "Viernes 4 de diciembre de 2026". */
export function fechaConDia(fechaIso: string): string {
  const [a, m, d] = fechaIso.split('-').map(Number);
  return `${DIAS_TEXTO[new Date(Date.UTC(a, m - 1, d)).getUTCDay()]} ${fechaLarga(fechaIso)}`;
}

/** "2026-12-04" → "04/12/2026". */
export function fechaDdMmAaaa(fechaIso: string): string {
  const [a, m, d] = fechaIso.split('-');
  return `${d}/${m}/${a}`;
}

/** "2026-12-04" → "4/12/2026" (sin ceros a la izquierda). */
export function fechaCorta(fechaIso: string): string {
  const [a, m, d] = fechaIso.split('-').map(Number);
  return `${d}/${m}/${a}`;
}

// ---------------------------------------------------------------- mundo E2E

/** Clientes de los tres roles y los IDs del mundo E2E leídos por API (cero IDs fijos). */
export interface MundoE2E {
  paciente: ClienteApi;
  funcionario: ClienteApi;
  medico: ClienteApi;
  medicoId: number;
  especialidadId: number;
  consultorioId: number;
}

export async function cargarMundo(): Promise<MundoE2E> {
  await despertarBackend();
  const [paciente, funcionario, medico] = await Promise.all([
    ClienteApi.ingresar('paciente'),
    ClienteApi.ingresar('funcionario'),
    ClienteApi.ingresar('medico'),
  ]);
  const formulario = await funcionario.formularioAlta();
  const especialidad = formulario.especialidades.find((e) => e.nombre === MUNDO.especialidad);
  const consultorio = formulario.consultorios.find(
    (c) => c.numero === MUNDO.consultorio.numero && c.piso === MUNDO.consultorio.piso,
  );
  if (!especialidad || !consultorio) {
    throw new Error(
      `[runId ${runId}] El mundo E2E no está provisto: falta la especialidad «${MUNDO.especialidad}» ` +
        `o el consultorio ${MUNDO.consultorio.numero}. Corré «npm run provisionar» (docs/briefs/e2e-cuentas.md).`,
    );
  }
  return {
    paciente,
    funcionario,
    medico,
    medicoId: medico.usuarioId,
    especialidadId: especialidad.id,
    consultorioId: consultorio.id,
  };
}

/** Turno del mundo E2E por su identidad completa: médico + día + hora de inicio. */
export async function buscarTurnoE2E(
  mundo: MundoE2E,
  diaSemana: DiaSemana,
  horaInicio: string,
  estados: EstadoTurno[] = ['HABILITADO'],
): Promise<TurnoDTO | undefined> {
  for (const estado of estados) {
    const turno = (await mundo.funcionario.turnosPorEstado(estado)).find(
      (t) => t.medicoId === mundo.medicoId && t.diaSemana === diaSemana && t.horaInicio === horaInicio,
    );
    if (turno) return turno;
  }
  return undefined;
}

/** Registro de lo que hizo el arrange/teardown (self-healing, datos residuales). */
export function anotar(mensaje: string) {
  console.log(`[E2E runId ${runId}] ${mensaje}`);
}
