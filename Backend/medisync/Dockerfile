# Backend de MediSync para Render (Documento de Arquitectura §4.2): se compila con
# Maven y la imagen final contiene solo el entorno de ejecución de Java 21 y el .jar.
# Las credenciales llegan como variables de entorno del servicio; nunca van en la imagen.

# --- Etapa 1: compilación ---
FROM maven:3.9.11-eclipse-temurin-21 AS build
WORKDIR /app

# Primero solo el pom: si no cambian las dependencias, Docker reutiliza esta capa
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

COPY src ./src
# Los tests corren en el equipo de desarrollo; los de integración necesitan la base
RUN mvn -B -q package -DskipTests

# --- Etapa 2: ejecución ---
FROM eclipse-temurin:21-jre
WORKDIR /app

# Usuario sin privilegios: el proceso no corre como root dentro del contenedor
RUN groupadd --system medisync && useradd --system --gid medisync medisync
COPY --from=build /app/target/medisync-*.jar app.jar
USER medisync

# El plan gratis de Render tiene 512 MB: la JVM usa como máximo el 75 % de la memoria del contenedor.
# TieredStopAtLevel=1: solo el compilador JIT rápido (C1). Con 0,1 CPU el optimizador C2 le quita
# procesador a los pedidos varios minutos después de cada arranque; sin él la app calienta en segundos.
# Una variable JAVA_OPTS en Render reemplaza esta línea entera.
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:TieredStopAtLevel=1"

# Render indica el puerto en PORT; en local se usa 8080
EXPOSE 8080
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -Dserver.port=${PORT:-8080} -jar /app/app.jar"]
