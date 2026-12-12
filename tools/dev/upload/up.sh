#!/bin/bash
# usage: up.sh file.png  -> prints "name operationId"
f=$1; n=$(basename $f .png)
r=$(curl -s -X POST https://apis.roblox.com/assets/v1/assets -H "x-api-key: proxy-injected" \
  --form-string "request={\"assetType\":\"Image\",\"displayName\":\"pm_$n\",\"description\":\"Plinko Miner art\",\"creationContext\":{\"creator\":{\"userId\":\"5093315778\"}}}" \
  -F "fileContent=@$f;type=image/png")
echo "$n $(echo "$r" | python3 -c 'import sys,json;d=json.load(sys.stdin);print(d.get("operationId") or d.get("path","").split("/")[-1] or d)' 2>&1)"
