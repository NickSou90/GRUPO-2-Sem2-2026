import { config as cargarDotenv } from 'dotenv';

cargarDotenv();

/**
 * Entorno de la suite E2E (brief PW1 §4.7). Lee `process.env` (y `.env` si
 * existe) y falla rápido, en español, si falta alguna variable.
 */

/** Sello de auditoría de la corrida (§4.3): va en todo dato que persista. */
export const runId = String(Date.now());

export type Rol = 'paciente' | 'funcionario' | 'medico';

export interface Credenciales {
  email: string;
  password: string;
}

export interface EntornoE2E {
  apiBaseUrl: string;
  e2eBaseUrl: string;
  credenciales: Record<Rol, Credenciales>;
  passwordIncorrecta: string;
  semanticaPlanB: boolean;
}

const VARIABLES_OBLIGATORIAS = [
  'API_BASE_URL',
  'E2E_BASE_URL',
  'E2E_PACIENTE_EMAIL',
  'E2E_PACIENTE_PASSWORD',
  'E2E_FUNCIONARIO_EMAIL',
  'E2E_FUNCIONARIO_PASSWORD',
  'E2E_MEDICO_EMAIL',
  'E2E_MEDICO_PASSWORD',
  'E2E_PASSWORD_INCORRECTA',
] as const;

let entornoCacheado: EntornoE2E | undefined;

/** Devuelve el entorno validado; lanza un error claro si falta algo. */
export function entorno(): EntornoE2E {
  if (entornoCacheado) return entornoCacheado;
  const faltantes = VARIABLES_OBLIGATORIAS.filter(
    (nombre) => !process.env[nombre]?.trim(),
  );
  if (faltantes.length > 0) {
    throw new Error(
      `[runId ${runId}] Faltan variables de entorno para los E2E: ${faltantes.join(', ')}. ` +
        'Copie .env.example a .env y complételas (ver README.md y docs/briefs/e2e-cuentas.md).',
    );
  }
  const leer = (nombre: (typeof VARIABLES_OBLIGATORIAS)[number]) =>
    process.env[nombre]!.trim();
  entornoCacheado = {
    apiBaseUrl: leer('API_BASE_URL').replace(/\/+$/, ''),
    e2eBaseUrl: leer('E2E_BASE_URL').replace(/\/+$/, ''),
    credenciales: {
      paciente: {
        email: leer('E2E_PACIENTE_EMAIL'),
        password: leer('E2E_PACIENTE_PASSWORD'),
      },
      funcionario: {
        email: leer('E2E_FUNCIONARIO_EMAIL'),
        password: leer('E2E_FUNCIONARIO_PASSWORD'),
      },
      medico: {
        email: leer('E2E_MEDICO_EMAIL'),
        password: leer('E2E_MEDICO_PASSWORD'),
      },
    },
    passwordIncorrecta: leer('E2E_PASSWORD_INCORRECTA'),
    semanticaPlanB: process.env.E2E_SEMANTICA_PLAN_B === '1',
  };
  return entornoCacheado;
}

/** Antepone el runId a un texto libre que el backend vaya a persistir. */
export function conRunId(texto: string): string {
  return `[E2E ${runId}] ${texto}`;
}
