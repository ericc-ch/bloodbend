set -euo pipefail

binary=$(realpath "$1")
check=$(realpath "$(dirname "$0")/distro-check.sh")
engine=$(command -v docker || command -v podman)
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

on() {
  local image=$1 install=$2 types=$3
  "$engine" run --rm --cap-add SYS_NICE -v "$binary:/usr/local/bin/bloodbend:ro" -v "$check:/check.sh:ro" "$image" sh -c "$install && exec bash /check.sh $types"
}

on docker.io/library/debian:13-slim \
  "apt-get update -q && apt-get install -qy --no-install-recommends at-spi2-core dbus dbus-daemon fonts-dejavu-core sway zenity" \
  "wland sway" > "$logs/debian" 2>&1 & debian=$!
on registry.fedoraproject.org/fedora:45 \
  "dnf install -y --setopt=install_weak_deps=False at-spi2-core cage dbus-daemon dejavu-sans-fonts libglvnd-gles mesa-dri-drivers mesa-libEGL niri sway xwayland-satellite zenity" \
  "wland sway niri" > "$logs/fedora" 2>&1 & fedora=$!

failed=0
wait $debian || { failed=1; tail -n 40 "$logs/debian" >&2; }
wait $fedora || { failed=1; tail -n 40 "$logs/fedora" >&2; }
[ $failed = 0 ] || exit 1
echo "Debian $(grep "^ok:" "$logs/debian")"
echo "Fedora $(grep "^ok:" "$logs/fedora")"
