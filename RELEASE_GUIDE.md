# Arangam Release, Hosting & User Install Guide

## 1. Host the Token Server for Free

Arangam's Flutter app never embeds your LiveKit API key or secret. Deploy `token-server/` first so you have an HTTPS URL for your builds:

### Option A: Render (Recommended — Supports Host Moderation APIs)
1. Push this repository to `https://github.com/sekelan-Arangam/Arangam-Meet-Meet`.
2. Go to [render.com](https://render.com) → **New → Blueprint** and connect the repository (`token-server/render.yaml` is detected automatically).
3. Set these environment variables in Render Dashboard:
   - `LIVEKIT_URL` = `wss://<your-project>.livekit.cloud`
   - `LIVEKIT_API_KEY` = your LiveKit API key
   - `LIVEKIT_API_SECRET` = your LiveKit API secret
   - `ALLOWED_ORIGINS` = `https://sekelan-arangam.github.io` (or `*` for testing)
4. Copy your live HTTPS URL (e.g. `https://arangam-token-server.onrender.com`).

### Option B: Cloudflare Workers (Always-On Free Tier)
```bash
cd token-server/cloudflare-worker
npx wrangler secret put LIVEKIT_URL
npx wrangler secret put LIVEKIT_API_KEY
npx wrangler secret put LIVEKIT_API_SECRET
npx wrangler deploy
```

### Setting the Token Server URL in the App
- **Baked into CI builds**: Add a GitHub Repository Secret named `ARANGAM_TOKEN_SERVER_URL` with your Render or Cloudflare Workers HTTPS URL. Both the GitHub Pages web build and tagged Android/Windows releases automatically embed it.
- **Changeable inside the app**: Any user can tap the **Settings (tune)** icon in the top-right corner of the Home screen, paste a token server URL, and tap **Save**.

---

## 2. Generate the Android Signing Keystore & Add GitHub Secrets

Run once on your local machine (do **not** commit the `.jks` file):

```bash
keytool -genkey -v \
  -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias arangam
```

Convert `upload-keystore.jks` to a single-line Base64 string:
- **Windows (PowerShell)**:
  ```powershell
  [Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) | Set-Clipboard
  ```
- **macOS / Linux**:
  ```bash
  base64 -w 0 upload-keystore.jks
  ```

Open **GitHub → `sekelan-Arangam/Arangam-Meet-Meet` → Settings → Secrets and variables → Actions → New repository secret** and add:

| Secret Name | Value |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | Base64 string of `upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password you chose in `keytool` |
| `ANDROID_KEY_ALIAS` | `arangam` |
| `ANDROID_KEY_PASSWORD` | Key password (usually same as keystore password) |
| `ARANGAM_TOKEN_SERVER_URL` | Your deployed Render / Cloudflare Worker HTTPS URL |

Also enable GitHub Pages once: **Settings → Pages → Build and deployment → Source: GitHub Actions**.

---

## 3. How to Tag and Publish a Release

1. Update the version in `app/pubspec.yaml` (e.g., `version: 1.0.0+1`) and commit to `main`.
2. Create and push a version tag starting with `v`:
   ```bash
   git tag -a v1.0.0 -m "Arangam v1.0.0"
   git push origin v1.0.0
   ```
3. Open the **Actions** tab on GitHub. The **Release Arangam (Android APK & Windows)** workflow will build:
   - `arangam-v1.0.0-android.apk` (signed Android APK)
   - `arangam-v1.0.0-windows-portable.zip` (portable Windows x64 archive)
   - `arangam-v1.0.0-windows-setup.exe` (Windows Inno Setup installer)
4. Once both jobs finish, all three files appear automatically under **Releases**.

---

## 4. How Users Download and Install

### Android (APK)
1. Open [Releases](https://github.com/sekelan-Arangam/Arangam-Meet-Meet/releases/latest) on your Android phone and tap `arangam-vX.Y.Z-android.apk`.
2. Open the downloaded file from your notification bar or Files app.
3. If Android prompts *"For your security, your phone currently isn't allowed to install unknown apps from this source"*, tap **Settings → Allow from this source**, go back, and tap **Install**.
4. Open **Arangam** and allow Camera & Microphone permissions when prompted.

### Windows (Unsigned Installer or Portable ZIP)
1. Download either `arangam-vX.Y.Z-windows-setup.exe` (installer) or `arangam-vX.Y.Z-windows-portable.zip` (extract all files and double-click `arangam.exe`).
2. Because the Windows binary is not signed with a paid EV code-signing certificate, **Windows Defender SmartScreen** will show a blue dialog saying *"Windows protected your PC"*.
3. Click **More info**, then click **Run anyway**.
4. If Windows Firewall asks for network access for WebRTC media, allow it on Private/Public networks as needed.
