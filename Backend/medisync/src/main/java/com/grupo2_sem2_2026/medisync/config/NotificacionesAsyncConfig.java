package com.grupo2_sem2_2026.medisync.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;

import java.util.concurrent.ThreadPoolExecutor;

/**
 * Hilos secundarios para el correo y el push (Documento de Arquitectura §6):
 * la respuesta HTTP no espera a Resend ni a Firebase.
 *
 * <p>Dos hilos alcanzan para el volumen del prototipo y mantienen los envíos
 * por debajo del límite de Resend (10 pedidos por segundo), incluso en un alta
 * masiva de usuarios por CSV. Si la cola se llena, el envío corre en el hilo que
 * lo pidió: más lento, pero no se pierde.</p>
 */
@Configuration
@EnableAsync
public class NotificacionesAsyncConfig {

    public static final String EJECUTOR_NOTIFICACIONES = "notificacionesExecutor";

    @Bean(name = EJECUTOR_NOTIFICACIONES)
    public ThreadPoolTaskExecutor notificacionesExecutor() {
        ThreadPoolTaskExecutor ejecutor = new ThreadPoolTaskExecutor();
        ejecutor.setCorePoolSize(2);
        ejecutor.setMaxPoolSize(2);
        ejecutor.setQueueCapacity(500);
        ejecutor.setThreadNamePrefix("notificaciones-");
        ejecutor.setRejectedExecutionHandler(new ThreadPoolExecutor.CallerRunsPolicy());
        // al apagar el backend (por ejemplo, Render tras 15 min sin tráfico) termina los envíos en curso
        ejecutor.setWaitForTasksToCompleteOnShutdown(true);
        ejecutor.setAwaitTerminationSeconds(30);
        return ejecutor;
    }
}
