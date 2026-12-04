# Ragnarok — mechanika wersji testowej

Podstawa: przekazana przez użytkownika transkrypcja zasad podstawowych i rozszerzonych, wraz z ustaleniami dotyczącymi A6-3D.

## Zakres
- 40 postaci (21 Asgard, 18 Chaos, Hela), Burza Freya jako stan unieruchomienia, nie dodatkowa postać.
- Ręczne rozstawienie opcjonalne: najpierw Chaos, potem Asgard (w grze solo Chaos rozstawiany automatycznie). Domyślne rozstawienie automatyczne.
- Sześć faz rundy, w tym odrębny wybór dwóch pól rozpadającego się mostu. W trybie solo dokonuje go AI Chaosu.
- Wspólny silnik ruchu, ataku grupowego, odwrotu i warunków zwycięstwa dla obu trybów.
- Testowa plansza 16 × 11 z wyłączonymi polami otchłani i 16 polami mostu; jedno pole łącznika. Rzeka na krawędziach.
- Zapis w osobnym pliku user://ragnarok_rules_test_v1.json. Zapisy starszego prototypu nie są nadpisywane.

## Jawne decyzje interpretacyjne
- Punkt 4.8 odnosi się do ograniczeń terenu, nie znosi blokady przez sąsiedniego wroga (4.3).
- Teleportacja Freke/Gere zastępuje zwykły ruch i pomija teren/pola pośrednie, lecz nie znosi blokady na polu startowym.
- Burza Freya uniemożliwia ruch wybranej jednostki w jej najbliższej fazie ruchu. Nie blokuje jej ataku.
- Modi jest traktowany jak wsparcie ataku sąsiadującego sojusznika; premie są sumowane zgodnie z obecnym helperem.
- Uller atakujący przez rzekę z odległości dwóch pól otrzymuje karę, gdy pola startu i celu leżą po przeciwnych stronach rzeki.
- Niedozwolone wyniki K6 Heli są odrzucane; korekta ±1 nie zawija wyniku z 1 na 6 ani z 6 na 1. W trybie lokalnym wybór korekty domyślnie jest włączony.
- Zajęcie pola startowego Heli eliminuje każdą inną postać (6.8), niezależnie od odporności na samo sąsiedztwo (6.6).
- Rozpad mostu usuwa każdą znajdującą się na wybranym polu postać, w tym Helę (literalne 6.9); interpretacja konfliktu 6.7/6.9 wymaga potwierdzenia, jeśli Hela powinna wracać zamiast ginąć.
- Po wyczerpaniu mostu pomijamy jego rozpad; jeśli zostało jedno pole, usuwamy jedno.
- Odwrót: wybór legalnego sąsiedniego pola, preferencyjnie bez wroga. Brak legalnego pola oznacza eliminację. Drzewo Życia nie może wykonać odwrotu; w podstawowych zasadach BU je eliminuje, w rozszerzonych zamienia się w remis.
- W pojedynku grupowym mechanika liczy wszystkich uczestników, ale dotychczasowa animacja pokazuje jednego reprezentanta strony atakującej.

## Ograniczenia
To nie jest mapa A6-3D: układ i odległości są tymczasowe. Nie generowano nowych modeli ani nie zmieniano Procedury. AI ma proste heurystyki, nie pełne planowanie strategiczne. Testy regresji nie zastępują ręcznych testów interfejsu ani sprawdzenia balansu. Gałąź główna pozostaje bez zmian.
