# Wymagania sprzętowe Ragnarok
**Cele projektowe, nie wyniki testów gotowej gry.** Docelowa platforma Windows 10/11 64-bit (zalecany wspierany Windows 11). Linux 64-bit wymaga osobnego odbioru.

| Podzespół | Minimalne (cel) | Zalecane (cel) | Ultra (cel) |
|---|---|---|---|
| CPU | Intel Core i5-8400 / AMD Ryzen 5 2600 | Core i5-12400 / Ryzen 5 5600 | Core i5-13600K / Ryzen 7 7700 |
| GPU | GeForce GTX 1050 Ti 4 GB / Radeon RX 570 4 GB | GTX 1660 Super 6 GB / RX 5600 XT 6 GB | RTX 3060 12 GB / RX 6700 XT 12 GB |
| RAM | 8 GB | 16 GB | 32 GB |
| Wolne miejsce SSD | 20 GB | 25 GB | 30 GB |
| Rozdzielczość i FPS (cele) | 720p, niskie, 30 FPS | 1080p, wysokie, 60 FPS | 1440p, wysokie/ultra, 60 FPS |
| Renderer | Compatibility (OpenGL 3.3) | Compatibility lub sprawdzony Forward+ | Forward+ po walidacji |

Obecny projekt domyślnie używa Compatibility. Forward+ wymaga zgodnego GPU i sterowników (np. Vulkan) oraz osobnej walidacji. Aktualne sterowniki GPU są zalecane. Do uruchomienia gry gracz nie potrzebuje Blendera, Codexa, Procedury ani edytora Godot. Zainstalowana gra: cel 12 GB, limit 14 GB (dziesiętne); zapas SSD uwzględnia aktualizacje i pliki tymczasowe. Opcjonalny przyszły pakiet Ultra HD nie jest wliczony w ten limit i nie jest zatwierdzonym zadaniem.

## Plan walidacji
- Test na trzech klasach sprzętu: las z 24 instancjami, bitwa z wieloma jednostkami FPP/TPP, śnieg/ogień/mgła, intro oraz widok strategiczny.
- Zmierzyć średni FPS, 1% low, czasy klatek, szczyt RAM/VRAM, wczytywanie i kompilację shaderów; sprawdzić przełączanie LOD.
- Udokumentować sprzęt, sterownik, renderer, commit i ustawienia. W razie nieosiągnięcia celów poprawić optymalizację lub skorygować wymagania. Nie zmieniać mechaniki gry przy obniżaniu jakości grafiki.
- Sprawdzić faktyczny eksport Windows i limit 14 000 000 000 bajtów.
- Wymagania bazowe silnika (nie gry): [Godot 4.5 – system requirements](https://docs.godotengine.org/en/4.5/about/system_requirements.html).
