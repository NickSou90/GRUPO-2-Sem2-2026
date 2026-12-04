import 'dotenv/config';

/** Roles del mundo E2E (docs/briefs/e2e-cuentas.md). */
export type Rol = 'paciente' | 'funcionario' | 'medico';

export interface Credenciales {
  email: string;
  password: string;
}

/** Datos estables del mundo E2E (nombres que desambiguan frente a los datos demo). */
export const MUNDO = {
  paciente: { nombre: 'Pablo E2E Paciente', ci: '90000001' },
  funcionario: { nombre: 'Fernanda E2E Funcionaria', ci: '90000002' },
  medico: { nombre: 'Marcelo E2E Medico', ci: '90000003' },
  especialidad: 'E2E Medicina General',
  consultorio: { piso: 9, numero: 901 },
  turnoViernes: { diaSemana: 'VIERNES', horaInicio: '09:00:00', horaFin: '12:00:00' },
  turnoDelDia: { horaInicio: '14:00:00', horaFin: '20:30:00' },
} as const;

function requerida(nombre: string, faltantes: string[]): string {
  const valor = process.env[nombre]?.trim();
  if (!valor) {
    faltantes.push(nombre);
    return '';
  }
  return valor;
}

function cargar() {
  const faltantes: string[] = [];
  const env = {
    apiBaseUrl: (process.env.API_BASE_URL?.trim() || 'http://localhost:8080').replace(/\/+$/, ''),
    e2eBaseUrl: (process.env.E2E_BASE_URL?.trim() || 'http://localhost:3000').replace(/\/+$/, ''),
    cuentas: {
      paciente: {
        email: requerida('E2E_PACIENTE_EMAIL', faltantes),
        password: requerida('E2E_PACIENTE_PASSWORD', faltantes),
      },
      funcionario: {
        email: requerida('E2E_FUNCIONARIO_EMAIL', faltantes),
        password: requerida('E2E_FUNCIONARIO_PASSWORD', faltantes),
      },
      medico: {
        email: requerida('E2E_MEDICO_EMAIL', faltantes),
        password: requerida('E2E_MEDICO_PASSWORD', faltantes),
      },
    } satisfies Record<Rol, Credenciales>,
    passwordIncorrecta: process.env.E2E_PASSWORD_INCORRECTA?.trim() || 'NoEsLaClave-123',
  };
  if (faltantes.length > 0) {
    throw new Error(
      `Faltan variables de entorno del E2E: ${faltantes.join(', ')}. ` +
        'Copiá .env.example como .env en Frontend/e2e-playwright y completalas (ver README.md).',
    );
  }
  return env;
}

let cache: ReturnType<typeof cargar> | undefined;

/** Variables del E2E. Falla rápido, con mensaje en español, si falta alguna. */
export function entorno() {
  cache ??= cargar();
  return cache;
}

/** Sello de auditoría de la corrida: se agrega a todo texto libre que persista. */
export const runId = String(Date.now());
