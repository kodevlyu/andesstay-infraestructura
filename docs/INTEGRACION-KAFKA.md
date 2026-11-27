
# AndesStay - Integracion Kafka

## 1. Objetivo

Proporcionar una infraestructura de mensajeria distribuida
para la comunicacion asincrona entre los microservicios
de reservas y catalogo de AndesStay.

Kafka complementa la infraestructura RabbitMQ existente.

## 2. Infraestructura

- 3 servidores ZooKeeper.
- 3 brokers Apache Kafka.
- Kafka UI para administracion y monitoreo.
- Docker Compose.
- Volumenes persistentes.
- Confluent Platform 7.6.1.
- Kafka UI 0.7.2.

## 3. Conexiones locales

Desde aplicaciones ejecutadas directamente en el computador:

localhost:29092,localhost:29093,localhost:29094

Desde contenedores conectados a la red de AndesStay:

kafka-1:9092,kafka-2:9092,kafka-3:9092

Red Docker:

andesstay-infraestructura_andesstay-network

Kafka UI:

http://localhost:8088

## 4. Topicos

### reservation-events

Eventos relacionados con el ciclo de vida de las reservas.

Eventos propuestos:

- RESERVATION_CREATED
- RESERVATION_CONFIRMED
- RESERVATION_CANCELLED

Clave del mensaje:

reservationId

### catalog-events

Eventos relacionados con las propiedades del catalogo.

Eventos propuestos:

- PROPERTY_CREATED
- PROPERTY_UPDATED
- PROPERTY_AVAILABILITY_CHANGED

Clave del mensaje:

propertyId

## 5. Configuracion de topicos

Ambos topicos utilizan:

- Particiones: 3.
- Factor de replicacion: 3.
- Retencion: 604800000 ms (7 dias).
- Politica de limpieza: delete.
- Minimo de replicas sincronizadas: 2.

La clave permite mantener el orden de los eventos
asociados a una misma entidad dentro de una particion.

## 6. Contrato de eventos

Formato: JSON.

Campos comunes propuestos:

- eventId: identificador unico del evento.
- eventType: tipo de evento.
- aggregateId: identificador de la entidad.
- timestamp: fecha y hora UTC en formato ISO 8601.

Los ejemplos estan disponibles en la carpeta contratos.

Los DTO definitivos deben acordarse con el responsable
del backend y ajustarse al modelo de datos existente.

## 7. Consumer Groups propuestos

- andesstay-reservations-group
- andesstay-catalog-group

Los grupos deben asignarse segun el microservicio
consumidor y su responsabilidad de negocio.

Instancias del mismo consumidor deben compartir group.id.

Consumidores independientes que necesiten recibir todos
los eventos deben utilizar grupos diferentes.

## 8. Configuracion recomendada del productor

- acks: all.
- enable.idempotence: true.
- Key serializer: StringSerializer.
- Value serializer: JSON.

## 9. Configuracion recomendada del consumidor

- Key deserializer: StringDeserializer.
- Value deserializer: JSON.
- Manejo de errores.
- Reintentos controlados.
- Registro de eventos y excepciones.
- Confirmacion de offsets segun procesamiento exitoso.

La idempotencia del productor no reemplaza la necesidad
de controlar eventos duplicados en los consumidores.

## 10. Pruebas realizadas

- Creacion de topicos.
- Produccion y consumo de eventos JSON.
- Consulta de consumer groups.
- Verificacion de offsets y lag.
- Tolerancia a la caida de un broker.
- Recuperacion y sincronizacion de replicas.
- Persistencia de offsets tras recrear contenedores.
- Creacion, modificacion y eliminacion de topicos.

## 11. Consideraciones

Los mensajes utilizados durante las pruebas de
infraestructura contienen el campo test=true.

Estos mensajes no representan operaciones reales
del sistema y no deben generar cambios de negocio.

El entorno local utiliza PLAINTEXT y no debe exponerse
directamente a Internet.

La tolerancia a fallos fue comprobada a nivel de
contenedores dentro de una misma maquina.

Las conexiones Cloud se documentaran despues
del despliegue en AWS.

## 12. Responsabilidades

Infraestructura:

- ZooKeeper.
- Kafka.
- Docker Compose.
- Topicos.
- Persistencia.
- Monitoreo.
- Despliegue Cloud.

Backend:

- Productores Spring Boot.
- Consumidores Spring Boot.
- DTO de eventos.
- Administracion mediante Kafka AdminClient.
- Manejo de errores y reintentos.
- Integracion con la logica de negocio.
