#!/bin/bash
# Runs the real hook, panel, worker and browser on this Mac, and takes pictures.
unset CI; export DO_NOT_TRACK=1 CLAUDE_MEM_TELEMETRY=0 CLAUDE_MEM_WORKER_PORT=39777
R=$PWD; O=$R/shots/mac; mkdir -p "$O" /tmp/look; export CLAUDE_MEM_DATA_DIR=/tmp/look/data CLAUDE_MEM_PERSONAL_AI_DIR=/tmp/look/me; mkdir -p $CLAUDE_MEM_DATA_DIR /tmp/look/project
exec > >(tee "$O/log.txt") 2>&1
swiftc -O -o /tmp/look/tool .look/tool.swift 2>&1 | grep error; T=/tmp/look/tool
A="/tmp/look/Claude Stand-in.app"; mkdir -p "$A/Contents/MacOS"; swiftc -o "$A/Contents/MacOS/standin" .look/standin.swift 2>&1 | grep error
cat > "$A/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CFBundleExecutable</key><string>standin</string><key>CFBundleIdentifier</key><string>com.anthropic.claudefordesktop</string><key>CFBundleName</key><string>Claude Stand-in</string><key>CFBundlePackageType</key><string>APPL</string><key>NSHighResolutionCapable</key><true/></dict></plist>
P
sw_vers | tr '\n' ' '; echo; echo "accessibility allowed: $($T trusted)"
shot() { screencapture -x "$O/$1.png" && echo "picture $1"; }
events() { bun -e 'import{Database}from"bun:sqlite";try{console.log("recorded:",new Database(process.env.CLAUDE_MEM_DATA_DIR+"/year-in-review/personal-ai-invitation.sqlite").query("select kind from events order by at").all().map(e=>e.kind).join(", ")||"nothing")}catch(e){console.log("recorded: no ledger")}'; }
fresh() { pkill -f desktop-panel.js; sleep 1; rm -rf $CLAUDE_MEM_DATA_DIR/year-in-review /tmp/look/me; echo; echo "== $1"; }
hook() { # source, then env
  local source=$1; shift
  echo "{\"session_id\":\"look-$RANDOM\",\"cwd\":\"/tmp/look/project\",\"hook_event_name\":\"SessionStart\",\"source\":\"$source\",\"transcript_path\":\"/tmp/look/none.jsonl\"}" | env "$@" bun plugin/scripts/hook-service.cjs hook claude-code context > /tmp/look/hook.json 2>/tmp/look/hook.err
  grep -o '"systemMessage":"[^"]*"' /tmp/look/hook.json | head -c 300; }
wait_panel() { for i in $(seq 1 60); do P=$($T panel); [ -n "$P" ] && { read X Y W H <<<"$P"; echo "panel on screen at $X,$Y size ${W}x$H, front app: $($T front)"; sleep 0.7; return 0; }; sleep 0.25; done; echo "NO PANEL, front app: $($T front)"; $T list | head; return 1; }
gone() { for i in $(seq 1 24); do [ -z "$($T panel)" ] && { echo "panel gone"; return; }; sleep 0.25; done; echo "STILL THERE"; }
TERM_ENV="TERM_PROGRAM=Apple_Terminal"; APP_ENV="CLAUDE_CODE_ENTRYPOINT=claude-desktop"
(bun plugin/scripts/worker-service.cjs --daemon > /tmp/look/worker.log 2>&1 &)
for i in $(seq 1 40); do curl -sf http://localhost:39777/api/readiness >/dev/null && break; sleep 1; done; echo "worker ready after ${i}s"

open -a Terminal; sleep 4
fresh "Behind another app, nothing opens"
open -a Terminal; sleep 1.5; hook startup $TERM_ENV; if wait_panel; then $T click $((X+290)) $((Y+H-29)); sleep 5; open -a TextEdit; sleep 15; echo "front, should be TextEdit: $($T front)"; open -a Terminal; sleep 7; echo "front, should be Safari: $($T front)"; events; fi
fresh "Which site does the player say it is on?"
sed -i '' 's#player.src = .*#player.src = "https://httpbin.org/headers"; player.style.cssText="background:\#fff;height:50%"; const two=document.createElement("iframe"); two.referrerPolicy=player.referrerPolicy; two.style.cssText="background:\#fff;height:50%"; two.src="https://postman-echo.com/get"; document.body.append(two);#; s#12000#60000#' plugin/ui/personal-ai/film.html; grep -n "player.src" plugin/ui/personal-ai/film.html
open -a Terminal; sleep 1.5; hook startup $TERM_ENV; if wait_panel; then $T click $((X+290)) $((Y+H-29)); sleep 14; shot film-10-referrer; fi
pkill -f desktop-panel.js; tail -5 /tmp/look/worker.log; tail -5 /tmp/look/hook.err
