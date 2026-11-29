#!/bin/bash
# post_discord.sh "message" FILE [FILE ...]  -- ONLY when the user asked for a post.
# Needs the bot token in env var bot_token; channel defaults to #bestestgamestudio.
set -e; MSG=$1; shift; CH=${DISCORD_CHANNEL_ID:-1270770472841248789}
[ -n "$bot_token" ] || { echo "bot_token env var not set" >&2; exit 1; }
PAY=$(mktemp); python3 -c 'import json,sys;print(json.dumps({"content":sys.argv[1]}))' "$MSG" > $PAY
args=(); i=0; for f in "$@"; do args+=(-F "files[$i]=@$f"); i=$((i+1)); done
curl -s -H "Authorization: Bot $bot_token" -F "payload_json=<$PAY;type=application/json" "${args[@]}" \
  "https://discord.com/api/v10/channels/$CH/messages" \
  | python3 -c 'import json,sys;d=json.load(sys.stdin);print("posted", d.get("id"), [a["filename"] for a in d.get("attachments",[])], d.get("message",""))'
rm -f $PAY
