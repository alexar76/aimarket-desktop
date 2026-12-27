# aicom_platform_init

One function, `initDatabaseFactory()`. It switches `sqflite` to its FFI database on Windows, Linux and macOS and does nothing in a browser build, so an app can call it at start on any of them:

```dart
import 'package:aicom_platform_init/aicom_platform_init.dart';

void main() {
  initDatabaseFactory();
  // runApp(...)
}
```

It is used through a path dependency by the apps in `desktop-integrations/` and is not published to pub.dev.
