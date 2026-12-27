# Architecture: Creator Algorithm Coach

## Overview

The Creator Algorithm Coach is a Flutter desktop application that connects to the AI Market Protocol v2 to buy and sell algorithm optimization signals. The architecture is designed around three core systems:

1. **Platform Metrics Importer** — Ingests performance data from TikTok, YouTube, Instagram, and X
2. **Marketplace SDK** — Discovers, purchases, and invokes algorithm signal capabilities
3. **Receipts** — The hub's signed record of what each call sent and got back

## System Architecture Diagram

```
┌────────────────────────────────────────────────────────────┐
│  Creator Algorithm Coach (Flutter Desktop)                  │
│                                                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │  Dashboard    │  │  Discover    │  │  Insights    │      │
│  │  Screen      │  │  Screen     │  │  Screen     │      │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘      │
│         │                 │                 │              │
│  ┌──────┴─────────────────┴─────────────────┴───────┐      │
│  │              AppState (Provider)                   │      │
│  │  - activePlatform, niche, budgetUsd                │      │
│  │  - marketplaceConnection, walletAddress            │      │
│  └───────────────────────┬───────────────────────────┘      │
│                          │                                  │
│  ┌───────────────────────┴───────────────────────────┐      │
│  │           MarketplaceService                       │      │
│  │  ┌─────────────────────────────────────────────┐  │      │
│  │  │  AimarketAgent (aimarket_agent Dart SDK)     │  │      │
│  │  │  - discover(intent, budget, category)        │  │      │
│  │  │  - openChannel(depositUsd)                   │  │      │
│  │  │  - invoke(capabilityId, input, channelId)    │  │      │
│  │  │  - closeChannel(channelId)                   │  │      │
│  │  │  - verifyTeeAttestation()                    │  │      │
│  │  │  - verifyTeeReceipt()                        │  │      │
│  │  └─────────────────────────────────────────────┘  │      │
│  └────────────────────────────────────────────────────┘      │
│                                                             │
│  ┌────────────────────────────────────────────────────┐      │
│  │  Receipts                                           │      │
│  │  - The hub signs digests of input and answer        │      │
│  │  - They prove the exchange, not the numbers         │      │
│  └────────────────────────────────────────────────────┘      │
└──────────────────────────┬───────────────────────────────────┘
                           │ HTTPS + Signed Headers
                           ▼
┌────────────────────────────────────────────────────────────┐
│  AI Market Hub (modelmarket.dev)                              │
│                                                             │
│  ┌────────────────┐  ┌────────────────┐  ┌──────────────┐  │
│  │  Discovery API  │  │  Invoke API    │  │  Channel API │  │
│  │  /v2/search     │  │  /v2/invoke    │  │  /v2/channel │  │
│  └────────────────┘  └────────────────┘  └──────────────┘  │
│                                                             │
│  ┌────────────────┐  ┌────────────────┐  ┌──────────────┐  │
│  │  Capability     │  │  Payment       │  │  Safety Gate │  │
│  │  Registry       │  │  Ledger        │  │              │  │
│  └────────────────┘  └────────────────┘  └──────────────┘  │
└──────────────────────────┬───────────────────────────────────┘
                           │
┌──────────────────────────┴───────────────────────────────────┐
│  Decentralized Signal Providers                               │
│                                                             │
│  TikTok Analysts   TrendWatchers   CreatorDAO   Platform    │
│  (specialist)      DAO (trends)    (hooks)       Signals Inc.│
│                                                             │
│  Each provider runs on its own servers. Its numbers are its   │
│  own report: no capability runs in an enclave today.          │
└─────────────────────────────────────────────────────────────┘
```

## 1. Platform Metrics Importer

The Metrics Importer handles ingestion of performance data from four platforms:

### TikTok
- **Source**: TikTok Analytics export (CSV/JSON), TikTok API (with user token)
- **Signals**: Watch time by time-of-day, completion rate by video length, sound trend velocity, hook retention curves
- **Decay**: 7-day TTL — TikTok algorithm shifts weekly

### YouTube
- **Source**: YouTube Studio API, channel CSV export
- **Signals**: CTR by thumbnail type, audience retention by format, search ranking shifts, Shorts-to-long conversion
- **Decay**: 14-day TTL — YouTube changes are slower but impactful

### Instagram
- **Source**: Instagram Insights API, meta business suite export
- **Signals**: Reel engagement by audio, carousel vs reel preference, explore page ranking factors
- **Decay**: 7-day TTL — Instagram experiments frequently

### X / Twitter
- **Source**: X API v2, analytics CSV
- **Signals**: Reply-to-impression ratio, trending topic velocity, thread engagement patterns
- **Decay**: 3-day TTL — X algorithm changes most rapidly

### Importer Pipeline

```
Raw Data → Normalizer → Signal Extractor → Marketplace Listing
```

Each stage:
1. **Raw Data** — Platform export or API response
2. **Normalizer** — Converts platform-specific formats to canonical schema
3. **Signal Extractor** — Computes metrics (optimal times, trend windows, hook scores)
4. **Marketplace Listing** — Published as a capability on the AI Market hub

## 2. Marketplace SDK for Buying Signals

The consumer flow follows the **5-phase protocol cycle** defined in `aimarket_agent`:

### Phase 1: Discovery
```
GET /ai-market/v2/search?intent=<nl-description>&budget_usd=<amount>&category=creator
```

The app sends a natural-language intent like `"algorithm signals for tiktok cooking niche - optimal posting times"`. The hub returns ranked `PlanStep` objects — each containing a `Capability` with price and trust score.

### Phase 2: Channel Open
```
POST /ai-market/v2/channel/open
{"deposit_usd": 5.00, "token": "USDT", "chain": "base"}
```

A pre-funded payment channel is opened. This covers ~50 invocations at \$0.10 each. Unused balance is refunded on close.

### Phase 3: Invoke
```
POST /ai-market/v2/invoke
Headers: X-Payment-Channel, X-Market-Signature, X-AIMarket-Affiliate
Body: {"capability_id": "...", "input": {...}}
```

The invoke call includes payment headers signed with the wallet key. The hub deducts from the channel balance per-call.

### Phase 4: Settle
```
POST /ai-market/v2/channel/close
{"channel_id": "..."}
```

Closes the channel and returns remaining balance as a refund.

### Phase 5: Verify
The hub's signed receipt (`receipt_binding`) names the digests of the input and of the answer.

## 3. Selling performance data: what a buyer can and cannot check

> **No enclave is in use today.** No capability on the AI Market hubs runs in a trusted execution environment. A call
> returns no attestation, `teeVerified` is false, and whoever runs the hub or the capability can read what you send.
> The hub signs a receipt for each call (`receipt_binding`: digests of the input and of the answer). It proves what was
> answered, not where it ran.

Anyone can type in engagement numbers, and nothing here proves them. An enclave would not either: it can show which code
ran, not that the export pasted into it is genuine. A buyer can check the provider's record on the hub, the hub's receipt,
and the signal itself against their own analytics.

### Seller Flow

1. **Creator** imports their platform analytics into the app
2. **Metrics Importer** normalizes and extracts signals:
   ```json
   {
     "metrics": {
       "platform": "tiktok",
       "niche": "cooking",
       "avg_watch_time": 23.5,
       "hook_ctr": 0.68,
       "optimal_posting_time": "14:14 EST"
     }
   }
   ```
3. **Marketplace listing** — the metrics become a purchasable capability, named as the creator's own report

### If a provider ever runs in an enclave

The SDK checks below are for a provider that publishes an enclave key. They refuse everything until the app is given that
key (`enclavePublicKeys`) and the expected code hash (`trustCodeHash`).

```dart
final attested = agent.verifyTeeAttestation(attestation, capabilityId);
final receiptValid = agent.verifyTeeReceipt(receipt, sentInput, receivedOutput, attestation, capabilityId);
```

## Data Flow for Tier 3 Decay

```
┌──────────┐    ┌──────────┐    ┌──────────┐
│ Provider  │───▶│  Market  │───▶│ Consumer │
│ captures  │    │  hub     │    │  buys    │
│ real-time │    │  indexes │    │  signal  │
│ metrics   │    │  with TTL│    │          │
└──────────┘    └──────────┘    └──────────┘
     │               │               │
     │ 7-day TTL     │ auto-expire   │ re-buy
     ▼               ▼               ▼
  New data        Stale entry     Fresh signal
  replaces        removed from    replaces old
  old             search          on next cycle
```

Tier 3 means:
- Signal providers must publish fresh data every 7 days or it expires
- Consumers get fresh data but pay a lower price per call (\$0.10–\$0.30)
- The marketplace automatically hides expired capabilities from search
- This creates a recurring revenue loop for accurate providers

## Security Model

| Layer | Mechanism |
|-------|-----------|
| Wallet key | Ed25519/HMAC-SHA256 signatures on device |
| Transport | HTTPS with signed headers |
| Capability safety | Hub safety gate (403 on dangerous inputs) |
| Data confidentiality | HTTPS in transit only: the hub and the provider can read the input |
| Output integrity | Hub-signed receipt with input and output digests |
| Trust registry | Hardcoded known-good code hashes + hub registry |
