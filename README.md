
# AndesStay - Infraestructura Cloud Native

Repositorio de infraestructura del proyecto AndesStay.

Desarrollo Cloud Native I
Duoc UC - Evaluaciones Parciales 5 y 6

## Descripcion

Infraestructura de mensajeria distribuida basada en
Apache Kafka, ZooKeeper y Docker Compose.

El objetivo es proporcionar comunicacion asincrona,
persistencia, replicacion y monitoreo para los
microservicios de AndesStay.

Kafka complementa la infraestructura RabbitMQ existente.

## Tecnologias

- Apache Kafka
- Apache ZooKeeper
- Docker
- Docker Compose
- Kafka UI
- PowerShell
- PostgreSQL
- AWS EC2 y RDS (despliegue pendiente)

## Arquitectura local

- 3 servidores ZooKeeper.
- 3 brokers Kafka.
- 1 instancia Kafka UI.
- 9 volumenes persistentes.
- 2 topicos de negocio.

## Requisitos

- Docker Desktop.
- Docker Compose.
- Git.
- PowerShell.
- Memoria suficiente para ejecutar los siete contenedores.

## Iniciar infraestructura

Ejecutar desde la carpeta principal:

```powershell
docker compose up -d
docker compose ps
```

Esperar a que los brokers esten disponibles.

## Crear topicos

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\crear-topicos.ps1
```

## Topicos de negocio

| Topico | Particiones | Replicacion |
|---|---:|---:|
| reservation-events | 3 | 3 |
| catalog-events | 3 | 3 |

Configuracion:

- Retencion: 7 dias.
- Cleanup policy: delete.
- Minimo de replicas sincronizadas: 2.

## Conexion Kafka

Aplicaciones locales:

localhost:29092,localhost:29093,localhost:29094

Aplicaciones Docker conectadas a la red del proyecto:

kafka-1:9092,kafka-2:9092,kafka-3:9092

Red Docker:

andesstay-infraestructura_andesstay-network

## Monitoreo

Kafka UI:

http://localhost:8088

Permite consultar brokers, topicos, particiones,
mensajes, consumer groups, offsets y lag.

## Pruebas de infraestructura

Produccion y consumo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pruebas-kafka.ps1
```

Tolerancia a fallos:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\prueba-tolerancia-fallos.ps1
```

Persistencia:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\prueba-persistencia.ps1
```

Ejecutar estas pruebas solamente en un entorno de pruebas.

## Administracion Kafka

Listar topicos:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\administrar-kafka.ps1 -Accion listar
```

Consultar consumer groups:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\administrar-kafka.ps1 -Accion grupos
```

Consultar offsets y lag:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\administrar-kafka.ps1 -Accion lag
```

El script tambien permite crear, consultar, modificar
la retencion y eliminar topicos no protegidos.

## Resultados de pruebas

- Tres brokers operativos.
- Tres servidores ZooKeeper operativos.
- Produccion y consumo de seis eventos de negocio simulados.
- Consumer groups y offsets verificados.
- Lag inicial de cero mensajes.
- Produccion durante la caida de un broker.
- Recuperacion del broker detenido.
- Dieciocho replicas sincronizadas en topicos de negocio.
- Persistencia de offsets tras recrear contenedores.
- Administracion de topicos verificada.

El evento adicional de tolerancia a fallos genero
un lag de uno en el grupo de reservas original.

## Documentacion

- docs/INTEGRACION-KAFKA.md
- contratos/reservation-event.json
- contratos/catalog-event.json
- evidencias/

Los contratos JSON son propuestas de integracion
pendientes de validacion con los DTO del backend.

## Seguridad

No almacenar credenciales en GitHub.

Utilizar .env.example como referencia.

El entorno Kafka local utiliza PLAINTEXT y no debe
exponerse directamente a Internet.

## Detener infraestructura

```powershell
docker compose down
```

No utilizar docker compose down -v si se desea
conservar la informacion persistente.

## Estado del proyecto

- Infraestructura Kafka local: completada.
- Pruebas de infraestructura: completadas.
- Administracion Kafka: completada.
- Integracion con Spring Boot: pendiente.
- PostgreSQL AWS RDS: pendiente.
- Despliegue Cloud: pendiente.

## Equipo

- Lucia Salazar: infraestructura, Kafka y base de datos.
- Alexis: backend e integracion de eventos.
- Cristian: frontend, API Manager, IDaaS y RabbitMQ.
