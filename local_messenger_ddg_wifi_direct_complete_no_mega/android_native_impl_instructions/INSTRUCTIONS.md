Instructions to integrate native Wi-Fi Direct into the Flutter android module:

1. Copy the files under `android/app/src/main/` into your Flutter project's `android/app/src/main/`.
2. Ensure `MainActivity` package matches your Flutter project's applicationId (update package line if needed).
3. Add the permissions in AndroidManifest.xml (already provided).
4. Make sure minSdk is 21+ in android/app/build.gradle.
5. Build and run on an Android device (Wi-Fi Direct limited to physical devices).
6. From Flutter, call methods on MethodChannel 'wifi_direct/methods' and listen to EventChannel 'wifi_direct/events'.

MethodChannel methods:
- startDiscovery()
- stopDiscovery()
- connect({deviceAddress: "xx:xx:xx:xx:xx:xx"})
- startServer()
- send({ip: optional, message: "text"})

EventChannel events:
- discovery_started
- discovery_stopped
- peers_changed -> contains 'peers' list
- connection_info -> contains 'groupOwnerAddress'
- server_started
- message_received -> contains 'message'
- message_sent

This is a sample implementation. Adjust security, threading, and lifecycle handling for production use.
