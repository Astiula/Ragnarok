# Intro v2 — 24 filmowe ujęcia
Scenariusz zaakceptowany do implementacji na osobnej gałęzi. Czas nominalny 75 s, narracja (jeśli dostępna) może przedłużyć fragment. Nie zmieniono mechaniki ani produkcji main.
| Ujęcie | Czas globalny | Akcja |
|---|---|---|
| 1A | 0–2 | otchłań i mgła |
| 1B | 2–5 | Niflheim, lodowe formacje |
| 1C | 5–8 | Muspellheim, ogniste formacje |
| 1D | 8–10 | żywioły zbliżają się, narasta para |
| 2A | 10–13 | sylwetka Ymira w oparach |
| 2B | 13–16 | olbrzym powstaje |
| 2C | 16–19 | zbliżenie głowy |
| 2D | 19–22 | Ymir i Audhumla |
| 3A | 22–25 | Odyn, Wili i We przed Ymirem |
| 3B | 25–28 | wyrastające góry |
| 3C | 28–32 | doliny, rzeka, las |
| 3D | 32–35 | panorama świata |
| 4A | 35–39 | Asgard |
| 4B | 39–43 | najazd wzdłuż Bifrostu |
| 4C | 43–46 | brama i straż |
| 4D | 46–50 | Yggdrasill, ruch w górę |
| 5A | 50–53 | Loki siedzący, widok od przodu 3/4 |
| 5B | 53–55,5 | dłonie, kajdany i ława |
| 5C | 55,5–59 | twarz, uniesienie głowy |
| 5D | 59–62 | odjazd kamery, więzienie i las |
| 6A | 62–65 | armia bogów |
| 6B | 65–68 | Surtur, Thrym i olbrzymy |
| 6C | 68–72 | Fenris, Jormungandr, od około 70,7 s przebitka na rozdzielające się kajdany |
| 6D | 72–75 | strony zbliżają się, tytuł od 73,5 s |

Zaimplementowano osobne trajektorie i FOV kamer, deterministyczne pozy/ruchy z czasu, dedykowane dekoracje dla ujęć, zmianę światła/mgły, prosty tytuł i 6 typów oryginalnych syntetycznych dźwięków roboczych. Nie jest to ukończony film: formacje, para, Asgard, Bifrost, Yggdrasill i zwierzęta/bohaterowie bez docelowych zasobów są blokoutami. Używa istniejących modeli przez Factory i wybranych GLB terenu. Loki siedzący to prototyp, jego metalowe obręcze nie są zatwierdzonymi kajdanami dopasowanymi do szkieletu; przebitka 6C rozdziela wizualne elementy łańcucha, nie symuluje fizyki. Brak gotowej muzyki i narracji .ogg w gałęzi bazowej; robocze efekty nie zastępują miksu. Nie wdrożono jeszcze pełnych animacji ciała, mimiki, skrzydeł, fal, płomieni, śniegu, błyskawic i skomplikowanych efektów z planszy artystycznej. Wymaga ręcznej kontroli kadru (zwłaszcza docelowe modele mogą mieć różne proporcje), oświetlenia, czytelności i optymalizacji.
 
Przegląd fragmentów: nawigacja po wszystkich 24 ujęciach, również między fragmentami, pauza, powtórzenie sceny. Czas ujęcia steruje pozycjami, więc podgląd środka nie zależy od poprzedniego odtwarzania. 
Test: godot --headless --path . --script res://tests/visual/intro_review_test.gd
Rzeczywiste 24 kadry + 2 dodatkowe przebitki:
INTRO_PREVIEWS=/absolutna/sciezka/podglady godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/visual/capture_intro_review.gd
Skrypty testowe dodano, lecz nie uruchomiono silnika w środowisku autora. Przeprowadzić import i test w odizolowanym checkout, poza aktywną ciężką produkcją. Późniejsze scalenie z aktualnym main oraz gałęzią VFX/graphics wymaga zachowania nowszych zasobów i uzgodnienia konfliktów. 

Dodatkowo w prototypie siedzącego Lokiego umieszczono wizualny łańcuch między nadgarstkami; w przebitce 6C zastępują go rozdzielane grupy ogniw. W finale dowódcy również przesuwają się ku środkowi. Nadal wymagane jest wizualne dopasowanie i animacja fizyczna docelowych modeli.
