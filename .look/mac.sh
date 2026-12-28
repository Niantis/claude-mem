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

CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
"$CH" --headless=new --remote-debugging-port=9333 --user-data-dir=/tmp/look/chrome --window-size=390,844 --autoplay-policy=no-user-gesture-required about:blank >/dev/null 2>&1 &
sleep 4; bun .look/app.mjs "$O"
open -a Terminal; sleep 4; echo "front: $($T front)"
fresh "Terminal: Watch plays the film in the panel"
open -a Terminal; sleep 1.5; hook startup $TERM_ENV; if wait_panel; then $T click $((X+290)) $((Y+H-29)); sleep 6; wait_panel; shot film-1-terminal
  open -a TextEdit; sleep 3; gone; shot film-3-behind; open -a Terminal; sleep 3; wait_panel; shot film-4-back
  $T click $((X+W-24)) $((Y+H-26)); gone; sleep 3; events; shot film-5-closed; echo "front: $($T front)"; fi
fresh "Terminal: YouTube never starts, so the page opens"
open -a Terminal; sleep 1.5; hook startup $TERM_ENV; if wait_panel; then $T click $((X+290)) $((Y+H-29)); sleep 5; wait_panel; sleep 14; gone; sleep 4; events; shot film-9-moved-on; fi
fresh "Claude app stand-in: Watch, then Open mine"
open "$A"; sleep 3; hook startup $APP_ENV; if wait_panel; then $T click $((X+W-225)) $((Y+48)); sleep 6; wait_panel; shot film-6-app; $T click $((X+W-105)) $((Y+H-26)); gone; sleep 6; events; shot film-7-open-mine; fi
fresh "Which site does the player say it is on?"
cp plugin/ui/personal-ai/film.html /tmp/look/film.html; sed -i '' 's#player.src = .*#player.src = "https://httpbin.org/headers";#; s#12000#60000#' plugin/ui/personal-ai/film.html
open -a Terminal; sleep 1.5; hook startup $TERM_ENV; if wait_panel; then $T click $((X+290)) $((Y+H-29)); sleep 9; shot film-10-referrer; fi; cp /tmp/look/film.html plugin/ui/personal-ai/film.html
fresh "No film file: Watch opens the page"
mv plugin/ui/personal-ai/film.json /tmp/look/film.json; open -a Terminal; sleep 1.5; hook startup $TERM_ENV; if wait_panel; then $T click $((X+290)) $((Y+H-29)); gone; sleep 6; events; shot film-8-fallback; fi
pkill -f desktop-panel.js; tail -5 /tmp/look/worker.log; tail -5 /tmp/look/hook.err
