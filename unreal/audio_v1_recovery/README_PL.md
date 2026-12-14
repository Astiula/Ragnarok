# Ragnarok Audio V1 — odzyskiwanie lokalne

Oryginalny generator syntezy z archiwum Ragnarok_Audio_V1.zip, z jedną zmianą: jeden wątek roboczy zamiast ośmiu. Głosy eSpeak, proceduralne SFX, syntetyczna autorska muzyka, nie finalne nagrania aktorskie. Lokalna synteza może dawać inne bajty zależnie od wersji eSpeak/NumPy/SciPy. Nie jest to kopia ZIP. Walidator zapisuje lokalne SHA-256 i porównuje także hash intro z oryginałem. Brak odsłuchu i testów Unreal.

Uruchom wyłącznie po zatrzymaniu ciężkich operacji Procedury i Unreal. Wymaga espeak, numpy, scipy, Python 3.10+. Nie zmieniaj systemowych pakietów bez zgody. Użyj istniejącego środowiska lub osobnego venv. Nie nadpisuj istniejącego pakietu.

python3 rebuild.py /media/kondar/1TB25/Ragnarok-Audio-V1

Po sukcesie: 3420 PCM16 WAV (2670 głosów PL/EN i norweskie wstawki, 450 wokalizacji, 292 SFX, 8 utworów); intro 120 s. Manifest, CSV kwestii, indeks i raport powstają lokalnie. Oryginalny importer Unreal jest dołączony, wymaga testów UE 5.5.2.

Import partiami: ustaw RAGNAROK_AUDIO_SOURCE na katalog pakietu, RAGNAROK_AUDIO_SET=music, uruchom import_unreal.py w edytorze z PythonScriptPlugin. Następnie osobno sfx, vocalizations, voices/pl, voices/en, voices/nb. Nie nadpisuj istniejących assetów. Synchronizuj muzykę intro z 0/20/36/56/80/100/120 s; dźwięk przestrzenny dla postaci i świata, stereo muzyki, crossfade i ducking, miękkie odwołania. PL/EN zależnie od języka gry, opcjonalne norweskie wstawki 8%, bez zastępowania krytycznych komunikatów. Nie zmieniaj zasad rozpadu Bifröst. Zbadaj płynność, pamięć i rozmiar końcowej gry. Nie uznawaj importu za odbiór odsłuchowy.
