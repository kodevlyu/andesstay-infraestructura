
$ErrorActionPreference = "Stop"

$container = "andesstay-kafka-1"
$bootstrap = "kafka-1:9092"

$topics = @(
    "reservation-events",
    "catalog-events"
)

Write-Host "========================================"
Write-Host "ANDESSTAY - CONFIGURACION DE TOPICOS"
Write-Host "========================================"

foreach ($topic in $topics) {

    Write-Host ""
    Write-Host "Creando topico: $topic" -ForegroundColor Cyan

    docker exec $container kafka-topics `
        --bootstrap-server $bootstrap `
        --create `
        --if-not-exists `
        --topic $topic `
        --partitions 3 `
        --replication-factor 3 `
        --config retention.ms=604800000 `
        --config cleanup.policy=delete `
        --config min.insync.replicas=2

    if ($LASTEXITCODE -ne 0) {
        throw "Error al crear el topico $topic"
    }

    Write-Host "Topico disponible: $topic" -ForegroundColor Green
}

Write-Host ""
Write-Host "LISTADO DE TOPICOS" -ForegroundColor Cyan

docker exec $container kafka-topics `
    --bootstrap-server $bootstrap `
    --list

if ($LASTEXITCODE -ne 0) {
    throw "Error al listar los topicos"
}

foreach ($topic in $topics) {

    Write-Host ""
    Write-Host "DETALLE: $topic" -ForegroundColor Cyan

    docker exec $container kafka-topics `
        --bootstrap-server $bootstrap `
        --describe `
        --topic $topic

    if ($LASTEXITCODE -ne 0) {
        throw "Error al consultar el topico $topic"
    }
}

Write-Host ""
Write-Host "Proceso finalizado correctamente." -ForegroundColor Green

