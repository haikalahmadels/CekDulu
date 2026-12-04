# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

- **Bu Sri (62, pensiunan guru)** — primary design target. Uses WhatsApp daily, rarely other apps. Receives fake "undangan pernikahan" APKs and parcel notices. Needs one simple way to ask "is this safe?", large text, plain language, no account required. Fears pressing the wrong thing and losing money.
- **Raka (34, karyawan)** — checks seller bank accounts and promo links before transferring; wants fast answers and technical detail on demand.
- **Nadia (20, mahasiswi)** — checks loan ads and job offers from screenshots; comfortable with tech, willing to report scams.
- **Dimas (38, Bu Sri's son, other city)** — Guardian: wants to be told when his mother hits something dangerous, without violating her privacy.

Design rule from the PRD: design for the user who struggles most (elderly), and everyone will be comfortable.

## Product Purpose

CekDulu lets people check phone numbers, bank accounts, APK files, links and message text before they act (install, click, transfer, reply). Core loop: Share from WhatsApp → CekDulu → risk level (Aman / Waspada / Bahaya) with plain-language reasons, the matching scam modus, and next steps. Success: a confused user gets a decision in two taps from WhatsApp.

## Positioning

APK analysis without installing, multi-entity analysis of one shared message, on-device OCR of screenshots, explainable scores, ready-to-file PDF evidence, and a Guardian mode for family — with screenshots and APKs never sent to a server automatically.

## Operating Context

Entered mostly via Android share sheet / "Open with" from WhatsApp. Works offline with an on-device rules pack. Account needed only for reporting and Guardian. Indonesian (Bahasa Indonesia) UI only.

## Capabilities and Constraints

Screens and flows are specified in `docs/DESIGN.md` §2–§5 (39 screens). Risk levels are always colour + icon + text. Never claim "100% aman". Confidence is always visible. Flutter, Material 3.

## Brand Commitments

Name "CekDulu". Voice: calm, firm, never panicky; always gives a next step. Existing teal palette and Plus Jakarta Sans may be replaced (confirmed 2026-12-04).

Visual bar (confirmed 2026-12-04, after rejecting themed concepts as flat, dated and cramped): modern premium, at the craft level of Apple/iOS, Google/Material 3 Expressive, Indonesian digital banks (blu, Jago) and super-apps (Gojek, Grab). Wants depth (illustration, soft shadows, layering) and airy layouts with few borders.

## Product Principles

1. Answer first, explain after.
2. Design for Bu Sri.
3. Calm, not frightening.
4. Honest about uncertainty.
5. Privacy is visible.

## Accessibility & Inclusion

Body text ≥ 16 sp; layout intact to 2.0× combined text scale; touch targets ≥ 48 dp (home action cards ≥ 72 dp); WCAG AA contrast; TalkBack labels (masked numbers read as "nomor berakhiran 7890"); respect reduce-motion.
