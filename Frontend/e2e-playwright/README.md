# MediSync — tests E2E (Playwright)

Tests de punta a punta contra la **app web Flutter real** y el **backend real**, sin
mockear la red. Los briefs son PW1 (acceso y reserva del paciente) y PW2 (atención
entre roles). El mundo E2E (cuentas y datos) está descrito en
[`docs/briefs/e2e-cuentas.md`](../../docs/briefs/e2e-cuentas.md).

## Estructura

```
playwright.config.ts   baseURL http://localhost:3000, workers: 1, sin reintentos
.env.example           variables (copiar como .env; el .env no se versiona)
harness/
  e2e_env.ts           lee el entorno (falla con mensaje en español) y los datos del mundo E2E
  e2e_api.ts           cliente HTTP por rol (arrange/teardown), wake-up y utilidades de fecha
  e2e_ui.ts            login/logout por UI, navegación, campos, desplegables y selector de hora
scripts/
  provisionar-mundo-e2e.mts   provisión idempotente del mundo E2E
tests/
  smoke.spec.ts                    M0: la landing expone su árbol de semántica
  pw2-alta_turno.spec.ts           PW2 T1 — CU 3.4.1 Alta de turno (RF-20)
  pw2-ciclo_turno_roles.spec.ts    PW2 T2 — CU 3.4.2 Suspender (RF-21) + Habilitar (RF-22) + RN-11
  pw2-orden_consulta_pase.spec.ts  PW2 T3 — CU 3.4.3 Emitir orden (RF-23) + CU 3.5.1 (RF-16) + CU 3.5.2 (RF-17)
```

Los specs de PW1 (`pw1-*.spec.ts`) van en `tests/` y reutilizan el mismo harness.

## Puesta en marcha (máquina limpia)

Requisitos: Node 20 o superior, Flutter (el del proyecto) y el backend configurado con
su `.env`.

1. **Backend**, desde `Backend/medisync`: `./mvnw spring-boot:run` (puerto 8080).
2. **App web**, desde `Frontend/medisync`:

   ```bash
   flutter run -d web-server --web-port 3000 --dart-define=E2E_SEMANTICS=true
   ```

   - El puerto **3000 es fijo**: es el origen que el backend permite por CORS.
   - El define tiene que ser `=true`. `bool.fromEnvironment` toma `=1` como falso, y en
     ese caso la semántica no se activa.
   - Modo producción, más fiel: `flutter build web --dart-define=E2E_SEMANTICS=true` y
     servir `build/web` en el puerto 3000 con cualquier servidor estático.
3. **Playwright**, desde esta carpeta:

   ```bash
   npm install
   npx playwright install chromium
   cp .env.example .env        # completar si ya hay contraseñas; si no, el paso 4 las genera
   npm run provisionar         # una vez por entorno (idempotente)
   npm run test:smoke          # verifica la semántica
   npm run test:pw2            # T1 → T2 → T3, en ese orden
   ```

Si el backend no usa el origen por defecto, agregá `http://localhost:3000` a
`MEDISYNC_CORS_ORIGINS`.

## Reglas de los tests

- El **arrange y el teardown van por API**, con las credenciales del `.env`. El **Act va
  siempre por UI**: los logins son reales y el cambio de rol pasa por un logout real (el
  token queda revocado).
- Los textos de la UI citados en los specs son **contrato**. Un PR que los cambie tiene que
  correr estos E2E antes de mergear.
- No se usan selectores CSS sobre el DOM interno de Flutter (`flt-*`). Todo se ubica por
  rol, nombre accesible o texto.
- Se usan aserciones web-first y `waitForResponse` alrededor de cada acción que llama al
  backend. No hay `waitForTimeout`.
- Las fechas se derivan del reloj de Montevideo o de las respuestas del backend. No hay
  fechas fijas.
- Toda falla imprime el `runId` y deja un screenshot en `test-results/`.

## Particularidades del app que el harness resuelve

| Qué pasa | Cómo lo maneja el harness |
|---|---|
| El `<input>` real de un campo se crea recién al enfocarlo, y las primeras teclas pueden perderse | `escribir()` toca el campo, espera el foco, teclea y verifica el valor (reintenta si no coincide) |
| La esfera del selector de hora es **un solo** nodo accesible («12 1 2 … 11»), y un click llega como «tap» sin posición | `elegirHora()` ubica la marca por geometría dentro de ese nodo, hace un arrastre corto sobre ella y confirma con el visor «HH : MM» |
| La navegación del funcionario es un menú («Abrir navegación»); la del paciente y la del médico son botones | `irA()` resuelve los dos casos |
| Los campos de la consulta médica se exponen con su hint como nombre, y lo pierden al escribir | El spec ubica cada campo como el primer campo de texto que sigue a su etiqueta «… *» |

## Cuándo correr cada spec

- **T1 y T2** se pueden correr a cualquier hora y repetir.
- **T3** necesita correrse **antes de las 18:00** (hora de Montevideo), y se puede
  completar **una vez por día** (ver `e2e-cuentas.md`). Solo para depurar fuera de horario
  se puede bajar el margen: `E2E_MARGEN_RESERVA_MINUTOS=60 npx playwright test tests/pw2-orden_consulta_pase.spec.ts`
  (mínimo 30).
