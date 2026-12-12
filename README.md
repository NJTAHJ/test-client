# Cloud Firefox Browser in GitHub Codespaces

Run a fast, private Firefox browser inside GitHub Codespaces with audio, color emojis, keep-alive, speed tweaks, and native Mozilla Cloud Sync pre-configured.

### Quick Launch (Works on Any Fork)
1. Fork this repository (optional) or open it on GitHub.
2. Click the green **<> Code** button -> **Codespaces** -> **Create codespace on main**.
3. Wait ~45-60 seconds for the workspace to build.
4. Open **Port 3001** (for full stereo audio) or **Port 3000** from the **Ports** tab.

*(Or launch directly from the main repo: [![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/NJTAHJ/test-client))*

---

### Included Features
- **Firefox Sync Ready:** Click the profile avatar in the top-right corner of Firefox to sync your passwords, logins, bookmarks, and open tabs across any GitHub account.
- **Full Audio & Media Codecs:** Pre-configured PulseAudio routing + `ffmpeg` codecs on Port 3001.
- **Speed & Latency Optimized:** Disables smooth-scrolling lag, fixes VNC repeating keys, caps process thrashing to 2 cores, and forces CSS cursors + low-latency streaming.
- **Self-Healing Startup:** Automatically fixes Wayland `.XDG` permissions and clears stale lock files on every wake/boot.
- **Auto Keep-Alive:** Opens a background heartbeat task automatically so your Codespace stays awake while browsing.
