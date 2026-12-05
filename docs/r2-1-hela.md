# R2.1 — etap 1: rozszerzona Hela

Na bazie R2.0. Dotychczasowe trzy ruchy K6, natychmiastowa eliminacja i odporności pozostają.

- Klątwa: jednostka w odległości 2 heksów podczas fazy Heli (lub powrotu Heli w fazie mostu) otrzymuje -1 ATK w następnej rundzie. Nie kumuluje się. Loki i Yggdrasill są odporni, analogicznie do istniejącej odporności na sąsiedztwo.
- Ślad: opuszczony po ruchu K6 heks jest zaznaczony fioletem i aktywny w następnej rundzie. Wejście lub pozostawanie na aktywnym heksie kosztuje 1 PŻ, maksymalnie raz na jednostkę w rundzie, niezależnie od liczby śladów. Działa na obie strony z tymi samymi odpornościami. Obrażenia blokują odpoczynek. Nie zmienia zasad pola startowego Heli.
- Interpretacje testowe: efekty nie kosztują PD, ślad aktywuje się od początku następnej rundy, klątwa jest nadawana przy każdej pozycji Heli podczas jej fazy. Oba warianty zasad korzystają z tych efektów.
- Zapis: osobny user://ragnarok_r2_1_v1.json. Dane śladów i znaczników rundy są zachowywane.
- Test regresji: godot --headless --path . --script tests/gameplay/r2_1_hela_test.gd. Test dodany, wymaga uruchomienia w Godot.
- Pozostałe zdolności bohaterów, dynamiczny most, pogoda i teren są poza tym pierwszym etapem R2.1.
