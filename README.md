# Bogowie Wikingów — Remake

**Stan: grywalny prototyp mechaniki, a NIE zweryfikowana adaptacja 1:1 zasad Viking Gods (TSR 1982).**

Godot 4.3, Windows i Linux. Dwóch graczy przy jednym komputerze. Plansza heksagonalna, wybieranie żetonów, ruch, atak z rzutem kością, log gry, restart, zapis i odczyt. Zasady ruchu i walki są w części uproszczone — nie należy ich traktować jako oryginalnej instrukcji TSR.

## Uruchamianie
1. Otwórz projekt w Godot 4.3 i naciśnij F6/F5.
2. Albo pobierz artefakt **Bogowie-Wikingow-Windows** z karty **Actions** po udanej kompilacji, rozpakuj ZIP i uruchom plik EXE.

## Obsługa
Kliknij własny żeton, a następnie zielony heks ruchu lub czerwony heks ataku. Przycisk **Koniec tury** zmienia aktywnego gracza. **Nowa gra**, **Zapisz** i **Wczytaj** są po prawej stronie planszy.

## Wierność źródłu
Oryginalna gra: *Viking Gods*, Allen Hammack, TSR 1982. Ta implementacja jest niezależnym projektem fanowskim i nie zawiera skanów, logotypów ani oryginalnych grafik wydawcy. Obecna procedura walki, rozstawienie jednostek i warunki zwycięstwa są prowizoryczne; pełne zasady, ich wyjątki i oryginalna tabela walki wymagają osobnej weryfikacji z kompletną instrukcją.

## Grafika
Własne, proceduralnie rysowane heksy i żetony. Zatwierdzone koncepcje wizualne wymagają późniejszego przygotowania jako oddzielne zasoby PNG.

## Plan
- zweryfikować pełny tekst zasad TSR/Encore
- odtworzyć dokładne współrzędne terenu i rozstawienie
- zaimplementować wszystkie zdolności, Helę, most i poprawioną tabelę walki
- dołączyć finalne ilustracje i testy zgodności z instrukcją
- AI przeciwnika

Nieoficjalny projekt; brak powiązania z TSR i Encore.
