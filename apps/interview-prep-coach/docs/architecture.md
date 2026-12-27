# Architecture

Interview Prep Coach is a Flutter desktop application that uses the `aimarket_agent` Dart SDK to discover, purchase, and invoke interview preparation capabilities from the AI Market decentralized protocol.

---

## High-Level Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                    Interview Prep Coach App                       │
│                                                                  │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐  ┌────────────┐ │
│  │  Prep Tab  │  │ Market Tab │  │ History Tab│  │Community Tab│ │
│  └─────┬──────┘  └─────┬──────┘  └─────┬──────┘  └─────┬──────┘ │
│        │               │               │               │        │
│  ┌─────▼───────────────▼───────────────▼───────────────▼──────┐ │
│  │                    App State (Provider)                     │ │
│  │  - onboarding status   - target company/role               │ │
│  │  - theme preferences   - marketplace connection state       │ │
│  └──────────────────────────┬──────────────────────────────────┘ │
│                             │                                    │
│  ┌──────────────────────────▼──────────────────────────────────┐ │
│  │                  MarketplaceService                          │ │
│  │  ┌─────────────────────────────────────────────────────┐    │ │
│  │  │   discoverInterviewQuestions(company, role)          │    │ │
│  │  │   discoverRecentSignals(company)                     │    │ │
│  │  │   ensureChannel(depositUsd)                          │    │ │
│  │  │   getInterviewQuestions(capabilityId, input)         │    │ │
│  │  │   submitAnonymizedTrajectory(trajectory)             │    │ │
│  │  │   verifyAttestation(attestation, capabilityId)      │    │ │
│  │  └──────────────────────────┬──────────────────────────┘    │ │
│  └─────────────────────────────┼───────────────────────────────┘ │
│                                │                                 │
│  ┌─────────────────────────────▼───────────────────────────────┐ │
│  │                 aimarket_agent Dart SDK                      │ │
│  │  ┌──────────┐ ┌──────────┐ ┌─────────┐ ┌───────┐ ┌──────┐ │ │
│  │  │Discover  │ │ Channel  │ │ Invoke  │ │Settle │ │Verify│ │ │
│  │  │agent.dis │ │agent.open│ │agent.in │ │agent. │ │agent.│ │ │
│  │  │ cover()  │ │Channel() │ │ voke()  │ │close  │ │verify│ │ │
│  │  │          │ │          │ │         │ │Channel│ │Tee() │ │ │
│  │  └──────────┘ └──────────┘ └─────────┘ └───────┘ └──────┘ │ │
│  └─────────────────────────────┬───────────────────────────────┘ │
└────────────────────────────────┼─────────────────────────────────┘
                                 │ HTTP/HTTPS
                    ┌────────────▼────────────┐
                    │     AI Market Hub        │
                    │   (modelmarket.dev)         │
                    │                          │
                    │  ┌────────────────────┐  │
                    │  │ Capability Registry│  │
                    │  │ Payment Channels   │  │
                    │  │ Signed Receipts    │  │
                    │  │ Safety Gates       │  │
                    │  └────────────────────┘  │
                    └──────────────────────────┘
```

---

## Five-Phase Marketplace Cycle

Interview Prep Coach follows the AI Market Protocol's 5-phase consumer cycle on every marketplace interaction:

```
Phase 1          Phase 2          Phase 3          Phase 4          Phase 5
DISCOVER         CHANNEL          INVOKE           SETTLE           VERIFY

   │                │                │                │                │
   │  Search        │  Open          │  Pay            │  Close         │  Check
   │  capabilities  │  pre-funded    │  & execute      │  channel       │  signed
   │  by intent     │  channel       │  capability     │  get refund    │  receipt
   │                │                │                │                │
   ▼                ▼                ▼                ▼                ▼

┌────────┐    ┌────────┐     ┌────────┐     ┌────────┐     ┌────────┐
│agent.  │    │agent.  │     │agent.  │     │agent.  │     │agent.  │
│discover│───►│open    │────►│invoke  │────►│close   │────►│verify  │
│(intent)│    │Channel │     │(capId, │     │Channel │     │Tee     │
│        │    │(5.00)  │     │ input) │     │(id)    │     │Receipt │
└────────┘    └────────┘     └────────┘     └────────┘     └────────┘
                                                                   
   ▲                                                                
   │                          ┌─────────────┐                      
   └──────────────────────────│BillOfMaterials│──────────────────────┘
                              │  - plan      │
                              │  - results   │
                              │  - settlement│
                              │  - totalSpent│
                              └─────────────┘
```

### Phase 1: Discovery

**What happens**: The app sends an intent-based search query to the hub. The hub matches against capability metadata and returns ranked results.

**Protocol call**: `GET /ai-market/v2/search?intent=...&budget_usd=...&category=career`

**Interview Prep Coach usage**:
```dart
final plan = await marketplace.discoverInterviewQuestions(
  company: 'Google',
  role: 'Software Engineer',
  focusArea: 'behavioral',
  budget: 5.00,
);
```

**Response**: A list of `PlanStep` objects, each containing a `Capability` with:
- `capability_id` (e.g., `google-swe-q3-2026`)
- `product_id` (e.g., `google-swe-q3-2026`)
- `name`, `version`, `description`
- `price_per_call_usd` (e.g., $0.10)
- `trust_score` (e.g., 0.95)
- `source_hub` (federated hub URL)
- `input_schema`, `output_schema`

### Phase 2: Channel Open

**What happens**: The app opens a pre-funded payment channel with a deposit. This creates a balance that the hub debits per invocation.

**Protocol call**: `POST /ai-market/v2/channel/open`

**Interview Prep Coach usage**:
```dart
final channel = await marketplace.ensureChannel(depositUsd: 5.00);
```

**Economics**: A $5.00 channel deposit on Base chain in USDT/USDC covers approximately 50 question bank calls at $0.10 each. Unused balance is refunded when the channel is closed.

### Phase 3: Invoke

**What happens**: The app calls a specific capability, paying from the channel. The hub verifies payment, passes the call to the capability's provider, and returns the result.

**Protocol call**: `POST /ai-market/v2/invoke`

**Interview Prep Coach usage**:
```dart
final result = await marketplace.getInterviewQuestions(
  capabilityId: 'google-swe-q3-2026',
  input: {
    'target_role': 'Software Engineer',
    'years_experience': 4,
    'focus_areas': ['leadership', 'conflict_resolution'],
  },
);
```

**Response**: An `InvokeResult` containing:
- `output`: The interview questions and suggested answers
- `price_usd`: Cost of this invocation
- `latency_ms`: Execution time
- `tee_verified`, `tee_receipt`: for a capability that runs in an enclave. None does today, so `false` and absent
- `safety_blocked`: Whether the request was blocked by safety gates

### Phase 4: Settle

**What happens**: The app closes the payment channel. The hub settles accounts and refunds any unused balance.

**Protocol call**: `POST /ai-market/v2/channel/close`

**Interview Prep Coach usage**:
```dart
final settlement = await marketplace.closeChannel();
print('Spent: \$${settlement.totalSpentUsd}');
print('Refunded: \$${settlement.refundUsd}');
```

### Phase 5: Verify

**What happens**: The hub's signed receipt (`receipt_binding`) names the digests of the input and of the answer. It proves
what was answered, not where it ran.

---

## Who can read a request

> **No enclave is in use today.** No capability on the AI Market hubs runs in a trusted execution environment. A call
> returns no attestation, `teeVerified` is false, and whoever runs the hub or the capability can read what you send.
> The hub signs a receipt for each call (`receipt_binding`: digests of the input and of the answer). It proves what was
> answered, not where it ran.

So a seller's question bank and a buyer's answers are both visible to the hub that carries them, and a submitted trajectory
is the sender's own claim. Before you share a trajectory the app drops the
fields for name, e-mail, phone, résumé and interviewer and shortens the location; what you typed into an answer goes as it is.

The rest of this section describes the SDK checks for a provider that publishes an enclave key.

### Attestation Verification (Client-Side)

The `TeeVerifier` in the Dart SDK refuses an attestation unless all of these hold:

1. **Expiry**: it is younger than its TTL (default 300 seconds).
2. **Code hash**: it names the hash the app trusts for this capability. A capability without a trusted hash is refused.
3. **Signature**: it verifies under the enclave public key the app was configured with (`enclavePublicKeys`). There is no
   built-in key, so without one everything is refused.

### Receipt Verification (Client-Side)

`verifyTeeReceipt(receipt, input, output, attestation, capabilityId)` is true when that enclave signed a receipt for
exactly this input, this output and this capability. The app ships no enclave key and no real code hash yet, so both
checks refuse today.

---

## Privacy Architecture

Interview Prep Coach implements a "privacy by design" architecture:

```
┌─────────────────────────────────────────────────────────┐
│                    User's Device                         │
│                                                         │
│  ┌─────────────────────────────────────────────────┐   │
│  │           Local Processing (on-device)            │   │
│  │  ┌────────────┐  ┌──────────────────────────┐   │   │
│  │  │Practice    │  │ PII Stripper (not used yet)│  │   │
│  │  │Session     │  │ - Removes name/email/phone│   │   │
│  │  │(answers    │  │ - Hashes company names    │   │   │
│  │  │ stay here) │  │ - Reduces location to     │   │   │
│  │  └────────────┘  │   region only             │   │   │
│  │                  └───────────┬──────────────┘   │   │
│  └──────────────────────────────┼──────────────────┘   │
│                                 │                       │
│  ┌──────────────────────────────▼──────────────────┐   │
│  │     Signed Marketplace Request (over HTTPS)      │   │
│  │  - Hub and seller can read the input            │   │
│  │  - Payment signed with channel key              │   │
│  │  - Company and role, no answers                  │   │
│  └──────────────────────┬──────────────────────────┘   │
└─────────────────────────┼──────────────────────────────┘
                          │
┌─────────────────────────▼──────────────────────────────┐
│                    AI Market Hub                        │
│  - Routes request to capability seller                 │
│  - Deducts payment from channel                        │
│  - Returns a signed receipt                            │
└─────────────────────────────────────────────────────────┘
```

### Data at Rest

- Wallet keys: Stored in `shared_preferences` (development) or OS keychain (production).
- Practice answers: Stored in local SQLite database via `sqflite_common_ffi`.
- Purchased question banks: Cached locally after purchase.
- Trajectory submissions: Planned. No screen sends one yet.

### Data in Transit

- All marketplace communications go over HTTPS.
- HTTPS ends at the hub: the hub and the seller can read a capability's input.
- Payment channel signatures prevent replay attacks.

---

## State Management

The app uses `Provider` for state management:

```
┌─────────────────────────────────────────────────────────┐
│  ChangeNotifierProvider<AppState>                        │
│  - onboardingComplete: bool                             │
│  - targetCompany: String?                                │
│  - targetRole: String?                                   │
│  - themeMode: ThemeMode                                  │
│  - marketplaceConnected: bool                            │
│  + loadPersistedState()                                  │
│  + completeOnboarding()                                  │
│  + setTarget(company, role)                              │
│  + setThemeMode(mode)                                    │
│  + setMarketplaceConnected(bool)                         │
└─────────────────────────────────────────────────────────┘
```

Services are provided as simple `Provider` instances (not `ChangeNotifierProvider`) since they manage external resources:

```dart
Provider(create: (_) => WalletService()),
Provider(create: (_) => MarketplaceService(hubUrl: 'https://modelmarket.dev')),
```

---

## Dependency Graph

```
pubspec.yaml
├── flutter (SDK)
├── aimarket_agent (path: ../aimarket-sdks/dart)
│   ├── http
│   ├── crypto
│   └── (Ed25519 in production)
├── sqflite_common_ffi (local database)
├── provider (state management)
├── shared_preferences (key-value storage)
├── url_launcher (external links)
├── intl (localization)
└── flutter_svg (vector icons)
```

The `aimarket_agent` package is the only external service dependency. All other dependencies are either Flutter SDK packages or local data management.
