# Menu grafiki — etap po VFX 1.0
Wersja techniczna na osobnej gałęzi, bez zmiany aktywnego main lub kolejki. Budżet produkcji 12/14 GB pozostaje niezależny od profilu gracza.
| Profil | Skala 3D | Odległość LOD | Cienie | Mgła sceny | Cząsteczki | MSAA* | Limit FPS |
|---|---:|---:|---|---|---:|---|---:|
| Niski | 67% | 60% | nie | nie | 25% | wył. | 30 |
| Średni | 85% | 80% | tak | nie | 50% | wył. | 60 |
| Wysoki | 100% | 100% | tak | tak | 75% | 2x | 60 |
| Ultra | 100% | 125% | tak | tak | 100% | 4x | 120 |
*MSAA tylko Forward+/Mobile w tej implementacji; pole wyłączone w Compatibility. Skala 3D to nie rozdzielczość monitora. Własny profil, limit FPS bez ograniczenia i wyłączenie efektów dostępne. FPS cap to nie gwarancja wydajności.

Menu z planszy, zapis user://ragnarok_graphics.cfg, migracja preferencji VFX, anulowanie bez zapisu. Ustawienia scen od następnego intra/bitwy; limit FPS natychmiast. LOD wpływa wyłącznie na wizualne zakresy i marginesy, nie kolizje; mgła wyłącznie istniejąca w scenie. Nie ma jeszcze odrębnych pakietów tekstur/VRAM, zaawansowanego cieniowania, automatycznego benchmarku, FSR, rozdzielczości okna, VSync ani osobnego regulatora roślinności. Te funkcje należy dopracować po finalnych zasobach i testach renderera.

## Odbiór
Godot 4.5.1, izolowana kopia: import, `godot --headless --path . --script res://tests/visual/graphics_settings_test.gd`; następnie ręczne testy menu, zapisu po restarcie, anulowania, intro i walk, zmian LOD/cieni/mgły oraz pomiary na trzech klasach sprzętu z docs/hardware-targets.md po integracji. Nie potwierdzono wykonania w Godot. Zintegrować z VFX oraz aktualnym main dopiero na bezpiecznej granicy zadań, zachować wszystkie poprawki produkcyjne.
