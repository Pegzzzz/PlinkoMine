#!/bin/bash
# usage: upaudio.sh file.ogg displayName -> prints "name operationId"
. "$(dirname "$0")/../keys.sh"
f=$1; n=$2
r=$(curl -s -X POST https://apis.roblox.com/assets/v1/assets -H @<(roblox_header) \
  --form-string "request={\"assetType\":\"Audio\",\"displayName\":\"$n\",\"description\":\"Pickaxe Rain audio\",\"creationContext\":{\"creator\":{\"userId\":\"5093315778\"}}}" \
  -F "fileContent=@$f;type=audio/ogg")
echo "$n $(echo "$r" | python3 -c 'import sys,json;d=json.load(sys.stdin);print(d.get("operationId") or d)' 2>&1)"
