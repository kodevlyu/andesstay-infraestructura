
$ErrorActionPreference = "Stop"

$container = "andesstay-kafka-1"
$bootstrap = "kafka-1:9092,kafka-2:9092,kafka-3:9092"
$runId = [Guid]::NewGuid().ToString("N").Substring(0, 8)

$reservationGroup = "andesstay-test-reservations-$runId"
$catalogGroup = "andesstay-test-catalog-$runId"

function Invoke-Kafka {
    param(
        [string[]]$Arguments
    )

    docker exec $container @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "Error al ejecutar comando Kafka."
    }
}

function Send-KafkaEvents {
    param(
        [string]$Topic,
        [array]$Events
    )

    foreach ($event in $Events) {

        $event.eventId = [Guid]::NewGuid().ToString()
        $event.timestamp = [DateTime]::UtcNow.ToString("o")
        $event.testRunId = $runId
        $event.test = $true

        $json = $event | ConvertTo-Json -Compress -Depth 5
        $message = "$($event.aggregateId)|$json"

        $message | docker exec -i $container `
            kafka-console-producer `
            --bootstrap-server $bootstrap `
            --topic $Topic `
            --property "parse.key=true" `
            --property "key.separator=|" `
            --producer-property "acks=all" `
            --producer-property "enable.idempotence=true"

        if ($LASTEXITCODE -ne 0) {
            throw "Error al producir evento en $Topic"
        }

        Write-Host "Evento enviado: $($event.eventType)" `
            -ForegroundColor Green
    }
}

$reservationEvents = @(
    @{
        eventType = "RESERVATION_CREATED"
        aggregateId = "TEST-RES-001"
        reservationId = "TEST-RES-001"
        propertyId = "TEST-PROP-001"
        status = "PENDING"
    },
    @{
        eventType = "RESERVATION_CONFIRMED"
        aggregateId = "TEST-RES-001"
        reservationId = "TEST-RES-001"
        propertyId = "TEST-PROP-001"
        status = "CONFIRMED"
    },
    @{
        eventType = "RESERVATION_CANCELLED"
        aggregateId = "TEST-RES-001"
        reservationId = "TEST-RES-001"
        propertyId = "TEST-PROP-001"
        status = "CANCELLED"
    }
)

$catalogEvents = @(
    @{
        eventType = "PROPERTY_CREATED"
        aggregateId = "TEST-PROP-001"
        propertyId = "TEST-PROP-001"
        name = "Cabana AndesStay"
        available = $true
    },
    @{
        eventType = "PROPERTY_UPDATED"
        aggregateId = "TEST-PROP-001"
        propertyId = "TEST-PROP-001"
        name = "Cabana AndesStay Actualizada"
        available = $true
    },
    @{
        eventType = "PROPERTY_AVAILABILITY_CHANGED"
        aggregateId = "TEST-PROP-001"
        propertyId = "TEST-PROP-001"
        available = $false
    }
)

Write-Host "========================================"
Write-Host "ANDESSTAY - PRUEBAS DE KAFKA"
Write-Host "========================================"
Write-Host "Identificador de prueba: $runId"

Write-Host ""
Write-Host "1. PRODUCCION DE EVENTOS DE RESERVAS" `
    -ForegroundColor Cyan

Send-KafkaEvents `
    -Topic "reservation-events" `
    -Events $reservationEvents

Write-Host ""
Write-Host "2. PRODUCCION DE EVENTOS DE CATALOGO" `
    -ForegroundColor Cyan

Send-KafkaEvents `
    -Topic "catalog-events" `
    -Events $catalogEvents

Write-Host ""
Write-Host "3. CONSUMO DE EVENTOS DE RESERVAS" `
    -ForegroundColor Cyan

Invoke-Kafka -Arguments @(
    "kafka-console-consumer",
    "--bootstrap-server", $bootstrap,
    "--topic", "reservation-events",
    "--group", $reservationGroup,
    "--from-beginning",
    "--max-messages", "3",
    "--timeout-ms", "30000",
    "--property", "print.key=true",
    "--property", "print.partition=true",
    "--property", "print.offset=true",
    "--consumer-property", "enable.auto.commit=true",
    "--consumer-property", "auto.commit.interval.ms=1000"
)

Write-Host ""
Write-Host "4. CONSUMO DE EVENTOS DE CATALOGO" `
    -ForegroundColor Cyan

Invoke-Kafka -Arguments @(
    "kafka-console-consumer",
    "--bootstrap-server", $bootstrap,
    "--topic", "catalog-events",
    "--group", $catalogGroup,
    "--from-beginning",
    "--max-messages", "3",
    "--timeout-ms", "30000",
    "--property", "print.key=true",
    "--property", "print.partition=true",
    "--property", "print.offset=true",
    "--consumer-property", "enable.auto.commit=true",
    "--consumer-property", "auto.commit.interval.ms=1000"
)

Write-Host ""
Write-Host "5. LISTADO DE CONSUMER GROUPS" `
    -ForegroundColor Cyan

Invoke-Kafka -Arguments @(
    "kafka-consumer-groups",
    "--bootstrap-server", $bootstrap,
    "--list"
)

Write-Host ""
Write-Host "6. OFFSETS Y LAG DE RESERVAS" `
    -ForegroundColor Cyan

Invoke-Kafka -Arguments @(
    "kafka-consumer-groups",
    "--bootstrap-server", $bootstrap,
    "--describe",
    "--group", $reservationGroup
)

Write-Host ""
Write-Host "7. OFFSETS Y LAG DE CATALOGO" `
    -ForegroundColor Cyan

Invoke-Kafka -Arguments @(
    "kafka-consumer-groups",
    "--bootstrap-server", $bootstrap,
    "--describe",
    "--group", $catalogGroup
)

Write-Host ""
Write-Host "========================================"
Write-Host "PRUEBAS FINALIZADAS" -ForegroundColor Green
Write-Host "Grupo reservas: $reservationGroup"
Write-Host "Grupo catalogo: $catalogGroup"
Write-Host "========================================"

