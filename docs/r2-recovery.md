# R2 — rany, regeneracja, odpoczynek

Pierwszy etap mechaniki R2.0 na tymczasowej planszy. Obie odmiany zasad używają parametrów ATK/OBR/PŻ/R/ZA z R2.0 i nowej tabeli walki. Wartości są początkowym projektem do testów balansu.

## Zasady
- Wynik = suma skutecznego ATK minus skuteczna OBR + K6 + modyfikator taktyczny ograniczony do [-4,4]. Modyfikator obejmuje las obrońcy, przewagę wysokości, rzekę, przeciwległe kierunki ataku i dotychczasowe wsparcie w trybie rozszerzonym. Pozostałe efekty R2 wymagają następnych etapów.
- Przedziały wyniku: <=0: straty atakujących 2, odwrót; 1–2: straty atakujących 1, odwrót; 3–4: straty obu stron 1; 5–6: obrońca traci 1; 7–8: obrońca traci 2 i odwrót; 9–10: obrońca traci 3 i odwrót; >=11: obrońca traci 4 i odwrót.
- Wygrana obrońcy przy wyniku <=0: 2 PŻ regeneracji, 1–2: 1 PŻ. Wygrana atakujących przy 5–8: 1 PŻ, >=9: 2 PŻ. Remis: brak. W walce grupowej straty i regeneracja są wspólnymi pulami; strona atakująca rozdziela je wskazując uczestników. Jedyny możliwy odbiorca jest wybierany automatycznie.
- Regeneracja bojowa maksymalnie 2 PŻ na postać na rundę. Nie przekracza maksymalnego PŻ, nie wskrzesza. Brak odwrotu kosztuje dodatkowe 2 PŻ.
- Ciężkie rany (pozostała najwyżej połowa PŻ, dla jednostek z maksymalnymi PŻ >2): ATK i zwykły ruch -1 (ruch co najmniej 1). Przy 1 PŻ dodatkowo OBR -1. Hela i odchłań nadal eliminują niezależnie od PŻ.
- Odpoczynek: automatyczne +1 PŻ na końcu rundy, po fazach Heli i mostu, pod warunkiem braku ruchu, ataku, obrony, wymuszonego odwrotu, otrzymania obrażeń, użycia zdolności oraz sąsiedztwa wroga w dowolnym momencie rundy. Stan odpoczynku jest zapisywany. Nie trzeba dodatkowo klikać przycisku.
- Leczenie przez Walkirie: +2 PŻ wybranej żyjącej własnej jednostce w zasięgu 2 (może leczyć siebie), 2 PD, odnowienie 3 rundy.
- Źródło życia Yggdrasill: +1 PŻ wszystkim sąsiednim żyjącym sojusznikom, 3 PD, odnowienie 3 rundy.
- Leczenie za PD: +1 PŻ za 2 PD, własna żyjąca jednostka poza sąsiedztwem wroga. Pula PD startuje z 5; co rundę przydziela się 4 +1 za głównego dowódcę, limit 8.
- Obie zdolności leczenia dostępne w fazie ruchu, zużywają możliwość ruchu/zdolności leczącej postaci, ale nie jej późniejszy zwykły atak. Leczenie za PD nie zużywa ruchu i nie wyklucza odpoczynku. Nieskuteczne leczenie nie zużywa PD.
- Wariant testowy: Yggdrasill nie odzyskuje PŻ żadną z tych metod, także przez Walkirie i PD. To celowo ostrzejsza ochrona przed impasem niż zakaz samoczynnej regeneracji; wymaga oceny balansu.
- Obie odmiany zasad korzystają z PD na potrzeby leczenia. Inne zastosowania PD i pozostałe zdolności R2 nie są jeszcze wdrożone.
- AI Chaosu stosuje ten sam mechanizm ran, odpoczynku i PD. Przydziela obrażenia i regenerację prostą heurystyką. Pełne planowanie odpoczynku i wykorzystania zdolności wymaga dopracowania.
- Hela wraca na start, jeśli heks pod nią się zapada.

## Ograniczenia
Tymczasowy układ mapy, wcześniejszy natychmiastowy rozpad mostu, brak nowych klątw Heli, pogody i dynamicznego terenu. Animacja pojedynku jest wcześniejszą animacją reprezentanta i nie pokazuje całej alokacji obrażeń; nie rozstrzyga mechaniki. Oddzielny plik zapisu user://ragnarok_r2_recovery_v1.json chroni starsze zapisy. Zapis jest dostępny między rozstrzygnięciami, nie w ich trakcie. Nie zmieniono gałęzi main, modeli ani Procedury.
