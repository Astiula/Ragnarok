# Nordland · kandydat do gry Ragnarok

Osobna mapa robocza dla projektu RagnarokUnreal 5.5.2. Bez zmian w mapach Intro i Demo, plikach USD, domyślnym trybie gry, konfiguracji Vulkan i zabezpieczeniach. Mapa wymaga lokalnej kompilacji modułu edytora i importu w UE. Repozytorium zawiera modele wejściowe oraz kod. Nie zawiera wyniku kompilacji ani wytworzonych pakietów Unreal.

## Pierwsze uruchomienie na Zorin OS

Zakończ pracę innych ciężkich aplikacji. W terminalu w katalogu osobnego klonu na dysku 1TB25 uruchom `bash unreal/migration/nordgran/zorin.sh`. Opcja `--check` służy wyłącznie do sprawdzenia danych i otoczenia. Skrypt wymaga bwrap oraz dostępu do katalogu blokady nadzorcy. Otacza procesy UE montowaniem instalacji tylko do odczytu. Buduje jeden moduł docelowy z limitem jednej akcji naraz. Pierwsze uruchomienie edytora wykonuje skrypt importu. Po zapisaniu mapy skrypt otwiera ją w edytorze. Wybierz Play w edytorze. Nie uruchamiaj wersji -game.

Jeżeli środowisko blokuje montowanie, przerwij próbę i zachowaj komunikat diagnostyczny. Folder z raportami to `unreal/RagnarokUnreal/Saved/Migration`. Po przerwaniu ponów to samo polecenie bez kolejnego klonowania. Obowiązują sumy źródeł i rejestr pakietów. Częściowy import bez potwierdzenia wymaga oględzin, skrypt nie usuwa plików. Istniejąca zapisana mapa będzie tylko otwierana. Nie kieruj skryptu do aktywnego katalogu produkcji.

## Zawartość

- Plansza 30 × 30 o promieniu heksu 150 cm. Spójna siatka 722 pól lądu z klifami, grzbietami, lodem, rzeką i płaskimi miejscami pod jednostki. Utworzona na podstawie board_core.json. Most i pojedynczy łącznik są nadal sterowane przez stan rozgrywki. Współrzędne strategii i pięć wariantów połączenia pozostają bez zmian. Przygotowanie nowego źródła wymaga Blendera 4.3.2 z numpy i pustej ścieżki wyjściowej podanej po -- do sculpt_board.py.
- Nordgran Forest ma cztery poziomy szczegółowości, 59 910, 19 222, 6788 i 2596 trójkątów. Źródło .blend korzysta z sąsiedniego folderu Textures. Użyto instancji świerków i skał. Zajęte heksy są odsłaniane. Jedyny świerk w grze to Nordgran Forest. Do zbliżeń, intro, FPP i TPP stosuj tę samą siatkę co na planszy. W nowych scenach użyj funkcji Blueprint Get Nordgran Forest lub URagnarokVegetation::GetNordgranForest() w C++. W edytorze korzystaj z forest.py i jego funkcji run(). Wcześniejszy świerk GLB i wariant Hero są wyłączone z pakowania. Zmiana nie modyfikuje zapisanych poza repozytorium map ani zasobów referencyjnych Godota.
- Import obejmuje 8 opublikowanych GLB z main, w tym 3 postacie, skały, łańcuchy i więzienie Lokiego, kość i żeton. Nie wszystkie są wyświetlane na mapie. Weryfikuj wyniki w nordland-import.json. Dwalin i obie jednostki Wojowników otrzymują odpowiadające modele. Klip idle jest używany, gdy istnieje jednoznaczne dopasowanie szkieletu. Walkiria nie ma przypisanej pozycji startowej. Pozostałe jednostki zachowują oznaczenia prototypu. Użyto opublikowanego Einheriara ze znanym łączeniem karku zaakceptowanym wyłącznie dla tej wersji.
- Odniesienia do modeli gry zapisuje aktor RagnarokScenery w nowej mapie. Podczas gry teren pozostaje statyczny, elementy leśne i figury reagują na zmiany zajętości. Skrypt nie zmienia kolejki Procedury ani reguł walki.

## Kontrola w UE

Sprawdź położenie grzbietów w polach M, lodowca na północnym wschodzie i mostu na południowym wschodzie oraz widoczność etykiet. Przetestuj wybór jednostki, ruch, przejście tury, usunięcie figur, zapis F5 i wczytanie F9. Dopiero po sprawdzeniu poziomów szczegółowości, sylwetek, materiałów, skali, wydajności GPU i rozmiaru paczki można podjąć decyzję o integracji. Brakuje odbioru w PIE, pełnego zestawu modeli i walidacji wydania. Podgląd z Blendera przedstawia pierwszy wariant mostu i przykładowe rozmieszczenie lasów bez figur. Stanowi wizualizację geometrii przed importem do UE.
