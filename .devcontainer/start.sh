#!/bin/bash
WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Background keep-alive
nohup bash -c "while true; do touch '$WORKSPACE_DIR/.keepalive'; sleep 240; done" >/dev/null 2>&1 &

# Remove any leftover chromium container
docker rm -f chromium 2>/dev/null

# Start or create Firefox container
if ! docker start firefox 2>/dev/null; then
  docker run -d \
    --name=firefox \
    -e PUID=1000 \
    -e PGID=1000 \
    -e TZ=America/Los_Angeles \
    -e SELKIES_USE_CSS_SCALING=true \
    -e SELKIES_USE_CPU=true \
    -e SELKIES_CRF=28 \
    -e SELKIES_VIDEO_FPS=60 \
    -e FIREFOX_CLI="https://discord.com/app https://www.instagram.com https://www.tiktok.com" \
    -p 3000:3000 \
    -p 3001:3001 \
    -v firefox_data:/config \
    --security-opt seccomp=unconfined \
    --shm-size="2gb" \
    --restart unless-stopped \
    lscr.io/linuxserver/firefox:latest
fi

sleep 3

# Fix permissions, Wayland .XDG 0700 rule, and clear stale lock files
docker exec -u 0 firefox bash -c "
  mkdir -p /config/.XDG
  chown -R abc:abc /config
  chmod 700 /config/.XDG
  rm -f /dev/shm/audio.lock /tmp/audio.lock /config/.mozilla/firefox/*/.parentlock /config/.mozilla/firefox/*/lock
" 2>/dev/null

# Self-heal desktop socket if needed
if ! docker exec firefox test -S /config/.XDG/wayland-1 2>/dev/null; then
  docker restart firefox
  sleep 4
fi

# Disable X11 key auto-repeat (prevents stuck repeating letters)
docker exec firefox bash -c "export DISPLAY=:1; xset -r 2>/dev/null || (export DISPLAY=:0; xset -r)" 2>/dev/null

# Write Firefox speed, file-picker, and timezone preferences
docker exec -u 0 firefox bash -c '
  mkdir -p /usr/lib/firefox/defaults/pref /etc/firefox
  cat << "PREF" > /usr/lib/firefox/defaults/pref/firefox-speed.js
pref("privacy.resistFingerprinting", false);
pref("widget.use-xdg-desktop-portal.file-picker", 0);
pref("widget.use-xdg-desktop-portal.mime-handler", 0);
pref("general.smoothScroll", false);
pref("general.smoothScroll.lines", false);
pref("general.smoothScroll.pages", false);
pref("general.smoothScroll.mouseWheel", false);
pref("dom.ipc.processCount", 2);
pref("accessibility.force_disabled", 1);
pref("browser.sessionstore.interval", 60000);
pref("browser.cache.disk.enable", false);
pref("browser.cache.memory.enable", true);
pref("toolkit.telemetry.enabled", false);
PREF
  cp /usr/lib/firefox/defaults/pref/firefox-speed.js /etc/firefox/syspref.js 2>/dev/null
' 2>/dev/null

# Patch Selkies client defaults (CSS cursors ON, HiDPI OFF, Paint-Overs OFF)
docker exec -u 0 firefox bash -c '
  for html in $(find /usr/share/selkies -name "index.html" 2>/dev/null); do
    if ! grep -q "auto-speed-patch" "$html"; then
      sed -i "s|</head>|<script id=\"auto-speed-patch\">window.addEventListener(\"load\",()=>{setTimeout(()=>{try{localStorage.setItem(\"use_css_cursors\",\"true\");localStorage.setItem(\"hidpi\",\"false\");localStorage.setItem(\"use_paint_overs\",\"false\");localStorage.setItem(\"anti_aliasing\",\"false\");localStorage.setItem(\"crf\",\"28\");}catch(e){}},500);});</script></head>|g" "$html"
    fi
  done
' 2>/dev/null

# Install color emojis and audio/video codecs if missing
docker exec -u 0 firefox bash -c '
  if ! command -v ffmpeg >/dev/null 2>&1 || ! fc-list : family | grep -qi "emoji"; then
    apt-get update && apt-get install -y fonts-noto-color-emoji ffmpeg libavcodec-extra && fc-cache -f
  fi
' 2>/dev/null

# Route PulseAudio sound directly to Selkies output sink
docker exec -u abc -e PULSE_SERVER=unix:/config/.XDG/pulse/native firefox bash -c "
  pactl set-default-sink output 2>/dev/null
  pactl set-sink-mute output 0 2>/dev/null
  pactl set-sink-volume output 100% 2>/dev/null
" 2>/dev/null

# Auto-restore profile backup if uploaded
if [ -f "$WORKSPACE_DIR/browser-profile.tar.gz" ] && [ ! -f "$WORKSPACE_DIR/.profile_restored" ]; then
  docker cp "$WORKSPACE_DIR/browser-profile.tar.gz" firefox:/tmp/browser-profile.tar.gz 2>/dev/null
  docker exec -u 0 firefox bash -c "tar -xzf /tmp/browser-profile.tar.gz -C /config && rm -f /tmp/browser-profile.tar.gz && chown -R abc:abc /config && chmod 700 /config/.XDG" 2>/dev/null
  touch "$WORKSPACE_DIR/.profile_restored"
  docker restart firefox
fi

# Publish ports 3000 and 3001 as public
if [ -n "$CODESPACE_NAME" ]; then
  gh codespace ports visibility 3000:public 3001:public -c "$CODESPACE_NAME" 2>/dev/null || true
fi
