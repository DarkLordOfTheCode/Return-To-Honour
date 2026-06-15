#!/usr/bin/env bash
# Launch Return to Honour on this Raspberry Pi.
#
# The Pi desktop is Wayland (labwc), and the V3D GPU renders a BLACK window if
# Godot is forced through X11/Xwayland. So we launch with the native Wayland
# display driver, which renders correctly (falling back to OpenGL ES).
set -e

GODOT=/home/vader/Apps/godot
PROJECT="$(cd "$(dirname "$0")" && pwd)"

exec env -u DISPLAY \
  WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}" \
  XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
  "$GODOT" --path "$PROJECT" --display-driver wayland "$@"
