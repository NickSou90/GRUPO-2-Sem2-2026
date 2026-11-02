# API · Notificaciones y recordatorios (RF-35)

## Recordatorio de consulta

Cada 15 minutos, una tarea busca las reservas no canceladas con la consulta dentro de las próximas 48 horas y
les envía un recordatorio por interfaz, correo y push. Cada reserva recibe un solo recordatorio.

Se revisa todo el plazo de 48 horas, no solo la marca exacta. Así, una reserva hecha con menos de 48 horas
de anticipación también recibe su recordatorio, y un corte de la tarea no hace perder avisos. Los pacientes
dados de baja no reciben recordatorios.

Correo y push funcionan hoy como mock: solo se registran en el log.

Para apagar la tarea en un backend local conectado a una base compartida, agregar al `.env`:

```properties
medisync.recordatorios.cron=-
```

## GET /api/notificaciones

Perfil: **PACIENTE**. Requiere `Authorization: Bearer <accessToken>`. Devuelve las notificaciones del paciente
autenticado, primero las más recientes: recordatorios, consultas disponibles y pases otorgados.

Parámetros opcionales: `pagina` y `tamano` (entre 1 y 100).

**200 OK**

```json
{
  "contenido": [
    {
      "id": 3,
      "mensaje": "Le recordamos su consulta de Cardiología con Marta Suárez el 04/11/2026 a las 09:30.",
      "fechaEnvio": "2026-11-02T15:00:00Z"
    }
  ],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

| Código | Cuándo |
|---|---|
| 400 | Paginación inválida |
| 401 | Sin token o token inválido |
| 403 | El perfil no es paciente |
