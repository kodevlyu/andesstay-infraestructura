#!/usr/bin/env bash

set -euo pipefail

CONTAINER="andesstay-kafka-1"
BOOTSTRAP="kafka-1:9092,kafka-2:9092,kafka-3:9092"

TOPICS=("reservation-events" "catalog-events")

echo "======================================"
echo " ANDESSTAY - CREACION DE TOPICOS KAFKA"
echo "======================================"

for TOPIC in "${TOPICS[@]}"; do

    echo "Creando topico: $TOPIC"

    docker exec "$CONTAINER" kafka-topics \
        --bootstrap-server "$BOOTSTRAP" \
        --create \
        --if-not-exists \
        --topic "$TOPIC" \
        --partitions 3 \
        --replication-factor 3 \
        --config retention.ms=604800000 \
        --config cleanup.policy=delete \
        --config min.insync.replicas=2

done

echo ""
echo "========== TOPICOS DISPONIBLES =========="

docker exec "$CONTAINER" kafka-topics \
    --bootstrap-server "$BOOTSTRAP" \
    --list

for TOPIC in "${TOPICS[@]}"; do

    echo ""
    echo "========== $TOPIC =========="

    docker exec "$CONTAINER" kafka-topics \
        --bootstrap-server "$BOOTSTRAP" \
        --describe \
        --topic "$TOPIC"

done

echo ""
echo "Creacion y verificacion finalizadas."
