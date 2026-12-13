# Ragnarok — główna mechanika gry: Tęczowy Most

Status: zatwierdzona główna mechanika rozgrywki (core mechanic); zaimplementowana w prototypie Godot; uruchomienie testów silnika oraz balans pozostają do zweryfikowania.

## Ranga mechaniki

Tęczowy Most, jego losowe położenie i nieodwracalny rozpad stanowią główną mechanikę projektu Ragnarok, a nie opcjonalny moduł ani dodatek. Mechanika jest obowiązkowa w rozgrywce jedno- i dwuosobowej, w zasadach podstawowych i rozszerzonych. Projekt planszy, rozstawienie jednostek, przebieg pełnej tury, AI, interfejs i balans rozgrywki należy podporządkować tej mechanice. Jej założenia mają pierwszeństwo przed wcześniejszymi sprzecznymi ustaleniami dotyczącymi mostu. Zmiany jej zatwierdzonych zasad wymagają akceptacji użytkownika.

## Plansza i położenie

- Siatka docelowa: 30 × 30 współrzędnych heksagonalnych, z delikatnie nieregularnym obrysem; odchłań nie jest polem gry. Nie oznacza to 900 grywalnych pól.
- Tęczowy Most to odrębny obszar pomarańczowych heksów, oddzielony od głównego lądu nieprzekraczalną odchłanią.
- Na początku każdej nowej gry losowane jest jedno z pięciu przewidzianych miejsc przyłączenia, wskazanych przez użytkownika na podglądzie planszy. Obszar mostu zachowuje kształt i liczbę pól; położenie jest ustalane na całą rozgrywkę.
- Dokładnie jeden jasnożółty heks łącznika zapewnia jedyne połączenie z głównym lądem. Nieaktywne miejsca połączeń pozostają odchłanią. Nie dopuszcza się bocznych połączeń ani nakładania się pól.
- Wariant testowy: 49 pomarańczowych heksów; łączniki (26,16), (25,16), (24,16), (21,23), (21,26), indeksy od zera. Są to robocze współrzędne i liczba pól do weryfikacji wizualnej i balansowej. Mapę należy tworzyć programowo, bez generatorów obrazów.

## Czas i rozpad

Jedna pełna tura obejmuje działania obu frakcji: Chaosu, a następnie Asgardu. Rozpad następuje automatycznie po zakończeniu pełnej tury, nie po ruchu pojedynczej frakcji.

| Pełna tura | Liczba znikających pomarańczowych heksów |
| --- | --- |
| 1 | 0 — okres ochronny |
| 2 | 0 — okres ochronny |
| 3 | 3 (lub wszystkie, jeśli pozostało mniej) |
| 4 i każda następna | 3 (lub wszystkie, jeśli pozostało mniej) |

Dwie pierwsze tury pozwalają ewakuować jednostki. Od końca trzeciej tury mechanizm działa aż do całkowitego zaniku mostu. W każdej fazie rozpadu wybierane są maksymalnie trzy nadal istniejące pomarańczowe heksy o największej odległości heksagonalnej od łącznika; przy jednakowej odległości rozstrzyga losowanie. Nie losuje się z całej powierzchni bez względu na odległość. Łącznik nie należy do puli trzech pomarańczowych pól i znika jako ostatni, wraz z ostatnimi pozostałymi polami mostu.

## Skutki

- Znikające pola stają się trwale nieprzekraczalną odchłanią.
- Każda jednostka znajdująca się na usuwanym polu zostaje natychmiast i bezpowrotnie wyeliminowana, niezależnie od frakcji i siły; dotyczy to również usuwanego łącznika.
- Nie wykonuje się automatycznego odwrotu ani odtworzenia pola.
- Mechanika obowiązuje identycznie w grze solo i dwuosobowej. Nie jest ręcznym wyborem pól przez gracza ani AI.

## Kryteria akceptacji implementacji

- Każdy z pięciu wariantów ma dokładnie jeden łącznik; po jego usunięciu most jest odseparowany od lądu.
- Przez pierwsze dwie pełne tury liczba pól mostu nie zmienia się.
- Od końca trzeciej pełnej tury znikają maksymalnie trzy pola na cykl; nie usuwa się bliższego pola, jeśli pominięto pole dalsze.
- Remisy odległości są rozstrzygane losowo. Odległość oznacza geometryczną odległość na siatce heksagonalnej, nie odległość euklidesową.
- Usunięcie zajętego pola eliminuje jednostkę; ruch na odchłań jest niedozwolony.
- Po ostatniej fazie nie pozostają pomarańczowe pola ani łącznik; dalsze tury nie uruchamiają rozpadu.
- Zapis i odczyt gry powinny zachowywać wariant położenia, numer pełnej tury oraz stan pozostałych i usuniętych pól.

Niniejsza specyfikacja zastępuje wcześniejszy projekt ręcznego usuwania dwóch pól mostu w zakresie tej mechaniki. Nie stanowi potwierdzenia pomyślnego wykonania testów ani balansu.

## Testy

`godot --headless --path . --script tests/gameplay/rainbow_bridge_test.gd` sprawdza pięć wariantów, ochronę, kolejność i tempo rozpadu oraz zapis stanu. Wymagane są także testy integracji silnika gry, AI i ręczne sprawdzenie interfejsu. Stary zapis 30×30 nie jest nadpisywany; nowy format używa `user://ragnarok_rainbow_bridge_v1.json`. Produkcja zasobów i migracja Unreal nie są modyfikowane.
