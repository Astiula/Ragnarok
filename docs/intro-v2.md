# Intro V2 — 120 s, 24 kadry
| Scena | Czas globalny | Ujęcia |
|---|---|---|
| Ginnungagap | 0–20 | 0–5, 5–10, 10–15, 15–20 |
| Ymir | 20–36 | 20–24, 24–28, 28–32, 32–36 |
| Świat | 36–56 | 36–40, 40–46, 46–51, 51–56 |
| Asgard | 56–80 | 56–62, 62–68, 68–73, 73–80 |
| Loki | 80–100 | 80–84, 84–88, 88–92, 92–100 |
| Ragnarök | 100–120 | 100–104, 104–108, 108–112, 112–120 |

6D: FOV pionowy 70–120°, odległość od celu (0,1,0) 15–40 m, wysokość 1,6–8 m, interpolacja smoothstep. Ostatnie trzy sekundy: oryginalny wektorowy napis z ręcznie zbudowanych ścieżek, bez fontu, shader szronu/żaru. Nie jest to pełny krój pisma. Cinzel Decorative ma OFL 1.1, ale nie jest importowany.
VFX: sky shader i CPUParticles3D, proceduralna miękka tekstura, budżety per emiter; nie ma brakującego pakietu zewnętrznego. Zachowano renderer GL Compatibility. Nie używano zewnętrznych fontów ani efektów.
1: spowolnienie i kosmos; 2: dolna granica widocznej geometrii Ymira na podłożu, krowa obrócona; 3: niższe kamery i zmiana nieba/światła; 4: 25 budynków (blokout), dachy dwuspadowe, poświata, drzewo prototypowe z 14 głównymi i 56 bocznymi konarami; 5: istniejący kamienny slab, proceduralny model z ruchomymi kończynami, wizualne ogniwa i rozpięcie, Fenrir i Jormungandr po odjeździe; 6: frontalne szeregi, osobne środowiska zimna i ognia, docelowa trajektoria. 
Ograniczenia: przyjęty istniejący model kajdan jest jedną statyczną dekoracją z pustymi obręczami; w filmowym ujęciu ukryto ją, pozostawiając osobny prototyp animowanych obręczy i ogniw. Nie jest to animacja docelowego rigowanego Lokiego ani fizyczna symulacja zerwania. Docelowa mapa A6-3D nie jest dostępna na bazowym main; finał to tymczasowy teren, nie zatwierdzona plansza. Wymaga późniejszego podłączenia docelowych modeli i rekalibracji. Efekt gorąca to półprzezroczyste cząsteczki, nie refrakcja. Architektura i drzewo wymagają oceny kadrów i konstrukcji. Narracja tekstowa poprawiona, nagrania i muzyka nadal brak. Wydajność i render Godot niezweryfikowane.
Test: godot --headless --path . --script res://tests/visual/intro_review_test.gd
Eksport: INTRO_PREVIEWS=/absolutna/sciezka godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/visual/capture_intro_review.gd
Zmiany tylko na feature/intro-cinematic-review.

Kontrola statyczna: usunięto cztery nakładające się budynki, rozdzielono ściany szczytowe i przeniesiono drzewo za miasto; kamień i stopy Lokiego ustawiono względem zaakceptowanej płaszczyzny kontaktu. Szersze tło finału pozostaje scenografią zastępczą. Próba pozyskania silnika do testu w środowisku roboczym nie powiodła się (brak rozwiązywania DNS); testy Godot pozostają do wykonania.
