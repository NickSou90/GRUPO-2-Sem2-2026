import { expect, request as fabricaRequest, type APIRequestContext, type APIResponse } from '@playwright/test';

import { entorno, runId, type Rol } from './e2e_env';

/**
 * Cliente HTTP del arrange/teardown (brief PW1 §4.3 y §6): backend real,
 * sin mocks. Ante cualquier fallo imprime status + `detail` (RFC 7807) +
 * runId y el paso exacto.
 */

// -- Contrato (§6) ----------------------------------------------------------

export interface SesionDTO {
  accessToken: string;
  refreshToken: string;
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
  diaSemana: string;
  horaInicio: string;
  horaFin: string;
  medicoId: number;
  especialidadId: number;
  consultorioId: number;
  capacidadMaxima: number;
  estado: string;
  nombreMedico?: string;
}

export interface AgendaTurnoDTO {
  turnoId: number;
  dias: { fecha: string; horasDisponibles: string[] }[];
}

export interface ReservaDetalleDTO {
  id: number;
  estado: 'RESERVADO' | 'CANCELADO' | 'EMITIDO' | 'EXPIRADO';
  fecha: string;
  hora: string;
  numeroEnTurno: number;
  turnoId: number;
  medico: { id: number; nombre: string; apellido: string } | null;
  especialidad: { id: number; nombre: string } | null;
  consultorio: unknown;
  pase: unknown;
}

// -- Utilidades ---------------------------------------------------------------

function urlApi(ruta: string): string {
  return `${entorno().apiBaseUrl}/api${ruta}`;
}

/** Extrae el `detail` del cuerpo RFC 7807 (o el texto crudo si no es JSON). */
async function detalleDe(respuesta: APIResponse): Promise<string> {
  const texto = await respuesta.text().catch(() => '');
  try {
    const json = JSON.parse(texto) as { detail?: string };
    return json.detail ?? texto;
  } catch {
    return texto || '(sin cuerpo)';
  }
}

async function exigir(respuesta: APIResponse, esperado: number, paso: string): Promise<void> {
  if (respuesta.status() !== esperado) {
    throw new Error(
      `[runId ${runId}] Falló el paso «${paso}»: se esperaba HTTP ${esperado} y llegó ` +
        `${respuesta.status()} — detail: «${await detalleDe(respuesta)}».`,
    );
  }
}

async function nuevoContexto(): Promise<APIRequestContext> {
  return fabricaRequest.newContext({ ignoreHTTPSErrors: true });
}

// -- Wake-up (§4.6) -----------------------------------------------------------

/**
 * Sondea `GET /api/anuncios` (público) hasta 200. La primera conexión al
 * staging puede tardar hasta 2 minutos.
 */
export async function esperarBackend(timeoutMs = 120_000): Promise<void> {
  const contexto = await nuevoContexto();
  try {
    await expect
      .poll(
        async () => {
          try {
            const r = await contexto.get(urlApi('/anuncios'), { timeout: 15_000 });
            return r.status();
          } catch {
            return 0;
          }
        },
        {
          message: `[runId ${runId}] El backend (${entorno().apiBaseUrl}) no respondió 200 en GET /api/anuncios dentro de ${timeoutMs / 1000} s.`,
          timeout: timeoutMs,
          intervals: [1_000, 2_000, 5_000],
        },
      )
      .toBe(200);
  } finally {
    await contexto.dispose();
  }
}

// -- Cliente por rol ----------------------------------------------------------

export class ClienteApi {
  private constructor(
    readonly rol: Rol,
    readonly sesion: SesionDTO,
    private readonly contexto: APIRequestContext,
  ) {}

  /** Login de arrange por API (`POST /api/auth/login`, header `X-Canal: WEB`). */
  static async ingresar(rol: Rol): Promise<ClienteApi> {
    const { email, password } = entorno().credenciales[rol];
    const contexto = await nuevoContexto();
    const respuesta = await contexto.post(urlApi('/auth/login'), {
      headers: { 'X-Canal': 'WEB' },
      data: { email, password },
    });
    if (respuesta.status() === 202) {
      await contexto.dispose();
      throw new Error(
        `[runId ${runId}] El login por API de «${rol}» pidió el segundo paso (HTTP 202, requiereCodigo). ` +
          'Las cuentas E2E deben tener el dos-pasos DESACTIVADO (dos_pasos_activo = false) — ver brief §5.4 y docs/briefs/e2e-cuentas.md.',
      );
    }
    await exigir(respuesta, 200, `login por API de ${rol} (${email})`);
    const sesion = (await respuesta.json()) as SesionDTO;
    return new ClienteApi(rol, sesion, contexto);
  }

  private get encabezados() {
    return { Authorization: `Bearer ${this.sesion.accessToken}` };
  }

  async get<T>(ruta: string, paso: string): Promise<T> {
    const r = await this.contexto.get(urlApi(ruta), { headers: this.encabezados });
    await exigir(r, 200, paso);
    return (await r.json()) as T;
  }

  async cerrar(): Promise<void> {
    await this.contexto.dispose();
  }

  // -- Operaciones del contrato (§6) ----------------------------------------

  /** `GET /api/auth/session` — ¿quién soy? */
  quienSoy(): Promise<SesionDTO> {
    return this.get<SesionDTO>('/auth/session', `GET /auth/session (${this.rol})`);
  }

  /** `GET /api/turnos/todos?estado=HABILITADO&tamano=100` (FUNCIONARIO). */
  async turnosHabilitadosTodos(): Promise<TurnoDTO[]> {
    const pagina = await this.get<PagedResponse<TurnoDTO>>(
      '/turnos/todos?estado=HABILITADO&tamano=100',
      'GET /turnos/todos?estado=HABILITADO (funcionario)',
    );
    return pagina.contenido;
  }

  /** `GET /api/turnos/agenda?turnoIds=<id>&desde&hasta`. */
  async agenda(turnoId: number, desde: string, hasta: string): Promise<AgendaTurnoDTO[]> {
    return this.get<AgendaTurnoDTO[]>(
      `/turnos/agenda?turnoIds=${turnoId}&desde=${desde}&hasta=${hasta}`,
      `GET /turnos/agenda del turno ${turnoId} (${desde} → ${hasta})`,
    );
  }

  /** `GET /api/reservas?orden=DESC&tamano=100` (PACIENTE). */
  async reservas(): Promise<ReservaDetalleDTO[]> {
    const pagina = await this.get<PagedResponse<ReservaDetalleDTO>>(
      '/reservas?orden=DESC&tamano=100',
      'GET /reservas?orden=DESC (paciente)',
    );
    return pagina.contenido;
  }

  /** Busca una reserva del paciente por id; falla con mensaje si no está. */
  async reservaPorId(id: number): Promise<ReservaDetalleDTO> {
    const reserva = (await this.reservas()).find((r) => r.id === id);
    if (!reserva) {
      throw new Error(`[runId ${runId}] La reserva ${id} no aparece en GET /api/reservas del paciente.`);
    }
    return reserva;
  }

  /** `POST /api/reservas` (arrange; PW1 no lo usa, queda para PW2). */
  async reservar(turnoId: number, fecha: string, hora: string): Promise<{ id: number }> {
    const r = await this.contexto.post(urlApi('/reservas'), {
      headers: this.encabezados,
      data: { turnoId, fecha, hora },
    });
    await exigir(r, 201, `POST /reservas (turno ${turnoId}, ${fecha} ${hora})`);
    return (await r.json()) as { id: number };
  }

  /** `DELETE /api/reservas/{id}` (teardown / limpieza inicial). */
  async cancelarReserva(id: number): Promise<void> {
    const r = await this.contexto.delete(urlApi(`/reservas/${id}`), { headers: this.encabezados });
    await exigir(r, 204, `DELETE /reservas/${id}`);
  }
}

/** Atajo del brief: `ingresarPorApi(rol)`. */
export function ingresarPorApi(rol: Rol): Promise<ClienteApi> {
  return ClienteApi.ingresar(rol);
}
