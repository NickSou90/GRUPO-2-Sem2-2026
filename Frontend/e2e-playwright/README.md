# MediSync — E2E Playwright (web)

Tests end-to-end de la **app web Flutter real** contra el **backend real**, en Chromium. Sin mocks de red: el arrange y el teardown pegan al backend por HTTP y el recorrido se hace en el navegador.

| Spec | Qué cubre | Necesita |
|---|---|---|
| `tests/smoke.spec.ts` | La landing expone el árbol de semántica de Flutter | Solo el app web |
| `tests/pw1-acceso_y_reserva.spec.ts` | CU 1.1 (login por UI) + CU 2.2 (reserva completa) + cancelación (RF-09) | Backend + mundo E2E |
| `tests/pw1-acceso_rechazado.spec.ts` | CU 1.1 alternativo: credenciales inválidas (RNF-09) | Backend arriba (cualquier staging) |

## Requisitos (máquina limpia)

- Node.js 20 o superior.
- Flutter SDK (el mismo del proyecto, `Frontend/medisync`).
- Un backend MediSync accesible (local en `http://localhost:8080` o remoto) con el **mundo E2E** provisto: ver [`docs/briefs/e2e-cuentas.md`](../../docs/briefs/e2e-cuentas.md).

## Paso a paso

Para correr los tests hacen falta tres procesos.

### 1. Backend

Levantá el backend de staging o usá uno remoto. Los tests **no lo levantan**: lo esperan hasta 2 minutos (sondeo de `GET /api/anuncios`).

Si el backend define `MEDISYNC_CORS_ORIGINS`, esa lista tiene que incluir `http://localhost:3000`. Sin la variable, ese origen ya está permitido.

### 2. App web en el puerto 3000

El puerto **3000 es fijo**, porque es el origen que el backend permite por CORS. Desde `Frontend/medisync/`:

**Modo dev (por defecto):**

```bash
flutter run -d web-server --web-port 3000 \
  --dart-define=E2E_SEMANTICS=true \
  --dart-define=API_BASE_URL=http://localhost:8080
```

**Modo producción (más fiel a lo que se entrega):**

```bash
flutter build web --dart-define=E2E_SEMANTICS=true --dart-define=API_BASE_URL=http://localhost:8080
python -m http.server 3000 -d build/web      # o cualquier servidor estático
```

> ⚠️ **`E2E_SEMANTICS=true`, no `=1`.** `bool.fromEnvironment` de Dart solo devuelve `true` cuando el valor es literalmente `true`. Con `=1` el árbol de semántica no se activa y Playwright solo ve el botón «Enable accessibility». Esto se verificó con Flutter 3.47.
>
> `API_BASE_URL` del app tiene que apuntar al mismo backend que la variable `API_BASE_URL` del `.env`.

### 3. Playwright

Desde `Frontend/e2e-playwright/`:

```bash
npm ci                                # una vez
npx playwright install chromium       # una vez (Playwright trae su Chromium, no usa chromedriver)
cp .env.example .env                  # y completar las contraseñas de las cuentas E2E
npx playwright test tests/smoke.spec.ts   # M0: valida la semántica
npx playwright test                       # todo
npx playwright show-report                # reporte HTML
```

## Variables de entorno

Todas se leen de `.env`, que está ignorado por git. Si falta alguna, `harness/e2e_env.ts` corta la corrida con un mensaje en español. El smoke es la excepción: solo usa `E2E_BASE_URL`.

| Variable | Uso |
|---|---|
| `API_BASE_URL` | Backend, sin `/api` al final |
| `E2E_BASE_URL` | App web servida (`http://localhost:3000`) |
| `E2E_PACIENTE_EMAIL` / `_PASSWORD` | T1 y T2 |
| `E2E_FUNCIONARIO_EMAIL` / `_PASSWORD` | Arrange de T1 (`GET /turnos/todos`) |
| `E2E_MEDICO_EMAIL` / `_PASSWORD` | Arrange de T1: `usuarioId` del médico E2E |
| `E2E_PASSWORD_INCORRECTA` | T2: contraseña errónea (valor de mentira, commiteado) |
| `E2E_SEMANTICA_PLAN_B` | Opcional. Con `1`, el harness activa la semántica tocando el placeholder de Flutter. Sirve cuando el app no se compiló con `E2E_SEMANTICS=true` |

## Estructura

```
harness/
  e2e_env.ts   entorno validado + runId (sello de la corrida)
  e2e_api.ts   wake-up, login por API por rol, helpers de arrange/teardown (§6 del brief)
  e2e_ui.ts    landing, login/cierre de sesión por UI, navbar, captura en fallos
  fechas.ts    fechas en el reloj del backend (America/Montevideo) y formatos de la UI
tests/
  smoke.spec.ts
  pw1-acceso_y_reserva.spec.ts
  pw1-acceso_rechazado.spec.ts
```

## Reglas de la suite

- **Textos congelados = contrato.** Los tests buscan los textos reales de la UI, como «Iniciar Sesión», «Confirmar Reserva» o «La reserva fue cancelada.». Si un PR cambia uno de esos textos, tiene que correr estos E2E antes de mergear.
- **Selectores:** solo los de accesibilidad (`getByRole`, `getByLabel`, `getByText`). Están prohibidos los selectores sobre el DOM interno de Flutter (`flt-*`, `flutter-view`). La única excepción es el plan B opt-in.
- **Sin esperas fijas:** nada de `waitForTimeout`. Se usan aserciones web-first y `waitForResponse` alrededor de cada acción que llama a la API.
- **Fechas:** ninguna fecha está escrita a mano. Todas salen del backend o del reloj `America/Montevideo`.
- **Fallos:** cada paso falla con un mensaje en español que incluye el `runId`, y deja un screenshot en `test-results/`.
- **Datos que quedan:** T1 cancela su reserva. Si una corrida se corta, la siguiente cancela por API las reservas activas que el paciente E2E tenga en el turno E2E.

## Problemas conocidos

- **La landing no lleva `#/`.** Con la estrategia hash, la ruta `/` queda en `http://localhost:3000/` y el `#` aparece recién en las subrutas (`/#/paciente`). Los asserts aceptan las dos formas (`URL_LANDING` en `harness/e2e_ui.ts`).
- **Error técnico a la vista.** Si el backend no responde, la sección «Últimas Novedades» de la landing muestra `ClientException: Failed to fetch, uri=…`. Es un rastro técnico visible (deuda de RNF-09 en la landing, fuera del alcance de PW1). Con el backend arriba no aparece. T2 fallaría por este motivo si el backend se cae a mitad de la corrida.
- **Tarjetas de reserva.** El listado «Reservas» se busca por el texto `MS-<id>`. Si el paciente E2E tuviera otras reservas activas creadas por PW2, el botón «Cancelar» podría quedar ambiguo. En ese caso el test falla con un error claro y no cancela una reserva equivocada.
