#!/bin/bash

set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_dir=$(cd -- "$script_dir/.." && pwd)
image_name="heasoft-conda"

usage() {
	printf 'Usage: %s {build|run}\n' "$(basename "$0")"
}

case "${1:-}" in
	build)
		docker build \
			--build-arg UID="$(id -u)" \
			--build-arg GID="$(id -g)" \
			--tag "$image_name" \
			--network=host \
			"$repo_dir"
		;;
	run)
		shift
		docker run --rm -it \
			--volume "$repo_dir:/work" \
			--network=host \
			"$image_name" "$@"
		;;
	-h|--help)
		usage
		;;
	*)
		usage >&2
		exit 2
		;;
esac
