# takemyhelp_maps example

Runs the location picker with **sample** serviceability (served north of latitude 19). No backend.

Keys are never committed. A working map needs one; behaviour without a key has not been tested on a
device. Key restrictions are listed in the package README.

- Android: set `MAPS_ANDROID_KEY` in the environment or in `android/local.properties`.
- iOS: create `ios/Flutter/Secrets.xcconfig` with `MAPS_IOS_KEY=...`.

```bash
flutter pub get
flutter run
```
