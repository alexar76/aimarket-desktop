# aicom_desktop_core

Shared code of the AICOM desktop apps in `desktop-integrations/`: themes, the five-language setup (English, Russian, Spanish, French, Chinese), backup settings, the hub session and the bar that shows what a marketplace call costs.

It is used through a path dependency and is not published to pub.dev:

```yaml
dependencies:
  aicom_desktop_core:
    path: ../packages/aicom_desktop_core
```

The hub client comes from `aimarket-sdks/dart`, so both folders are needed next to each other.

Texts are in `lib/l10n/*.arb`; `flutter gen-l10n` rebuilds the Dart files. Terms follow [`docs/localization-glossary.md`](../../../docs/localization-glossary.md).

Tests:

```bash
flutter test
```
