#!/bin/sh
set -eu

usage() {
    printf '%s\n' 'Usage: sh push-image.sh REGISTRY REPOSITORY [TAG [SOURCE_IMAGE]]' \
        'Example: sh push-image.sh docker.io myteam/spring-guide-demo' \
        'Defaults: TAG=1.0.0, SOURCE_IMAGE=spring-guide-demo:1.0.0'
}

case "${1-}" in
    -h|--help) usage; exit 0 ;;
esac
if [ "$#" -lt 2 ]  [ "$#" -gt 4 ]; then
    usage >&2
    exit 2
fi

registry=$1
repository=$2
tag=${3-1.0.0}
source_image=${4-spring-guide-demo:1.0.0}

case "$registry" in
    ''|*/*|*@*|*[[:space:]]*)
        printf '%s\n' 'Use a registry hostname with an optional port.' >&2
        exit 2
        ;;
    localhost|*.*|*:*) ;;
    *)
        printf '%s\n' 'Use a fully qualified registry hostname, such as docker.io or registry.example.com:5000.' >&2
        exit 2
        ;;
esac
if [ -z "$repository" ]  [ -z "$tag" ] || [ -z "$source_image" ]; then
    usage >&2
    exit 2
fi
if ! command -v docker >/dev/null 2>&1; then
    printf '%s\n' 'Docker CLI is required.' >&2
    exit 1
fi

target_image="$registry/$repository:$tag"

if ! docker image inspect --format '{{.Id}}' -- "$source_image" >/dev/null; then
    printf "Build or load the local image '%s' before pushing.\n" "$source_image" >&2
    exit 1
fi
docker image tag -- "$source_image" "$target_image"
docker image push -- "$target_image"
printf 'Pushed %s\n' "$target_image"
