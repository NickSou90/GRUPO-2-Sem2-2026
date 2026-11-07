package com.grupo2_sem2_2026.medisync.config;

import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.EnableAspectJAutoProxy;
import org.springframework.transaction.annotation.EnableTransactionManagement;

/**
 * Fija el orden de los advice de {@code @Transactional} y de la auditoría.
 *
 * <p>El interceptor de transacciones debe correr antes (más externo) que
 * {@link UsuarioAuditoriaAspect}: así la transacción ya está abierta cuando el aspecto ejecuta
 * {@code set_config}. Spring Boot declara {@code @EnableTransactionManagement} con el orden
 * por defecto (el último posible, o sea el más interno), que dejaría a la auditoría fuera de la
 * transacción; al declararlo acá con un orden explícito la autoconfiguración de Boot no se aplica.
 * Se mantiene {@code proxyTargetClass = true}, que es lo que Boot usa por defecto.</p>
 */
@Configuration(proxyBeanMethods = false)
@EnableTransactionManagement(proxyTargetClass = true, order = UsuarioAuditoriaAspect.ORDEN_TRANSACCION)
@EnableAspectJAutoProxy(proxyTargetClass = true)
public class AuditoriaTransaccionConfig {
}
