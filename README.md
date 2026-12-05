# RAGNAROK

**Niezależna turowa gra strategiczno-taktyczna osadzona w mitologii nordyckiej.**

**Twórca: Astiula / Kondar**

**Status:** grywalny prototyp w rozwoju. Docelowa mechanika R2.0 i mapa A6-3D są projektami zatwierdzonymi do realizacji, a nie funkcjami ukończonej gry.

## O grze

Asgard i Chaos stają do walki o los dziewięciu światów. Gracze dowodzą bogami, bohaterami i mitologicznymi stworzeniami na heksagonalnym polu bitwy. Asgard dąży do pokonania Lokiego, a Chaos do zniszczenia Drzewa Życia – Yggdrasill. Neutralna Hela i rozpadający się Tęczowy Most zmieniają sytuację strategiczną.

Projekt wykorzystuje Godot. Docelowe platformy: Windows i Linux. Przewidziano grę jednoosobową przeciwko AI oraz lokalną rozgrywkę dwóch graczy.

## Mechanika R2.0 – plan rozwoju

- Nowy system walki indywidualnej i grupowej z własną tabelą rozstrzygnięć oraz modyfikatorami taktycznymi.
- Indywidualne parametry postaci, punkty życia, rany, leczenie i odwrót.
- Rozszerzone działanie Heli: strefy śmierci, klątwy i przeklęte pola.
- Dynamiczny rozpad Tęczowego Mostu z ostrzeganiem o zagrożonych polach.
- Punkty dowodzenia i zarządzanie działaniami specjalnymi.
- Indywidualne zdolności bohaterów, koszty oraz czasy odnowienia.
- Zmienna pogoda i dynamiczny teren, w tym pożary, pogorzeliska i zamarzanie rzeki.
- Podstawowy i rozszerzony wariant zasad, AI przestrzegająca tych samych reguł co człowiek, zapis i odczyt stanu gry.

## Grafika i standard produkcyjny

- Własna koncepcja trójwymiarowej mapy A6-3D, realistyczne środowisko i modele mitologicznych postaci.
- Materiały PBR, maksymalna rozdzielczość tekstur 2048 × 2048, z wyjątkiem uzasadnionych map twarzy głównych bogów, kory i skał do 4096 × 4096; mniejsze tekstury dla drobnych zasobów i żetonów.
- Poziomy szczegółowości LOD, współdzielone materiały oraz optymalizacja wczytywania zasobów.
- Kamera strategiczna 3D, filmowe pojedynki FPP i TPP, możliwość pominięcia animacji walki.
- Realistyczna fizyka, efekty cząsteczkowe, dym, ogień oraz filmowe intro z własną narracją.
- Docelowy rozmiar gotowej gry: 12 GB; nieprzekraczalny limit: 14 GB (dziesiętne).

Parametry te określają cele produkcji, nie gwarantują jeszcze osiągniętej jakości ani wydajności.

## Uruchamianie obecnego prototypu

1. Otwórz projekt w Godot 4.5.1 i naciśnij F5.
2. Dostępne kompilacje Windows można znaleźć w zakładce Actions przy udanych przebiegach kompilacji, o ile artefakty nie wygasły. Starsze artefakty mogą nadal używać historycznej nazwy Viking-Gods-Windows.

Obecny prototyp wykorzystuje tymczasową planszę i interfejs. Kliknij jednostkę, wybierz legalne pole ruchu lub cel ataku. Przyciski interfejsu pozwalają kończyć fazy, rozpoczynać nową grę oraz zapisywać i wczytywać rozgrywkę.

## Stan prac i dalszy rozwój

Gałąź main zawiera dotychczasowy prototyp. Na gałęzi fix/ragnarok-rules znajdują się rozszerzone zasady wcześniejszego prototypu i zaliczone testy regresji Godot 4.5.1. Mechanika R2.0 nie została jeszcze wdrożona.

Kolejne etapy: implementacja i testy mechaniki R2.0, integracja mapy A6-3D, produkcja i integracja modeli, animacji oraz efektów, optymalizacja AI i interfejsu, testy balansu i wydajności oraz przygotowanie kompilacji Windows i Linux.

## Niezależność projektu i prawa

Ragnarok jest samodzielnym projektem inspirowanym mitologią nordycką oraz tradycją strategicznych gier planszowych. Własny kod, mapa, grafika, modele, narracja i instrukcja są założeniami projektu. Nie jest oficjalną adaptacją ani produktem powiązanym z innym wydawcą gier. Przed publiczną dystrybucją wymagane są weryfikacja praw do zasobów, audyt licencji oraz sprawdzenie nazwy handlowej.

Projekt w trakcie rozwoju. Niniejszy opis nie stanowi licencji na kopiowanie ani rozpowszechnianie zasobów.

**© 2026 Astiula / Kondar – Ragnarok. Wszystkie prawa zastrzeżone (All rights reserved).**

Zastrzeżenie dotyczy własnych elementów projektu w zakresie przysługujących do nich praw. Zasoby i komponenty osób trzecich pozostają objęte właściwymi dla nich licencjami. Publiczna dostępność repozytorium nie oznacza udzielenia licencji na wykorzystywanie, modyfikowanie ani rozpowszechnianie chronionych elementów projektu poza zakresem dozwolonym przez prawo lub warunki platformy GitHub.

## Wymagania sprzętowe (wstępne)
Minimum projektowe: Core i5-8400 / Ryzen 5 2600, GTX 1050 Ti / RX 570 (4 GB VRAM), 8 GB RAM, SSD z 20 GB wolnego miejsca, Windows 10/11 64-bit. Cel: 720p / niskie / 30 FPS. Wymagania nie są jeszcze potwierdzone benchmarkami. [Pełna tabela i plan testów](docs/hardware-targets.md).
