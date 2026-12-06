# Intro — przegląd filmowy v1
Gałąź niezależna od produkcyjnego main. Zachowano sześć oryginalnych fragmentów, teksty i minimalne czasy (75 s łącznie, dłużej jeśli trwa narracja). Zmiana dotyczy sceny 5 i opcjonalnego interfejsu przeglądu.
| Fragment | Czas | Obecna treść |
|---|---:|---|
| 1 Ginnungagap | 10 s | lód, ogień, otchłań |
| 2 Narodziny Ymira | 12 s | pojawienie się Ymira |
| 3 Stworzenie świata | 13 s | góry, Odyn, Wili i We |
| 4 Asgard | 15 s | Yggdrasill, Asgard i most |
| 5 Loki | 12 s | uwięzienie, ława, ciasne ujęcia |
| 6 Ragnarök | 13 s | zbliżające się strony bitwy |

Scena 5: 0–3 s ciasne ujęcie wejścia (przód 3/4), 3–5.5 s dłonie i ława, 5.5–9 s twarz, 9–12 s otoczenie. Używa istniejącego więzienia/łańcuchów i skał oraz drzew V2, z zapasowymi modelami w przypadku braku zasobu. Loki jest tymczasowym, osobnym siedzącym modelem proceduralnym, nie zatwierdzonym docelowym modelem ani gotową animacją. Nie należy go traktować jako finalnego bohatera; po ukończeniu Loki potrzebuje prawidłowej pozy siedzącej, dopasowania kajdan i animacji. Istniejące kajdany więzienia zachowują położenie, nie są automatycznie przypięte do nadgarstków prototypu. Hela i Fenris w tej wersji nie stoją obok ławy; pozostają w narracji, osobne ujęcia potomstwa do uzgodnienia. Nie zmieniano pozostałych scen ani reguł gry.

Przycisk Przegląd fragmentów w intro włącza ręczną nawigację po sześciu scenach, przyciski ujęć działają w scenie Lokiego, od początku odtwarza bieżący fragment, odtwarzanie/pauza zatrzymuje zegar sceny i narrację (nie jest to pełne zatrzymanie wszystkich cząstek i tweenów). Wyjście z przeglądu wraca do automatycznego przebiegu, Esc pomija intro. 

Test do wykonania w osobnym zaimportowanym checkout: godot --headless --path . --script res://tests/visual/intro_review_test.gd. Następnie ręczny przegląd wszystkich sześciu scen w Godot 4.5.1 z kontrolą widoczności twarzy, ławy, skał, lasu, kadrowania i oświetlenia. Nie wykonano testów silnika w środowisku autora poprawki. Nie włączać gałęzi do aktywnej produkcji; integracja po czystej granicy zadania, z zachowaniem nowszych zasobów.

## Eksport podglądów
W odizolowanym, zaimportowanym checkout po zatrzymaniu ciężkiej produkcji można wykonać: INTRO_PREVIEWS=/absolutna/sciezka/podglady godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/visual/capture_intro_review.gd. Skrypt zapisuje dziewięć PNG (pozostałe pięć scen i cztery ujęcia Lokiego) oraz rzeczywiste wymiary obrazów. To podgląd nieruchomych kadrów, nie eksport filmu; w pozostałych scenach nie przewija symulacji animacji i efektów do środka czasu, ustawia tylko kamerę. W scenie Lokiego zmniejszono panel podpisu, aby mniej zasłaniał ławę. Nie wykonano jeszcze renderów ani testów Godot.
