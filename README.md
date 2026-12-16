# Arangam (அரங்கம்) — Video Meeting App

**Arangam** (Tamil for *"stage / hall"*) is an original, cross-platform video meeting application built with **Flutter** (Web, Android, Windows — ready for iOS & macOS) and **LiveKit**, paired with a lightweight **Node.js + Express** token server.

Inspired by the warmth and geometry of a traditional Tamil *sabha*, Arangam features a deep maroon (`#5A1A26`), temple gold (`#D4A24C`), and cream (`#F6EBD9`) palette, frosted-glass controls, organic rounded video tiles, glowing active-speaker halos, subtle *kolam*-pattern borders, velvet curtain open/close transitions, and a **Stage + Curved Audience** layout instead of a rigid grid.

---

## Releases & Downloads

| Platform | Download / Launch | Notes |
| :--- | :--- | :--- |
| **Web (Browser / iPhone Safari)** | [Open Arangam Web](https://sekelan-arangam.github.io/Arangam-Meet-Meet/) | Works directly over HTTPS — no install needed. |
| **Android (APK)** | [Latest Android APK](https://github.com/sekelan-Arangam/Arangam-Meet-Meet/releases/latest) | Download `arangam-v*-android.apk` and allow *"Install unknown apps"* when prompted. |
| **Windows (Installer)** | [Latest Windows Setup (.exe)](https://github.com/sekelan-Arangam/Arangam-Meet-Meet/releases/latest) | Unsigned build: if SmartScreen appears, click **More info → Run anyway**. |
| **Windows (Portable)** | [Latest Windows ZIP](https://github.com/sekelan-Arangam/Arangam-Meet-Meet/releases/latest) | Extract the ZIP and run `arangam.exe` (**More info → Run anyway** on SmartScreen). |

For full release, signing, and hosting instructions, see [RELEASE_GUIDE.md](RELEASE_GUIDE.md).

---

## Features (v1)

- **Home Screen**: Create a meeting, join with a short meeting code (`abc-defg-hij`) or full room URL, enter display name, switch English / தமிழ், toggle Dark / Light themes, and configure the token server URL.
- **Short Codes & Web Deep Links**: Easy-to-say codes (`abc-defg-hij`) and direct web joining at `/room/abc-defg-hij`.
- **Pre-Join Lobby**: Live camera preview, mic/camera toggles, camera/mic/speaker device selection, low-bandwidth toggle, and graceful permission prompts.
- **4 Room Types** (chosen at creation, controlling both layout and LiveKit publish permissions):
  - **Classroom (வகுப்பறை)**: Host on stage; students join as audience and raise hands to speak.
  - **Discussion Circle (கலந்துரையாடல்)**: Open circle where everyone can speak and appear freely.
  - **Presentation Stage (மேடை உரை)**: Host/presenters on stage; audience listens, reacts, and requests stage access.
  - **Casual Hangout (சாதாரண சந்திப்பு)**: Everyone starts on stage with relaxed controls.
- **Raise Hand to Stage**: Audience requests stage access; host approves (promotes with publish permissions) or moves back to audience.
- **Host Controls**: Mute participant, remove participant, spotlight on stage, promote/demote — enforced server-side via LiveKit Room Service API + real-time data channel sync.
- **In-Meeting Chat & Floating Emoji Reactions**: Frosted-glass chat drawer with unread counter and animated floating reactions (`🙏 👏 ❤️ 🔥 🎉 👍`).
- **Media Controls**: Camera/mic toggles, front/back or multi-camera switching, screen sharing on Web and Windows, and **Low-Bandwidth Mode** (audio-first, reduced video quality).
- **Bilingual UI**: Instant switching between **English** and **தமிழ் (Tamil)**.
- **HTTPS & iPhone Safari Ready**: Configured with `playsinline` WebRTC support, viewport safe-area handling, and Safari autoplay audio unlock prompt.

---

## 1. LiveKit Cloud Free Tier Setup

1. Create a free account at [https://cloud.livekit.io](https://cloud.livekit.io).
2. Create a new project (e.g., `arangam`).
3. Open **Settings → Keys** and click **Add new key**.
4. Copy `LIVEKIT_URL` (`wss://...`), `LIVEKIT_API_KEY`, and `LIVEKIT_API_SECRET`.

---

## 2. Running the Token Server Locally

```bash
cd token-server
cp .env.example .env
# Fill in LIVEKIT_URL, LIVEKIT_API_KEY, LIVEKIT_API_SECRET in .env
npm install
npm start
```

Free cloud hosting blueprints are included for **Render** (`token-server/render.yaml`) and **Cloudflare Workers** (`token-server/cloudflare-worker/`).

---

## 3. Running the Flutter App

```bash
cd app
flutter pub get

# Web
flutter run -d chrome --dart-define=ARANGAM_TOKEN_SERVER_URL=http://localhost:3001

# Android
flutter run -d android --dart-define=ARANGAM_TOKEN_SERVER_URL=https://your-token-server.onrender.com

# Windows
flutter config --enable-windows-desktop
flutter run -d windows --dart-define=ARANGAM_TOKEN_SERVER_URL=http://localhost:3001
```
