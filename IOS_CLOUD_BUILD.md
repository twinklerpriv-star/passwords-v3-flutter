# Kostenloser iOS-Build & Browser-Simulator (GitHub Actions + Appetize.io)

Diese Anleitung beschreibt, wie du **`50 Passwords` (v3)** komplett kostenlos (0 €) ohne eigenen Mac für iOS kompilierst und live im Browser auf einem iOS-Simulator testest.

## Schritt 1 (bereits erledigt)
- iOS Privacy-Blur-Overlay beim App-Wechsel in `ios/Runner/SceneDelegate.swift` aktiviert.
- GitHub-Actions-Workflow unter `.github/workflows/build_ios_simulator.yml` angelegt.

## Schritt 2: Ordner `50 Passwords` auf GitHub hochladen
1. Erstelle auf [github.com/new](https://github.com/new) ein neues Repository (z. B. `passwords-v3-flutter`, **Public** = unbegrenzte kostenlose macOS-Build-Minuten).
2. Führe in einer Windows-Eingabeaufforderung/PowerShell im Ordner `projects\50 Passwords` aus:

```powershell
cd "C:\Users\monik\Desktop\Thomas\Programmierung\Google Antigravity Coding\projects\50 Passwords"
git init
git add .
git commit -m "Initial commit: Passwords v3 Flutter (Android & iOS)"
git branch -M main
git remote add origin https://github.com/<DEIN-GITHUB-NAME>/passwords-v3-flutter.git
git push -u origin main
```

## Schritt 3: iOS-Simulator-ZIP herunterladen
1. Öffne dein Repository auf GitHub und klicke oben auf den Tab **Actions**.
2. Der Workflow **„Build iOS Simulator (Appetize.io)“** startet automatisch (Dauer ca. 5–8 Minuten).
3. Klicke nach erfolgreichem Durchlauf unten bei **Artifacts** auf **`PasswordsV3-iOS-Simulator`**, um die `.zip`-Datei herunterzuladen.
   *(Hinweis: GitHub verpackt Artifacts selbst in eine `.zip` — falls darin eine weitere `.zip` liegt, einmal entpacken, sodass du `PasswordsV3-iOS-Simulator.zip` mit `Runner.app` erhältst.)*

## Schritt 4: Live im iOS-Simulator starten (Appetize.io)
1. Öffne [appetize.io](https://appetize.io) und erstelle einen kostenlosen Account.
2. Klicke auf **Upload** → wähle `PasswordsV3-iOS-Simulator.zip` aus → wähle als Plattform **iOS**.
3. Klicke auf **Tap to Play** — dein Passwort-Tresor v3 startet live auf einem virtuellen iPhone im Browser!
