-- =============================================================================
-- MediSync · V17 · Notificaciones guardadas en tuteo
--
-- Desde el PR #139 el backend escribe los avisos de la campana en tuteo. Esta
-- migración pasa al mismo tono las notificaciones que ya estaban guardadas,
-- para que la campana no mezcle «usted» y «tú».
--
-- Solo cambia textos que el backend generaba con un formato fijo; un mensaje
-- que no coincide queda como está. Es idempotente: volver a correrla no cambia
-- nada, porque los textos nuevos ya no coinciden con los patrones viejos.
--
-- El trigger de auditoría (V5) exige un actor: se declara el de la migración.
-- =============================================================================
select set_config('app.actor_sistema', 'MIGRACION_V17', true);

-- Título del aviso de consulta registrada (también el que deducía la V7).
update public.notificacion
   set titulo = 'Nueva consulta en tu historia clínica'
 where titulo = 'Nueva consulta en su historia clínica';

-- Consulta registrada.
update public.notificacion
   set mensaje = 'Los datos de tu consulta ya están disponibles en tu historia clínica.'
 where mensaje = 'Los datos de su consulta ya están disponibles en su historia clínica.';

-- Bienvenida al dar de alta un usuario.
update public.notificacion
   set mensaje = 'Te damos la bienvenida a MediSync. Te enviamos a tu correo el enlace para activar tu cuenta.'
 where mensaje = 'Bienvenido/a a MediSync. Le enviamos a su correo el enlace para activar su cuenta.';

-- Recuperación de contraseña.
update public.notificacion
   set mensaje = 'Te enviamos a tu correo un enlace para restablecer tu contraseña. '
              || 'Si no lo solicitaste, ignóralo: tu contraseña sigue siendo la misma.'
 where mensaje = 'Le enviamos a su correo un enlace para restablecer su contraseña. '
              || 'Si no lo solicitó, ignórelo: su contraseña sigue siendo la misma.';

-- Pase otorgado: «Se le otorgó un pase para la especialidad …, válido hasta el …».
update public.notificacion
   set mensaje = 'Te otorgaron un pase' || substr(mensaje, length('Se le otorgó un pase') + 1)
 where mensaje like 'Se le otorgó un pase%';

-- Recordatorio: «Le recordamos su consulta de … con … el … a las ….».
update public.notificacion
   set mensaje = 'Te recordamos tu consulta de' || substr(mensaje, length('Le recordamos su consulta de') + 1)
 where mensaje like 'Le recordamos su consulta de%';

-- Reserva expirada por inasistencia: «Su reserva de … expiró porque no se presentó …».
update public.notificacion
   set mensaje = 'Tu reserva de' || substr(
                     replace(mensaje,
                             ' expiró porque no se presentó al menos 15 minutos antes de la consulta.',
                             ' expiró porque no te presentaste al menos 15 minutos antes de la consulta.'),
                     length('Su reserva de') + 1)
 where mensaje like 'Su reserva de%expiró porque no se presentó%';

-- Pase por vencer: «Su pase para la especialidad … vence el …. Si lo necesita, …».
update public.notificacion
   set mensaje = 'Tu pase para la especialidad' || substr(
                     replace(mensaje,
                             '. Si lo necesita, pida a su médico que lo renueve.',
                             '. Si lo necesitas, pide a tu médico que lo renueve.'),
                     length('Su pase para la especialidad') + 1)
 where mensaje like 'Su pase para la especialidad%';
