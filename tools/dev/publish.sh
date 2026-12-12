#!/bin/bash
# Build the place with rojo and publish it to Roblox. usage: tools/dev/publish.sh
set -e
. "$(dirname "$0")/keys.sh"
cd "$ROOT"
rojo build default.project.json -o PlinkoMine.rbxl
curl -s -X POST "https://apis.roblox.com/universes/v1/10784550958/places/137946632717686/versions?versionType=Published" \
  -H @<(roblox_header) -H "Content-Type: application/octet-stream" --data-binary @PlinkoMine.rbxl
echo
