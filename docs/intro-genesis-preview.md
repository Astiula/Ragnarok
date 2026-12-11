# Intro — Ginnungagap, ujęcia 1A–1D

Wersja podglądowa pierwszych 20 sekund istniejącego intro, bez zmian pozostałych 100 sekund, podpisów ani kolejki produkcyjnej.

- 1A (0–5 s): gwiazdy tła, kosmiczny pył i delikatne lodowe zamglenie.
- 1B (5–10 s): gęste dwa plany wirującej błękitnej mgły Niflheimu i cząsteczki GPU.
- 1C (10–15 s): warstwowy wir ognia z ciepłym rdzeniem i żarem.
- 1D (15–20 s): przeciwbieżne wiry zbliżają się, narasta para w miejscu kontaktu, iskry i dwa łuki błyskawic.

Oryginalny shader spatial oparty na proceduralnym szumie, bez zewnętrznych tekstur, modeli ani CPU particles. Zachowano budżet istniejących emitterów i fallback. Gęstość pary oraz obrót zależą od czasu ujęcia, również przy przewijaniu. Dwa plany są płaskimi przezroczystymi powierzchniami renderowanymi przez GPU, nie symulacją wolumetryczną. Brak podłoża w pierwszym fragmencie.

Podgląd: `godot --path . --resolution 1280x720 --windowed res://scenes/intro_genesis_preview.tscn`. Startuje w trybie przeglądu 1A na pauzie. Przyciski Ujęcie i Odtwórz/pauza pozwalają obejrzeć fragment. Przegląd pozostawia dostęp do dalszych fragmentów. Pomiń/Esc zamyka samodzielny podgląd.

Test w `tests/visual/intro_review_test.gd` obejmuje obecność warstw i narastanie pary oraz dotychczasowe 24 ujęcia. Nie uruchomiono silnika Godot w środowisku roboczym; shader, wygląd i wydajność wymagają sprawdzenia na urządzeniu. Nie zmieniano main ani nadzorcy produkcji.
