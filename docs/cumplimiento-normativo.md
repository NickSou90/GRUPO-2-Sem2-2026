# Cumplimiento normativo: salud y datos personales en Uruguay

Este documento explica qué leyes uruguayas alcanzan a MediSync, cómo las cumple el sistema hoy y qué falta. Está pensado para el equipo y para la defensa: cada requisito se cuenta en tres partes, **qué pide la norma**, **cómo lo maneja MediSync** y **qué falta**.

> No es asesoramiento legal. Es un análisis técnico hecho por el equipo a partir del texto de las normas y de los criterios publicados por la URCDP (Unidad Reguladora y de Control de Datos Personales). Estado al 04/12/2026.

## Resumen

| Tema | Estado | En una línea |
|---|---|---|
| [Reserva de la historia clínica](#3-reserva-de-la-historia-clínica-quién-ve-qué) | Cumple | Cada perfil ve solo lo suyo; el médico solo ve pacientes que reservaron con él |
| [Conservación de la historia clínica](#4-conservación-de-la-historia-clínica-y-bajas) | Cumple | Si hay historial, la baja es lógica y no se borra nada |
| [Seguridad técnica](#6-seguridad-de-los-datos) | Cumple | Contraseñas en Supabase Auth, 2FA opcional, HTTPS, base cerrada al público |
| [Auditoría de cambios](#7-trazabilidad-quién-hizo-qué) | Parcial | Se registra quién cambia qué, pero no quién *lee* las historias clínicas, y se guardan nombres de enfermedades |
| [Backups](#8-backups) | Parcial | Diarios, privados y por 7 días, pero sin cifrar |
| [Notificaciones](#9-notificaciones-por-correo-y-push) | Cumple | No mandan datos clínicos; nombrar la especialidad fue una decisión explícita |
| [Derechos del titular](#5-derechos-del-titular-acceso-rectificación-supresión) | Parcial | El paciente ve su historia y edita parte de su perfil; falta un canal formal para el resto |
| [Datos fuera de Uruguay](#10-datos-alojados-fuera-de-uruguay) | Parcial | Render y Resend están cubiertos; Supabase no está confirmado |
| [Aviso de privacidad y consentimiento](#1-datos-sensibles-y-consentimiento) | Falta | El registro no muestra ningún aviso ni pide aceptación |
| [Obligaciones de la institución](#12-obligaciones-de-la-institución-que-opere-medisync) | Fuera del código | Registro ante la URCDP, delegado, evaluación de impacto, aviso de incidentes |

El [plan de ajustes](#plan-de-ajustes) al final lista cómo se resolvería cada punto pendiente.

## Normas que aplican

| Norma | De qué trata | Por qué alcanza a MediSync |
|---|---|---|
| **Ley 18.331** y **Decreto 414/009** | Protección de datos personales (habeas data) | MediSync guarda datos personales de pacientes y personal, y datos de salud, que la ley considera **sensibles** |
| **Ley 19.670, art. 37 a 40**, y **Decreto 64/020** | Actualización de la ley de datos: privacidad desde el diseño, aviso de incidentes, delegado de protección de datos | Mismo motivo; además fija el plazo de 72 horas para avisar incidentes |
| **Ley 18.335** y **Decreto 274/010** | Derechos y obligaciones de pacientes y usuarios de servicios de salud | MediSync lleva la historia clínica de los pacientes |
| **Decreto 242/017** | Historia Clínica Electrónica Nacional (HCEN) | Fija los principios de toda historia clínica electrónica: confidencialidad, completitud, accesibilidad. La integración con la plataforma nacional (Salud.uy) no está en el alcance del proyecto |
| **Resoluciones URCDP 23/021, 41/021 y 63/023** | Envío de datos a otros países | La base, el backend y el correo están en EE.UU. |
| **Ley 19.869** y **Decreto 127/024** | Telemedicina | **No aplica hoy**: MediSync no hace consultas a distancia. Si se agregaran, cada acto exige consentimiento del paciente |

Que los servidores estén en EE.UU. no cambia la ley aplicable: los datos son de pacientes uruguayos y el responsable sería una institución uruguaya, así que rige la ley uruguaya.

## Qué datos maneja MediSync y quién los ve

| Dato | Ejemplos | Tipo según la ley |
|---|---|---|
| Identificación y contacto | Cédula, nombre, correo, teléfono, domicilio, género, fecha de nacimiento, foto de perfil | Dato personal común |
| Agenda | Reservas, turnos, órdenes emitidas, pases | Dato personal; la especialidad puede revelar un dato de salud |
| Historia clínica | Motivo, diagnóstico, tratamiento, indicaciones de seguimiento (`consulta`), enfermedades y alergias (`antecedente_paciente`) | **Dato sensible** (salud) |
| Seguridad | Contraseña (la guarda Supabase Auth, cifrada con hash), códigos de verificación en dos pasos, tokens de notificación push | Dato personal; nunca se muestra |

| Perfil | Qué puede ver |
|---|---|
| Paciente | Su perfil, sus reservas, sus pases, **su** historia clínica y el detalle de **sus** consultas |
| Médico | Su agenda y los pacientes de sus turnos. Historia clínica: solo la de pacientes que reservaron con él |
| Funcionario | Turnos, reservas y emisión de órdenes. **No** ve historias clínicas |
| Administrador | Usuarios, catálogos, estadísticas y la auditoría de cambios. **No** ve historias clínicas (salvo el problema descrito en la [sección 7](#7-trazabilidad-quién-hizo-qué)) |

---

## Requisito por requisito

### 1. Datos sensibles y consentimiento

**Qué pide la norma.** Los datos de salud son sensibles. Nadie está obligado a darlos y, como regla, solo se pueden tratar con **consentimiento expreso y por escrito** del titular (Ley 18.331, art. 9 y 18). El art. 19 permite que los centros de salud traten los datos de sus pacientes respetando el secreto profesional, pero no los libera de informar (ver punto 2). La URCDP acepta que el consentimiento "escrito" se dé en línea si se autentica a la persona.

**Cómo lo maneja MediSync.**
- Los pacientes entran al sistema por el **padrón** que carga la institución (alta individual o CSV). Solo una persona que ya está en el padrón puede registrarse, así que el sistema no junta datos de desconocidos.
- El registro pide cédula, correo y contraseña. No pide ningún dato de salud: los datos clínicos los carga el médico durante la consulta.

**Qué falta.** No hay aviso de privacidad ni casilla de aceptación, y no queda guardado que el paciente aceptó. Ver ajuste **E**.

### 2. Deber de informar

**Qué pide la norma.** Al recolectar datos hay que informar quién es el responsable, para qué se usan, a quién se comunican, si es obligatorio darlos y cómo ejercer los derechos (Ley 18.331, art. 13).

**Cómo lo maneja MediSync.** Hoy no lo maneja.

**Qué falta.** Una página pública de **política de privacidad**, enlazada desde el registro y desde el pie de la web, que explique esos puntos y nombre a los proveedores que alojan datos (ver punto 10). Ver ajuste **E**.

### 3. Reserva de la historia clínica (quién ve qué)

**Qué pide la norma.** La historia clínica es **propiedad del paciente** y es **reservada**: solo acceden quienes lo atienden y el personal administrativo vinculado (Ley 18.335, art. 18). El secreto profesional del médico se mantiene.

**Cómo lo maneja MediSync.**
- **Permisos por rol:** cada ruta de la API declara qué perfiles pueden usarla (`WebSecurityConfig`). Por ejemplo, `/api/historia-clinica/mia` es solo para pacientes, y registrar una consulta es solo para médicos.
- **Permisos por pertenencia, no solo por rol:** no alcanza con ser médico. `HistoriaClinicaService.puedeVerHistoria` comprueba que el paciente tenga una reserva no cancelada con ese médico. Ese mismo control se aplica al detalle de cada consulta. El médico ve también las consultas que ese paciente tuvo con otros médicos, porque forman parte de su historia (RF-14), pero solo puede agregar pases a las suyas (`consultaDelMedico`). Las consultas no se editan ni se borran: la API no tiene rutas para eso.
- **El paciente** solo ve su propia historia: el servicio toma su identidad del token de sesión, no de un parámetro que se pueda cambiar.
- **Funcionarios y administradores** no tienen rutas para leer historias clínicas.
- **Nadie entra a la base por fuera del backend:** todas las tablas tienen RLS activado con permisos revocados a los roles públicos de Supabase, y la Data API está apagada.

**Qué falta.**
- No queda registro de **quién leyó** cada historia (ver punto 7, ajuste **D**).
- El médico ve la historia completa de un paciente que reservó con él alguna vez, sin límite de tiempo. Es razonable para la continuidad de la atención, pero conviene que la institución lo defina expresamente.

### 4. Conservación de la historia clínica y bajas

**Qué pide la norma.** Los servicios de salud deben **conservar** la historia clínica sin alterarla ni destruirla (Decreto 274/010, art. 34). Por eso, el derecho a pedir que se borren los datos (supresión) no se aplica a la historia clínica.

**Cómo lo maneja MediSync.**
- Las consultas registradas **no se pueden editar ni borrar** desde la aplicación.
- Cuando el administrador da de baja a un usuario (RF-34, regla RN-09), el sistema mira si tiene historial (reservas, consultas, turnos con reservas, órdenes emitidas):
  - **con historial →** baja **lógica**: la cuenta queda inactiva y no puede entrar, pero la historia clínica se conserva entera;
  - **sin historial →** baja **física**: se borra todo, porque no hay nada que conservar.
- La auditoría guarda el id original de quien hizo cada cambio aunque ese usuario se borre después.

**Qué falta.** Nada en el código. La institución tiene que definir el plazo de conservación en su política.

### 5. Derechos del titular (acceso, rectificación, supresión)

**Qué pide la norma.** Toda persona puede pedir **acceso** a sus datos (gratis, cada seis meses), **rectificarlos**, **actualizarlos** o **suprimirlos** (Ley 18.331, art. 14 a 17). La institución tiene plazos cortos para responder (cinco días hábiles para acceso y rectificación). El paciente además puede pedir copia de su historia clínica (Ley 18.335, art. 18).

**Cómo lo maneja MediSync.**
- **Acceso:** el paciente ve su historia clínica completa, el detalle de cada consulta, sus reservas y sus pases desde la app.
- **Rectificación:** el paciente edita teléfono, domicilio y género desde su perfil (RF-05). El resto de los datos (nombre, cédula, correo) los corrige el administrador.
- **Supresión:** la hace el administrador con la baja de usuario (punto 4). Si hay historia clínica, se conserva por obligación legal y se le explica al paciente.

**Qué falta.**
- Documentar en la política de privacidad **cómo** se pide cada derecho (por ejemplo, el formulario de Contacto o un correo de la institución) y en qué plazos se responde.
- Opcional: un botón para descargar la historia clínica (copia).

### 6. Seguridad de los datos

**Qué pide la norma.** El responsable debe tomar medidas técnicas y organizativas para proteger los datos (Ley 18.331, art. 10) y pensar la privacidad desde el diseño (Ley 19.670, art. 37 a 40).

**Cómo lo maneja MediSync.**

| Medida | Cómo funciona |
|---|---|
| Contraseñas | Las guarda **Supabase Auth** con hash. El backend nunca las ve guardadas ni las escribe en los logs |
| Sesión | Token firmado (JWT con ES256) que el backend valida contra las claves públicas de Supabase. Cambiar o restablecer la contraseña cierra las otras sesiones |
| Verificación en dos pasos | Opcional para cualquier perfil: código de 6 dígitos por correo ([docs/api/verificacion-dos-pasos.md](api/verificacion-dos-pasos.md)) |
| Cuentas internas | Médicos, funcionarios y administradores se activan con un **enlace de un solo uso** y solo con correo del dominio institucional (RN-07) |
| Cifrado en tránsito | HTTPS entre la app y el backend (Render) y SSL obligatorio (`sslmode=require`) entre el backend y la base |
| Cifrado en reposo | Lo da Supabase en sus discos |
| Base cerrada | RLS en todas las tablas y Data API apagada: solo el backend, con su propia credencial, accede a los datos |
| Archivos | Fotos de perfil en un bucket **privado**, con enlaces firmados que vencen a los 5 minutos. Las imágenes de la cartelera sí son públicas, porque son anuncios |
| Secretos | Claves en variables de entorno (`.env` fuera de git, variables de Render). Se rotaron cuando hizo falta |

**Qué falta.** Nada grave en este punto. Las mejoras van en los puntos 7 y 8.

### 7. Trazabilidad (quién hizo qué)

**Qué pide la norma.** No hay un artículo que diga "auditar", pero la reserva de la historia clínica (Ley 18.335) y el deber de seguridad (Ley 18.331, art. 10) exigen poder investigar un acceso indebido. Los principios de la historia clínica electrónica (Decreto 242/017) van en la misma línea.

**Cómo lo maneja MediSync.** Desde la migración V5, cada alta, cambio o baja en las tablas del negocio queda en `auditoria` con:
- **quién** lo hizo (usuario o proceso del sistema; si no hay actor, la base **rechaza** la escritura);
- **cuándo**, **en qué tabla y fila**, y los datos de antes y después.

Para `consulta` se omiten a propósito motivo, diagnóstico, tratamiento e indicaciones: queda quién cargó la consulta y cuándo, sin copiar su contenido. El administrador consulta la auditoría desde `GET /api/auditoria`.

**Qué falta.**
- **Las enfermedades y alergias quedan copiadas en la auditoría.** El trigger de `antecedente_paciente` (V14) no omite la columna `nombre`, así que el administrador puede verlas desde la auditoría. Ver ajuste **A**.
- **No se registran las lecturas.** Si alguien mira una historia clínica, no queda rastro. Ver ajuste **D**.

### 8. Backups

**Qué pide la norma.** Lo mismo que el punto 6: proteger los datos, también en las copias.

**Cómo lo maneja MediSync.** Un workflow de GitHub Actions hace un backup completo cada día (RF-36, [docs/backups.md](backups.md)). Se guarda en el repositorio privado, solo lo descarga el equipo, y GitHub lo borra a los 7 días.

**Qué falta.** El backup está **sin cifrar**: incluye historias clínicas, correos y los hashes de contraseñas. Si se filtrara, habría que avisar a la URCDP (punto 11). Ver ajuste **B**.

### 9. Notificaciones por correo y push

**Qué pide la norma.** La confidencialidad del paciente (Ley 18.335) y el cuidado de los datos sensibles (Ley 18.331, art. 18) también alcanzan a los mensajes que salen del sistema.

**Cómo lo maneja MediSync.** Los avisos **no incluyen datos clínicos**. Por ejemplo, el aviso de consulta registrada dice solo "Los datos de tu consulta ya están disponibles en tu historia clínica". Para ver el contenido hay que entrar a la app.

**Decisión sobre la especialidad.** Los recordatorios y los avisos de pase nombran la **especialidad** ("tu consulta de Cardiología con…"). Se analizó quitarla, porque en algunos casos (por ejemplo, Psiquiatría u Oncología) puede revelar algo de la salud del paciente si otra persona ve la pantalla bloqueada o un correo compartido. **Se decidió mantenerla**, porque:
- ninguna norma uruguaya lo prohíbe y el destinatario es el propio paciente, así que no es una comunicación a terceros;
- es la práctica habitual de los prestadores de salud del país, que mandan la especialidad en sus correos de recordatorio;
- le sirve al paciente para identificar la consulta sin entrar a la app.

Los avisos siguen sin incluir diagnósticos, tratamientos ni ningún otro contenido de la historia clínica.

### 10. Datos alojados fuera de Uruguay

**Qué pide la norma.** Solo se pueden enviar datos a países con un nivel de protección "adecuado" (Ley 18.331, art. 23). La lista de la URCDP (Res. 23/021, ampliada por la 63/023) incluye la Unión Europea, Argentina, Reino Unido, Suiza, Japón y otros. **No incluye a EE.UU. como país**: solo a las empresas adheridas al *Data Privacy Framework* (DPF), un registro del Departamento de Comercio de EE.UU. Para cualquier otro caso hace falta un contrato con cláusulas aprobadas (Res. 41/021), el consentimiento del titular o una autorización de la URCDP.

**Cómo lo maneja MediSync.**

| Proveedor | Qué guarda o procesa | Dónde | Situación |
|---|---|---|---|
| Supabase | Base de datos, cuentas, fotos de perfil | EE.UU. (Virginia, `us-east-1`) | **Sin confirmar**: no encontramos a Supabase en el DPF. Ofrece un acuerdo de tratamiento de datos (DPA) con cláusulas contractuales |
| Render | Backend (procesa todo lo que pasa por la API) | EE.UU. (Virginia) | Adherido al DPF (anuncio de enero de 2025) |
| Resend | Correos (dirección y texto de cada aviso) | EE.UU. | Adherido al DPF (anuncio de marzo de 2025) |
| Firebase (Google) | Notificaciones push | EE.UU. | Verificar en la lista del DPF |
| GitHub | Código y backups diarios | EE.UU. | Verificar en la lista del DPF |

**Qué falta.**
- Confirmar cada proveedor en la lista oficial del DPF (dataprivacyframework.gov/list).
- Para Supabase: firmar su DPA o cubrir el envío con el consentimiento del paciente (ajuste **E**).

### 11. Incidentes de seguridad

**Qué pide la norma.** Si ocurre una vulneración de seguridad que afecte datos personales, el responsable debe **avisar a la URCDP en un máximo de 72 horas** desde que la conoce. Si quien la detecta es un proveedor (encargado), debe avisar enseguida al responsable (Decreto 64/020, art. 3 y 4). La URCDP tiene una guía para documentar y comunicar estos casos.

**Cómo lo maneja MediSync.** Hay herramientas que ayudan a investigar un incidente: auditoría, rotación de claves, backups. No hay un procedimiento escrito.

**Qué falta.** Un protocolo corto: quién decide que hubo un incidente, cómo se contiene (rotar claves, cerrar sesiones), quién avisa a la URCDP y a los pacientes afectados, y dónde queda registrado.

### 12. Obligaciones de la institución que opere MediSync

Estas no se resuelven con código: le tocan al centro de salud que use el sistema.

- **Registrar la base de datos** ante la URCDP (Ley 18.331, capítulo del registro de bases de datos).
- **Designar un delegado de protección de datos**: es obligatorio para quien trata datos sensibles como actividad principal (Ley 19.670, art. 40; Decreto 64/020).
- **Hacer una evaluación de impacto** antes de tratar datos sensibles a gran escala (Decreto 64/020).
- **Publicar la política de privacidad** con los datos del responsable (puntos 1 y 2).
- **Firmar los acuerdos** con los proveedores (punto 10).

---

## Plan de ajustes

| # | Ajuste | Tamaño | Resuelve |
|---|---|---|---|
| A | Migración que deja de copiar en la auditoría el nombre de enfermedades y alergias, y lo quita de los registros existentes | Chico | Punto 7 |
| B | Cifrar el backup diario con una clave guardada como secret de GitHub (`openssl`, que ya viene con Git para Windows) | Chico | Punto 8 |
| C | ~~Correos y push sin la especialidad~~: **descartado**, ver la decisión del punto 9 | — | — |
| D | Registro de cada lectura de historia clínica (quién, cuándo, qué paciente) con consulta para el administrador | Medio | Puntos 3 y 7 |
| E | Política de privacidad (es/en) + casilla de aceptación en el registro, guardando fecha y versión; pedirla también en el primer ingreso de pacientes cargados por padrón | Medio-grande | Puntos 1, 2, 5 y 10 |

Lo de las secciones 10 (confirmar proveedores), 11 (protocolo) y 12 queda documentado acá y corresponde a la institución.

## Fuentes

- [Ley 18.331, protección de datos personales (IMPO)](https://www.impo.com.uy/bases/leyes/18331-2008/18)
- [Decreto 64/020 (URCDP)](https://www.gub.uy/unidad-reguladora-control-datos-personales/comunicacion/noticias/se-promulgo-decreto-64020-reglamentario-nuevas-disposiciones-sobre) y [art. 4, aviso en 72 horas (IMPO)](https://impo.com.uy/bases/decretos/64-2020/4)
- [Guía de la URCDP para vulneraciones de seguridad](https://www.gub.uy/unidad-reguladora-control-datos-personales/sites/unidad-reguladora-control-datos-personales/files/documentos/publicaciones/GUIA%20PARA%20LA%20GESTI%C3%93N%2C%20DOCUMENTACI%C3%93N%20Y%20COMUNICACI%C3%93N%20DE%20VULNERACIONES%20DE%20SEGURIDAD%20EN%20DATOS%20PERSONALES.pdf)
- [Ley 18.335, derechos de los pacientes, art. 18 (IMPO)](https://impo.com.uy/bases/leyes/18335-2008/18)
- [Decreto 274/010 (IMPO)](https://www.impo.com.uy/bases/decretos/274-20100)
- [Decreto 242/017, Historia Clínica Electrónica Nacional (IMPO)](https://impo.com.uy/bases/decretos/242-2017)
- Resoluciones URCDP sobre envío de datos al exterior: [23/021](https://www.gub.uy/unidad-reguladora-control-datos-personales/institucional/normativa/resolucion-n-23021), [41/021](https://www.gub.uy/unidad-reguladora-control-datos-personales/institucional/normativa/resolucion-n-41021) y [63/023](https://www.gub.uy/unidad-reguladora-control-datos-personales/institucional/normativa/resolucion-n-63023)
- [Ley 19.869, telemedicina (IMPO)](https://impo.com.uy/bases/leyes/19869-2020) y [Decreto 127/024 (IMPO)](https://impo.com.uy/bases/decretos/127-2024)
- Proveedores: [Render en el DPF](https://render.com/changelog/render-achieves-certification-under-the-eu-us-data-privacy-framework), [Resend en el DPF](https://resend.com/changelog/data-privacy-framework-certification), [Supabase: residencia y transferencias de datos](https://supabase.com/legal/privacy-resources/data-residency-and-transfers-faq)
