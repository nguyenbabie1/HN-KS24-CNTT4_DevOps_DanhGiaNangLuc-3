#!/bin/sh
set -eu

if docker container inspect pg-csv >/dev/null 2>&1; then
    docker stop pg-csv >/dev/null
    docker rm pg-csv >/dev/null
fi

docker run -d --name pg-csv --restart unless-stopped \
    -p 5435:5432 \
    -e POSTGRES_DB=baocao \
    -e POSTGRES_USER=baocao \
    -e POSTGRES_PASSWORD=csv2026 \
    --mount type=volume,source=pgdata-csv,target=/var/lib/postgresql/data \
    postgres:15-alpine

# The final server opens TCP after the initial database has been created.
attempt=0
until docker exec pg-csv pg_isready -q -h 127.0.0.1 -U baocao -d baocao; do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 90 ]; then
        echo "PostgreSQL did not become ready in time" >&2
        exit 1
    fi
    sleep 1
done
