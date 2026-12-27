# Freelance Contract Reviewer: user guide

**English** · [Русский](user-guide.ru.md) · [Español](user-guide.es.md) · [Français](user-guide.fr.md) · [简体中文](user-guide.zh.md)

## What it does

The app reads a contract on your computer, hides the names, amounts and dates in it, and shows you the text that would
be sent. Nothing leaves the computer until you agree. A clause library then checks the clauses you approved.

**State on 27 December 2026.** No clause library is on sale on the hub yet, and modelmarket.dev opens a payment channel
only against an on-chain deposit, which this version cannot make. What works today is the first half: get a clean text and
copy it with **Copy this text**.

```mermaid
flowchart LR
  F["DOCX, TXT or pasted text"] --> R["Read on this computer"]
  R --> H["Names, amounts and dates hidden"]
  H --> Y{"You read and correct"}
  Y -->|"copy"| C["Clean text for your own use"]
  Y -->|"you agree"| S["Ticked parts only"]
  S --> B["Hub"]
  B --> P["Library's provider"]
  P -->|"answer with placeholders"| V["Hidden values put back here"]
```

## Check a contract

1. Open **Check** and press **Choose file**, or paste the text and press **Use this text**.
2. Read **What will be sent**. The numbered terms are ticked; the parties at the top and the signatures at the end are not.
3. Correct it. Press × next to a value to leave it visible. Hide anything else with **Hide another word or phrase**. Words under
   **Still visible, and may be names** are underlined in the text: hide the ones that are names.
4. Press **Find a clause library**. If there is one, you see its name, price and provider.
5. Tick the agreement and send. Any change of the text clears the tick, because you agreed to the text you had read.
6. The answer names the placeholders; the app puts your values back into it on this computer.

## What is hidden and what stays

| Hidden | Placeholder |
|---|---|
| Names of people, companies, projects and products | `[NAME_1]` |
| Amounts, in figures and in words, and hourly rates | `[AMOUNT_1]` |
| Calendar dates | `[DATE_1]` |
| E-mail addresses, phones, links and handles | `[EMAIL_1]`, `[PHONE_1]`, `[LINK_1]` |
| Postal addresses | `[ADDRESS_1]` |
| Bank accounts, cards, tax and registration numbers, crypto addresses | `[NUMBER_1]` |

One value has one placeholder in the whole contract, so a clause still says who owes what to whom.

These stay, because a check needs them: percentages, periods such as "30 days", numbers of laws and sections, the
country or state whose law applies, and roles such as "Client".

## What the search can miss

- A name that appears only as the first word of a sentence. It is listed under **Still visible, and may be names**.
- Names in a script without capital letters, such as Chinese or Arabic. The app says so when it sees one.
- Single names in a German text, where every noun has a capital letter. The app says so too.
- A description that points to one person without naming them, such as "the only dentist in the village".

The search is tested on contracts in English, Russian and Spanish and on single phrases in German and French. Read the
text before you send it.

## What leaves the computer

| Step | What is sent |
|---|---|
| Choosing a file, hiding, copying | Nothing |
| **Find a clause library** | A fixed search phrase and the category "legal", nothing from the contract |
| Sending | The ticked parts exactly as shown. The file and its name are not sent |

The hub and the provider can read what you send: no enclave is in use. The hub signs a receipt with digests of the input
and of the answer.

## Files

- DOCX and TXT (UTF-8 or UTF-16), up to 10 MB and 200,000 characters.
- For a PDF, open it, copy the text and paste it. A scan has no text to copy.
- From a DOCX the main text is read. Headers, footers, footnotes and comments are not.

## If something goes wrong

| Message | What to do |
|---|---|
| Add a wallet key in Settings to look for a library. Nothing was sent. | Save a key in **Settings** |
| Nobody sells a clause library on the hub now. Nothing from the contract was sent. You can copy the text without names and use it elsewhere. | Press **Copy this text** |
| The text is not in UTF-8. Save it as UTF-8, or paste the text. | Save the file again as UTF-8 |
| Only .docx and .txt can be read here. From a PDF, copy the text and paste it. | Convert an old `.doc` to `.docx` |

A finding is a hint, not legal advice.

[User cases](user-cases.md) · [SDK integration](sdk-integration.md) · [Architecture](architecture.md)
