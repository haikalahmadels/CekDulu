---
version: 1
slug: "frontend-lib-app-app-dart"
primary_target: "frontend/lib/app/app.dart"
related_targets: []
---

Scope: whole Android app (Flutter), all 39 screens in docs/DESIGN.md §3. Mode: operate.
Deliverable this round: five redesign directions as mockups on a Design canvas, every screen per direction, for the user to choose one.
Audience/job: Bu Sri first (62, WhatsApp-only, large text, fear of mis-tapping), then Raka, Nadia, Dimas. Task: get a risk decision in two taps from Share.
Constraints: risk = colour + icon + text; Aman/Waspada/Bahaya semantics; body >= 16sp; targets >= 48dp; Material 3 controls; bottom nav 4 tabs with labels; never "100% aman"; confidence always visible.

## Direction contract
THESIS: CekDulu reads like the trusted label on an Indonesian medicine box: the obat-marking circle becomes the risk mark, "Aturan pakai" becomes the numbered next steps, and a black-ruled PERINGATAN box carries danger. Refuses the generic teal-card security dashboard.
OWN-WORLD: White ground, pharmacy mint panels #EAF5F0, ink #10231C, primary deep green #0E6B4F; risk circles with 3px ink rim (green/amber/red fill); 1.5px ink hairline modules (raise from japanese-high-density: module discipline); Atkinson Hyperlegible Next throughout.
STORY: The user shares a file, sees one circle + one sentence, follows numbered steps, and can file evidence or alert family.
FIRST VIEWPORT: Home: greeting line, a full-width "Tempel pesan atau link" module, three full-width check rows, WhatsApp tip, recent checks; bottom nav Periksa/Riwayat/Pendamping/Lainnya. Result: risk circle + level + decision sentence at top, Aturan pakai steps below, sticky PDF/Lapor bar.
FORM: assigned candidate 7 of 7 (label obat / apotek); seed:e0287a9ad6762ae3. Alternates shown on the same canvas: Rambu (pick), Peta Taman (aww2-zoo-gardens-guide-map), Papan Jadwal (signals-instruments-split-flap-concourse), Kawan Cek (pop-culture-shelf-character-goods-catalog). Declined: star atlas, japanese high-density, lexicon.
FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
