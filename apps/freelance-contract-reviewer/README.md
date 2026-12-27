# Freelance Contract Reviewer

> **Ecosystem:** [AICOM overview & live demos](https://ecosystem.modelmarket.dev/)

A Flutter desktop app (macOS, Windows, Linux) that reads a contract on your computer, hides the names, amounts and dates
in it, and shows you the text before anything is sent.

**User guide:** [English](docs/user-guide.md) · [Русский](docs/user-guide.ru.md) · [Español](docs/user-guide.es.md) ·
[Français](docs/user-guide.fr.md) · [简体中文](docs/user-guide.zh.md)

> **What the current build does.** It reads a DOCX, a TXT or pasted text on your computer, hides names, amounts, dates,
> addresses and numbers, and lets you correct the result and copy it. A paid check sends only the parts you tick, after
> you agree; the hub and the clause library's provider can read them. **On 27 December 2026 no clause library is on sale
> on the hub**, and modelmarket.dev opens a payment channel only against an on-chain deposit, which this version cannot
> make. Selling clause patterns is not built.

## What it is for

You want a second look at a contract: from a clause library on the hub, from a chat assistant, from a friend. The contract
names your client, your fee and your bank account, and often forbids you to show any of it. The app gives you the same
clauses without them.

![The text of a sample contract with names, amounts and dates hidden](assets/screenshots/before-sending.png)

## How it works

```mermaid
flowchart LR
  subgraph PC["Your computer"]
    F["DOCX, TXT or pasted text"] --> R["contract_text.dart<br/>text and clauses"]
    R --> H["redactor.dart<br/>placeholders"]
    H --> Y{"You read and correct"}
    Y --> C["Copy"]
    V["Hidden values put back"]
  end
  Y -->|"ticked parts, after you agree"| B["Hub"]
  B --> P["Clause library's provider"]
  P -->|"answer with placeholders"| V
```

| What | How the app handles it |
|---|---|
| The file and its name | Stay on the computer. The app keeps no copy after you close it |
| Names, amounts, dates, addresses, numbers | Replaced by `[NAME_1]`, `[AMOUNT_1]`, … before you see the text to be sent |
| Values the search missed | You hide them by hand; doubtful words are underlined |
| Looking for a library | A fixed phrase and the category "legal", nothing from the contract |
| The ticked parts | Sent only after you agree. The hub and the provider can read them: no enclave is in use |
| The answer | The placeholders are replaced by your values on this computer |

The search is a set of rules, not a language model, and it can miss a name. The
[user guide](docs/user-guide.md#what-the-search-can-miss) lists what it misses.

## Getting started

```bash
# Flutter 3.x with desktop support. The app uses two folders outside its own, see pubspec.yaml:
# ../packages/aicom_desktop_core and ../../aimarket-sdks/dart (github.com/alexar76/aimarket-sdks)
flutter pub get
flutter test
flutter run -d macos   # or -d linux, -d windows
```

No wallet is needed to read a contract and copy the clean text. Looking for a library needs a wallet key, saved in
Settings; use a separate wallet with a small balance.

## Screens

| | |
|---|---|
| ![Dashboard](assets/screenshots/dashboard.png) | ![Choosing a contract](assets/screenshots/upload.png) |
| ![An example answer](assets/screenshots/review-report.png) | ![Examples of clause libraries](assets/screenshots/marketplace.png) |

The answer and the libraries in these pictures are examples built into the app, not results from the hub. Retake them with
`python3 ../../scripts/capture_desktop_screenshots.py freelance-contract-reviewer`.

## More

[Architecture](docs/architecture.md) · [User cases](docs/user-cases.md) · [SDK integration](docs/sdk-integration.md) ·
[Localization](docs/localization.md) · [Security](SECURITY.md)

A finding is a hint, not legal advice.

## License

See [LICENSE](LICENSE).
