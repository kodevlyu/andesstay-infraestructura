
# AndesStay - Infraestructura Cloud

## 1. Objetivo

Documentar la infraestructura implementada en AWS para
la Evaluación Parcial de Desarrollo Cloud Native.

La infraestructura permite la comunicación asincrónica
entre microservicios mediante Apache Kafka y el acceso
a una base de datos PostgreSQL administrada mediante RDS.

Kafka complementa la infraestructura RabbitMQ existente.

## 2. Infraestructura AWS

- Región: us-east-1.
- Servidor EC2: andesstay-kafka-server.
- Tipo de instancia: t3.large.
- Sistema operativo: Ubuntu 24.04 LTS.
- Memoria RAM: 8 GiB nominales.
- Almacenamiento: 30 GB.
- Dirección IP privada: 172.31.45.111.
- Docker: 29.1.3.
- Docker Compose: 2.40.3.

La dirección IP pública debe consultarse en AWS antes
de establecer una conexión SSH.

## 3. Arquitectura Kafka

La infraestructura está compuesta por:

- 3 instancias ZooKeeper.
- 3 brokers Apache Kafka.
- 1 instancia Kafka UI.
- 1 red Docker.
- 9 volúmenes persistentes configurados.

Versiones:

- Confluent Platform: 7.6.1.
- ZooKeeper: 3.8.4.
- Kafka: 3.6-IV2.
- Kafka UI: 0.7.2.

Los servicios se ejecutan mediante Docker Compose.

## 4. Conexión Kafka desde AWS

Bootstrap servers privados:

172.31.45.111:29092,172.31.45.111:29093,172.31.45.111:29094

Configuración Spring Boot de referencia:

spring.kafka.bootstrap-servers=${KAFKA_BOOTSTRAP_SERVERS}
spring.kafka.producer.acks=all
spring.kafka.producer.properties.enable.idempotence=true

Variable de entorno:

KAFKA_BOOTSTRAP_SERVERS=172.31.45.111:29092,172.31.45.111:29093,172.31.45.111:29094

Los microservicios deben tener conectividad privada
hacia EC2 y autorización mediante grupos de seguridad.

Los puertos Kafka no deben exponerse públicamente.

## 5. Tópicos de negocio

### reservation-events

Eventos propuestos:

- RESERVATION_CREATED
- RESERVATION_CONFIRMED
- RESERVATION_CANCELLED

Clave propuesta: reservationId.

### catalog-events

Eventos propuestos:

- PROPERTY_CREATED
- PROPERTY_UPDATED
- PROPERTY_AVAILABILITY_CHANGED

Clave propuesta: propertyId.

### Configuración de ambos tópicos

- Particiones: 3.
- Factor de replicación: 3.
- Retención: 604800000 ms (7 días).
- Cleanup policy: delete.
- Minimum ISR: 2.

Los contratos JSON se encuentran en la carpeta contratos.

Los nombres y estructuras de los eventos deben validarse
durante la integración con los microservicios.

## 6. Base de datos PostgreSQL RDS

- Identificador: andesstay-postgres.
- Motor: PostgreSQL.
- Versión del servidor verificada: 18.7.
- Puerto: 5432.
- Base de datos: andesstay.
- Acceso público: deshabilitado.
- Conexión TLS: verificada desde EC2.

Endpoint:

andesstay-postgres.cqh2ccfek9w2.us-east-1.rds.amazonaws.com

Configuración Spring Boot de referencia:

spring.datasource.url=jdbc:postgresql://${DB_HOST}:5432/andesstay?sslmode=verify-full
spring.datasource.username=${DB_USERNAME}
spring.datasource.password=${DB_PASSWORD}

El certificado CA de AWS RDS debe estar disponible
para el controlador JDBC.

Las credenciales deben entregarse mediante un canal
privado. No deben almacenarse en GitHub.

Se recomienda utilizar usuarios de aplicación con
permisos limitados en lugar del usuario administrador.

El esquema y las entidades deben verificarse con
los microservicios existentes.

## 7. Acceso a Kafka UI

Kafka UI se encuentra disponible en EC2 mediante:

http://127.0.0.1:8088

Para acceder desde Windows, utilizar un túnel SSH:

ssh -i RUTA_CLAVE_PEM -N -L 127.0.0.1:18088:127.0.0.1:8088 ubuntu@IP_PUBLICA_EC2

Abrir en el navegador:

http://localhost:18088

No cerrar la terminal mientras se utiliza Kafka UI.

## 8. Administración de infraestructura

Desde Ubuntu:

cd ~/andesstay-infraestructura

Iniciar servicios:

docker compose -f docker-compose.cloud.yml up -d

Consultar estado:

docker compose -f docker-compose.cloud.yml ps

Consultar registros:

docker compose -f docker-compose.cloud.yml logs --tail=100

Crear tópicos:

bash crear-topicos.sh

Detener contenedores conservando datos:

docker compose -f docker-compose.cloud.yml stop

Reiniciar contenedores:

docker compose -f docker-compose.cloud.yml start

No utilizar docker compose down -v, ya que elimina
los volúmenes persistentes.

## 9. Pruebas realizadas

### Entorno local

- Registro de tres brokers Kafka.
- Elección de líder ZooKeeper.
- Creación y configuración de tópicos.
- Producción y consumo de eventos.
- Verificación de offsets y consumer lag.
- Tolerancia al fallo de un broker.
- Recuperación de réplicas.
- Persistencia después de recrear contenedores.
- Creación, modificación y eliminación de tópicos.

### Entorno AWS

- Despliegue de siete contenedores.
- Tres ZooKeeper sincronizados.
- Tres brokers operativos.
- Dos tópicos de negocio.
- Seis particiones de negocio.
- Dieciocho réplicas sincronizadas.
- Kafka UI disponible mediante SSH.
- Producción de tres mensajes de prueba.
- Consumo de los tres mensajes.
- Consumer lag final igual a cero.
- Conexión PostgreSQL mediante TLS.
- Eliminación de recursos temporales de prueba.

Los mensajes Cloud se enviaron a una sola partición.
La distribución efectiva entre todas las particiones
queda pendiente de demostración.

## 10. Seguridad

- PostgreSQL sin acceso público.
- Kafka mediante direcciones privadas.
- Kafka UI mediante túnel SSH.
- Credenciales fuera del repositorio.
- Claves privadas excluidas mediante gitignore.
- Volúmenes persistentes.
- Grupos de seguridad con acceso restringido.

Kafka utiliza PLAINTEXT dentro de la red privada.
No debe exponerse directamente a Internet.

## 11. Responsabilidades de integración

### Infraestructura - Lucia

- Docker Compose.
- ZooKeeper.
- Kafka Brokers.
- Configuración de tópicos.
- Kafka UI.
- PostgreSQL RDS.
- Despliegue AWS.
- Pruebas y documentación de infraestructura.

### Backend - Alexis

- Configuración Spring Kafka.
- Productores y consumidores.
- DTO y contratos de eventos.
- Kafka AdminClient.
- Manejo de errores y reintentos.
- Integración PostgreSQL.
- Pruebas funcionales entre microservicios.

### Frontend e integración - Cristian

- Integración frontend.
- API Manager.
- IDaaS y autenticación.
- Infraestructura RabbitMQ asignada.
- Despliegue frontend.
- Validación de flujos de usuario.

## 12. Limitaciones

Los tres brokers y los tres ZooKeeper comparten una
misma instancia EC2.

La arquitectura permite tolerancia a fallos individuales
de contenedores, pero no garantiza disponibilidad ante
la caída completa del servidor.

La integración funcional con los microservicios todavía
debe realizarse y verificarse.

## 13. Control de costos AWS

Consultar periódicamente el presupuesto de Learner Lab.

Coordinar con el equipo antes de detener EC2 o RDS.

Detener los contenedores no detiene la facturación de EC2.

El almacenamiento puede continuar generando costos
aunque las instancias estén detenidas.

No eliminar recursos AWS sin autorización del equipo.

## 14. Repositorio

https://github.com/kodevlyu/andesstay-infraestructura

Los archivos de infraestructura, scripts y contratos
se mantienen versionados en GitHub.
