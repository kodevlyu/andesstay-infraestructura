
$ErrorActionPreference = "Stop"

$container = "andesstay-kafka-1"
$bootstrap = "kafka-1:9092,kafka-2:9092,kafka-3:9092"

function Invoke-Docker {
    param(
        [string[]]$Arguments
    )

    docker @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "Error al ejecutar comando Docker."
    }
}

function Get-TopicOffsets {
    param(
        [string]$Topic
    )

    $result = docker exec $container `
        kafka-get-offsets `
        --bootstrap-server $bootstrap `
        --topic $Topic `
        --time -1

    if ($LASTEXITCODE -ne 0) {
        throw "Error al consultar offsets de $Topic"
    }

    return ($result | Sort-Object)
}

$topics = @(
    "reservation-events",
    "catalog-events"
)

$before = @{}

Write-Host "========================================"
Write-Host "ANDESSTAY - PRUEBA DE PERSISTENCIA"
Write-Host "========================================"

Write-Host ""
Write-Host "1. ESTADO ANTES DEL REINICIO" `
    -ForegroundColor Cyan

foreach ($topic in $topics) {
    $before[$topic] = @(Get-TopicOffsets -Topic $topic)
    $before[$topic] | ForEach-Object {
        Write-Host $_
    }
}

Write-Host ""
Write-Host "2. VOLUMENES EXISTENTES" `
    -ForegroundColor Cyan

Invoke-Docker -Arguments @(
    "volume", "ls",
    "--filter", "label=com.docker.compose.project=andesstay-infraestructura"
)

Write-Host ""
Write-Host "3. DETENIENDO INFRAESTRUCTURA" `
    -ForegroundColor Yellow

try {
    Invoke-Docker -Arguments @(
        "compose", "down"
    )
}
finally {
    Write-Host ""
    Write-Host "4. RECREANDO CONTENEDORES" `
        -ForegroundColor Cyan

    Invoke-Docker -Arguments @(
        "compose", "up", "-d"
    )
}

Write-Host ""
Write-Host "5. ESPERANDO DISPONIBILIDAD DE KAFKA" `
    -ForegroundColor Cyan

$ready = $false

for ($attempt = 1; $attempt -le 12; $attempt++) {

    Start-Sleep -Seconds 10

    try {
        $null = Get-TopicOffsets -Topic "reservation-events"
        $ready = $true
        break
    }
    catch {
        Write-Host "Esperando Kafka. Intento $attempt de 12."
    }
}

if (-not $ready) {
    throw "Kafka no estuvo disponible a tiempo."
}

Write-Host ""
Write-Host "6. VERIFICANDO CONTENEDORES" `
    -ForegroundColor Cyan

Invoke-Docker -Arguments @(
    "compose", "ps"
)

Write-Host ""
Write-Host "7. VERIFICANDO TOPICOS" `
    -ForegroundColor Cyan

Invoke-Docker -Arguments @(
    "exec", $container,
    "kafka-topics",
    "--bootstrap-server", $bootstrap,
    "--list"
)

Write-Host ""
Write-Host "8. COMPARANDO OFFSETS" `
    -ForegroundColor Cyan

foreach ($topic in $topics) {

    $after = @(Get-TopicOffsets -Topic $topic)

    Write-Host ""
    Write-Host "Topico: $topic"

    $after | ForEach-Object {
        Write-Host $_
    }

    $difference = Compare-Object `
        -ReferenceObject $before[$topic] `
        -DifferenceObject $after

    if ($difference) {
        throw "Los offsets cambiaron en $topic"
    }

    Write-Host "Offsets conservados correctamente." `
        -ForegroundColor Green
}

Write-Host ""
Write-Host "9. VERIFICANDO CONSUMER GROUPS" `
    -ForegroundColor Cyan

Invoke-Docker -Arguments @(
    "exec", $container,
    "kafka-consumer-groups",
    "--bootstrap-server", $bootstrap,
    "--all-groups",
    "--describe"
)

Write-Host ""
Write-Host "10. VERIFICANDO REPLICAS" `
    -ForegroundColor Cyan

foreach ($topic in $topics) {

    Invoke-Docker -Arguments @(
        "exec", $container,
        "kafka-topics",
        "--bootstrap-server", $bootstrap,
        "--describe",
        "--topic", $topic
    )
}

Write-Host ""
Write-Host "========================================"
Write-Host "OFFSETS DE TOPICOS CONSERVADOS" `
    -ForegroundColor Green
Write-Host "Revisar grupos y replicas en la salida."
Write-Host "========================================"
