---
version: 1
slug: "frontend-lib-app-app-dart"
primary_target: "frontend/lib/app/app.dart"
related_targets: []
---

Scope: whole Android app (Flutter), all screens in docs/DESIGN.md §3 (41 mocked incl. Waspada result). Mode: operate.
Audience/job: Bu Sri first (62, WhatsApp-only, large text, fear of mis-tapping), then Raka, Nadia, Dimas. Task: a risk decision in two taps from Share.
Constraints: risk = colour + icon + text; Aman/Waspada/Bahaya semantics; body >= 16sp; targets >= 48dp; Material 3 controls; bottom nav 4 labelled tabs; never "100% aman"; confidence always visible.
Chosen (user, 2026-12-04): revision-2 "Super-app" direction, with the result card taken from the "Bank Digital" direction. Mockups: claude.ai/artifact/NaoTJ8VE41dXFvvVzEq3DR, page "4. Super-app".

## Direction contract
THESIS: CekDulu feels like the super-apps Indonesians already use daily (Gojek, Grab, Tokopedia): search-first green header, a service menu, swipeable education cards. Refuses the cold security-dashboard look and the themed-concept look rejected in round 1.
OWN-WORLD: White ground, brand green #00A86B (container #D6F5E7, ink #00804F), ink #111814, secondary #4A555F; Onest throughout; pill buttons; 20px cards with soft shadow 0 4px 16px rgba(17,24,20,.05); glossy clay 3D service icons (chat bubble, phone handset, package, photo frame) and 3D risk icons, generated in Figma AI.
STORY: Bu Sri pastes or shares, sees one result card with a level, a score gauge and one sentence, follows numbered steps, and can make a PDF or report.
FIRST VIEWPORT: Home: green header with wordmark, bell, avatar and a white "Tempel link atau ketik nomor…" field; 4-column service menu with 3D icons; "Kenali modusnya" swipe cards; "Terakhir dicek" list; bottom nav. Result: Bank Digital card (risk gradient red/amber/green, white semicircle score gauge, title, decision sentence, subject + confidence strip), then steps, findings, sticky PDF/Lapor bar.
FORM: round-2 safer re-roll toward the canon the user named (Apple, Google, digital banks, super-apps); seed: none (pinned) — "Saya suka dengan design Super-app. namun, untuk card Hasil Pemeriksaan gunakan design milik bank digital".
FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
