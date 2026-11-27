
param(
    [ValidateSet(
        "estado",
        "listar",
        "detalle",
        "crear",
        "modificar",
        "eliminar",
        "grupos",
        "lag",
        "configuracion"
    )]
    [string]$Accion = "estado",

    [string]$Topico = "",

    [string]$Grupo = "",

    [int]$Particiones = 3,

    [long]$RetencionMs = 604800000
)

$ErrorActionPreference = "Stop"

$container = "andesstay-kafka-1"
$bootstrap = "kafka-1:9092,kafka-2:9092,kafka-3:9092"

function Invoke-Kafka {
    param(
        [string[]]$Arguments
    )

    docker exec $container @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "Error al ejecutar comando Kafka."
    }
}

function Assert-Topic {
    if ([string]::IsNullOrWhiteSpace($Topico)) {
        throw "Debes indicar el parametro -Topico."
    }

    if ($Topico -notmatch '^[a-zA-Z0-9._-]+$') {
        throw "Nombre de topico invalido."
    }
}

Write-Host "========================================"
Write-Host "ANDESSTAY - ADMINISTRACION KAFKA"
Write-Host "Accion: $Accion"
Write-Host "========================================"

switch ($Accion) {

    "estado" {

        docker compose ps

        Invoke-Kafka -Arguments @(
            "kafka-broker-api-versions",
            "--bootstrap-server", $bootstrap
        )
    }

    "listar" {

        Invoke-Kafka -Arguments @(
            "kafka-topics",
            "--bootstrap-server", $bootstrap,
            "--list"
        )
    }

    "detalle" {

        Assert-Topic

        Invoke-Kafka -Arguments @(
            "kafka-topics",
            "--bootstrap-server", $bootstrap,
            "--describe",
            "--topic", $Topico
        )
    }

    "crear" {

        Assert-Topic

        if ($Particiones -lt 1) {
            throw "Cantidad de particiones invalida."
        }

        Invoke-Kafka -Arguments @(
            "kafka-topics",
            "--bootstrap-server", $bootstrap,
            "--create",
            "--if-not-exists",
            "--topic", $Topico,
            "--partitions", "$Particiones",
            "--replication-factor", "3",
            "--config", "retention.ms=$RetencionMs",
            "--config", "cleanup.policy=delete",
            "--config", "min.insync.replicas=2"
        )
    }

    "modificar" {

        Assert-Topic

        Invoke-Kafka -Arguments @(
            "kafka-configs",
            "--bootstrap-server", $bootstrap,
            "--entity-type", "topics",
            "--entity-name", $Topico,
            "--alter",
            "--add-config", "retention.ms=$RetencionMs"
        )
    }

    "eliminar" {

        Assert-Topic

        $protectedTopics = @(
            "reservation-events",
            "catalog-events"
        )

        if (
            $Topico -in $protectedTopics -or
            $Topico.StartsWith("__")
        ) {
            throw "No se permite eliminar topicos protegidos."
        }

        $confirmation = Read-Host "Escribe ELIMINAR para confirmar"

        if ($confirmation -cne "ELIMINAR") {
            Write-Host "Operacion cancelada."
            exit 0
        }

        Invoke-Kafka -Arguments @(
            "kafka-topics",
            "--bootstrap-server", $bootstrap,
            "--delete",
            "--topic", $Topico
        )
    }

    "grupos" {

        Invoke-Kafka -Arguments @(
            "kafka-consumer-groups",
            "--bootstrap-server", $bootstrap,
            "--list"
        )
    }

    "lag" {

        if ([string]::IsNullOrWhiteSpace($Grupo)) {

            Invoke-Kafka -Arguments @(
                "kafka-consumer-groups",
                "--bootstrap-server", $bootstrap,
                "--all-groups",
                "--describe"
            )

        }
        else {

            Invoke-Kafka -Arguments @(
                "kafka-consumer-groups",
                "--bootstrap-server", $bootstrap,
                "--group", $Grupo,
                "--describe"
            )
        }
    }

    "configuracion" {

        Assert-Topic

        Invoke-Kafka -Arguments @(
            "kafka-configs",
            "--bootstrap-server", $bootstrap,
            "--entity-type", "topics",
            "--entity-name", $Topico,
            "--describe"
        )
    }
}

Write-Host ""
Write-Host "Operacion finalizada." -ForegroundColor Green
