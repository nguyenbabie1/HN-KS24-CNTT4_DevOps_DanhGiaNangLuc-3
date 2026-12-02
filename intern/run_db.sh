#!/bin/sh
set -eu

if docker container inspect pg-csv >/dev/null 2>&1; then
    docker rm -f pg-csv >/dev/null
fi

docker run -d --name pg-csv --restart unless-stopped \
    -p 5435:5432 \
    -e POSTGRES_DB=baocao \
    -e POSTGRES_USER=baocao \
    -e POSTGRES_PASSWORD=csv2026 \
    --mount type=volume,source=pgdata-csv,target=/var/lib/postgresql/data \
    postgres:15-alpine
