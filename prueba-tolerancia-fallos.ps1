
$ErrorActionPreference = "Stop"

$container = "andesstay-kafka-1"
$bootstrap = "kafka-1:9092,kafka-2:9092"
$topic = "reservation-events"
$runId = [Guid]::NewGuid().ToString("N")

function Invoke-Docker {
    param(
        [string[]]$Arguments
    )

    docker @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "Error al ejecutar comando Docker."
    }
}

Write-Host "========================================"
Write-Host "ANDESSTAY - TOLERANCIA A FALLOS"
Write-Host "========================================"

Write-Host ""
Write-Host "1. ESTADO INICIAL DEL CLUSTER" -ForegroundColor Cyan

Invoke-Docker -Arguments @(
    "compose", "ps"
)

Invoke-Docker -Arguments @(
    "exec", $container,
    "kafka-topics",
    "--bootstrap-server", $bootstrap,
    "--describe",
    "--topic", $topic
)

try {

    Write-Host ""
    Write-Host "2. DETENIENDO BROKER 3" -ForegroundColor Yellow

    Invoke-Docker -Arguments @(
        "compose", "stop", "kafka-3"
    )

    Start-Sleep -Seconds 20

    Write-Host ""
    Write-Host "3. VERIFICANDO CLUSTER DEGRADADO" -ForegroundColor Cyan

    Invoke-Docker -Arguments @(
        "compose", "ps", "-a"
    )

    Invoke-Docker -Arguments @(
        "exec", $container,
        "kafka-topics",
        "--bootstrap-server", $bootstrap,
        "--describe",
        "--topic", $topic
    )

    Write-Host ""
    Write-Host "4. PRODUCIENDO EVENTO CON DOS BROKERS" -ForegroundColor Cyan

    $event = @{
        eventId = $runId
        eventType = "INFRASTRUCTURE_TEST"
        aggregateId = "TEST-FAILOVER"
        timestamp = [DateTime]::UtcNow.ToString("o")
        test = $true
        scenario = "BROKER_3_OFFLINE"
    }

    $json = $event | ConvertTo-Json -Compress
    $message = "TEST-FAILOVER|$json"

    $message | docker exec -i $container `
        kafka-console-producer `
        --bootstrap-server $bootstrap `
        --topic $topic `
        --property "parse.key=true" `
        --property "key.separator=|" `
        --producer-property "acks=all" `
        --producer-property "enable.idempotence=true" `
        --producer-property "delivery.timeout.ms=30000" `
        --producer-property "request.timeout.ms=10000"

    if ($LASTEXITCODE -ne 0) {
        throw "Error durante la produccion."
    }

    Write-Host ""
    Write-Host "5. VERIFICANDO MENSAJE PUBLICADO" -ForegroundColor Cyan

    $messages = docker exec $container `
        kafka-console-consumer `
        --bootstrap-server $bootstrap `
        --topic $topic `
        --from-beginning `
        --timeout-ms 10000

    $messages | ForEach-Object {
        Write-Host $_
    }

    if (($messages -join "`n") -notmatch $runId) {
        throw "No se encontro el evento de tolerancia a fallos."
    }

    Write-Host ""
    Write-Host "Evento producido y recuperado correctamente." `
        -ForegroundColor Green

}
finally {

    Write-Host ""
    Write-Host "6. RECUPERANDO BROKER 3" -ForegroundColor Cyan

    Invoke-Docker -Arguments @(
        "compose", "start", "kafka-3"
    )

    Start-Sleep -Seconds 30

    Write-Host ""
    Write-Host "7. VERIFICANDO RECUPERACION" -ForegroundColor Cyan

    Invoke-Docker -Arguments @(
        "compose", "ps"
    )

    Invoke-Docker -Arguments @(
        "exec", $container,
        "kafka-topics",
        "--bootstrap-server", $bootstrap,
        "--describe",
        "--topic", "reservation-events"
    )

    Invoke-Docker -Arguments @(
        "exec", $container,
        "kafka-topics",
        "--bootstrap-server", $bootstrap,
        "--describe",
        "--topic", "catalog-events"
    )
}

Write-Host ""
Write-Host "========================================"
Write-Host "PRUEBA FINALIZADA" -ForegroundColor Green
Write-Host "Identificador: $runId"
Write-Host "========================================"
