# Local Messenger DDG

Mini-project Flutter: messagerie locale (texte) avec stockage SQLite, profils, thèmes, notifications locales,
UI minimaliste (DDG), recherche, réactions emoji, édition/suppression de messages.

**Important**: Wi‑Fi Direct native integration is scaffolded as an Android native stub inside `android_native_stub/`.
You'll need to implement the actual Wi‑Fi Direct peer discovery & socket transfer in the Android module (kotlin/java)
and connect it via a MethodChannel.

## Included
- Flutter UI (lib/)
- SQLite data layer (sqflite)
- Local notifications scaffold (flutter_local_notifications)
- Android native stub for Wi‑Fi Direct (android_native_stub/)
- README + assets
- ZIP ready for GitHub

## How to use
1. Install Flutter & Android SDK.
2. Copy project to your machine.
3. Run `flutter pub get`.
4. To run on Android: `flutter run` (Wi‑Fi Direct requires native implementation).
