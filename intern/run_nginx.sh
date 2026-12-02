#!/bin/sh
set -eu

site_dir=$(cd "$(dirname "$0")/site" && pwd)
if command -v cygpath >/dev/null 2>&1; then
    site_dir=$(cygpath -m "$site_dir")
    export MSYS_NO_PATHCONV=1
fi

if docker container inspect nginx-tinh >/dev/null 2>&1; then
    docker rm -f nginx-tinh >/dev/null
fi

docker run -d --name nginx-tinh --restart always \
    -p 8083:80 \
    --mount "type=bind,source=$site_dir,target=/usr/share/nginx/html,readonly" \
    nginx:1.26-alpine
