#!/bin/bash
# Installs rojo + luau CLIs into $TOOLS (default ~/plinko-tools). Idempotent.
set -e
TOOLS=${TOOLS:-$HOME/plinko-tools}
mkdir -p "$TOOLS" && cd "$TOOLS"
if [ ! -x rojo ]; then
  curl -sL -o rojo.zip https://github.com/rojo-rbx/rojo/releases/download/v7.4.4/rojo-7.4.4-linux-x86_64.zip
  unzip -oq rojo.zip && rm rojo.zip && chmod +x rojo
fi
if [ ! -x luau ]; then
  curl -sL -o luau.zip https://github.com/luau-lang/luau/releases/latest/download/luau-ubuntu.zip
  unzip -oq luau.zip && rm luau.zip && chmod +x luau luau-*
fi
./rojo --version && ls "$TOOLS"
