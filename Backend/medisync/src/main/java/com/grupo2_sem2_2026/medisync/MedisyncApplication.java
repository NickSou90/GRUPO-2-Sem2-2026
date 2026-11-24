package com.grupo2_sem2_2026.medisync;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Habilita el scheduling requerido por los jobs @Scheduled declarados en dia 0
 * (RecordatoriosProgramados, recordatorio de RF-35)
 * — decision C13 / RNF-10.
 */
@EnableScheduling
@SpringBootApplication
public class MedisyncApplication {

	public static void main(String[] args) {
		SpringApplication.run(MedisyncApplication.class, args);
	}

}
