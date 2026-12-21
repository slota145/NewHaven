# NewHaven — propozycja architektury (wersja do dyskusji)

> Status: **propozycja**, nic tu nie jest jeszcze zamrożone. Sekcja 9 zawiera decyzje do podjęcia przed kodowaniem.
> Wizja gry: [VISION.md](VISION.md).

---

## 1. Główna idea: trzy warstwy

Cała architektura opiera się na jednym podziale, z którego wynika większość pozostałych decyzji:

```
┌──────────────────────────────────────────────────────────────┐
│  PREZENTACJA (view/, ui/)                                     │
│  Node3D, MultiMesh, animacje, kamera, UI, dźwięk              │
│  • czyta stan symulacji (tylko do odczytu)                    │
│  • słucha zdarzeń symulacji                                   │
│  • wysyła KOMENDY (np. PlaceBuildingCommand)                  │
└───────────────▲───────────────────────────┬──────────────────┘
                │ zdarzenia / zapytania     │ komendy
┌───────────────┴───────────────────────────▼──────────────────┐
│  SYMULACJA (sim/)                                             │
│  Czyste dane + logika. Zero Node3D, zero renderowania.        │
│  Stały tick, niezależny od FPS. Da się uruchomić headless.    │
└───────────────▲──────────────────────────────────────────────┘
                │ czyta definicje
┌───────────────┴──────────────────────────────────────────────┐
│  DANE / DEFINICJE (defs/ + data/)                             │
│  Godot Resources: GoodDef, BuildingDef, RecipeDef, TerrainDef │
│  Niezmienne w trakcie gry.                                    │
└──────────────────────────────────────────────────────────────┘
```

Zasady:

1. **Symulacja nie wie, że istnieje grafika.** Nie importuje niczego z `view/` ani `ui/`. Dzięki temu: testy bez okna, zapis gry = zapis danych symulacji, łatwe przyspieszanie czasu, osady poza ekranem nic nie kosztują graficznie.
2. **Prezentacja nie zmienia stanu bezpośrednio.** Każda akcja gracza to obiekt komendy, który symulacja waliduje i wykonuje na początku ticka. Ułatwia to undo, logowanie, testy i obsługę dotyku (UI tylko produkuje komendy).
3. **Mieszkaniec = rekord danych, nie Node.** Wizualny ludzik to „aktor", który odtwarza to, co symulacja zaplanowała (patrz sekcja 5).
4. **Encje odwołują się do siebie przez ID (int), nie przez referencje do obiektów.** `citizen.home_id`, `citizen.workplace_id`, `building.settlement_id`. To rozprzęga systemy i sprawia, że zapis gry jest trywialny.
5. **Definicje odwołują się przez StringName ID** (`&"planks"`), nie przez ścieżki do plików.

---

## 2. Systemy i ich odpowiedzialności

| System | Odpowiada za | NIE odpowiada za |
|---|---|---|
| **SimClock** | tick, prędkość (pauza/1×/2×/4×…), kalendarz (godzina, dzień, pora roku, rok), harmonogram zdarzeń | grafikę dnia/nocy (to robi view) |
| **DefDatabase** (autoload) | ładuje wszystkie `*.tres` z `data/`, indeksuje po ID, waliduje odwołania | stan gry |
| **WorldMap** | teren: wysokość, biom, cechy pól, złoża, zajętość komórek | osady, budynki jako logikę |
| **WorldGenerator** | generuje `WorldMap` z seeda (czysta funkcja: seed → dane) | cokolwiek po starcie gry |
| **Exploration** | mgła wojny, odkryte regiony, odkrycia (ruiny, źródła) | renderowanie mgły |
| **SettlementSystem** | osady, ich obszar, etap (Obóz→Miasto), specjalizacja (wyliczana), magazyn osady | szczegóły produkcji |
| **BuildingSystem** | walidacja stawiania, place budowy, instancje budynków, rozbiórka | co budynek produkuje |
| **ProductionSystem** | receptury: bufor wejściowy → czas → bufor wyjściowy, zależność od liczby pracowników | skąd surowce przyjdą |
| **LogisticsSystem** | przenoszenie towarów między buforami budynków i magazynami (zadania transportowe), później szlaki między osadami | produkcję |
| **PopulationSystem** | mieszkańcy, gospodarstwa domowe, wiek, łączenie w pary, narodziny, dorastanie | zatrudnienie |
| **HousingSystem** | przydział domów gospodarstwom, pojemność domów | — |
| **WorkforceSystem** | przydział mieszkańców do miejsc pracy (most Population ↔ Buildings) | — |
| **NeedsSystem** | żywność, później usługi i zadowolenie; zwraca modyfikatory (np. tempo przyrostu) | karanie gracza |
| **RoutineSystem** | „co mieszkaniec teraz robi i gdzie idzie" — plan dnia (dom → praca → odpoczynek) jako dane | animację ruchu |
| **Pathfinding** | ścieżki po siatce/drogach, cache tras | — |
| **SaveSystem** | serializacja stanu symulacji do/ze słownika, wersjonowanie | zapis grafiki |
| *(później)* Trade, OldWorld (zamówienia, technologie), Tech, Military, Diplomacy, Weather (logiczna) | | |

Kluczowe „mosty", które pilnują rozdziału:

- **Population ↔ Buildings** łączą się tylko przez `HousingSystem` i `WorkforceSystem`. Populacja nie wie, czym jest tartak; budynki nie wiedzą, jak działa rodzina.
- **Production ↔ Logistics** łączą się tylko przez **bufory budynków** (`input_buffer`, `output_buffer`). Produkcja: „mam w wejściu 2 kłody → po 60 tickach daję 4 deski do wyjścia". Logistyka: „w wyjściu tartaku leżą deski, ktoś ich potrzebuje → zadanie transportowe". Żadna nie woła drugiej.
- **WorldGenerator ↔ Settlement**: generator produkuje dane mapy i znika. Osady czytają `WorldMap`, nigdy generator.

---

## 3. Zależności między modułami

```
core  ◄──  defs  ◄──  sim  ◄──  view
                       ▲  ◄──  ui
                       └────── save

W obrębie sim/:

  SimClock ◄── wszyscy (czytają czas, rejestrują zdarzenia)
  WorldMap ◄── Exploration, BuildingSystem, Pathfinding, SettlementSystem
  BuildingSystem ◄── Production, Logistics, Housing, Workforce
  PopulationSystem ◄── Housing, Workforce, Needs, Routine
  Production ──X── Logistics      (tylko przez bufory)
  Population ──X── Buildings      (tylko przez Housing / Workforce)
```

Strzałka = „zależy od / czyta". `X` = zakaz bezpośredniej zależności.

### Kolejność systemów w jednym ticku

Systemy nie wołają się nawzajem w przypadkowej kolejności — `Simulation.step()` uruchamia je w stałym porządku:

1. Zastosuj komendy gracza z kolejki.
2. SimClock: przesuń czas, wyzwól zaplanowane zdarzenia.
3. Budowa (postęp placów budowy).
4. Workforce (co N ticków, nie w każdym).
5. Production.
6. Logistics.
7. Needs / konsumpcja (raz na godzinę gry).
8. Population (raz na dzień gry).
9. Settlement — ocena etapu i specjalizacji (raz na dzień gry).
10. Wyemituj zebrane zdarzenia do prezentacji (paczką, nie pojedynczo).

Stała kolejność = przewidywalność i powtarzalność (ten sam seed + te same komendy → ten sam wynik).

### Sygnały — kiedy tak, kiedy nie

- **Tak:** zdarzenia rzadkie i znaczące, z symulacji do prezentacji: `building_placed`, `building_completed`, `citizen_born`, `citizen_grew_up`, `settlement_tier_changed`, `day_started`, `season_changed`.
- **Nie:** rzeczy dziejące się co tick dla setek obiektów (pozycja mieszkańca, postęp produkcji). Prezentacja sama odpytuje stan albo interpoluje.
- **Globalny EventBus jako autoload** — wygodny, ale z czasem staje się niewidzialną siecią zależności („kto właściwie nasłuchuje tego sygnału?"). Propozycja: obiekt `SimEvents` należy do instancji `Simulation`, a widoki dostają go przy inicjalizacji. Autoloady ograniczamy do `DefDatabase` i ewentualnie ustawień.

---

## 4. Czas (SimClock) — serce architektury

```
_process(delta):
    accumulator += delta * speed_multiplier
    ticks_this_frame = 0
    while accumulator >= TICK_REAL_SECONDS and ticks_this_frame < MAX_TICKS_PER_FRAME:
        simulation.step()
        accumulator -= TICK_REAL_SECONDS
        ticks_this_frame += 1
    view.interpolation_alpha = accumulator / TICK_REAL_SECONDS
```

- Czas gry przechowywany jako **liczba całkowita ticków** (np. 1 tick = 1 minuta gry). Żadnych floatów w logice — determinizm i brak dryfu.
- Prędkość zmienia **liczbę ticków na sekundę**, nie długość ticka. Logika przy 8× działa identycznie jak przy 1×.
- `MAX_TICKS_PER_FRAME` chroni przed „spiralą śmierci" przy dużym przyspieszeniu na słabym telefonie (gra po prostu zwolni zamiast się zawiesić).
- **Harmonogram zdarzeń** zamiast odpytywania: „dziecko #42 dorasta w ticku 183 000", „tartak #7 kończy cykl w ticku 5 120". System nie sprawdza co tick wszystkich dzieci — tylko wyjmuje z kolejki to, co ma się wydarzyć teraz. To najważniejsza optymalizacja dla tysięcy mieszkańców.
- Kalendarz (dzień, pora roku) to funkcje pochodne od numeru ticka, plus sygnały `day_started` / `season_changed`.

---

## 5. Mieszkańcy: symulacja vs. aktor wizualny

To miejsce, gdzie najłatwiej popełnić błąd wydajnościowy, więc rozpisuję dokładniej.

**Symulacja** trzyma o mieszkańcu tylko dane:

```
Citizen (RefCounted)
  id, household_id, home_id, workplace_id
  birth_tick, life_stage (CHILD / ADULT / ELDER)
  partner_id, appearance_seed
  activity: { type: WALKING, from: cell, to: cell, depart_tick, arrive_tick }
          | { type: WORKING, building_id, until_tick }
          | { type: AT_HOME, until_tick } ...
```

`RoutineSystem` planuje aktywność: „wychodzi z domu o 6:30, idzie do tartaku (ścieżka 40 m, 0.8 m/s → przybywa w ticku X), pracuje do 16:00". Symulacja **nie przesuwa ludzika co klatkę** — zna tylko początek i koniec odcinka.

**Prezentacja** dla mieszkańców widocznych w kamerze:

- liczy pozycję jako interpolację po ścieżce: `t = (now - depart_tick) / (arrive_tick - depart_tick)`,
- rysuje wszystkich ludzików jednym (lub kilkoma) `MultiMeshInstance3D` — jedna instancja = jeden ludzik, kolor ubrania/rozmiar dziecka przez `instance custom data`,
- animuje chód shaderem (kołysanie kończyn w vertex shaderze), a nie szkieletem — szkieletowa animacja tysięcy postaci jest za droga, szczególnie na mobile,
- mieszkańcy poza kamerą **w ogóle nie istnieją wizualnie** — po powrocie kamery ich pozycja jest po prostu wyliczona z danych.

Efekt: koszt symulacji zależy od liczby *zdarzeń* (wyjście do pracy, narodziny), a koszt grafiki od liczby *widocznych* ludzików. Tysiąc mieszkańców w trzech osadach jest realne nawet w GDScript.

Ścieżki: `AStarGrid2D` na siatce budowlanej (drogi tańsze w koszcie), z cache tras dom↔praca. **Nie** używamy `NavigationServer3D` / `NavigationAgent3D` dla mieszkańców — avoidance i per-agent query dla setek jednostek to zbędny koszt.

---

## 6. Populacja i rodziny — proponowany model

```
Household
  id, home_id, adult_ids[2], child_ids[0..3], formed_tick
```

Cykl dzienny (PopulationSystem, raz na dzień gry):

1. **Dorastanie** — zaplanowane w harmonogramie (nie sprawdzane codziennie).
2. **Łączenie w pary** — wolni dorośli w osadzie mogą utworzyć parę **tylko jeśli istnieje wolny dom** (dom rezerwowany w momencie łączenia). Brak domów = brak nowych par = naturalny limit populacji.
3. **Narodziny** — gospodarstwo z < 3 dzieci ma szansę na dziecko; szansa modyfikowana przez `NeedsSystem` (żywność, zadowolenie). Minimalny odstęp między dziećmi.
4. **Wyprowadzka** — dorosłe dziecko po utworzeniu pary przenosi się do nowego domu i opuszcza gospodarstwo rodziców.

Do ustalenia (patrz sekcja 9): co z dorosłymi dziećmi, gdy brak domów (mieszkają z rodzicami — ile osób zmieści dom?), czy pary wymagają dwóch płci, co przy braku żywności (bez kar: np. tylko zatrzymanie narodzin + spadek zadowolenia).

Uwaga projektowa: bez śmierci populacja nigdy nie maleje. To jest OK, bo limitem są domy — ale oznacza, że gracz nie może „naprawić" przeludnienia inaczej niż budując. Warto od początku przewidzieć **przeniesienie rodziny do innej osady** (to i tak potrzebne do zakładania nowych osad bez migracji z zewnątrz).

---

## 7. Dane (Resources)

Klasy definicji w `src/defs/`, instancje `.tres` w `data/`:

```
GoodDef        id, display_name, icon, category, stack_weight
BuildingDef    id, display_name, footprint (Vector2i), build_cost: Array[GoodAmount],
               build_time_ticks, workers_needed, allowed_terrain: Array[StringName],
               recipe: RecipeDef, housing_capacity, required_tech, visual_scene
RecipeDef      inputs: Array[GoodAmount], outputs: Array[GoodAmount], duration_ticks
TerrainDef     id, color/visual, buildable, move_cost, resources: Array[...]
FeatureDef     id (ruins, hot_springs, rich_ore...), modifiers
TierDef        Obóz/Wioska/...: wymagania (populacja, budynki, potrzeby)
BalanceConfig  długość dnia, wiek dorosłości, szanse narodzin, prędkość chodu...
```

- **Uwaga na nazewnictwo:** `Resource` to klasa Godota. Surowce w grze nazywajmy `Good` / `GoodDef`, żeby nie było „Resource resource'ów".
- `DefDatabase` przy starcie ładuje wszystko i **waliduje** (np. receptura odwołuje się do nieistniejącego towaru → błąd od razu, nie w 3. godzinie gry).
- Cały balans w `BalanceConfig.tres` — strojenie gry bez dotykania kodu.

---

## 8. Świat, skala i grafika voxelowa

### Skala 10 cm — ważna uwaga

Voxel 10 cm oznacza: człowiek ≈ 18 voxeli wysokości, dom 6×8 m ≈ 60×80 voxeli podstawy. To daje ładne detale, ale **nie da się tak reprezentować terenu całego kontynentu** (1 km² = 100 mln kolumn voxeli). Propozycja:

- **10 cm = rozdzielczość modeli** (budynki, ludzie, drzewa, rekwizyty) — robione w MagicaVoxel (`.vox`), importowane do zoptymalizowanych meshy (greedy meshing, kolory w wierzchołkach, bez tekstur → tanio i dobrze na mobile).
- **Teren jest grubszy**: siatka komórek (np. 2 m) z wysokością skokową, renderowany w „voxelowym stylu" w chunkach (np. 32×32 komórki na mesh). Wygląda spójnie, ale nie jest edytowalnym światem voxelowym.
- **Bez edytowalnego terenu w stylu Minecrafta** — to osobny, bardzo drogi silnik, a wizja gry go nie wymaga.
- LOD: dla każdego modelu wersja uproszczona (np. voxele 20/40 cm) na oddalenie; automatyczny LOD Godota na voxelowych meshach często wygląda źle.
- Drzewa, kamienie, płoty, uprawy → `MultiMeshInstance3D` per chunk.

### Siatka: hexy czy kwadraty?

Propozycja hybrydy (do decyzji):

- **Siatka budowlana: kwadraty** (np. 2 m = 20 voxeli). Voxele są kwadratowe, budynki prostokątne, drogi proste — kwadraty pasują naturalnie i upraszczają stawianie, ścieżki i dotyk.
- **Regiony: hexy** (np. średnica ~60–100 m) nałożone na ten sam świat. Region ma typ terenu, cechy (ruiny, źródła, złoża) i jest jednostką eksploracji/mgły. Przypisanie komórki do regionu to tylko matematyka (`cell → hex`), granice nie muszą zgadzać się z budynkami.
- Na zbliżeniu gracz widzi i buduje na kwadratach; na oddaleniu (mapa strategiczna) widzi hexy regionów.

Alternatywy w sekcji 9.

### Klimat wizualny (później, ale z miejscem w architekturze)

- Dzień/noc: `DirectionalLight3D` + `WorldEnvironment` sterowane czasem z SimClock (czysta prezentacja).
- Pory roku: globalny parametr shadera (`season` 0..1) — kolor trawy/liści, śnieg na powierzchniach zwróconych do góry. Jeden materiał, zero podmiany modeli.
- Pogoda: cząsteczki GPU + parametry shadera; logiczna pogoda (jeśli wpływa na produkcję) osobno w sim.
- Dym z kominów: cząsteczki włączane, gdy budynek produkuje (view czyta stan budynku).

---

## 9. Decyzje do podjęcia przed kodowaniem

Przy każdej moja rekomendacja (★), ale to Twoja gra — chętnie przedyskutuję.

### D1. Siatka świata
- **A ★** Kwadraty do budowania + hexowe regiony do eksploracji (opis wyżej). + swoboda budowania, + klimat hexowej mapy; − dwa pojęcia „pola" do wytłumaczenia graczowi.
- **B** Duże hexy, budynek zajmuje cały hex (lub slot w hexie). + bardzo proste, czytelne, świetne na dotyk; − mało swobody urbanistycznej, miasto z setkami domów zajmie ogromny obszar.
- **C** Tylko kwadraty, regiony jako kwadratowe chunki. + najprostsze technicznie; − traci „planszowy" urok hexów na mapie.

### D2. Rozmiar komórki budowlanej
1 m (dużo precyzji, dużo klikania) vs **2 m ★** (dom 3×3 = 6×6 m, droga 1 komórka) vs 4 m (bardziej planszowo).

### D3. Świat ciągły czy osobne mapy osad
- **Ciągły świat w chunkach ★** — kamera płynnie przelatuje między osadami, statki/wozy jadą „naprawdę". Wymaga dobrego LOD i streamingu chunków widoku.
- Osobne mapy (jak sesje w Anno) — prościej technicznie, ale traci się poczucie jednego kontynentu.

### D4. Model logistyki
- **Abstrakcyjny** — wspólny magazyn osady, budynki biorą z niego natychmiast. Najprostszy, ale transport nic nie znaczy.
- **Fizyczny** — każdy towar niesiony przez konkretnego tragarza (jak Settlers/Banished). Najbardziej „żywy", ale najdroższy i najtrudniejszy do zbalansowania.
- **Hybryda ★** — bufory budynków + zadania transportowe z czasem trwania wyliczonym z długości drogi; tragarz/wóz to wizualizacja zadania. Transport ma znaczenie (odległość, drogi, magazyny), a symulacja zostaje tania. **W prototypie** zaczynamy od magazynu osady z zasięgiem, a zadania transportowe dodajemy w osobnym kroku.

### D5. Skala czasu
Ile realnych minut trwa dzień gry przy 1×? Ile dni ma pora roku? Ile dni trwa dorastanie? Propozycja startowa (wszystko w `BalanceConfig`, do strojenia):
- 1 tick = 1 minuta gry, dzień ≈ 6–8 min realnych przy 1×,
- pora roku = 5–7 dni, rok = 4 pory,
- dorastanie **oderwane od realizmu**: np. 8–10 dni gry (≈1 h gry przy 1×), żeby gracz *widział* pokolenia.

### D6. Szczegóły rodzin
- Czy para = kobieta + mężczyzna, czy dowolni dwaj dorośli? (Wpływa na to, czy populacja może „utknąć" przez nierówny rozkład płci.)
- Pojemność domu: 2 dorosłych + 3 dzieci, a dorosłe dzieci bez pary? Propozycja: dom ma limit osób (np. 6); dorosłe dziecko mieszka z rodzicami do czasu utworzenia pary.
- Głód: propozycja ★ bez kar śmiertelnych — tylko wstrzymanie narodzin, spadek zadowolenia, wolniejsza praca.
- Jak zasiedla się nowe osady bez migracji? Propozycja ★: gracz wysyła rodziny z istniejącej osady (ekspedycja osadników). Opcjonalnie: rzadkie statki z osadnikami jako nagroda od stolicy — czy to łamie zasadę „bez migracji"?

### D7. Kamera
- Swobodny obrót vs **obrót co 90° ★** (+ zoom, pochylenie zależne od zoomu). Stałe kąty lepiej eksponują voxele, ułatwiają czytelność i dotyk.

### D8. Ruch mieszkańców
- Tylko po drogach vs **wszędzie, ale drogi szybsze ★** (mniej frustracji na starcie, drogi nadal opłacalne).

### D9. Renderer Godota
- **Forward+** — najładniejszy na PC, ale nie działa na części mobile.
- **Mobile ★** — działa na PC i mobile, wystarczający dla kolorowego voxelowego stylu bez PBR-owych tekstur; od razu pokazuje realne ograniczenia.
- Compatibility — najsłabsze urządzenia, najmniej efektów.
- Zmiana renderera później jest możliwa, ale lepiej od początku testować na tym docelowym.

### D10. Narzędzia
- Testy symulacji: **gdUnit4 ★** lub GUT — symulacja jest headless, więc da się ją testować automatycznie („po 100 dniach bez wolnych domów liczba gospodarstw się nie zmienia").
- Import `.vox`: gotowy plugin z Asset Library vs własny importer (greedy meshing). Propozycja: zacząć od pluginu, napisać własny, gdy będzie potrzebny LOD/kontrola.
- Ścisłe typowanie GDScript (ostrzeżenia `untyped_declaration` jako błąd) — szybszy kod i mniej błędów.

---

## 10. Potencjalne problemy wydajnościowe

| Problem | Dlaczego | Zapobieganie |
|---|---|---|
| Mieszkaniec jako `Node` z `_process` | tysiące wywołań na klatkę, narzut drzewa sceny | rekordy danych + MultiMesh dla widocznych |
| Sprawdzanie wszystkich obiektów co tick | O(n) co tick przy 8× = dużo | harmonogram zdarzeń, aktualizacje co N ticków, rozkładanie (`id % N`) |
| Pathfinding per agent per klatkę | A* jest drogi | ścieżka liczona raz na aktywność, cache dom↔praca |
| Szkieletowa animacja | drogie na CPU/GPU, zwłaszcza mobile | animacja w vertex shaderze na MultiMesh |
| Liczba wierzchołków przy 10 cm voxelach | dom może mieć dziesiątki tys. trójkątów | greedy meshing, LOD, łączenie statycznych budynków w chunk |
| Draw calle | setki osobnych `MeshInstance3D` | MultiMesh, wspólne materiały (vertex color + 1 materiał) |
| Fizyka | kolizje dla wszystkiego są zbędne | brak ciał fizycznych; zaznaczanie przez matematykę siatki (promień → wysokość terenu → komórka) |
| Sygnały w gorących pętlach | narzut emisji | zdarzenia zbierane i emitowane paczką raz na tick |
| Słowniki w gorących pętlach GDScript | wolniejsze od tablic typowanych | `Array[Citizen]`, `PackedInt32Array`, indeksy zamiast kluczy tekstowych |
| Duże przyspieszenie | wiele ticków na klatkę | `MAX_TICKS_PER_FRAME`, wizualizacja może pomijać klatki |
| Cienie na mobile | bardzo drogie | jeden kierunkowy cień, krótki zasięg, opcja wyłączenia |

Furtka awaryjna: jeśli któryś system okaże się za wolny w GDScript (np. pathfinding na dużych mapach), dzięki czystemu interfejsowi da się go później przepisać jako GDExtension (C++/Rust) bez ruszania reszty.

---

## 11. Struktura folderów

```
res://
├── project.godot
├── addons/                      # gdUnit4, importer .vox
├── data/                        # INSTANCJE definicji (.tres) — edytowane w inspektorze
│   ├── goods/                   # wood.tres, planks.tres, grain.tres, flour.tres, bread.tres
│   ├── buildings/               # house.tres, woodcutter.tres, sawmill.tres, ...
│   ├── recipes/
│   ├── terrain/
│   ├── features/
│   ├── tiers/
│   └── balance/balance_default.tres
├── src/
│   ├── core/                    # bez zależności od reszty projektu
│   │   ├── sim_clock.gd
│   │   ├── calendar.gd
│   │   ├── event_scheduler.gd
│   │   ├── id_allocator.gd
│   │   └── grid_math.gd         # cell↔world, cell↔hex
│   ├── defs/                    # KLASY definicji (class_name GoodDef extends Resource …)
│   │   └── def_database.gd      # autoload
│   ├── sim/                     # CZYSTA symulacja — żadnych Node3D
│   │   ├── simulation.gd        # korzeń stanu, kolejność systemów, step()
│   │   ├── sim_events.gd
│   │   ├── commands/            # place_building.gd, demolish.gd, set_speed.gd …
│   │   ├── world/               # world_map.gd, world_generator.gd, exploration.gd
│   │   ├── settlement/
│   │   ├── buildings/
│   │   ├── production/
│   │   ├── logistics/
│   │   ├── population/          # citizen.gd, household.gd, population_system.gd
│   │   ├── housing/
│   │   ├── workforce/
│   │   ├── needs/
│   │   ├── routine/
│   │   └── pathfinding/
│   ├── view/                    # prezentacja 3D
│   │   ├── world/               # terrain_chunk_view.gd, region_overlay.gd
│   │   ├── buildings/
│   │   ├── citizens/            # citizen_renderer.gd (MultiMesh)
│   │   ├── environment/         # day_night.gd, seasons.gd, weather.gd
│   │   └── camera/
│   ├── ui/                      # HUD, panele, menu budowania
│   ├── input/                   # abstrakcja wejścia: mysz/klawiatura/dotyk → akcje
│   └── save/                    # save_system.gd
├── assets/
│   ├── vox/                     # źródła z MagicaVoxel
│   ├── meshes/
│   ├── shaders/
│   ├── materials/
│   ├── audio/
│   └── fonts/
├── scenes/
│   ├── main.tscn                # menu / bootstrap
│   └── game.tscn                # Simulation runner + widoki + UI
└── tests/
    └── sim/                     # testy headless symulacji
```

Organizacja „po warstwie, potem po funkcji" sprawia, że reguła zależności jest widoczna w ścieżce: plik w `src/sim/` nigdy nie odwołuje się do `src/view/`.

---

## 12. Zapis i odczyt gry

- Każdy system symulacji ma `to_dict() -> Dictionary` i `from_dict(d: Dictionary)`.
- Plik zapisu: `{ "version": 1, "seed": ..., "tick": ..., "systems": {...} }` zapisany przez `FileAccess.store_var` (binarnie) lub JSON (czytelny do debugowania).
- **Nie zapisujemy gry jako `.tres`** — wczytanie zasobu Godota może wykonać osadzony skrypt (ryzyko przy wymianie zapisów między graczami) i wiąże format zapisu z wewnętrzną strukturą klas.
- Pole `version` + funkcje migracji od pierwszego dnia — zapisy będą przeżywać zmiany w grze.
- Teren nie musi być zapisywany w całości: zapisujemy seed + listę zmian.

---

## 13. Kolejność implementacji (kamienie milowe)

Każdy krok kończy się czymś, co da się uruchomić i sprawdzić. Nie idziemy dalej, dopóki poprzedni nie działa.

| # | Krok | Co sprawdzamy |
|---|---|---|
| M0 | Szkielet projektu: foldery, ustawienia typowania, gdUnit4, `DefDatabase`, pierwsze `GoodDef` | projekt się otwiera, test „hello" przechodzi, baza wykrywa błędne odwołania |
| M1 | `SimClock` + kalendarz + harmonogram + UI prędkości (pauza/1×/2×/4×) + panel debug | czas płynie niezależnie od FPS; test: N ticków = ten sam stan |
| M2 | Mała mapa (np. 64×64 komórki) z seeda, 4–5 typów terenu, prosty voxelowy render terenu, kamera (pan/zoom/obrót) z abstrakcją wejścia | ten sam seed = ta sama mapa; płynna kamera |
| M3 | Stawianie budynków przez komendy, walidacja (teren, zajętość), plac budowy, modele zastępcze (kolorowe bryły) | nie da się postawić na wodzie/na innym budynku |
| M4 | Towary, magazyn osady, łańcuch 1: Las → Drwal → Tartak → Deski (pracownicy jeszcze jako liczba) | produkcja zgodna z recepturą i czasem |
| M5 | Populacja w danych: mieszkańcy, gospodarstwa, domy, dorastanie, pary, narodziny; panel debug populacji | test headless: bez wolnych domów liczba gospodarstw stoi w miejscu |
| M6 | Workforce: przydział mieszkańców do pracy, produkcja zależna od obsady | brak ludzi = brak produkcji |
| M7 | Widoczni mieszkańcy: rutyna dnia, ścieżki, MultiMesh, dzieci mniejsze od dorosłych | ludzie chodzą dom↔praca, dziecko „rośnie" wizualnie |
| M8 | Łańcuch 2: Zboże → Młyn → Mąka → Piekarnia → Chleb + konsumpcja żywności wpływająca na narodziny | głód wstrzymuje narodziny, nie zabija |
| M9 | Zapis/odczyt | zapis → odczyt → identyczny stan |
| M10 | Logistyka v1: bufory budynków + zadania transportowe | odległość od magazynu ma znaczenie |

Po prototypie (kolejność do ustalenia): dzień/noc i pory roku (wizualnie), etapy osad, eksploracja i mgła, druga osada + przenoszenie rodzin, handel między osadami, stary kontynent i technologie, pogoda, zwierzęta, porty i statki, frakcje i militaria, sterowanie dotykowe.

Uwaga: zapis gry jest w M9, ale **projektujemy pod niego od M1** (stan jako dane, ID zamiast referencji) — wtedy jego implementacja to kilka godzin, a nie przepisywanie projektu.
