# Localization (five languages and language packs)

## Built-in locales

| Code | Language |
|------|----------|
| `en` | English |
| `ru` | Русский |
| `es` | Español |
| `fr` | Français |
| `zh` | 简体中文 |

Strings live in `lib/l10n/app_strings.dart` (generated from `scripts/bootstrap_desktop_l10n.py`).
Shared UI (wallet, backup, economics bar) comes from `aicom_desktop_core` ARB files.

## Switch language in the app

1. Open **Settings** (gear icon)
2. Pick one of the five languages
3. UI updates immediately; choice is persisted per app

## Add a new language pack (extensible)

1. Create JSON in one of these folders:
   - `~/Documents/AICOM/language-packs/freelance-contract-reviewer/xx.json` (desktop runtime)
   - `language-packs/xx.json` **inside this app directory** (dev / git — preferred)

2. Format:

```json
{
  "@@locale": "de",
  "appTitle": "My Product Title",
  "navDashboard": "Dashboard"
}
```

3. Copy keys from `lib/l10n/app_strings.dart` (`en` section)
4. In app **Settings → Reload language packs**
5. Select the new locale from the list

Example: see `language-packs/en.json` in this app directory. A key that a pack does not have is shown in English.

## Terms

Translations follow the
[glossary](https://github.com/alexar76/aicom/blob/main/docs/localization-glossary.md), section "Contract checker terms".
`tests/test_contract_reviewer_docs.py` checks the user guides against the texts of the app and against that section.

## Regenerate built-in catalogs

```bash
python3 scripts/bootstrap_desktop_l10n.py
```

Edit the `CATALOG` dict in that script, then re-run for all 8 apps.

## Backup user data

Settings → **Export user data to file** saves a versioned JSON backup:

```json
{
  "format": "aicom-user-backup",
  "version": 1,
  "app_id": "freelance-contract-reviewer",
  "exported_at": "2026-05-20T12:00:00Z",
  "data": { "preferences": { ... } }
}
```

Import restores preferences scoped to this app. Desktop: native file picker. Web: JSON preview dialog.
