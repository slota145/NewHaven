# NewHaven — propozycja architektury (wersja do dyskusji)

> Status: **architektura uzgodniona** — kluczowe decyzje w sekcji 9. Szczegóły mogą się zmieniać w trakcie prototypu.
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
| **ContinentMap** | mapa hexów-regionów: biom, cechy, odkrycie, która osada gdzie, odległości między regionami | teren wewnątrz regionu |
| **RegionMap** (jedna na region) | teren regionu na siatce 1 m: wysokość, typ podłoża, zasoby, zajętość komórek | osady, budynki jako logikę |
| **WorldGenerator** | generuje `ContinentMap` i `RegionMap` z seeda (czysta funkcja: seed → dane) | cokolwiek po starcie gry |
| **Exploration** | mgła wojny, odkryte regiony, odkrycia (ruiny, źródła) | renderowanie mgły |
| **SettlementSystem** | osady, ich obszar, etap (Obóz→Miasto), specjalizacja (wyliczana), magazyn osady | szczegóły produkcji |
| **BuildingSystem** | walidacja stawiania, place budowy, instancje budynków, rozbiórka | co budynek produkuje |
| **ProductionSystem** | receptury: bufor wejściowy → czas → bufor wyjściowy, zależność od liczby pracowników | skąd surowce przyjdą |
| **LogisticsSystem** | przenoszenie towarów między buforami budynków i magazynami (zadania transportowe), później szlaki między osadami | produkcję |
| **PopulationSystem** | mieszkańcy, gospodarstwa domowe, wiek, łączenie w pary, narodziny, dorastanie | zatrudnienie |
| **HousingSystem** | mieszkania (`Dwelling`) w budynkach, przydział gospodarstwom, pojemność | — |
| **WorkforceSystem** | przydział mieszkańców do miejsc pracy (most Population ↔ Buildings) | — |
| **NeedsSystem** | żywność, później usługi i zadowolenie; zwraca modyfikatory (np. tempo przyrostu) | karanie gracza |
| **RoutineSystem** | „co mieszkaniec teraz robi i gdzie idzie" — plan dnia (dom → praca → odpoczynek) jako dane | animację ruchu |
| **Pathfinding** | ścieżki hierarchiczne: graf dróg + lokalne A* na siatce, cache tras | — |
| **PortSystem** *(po prototypie)* | moduły portu, miejsca cumowania, kolejka statków, załadunek | ruch statków po mapie kontynentu (to Trade) |
| **SaveSystem** | serializacja stanu symulacji do/ze słownika, wersjonowanie | zapis grafiki |
| *(później)* Trade, OldWorld (zamówienia, technologie), Tech, Military, Diplomacy, Weather (logiczna) | | |

Kluczowe „mosty", które pilnują rozdziału:

- **Population ↔ Buildings** łączą się tylko przez `HousingSystem` i `WorkforceSystem`. Populacja nie wie, czym jest tartak; budynki nie wiedzą, jak działa rodzina.
- **Production ↔ Logistics** łączą się tylko przez **bufory budynków** (`input_buffer`, `output_buffer`). Produkcja: „mam w wejściu 2 kłody → po 60 tickach daję 4 deski do wyjścia". Logistyka: „w wyjściu tartaku leżą deski, ktoś ich potrzebuje → zadanie transportowe". Żadna nie woła drugiej.
- **WorldGenerator ↔ Settlement**: generator produkuje dane mapy i znika. Osady czytają `ContinentMap` i `RegionMap`, nigdy generator.

---

## 3. Zależności między modułami

```
core  ◄──  defs  ◄──  sim  ◄──  view
                       ▲  ◄──  ui
                       └────── save

W obrębie sim/:

  SimClock ◄── wszyscy (czytają czas, rejestrują zdarzenia)
  ContinentMap ◄── Exploration, SettlementSystem, (później) Trade
  RegionMap ◄── BuildingSystem, Pathfinding, SettlementSystem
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

### Mieszkania, nie domy (DECYZJA D6)

Ponieważ domy miejskie mieszczą kilka rodzin, jednostką mieszkalną jest **mieszkanie** (`Dwelling`), a budynek ma ich jedno lub więcej:

| Typ budynku | Mieszkań | Miejsc w mieszkaniu |
|---|---|---|
| Mały dom | 1 | 3–4 |
| Średni dom | 1 | 4–5 |
| Duży dom | 1 | 5–6 |
| Dom miejski (`town_house`, „Kamienica”) | 2 | 6 |

W danych: `BuildingDef.dwellings: Array[DwellingDef]` (każdy z `capacity`). Gospodarstwo domowe zajmuje **mieszkanie**, nie budynek.

```
Household
  id, dwelling_id, adult_ids (para: kobieta + mężczyzna),
  child_ids, adult_children_ids, formed_tick
Dwelling
  id, building_id, capacity, household_id (lub -1)
```

Cykl dzienny (PopulationSystem, raz na dzień gry):

1. **Dorastanie** — zaplanowane w harmonogramie (nie sprawdzane codziennie). Dorosłe dziecko **zostaje z rodzicami**, dopóki nie utworzy pary.
2. **Łączenie w pary** — wolni dorośli **kobieta + mężczyzna** z tej samej osady mogą utworzyć parę **tylko jeśli istnieje wolne mieszkanie** (rezerwowane w chwili łączenia). Brak mieszkań = brak nowych par = naturalny limit populacji.
3. **Narodziny** — możliwe, gdy dzieci < 3 **i** w mieszkaniu jest wolne miejsce; szansa modyfikowana przez `NeedsSystem` (żywność, zadowolenie). Minimalny odstęp między dziećmi.
4. **Wyprowadzka** — po utworzeniu pary oboje przenoszą się do nowego mieszkania, zwalniając miejsca u rodziców.

Konsekwencje, które warto znać:

- **Mały dom (3–4 miejsca) = maksymalnie 1–2 dzieci.** To naturalna zachęta do budowania większych domów — fajna mechanika progresji, nie błąd.
- **Pełne mieszkanie blokuje narodziny**, dopóki dorosłe dzieci się nie wyprowadzą. Domy więc same „regulują" przyrost.
- **Płeć przy narodzinach jest lekko wyrównywana** (losowanie ważone aktualnym bilansem w osadzie), żeby populacja nie utknęła na nierównej liczbie kobiet i mężczyzn. Ekspedycja startowa jest zrównoważona.
- **Głód bez kar śmiertelnych:** wstrzymanie narodzin, spadek zadowolenia, wolniejsza praca.
- Bez śmierci populacja nigdy nie maleje — limitem są mieszkania.

### Skąd nowi mieszkańcy w nowych osadach

- Główna droga: **gracz wysyła rodziny/pary z istniejącej osady** (ekspedycja osadników) — potrzebne od momentu drugiej osady.
- Dodatkowo: **rzadkie statki z osadnikami od stolicy jako nagroda** (np. za zamówienie królewskie lub technologię). Nie jest to stała migracja — to wydarzenie, które gracz świadomie zdobywa. Osadnicy przybywają jako gotowe pary/rodziny.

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
- **Teren jest grubszy**: siatka 1 m (ta sama co budowlana) z wysokością skokową, renderowany w „voxelowym stylu" w chunkach (np. 32×32 m na mesh). Wygląda spójnie, ale nie jest edytowalnym światem voxelowym.
- **Bez edytowalnego terenu w stylu Minecrafta** — to osobny, bardzo drogi silnik, a wizja gry go nie wymaga.
- LOD: dla każdego modelu wersja uproszczona (np. voxele 20/40 cm) na oddalenie; automatyczny LOD Godota na voxelowych meshach często wygląda źle.
- Drzewa, kamienie, płoty, uprawy → `MultiMeshInstance3D` per chunk.

### Dwa poziomy świata (DECYZJA D1 + D3)

```
MAPA KONTYNENTU (strategiczna)            REGION (instancja)
  ⬡ ⬡ ⬡ ⬡                                 ┌──────────────────────┐
 ⬡ ⬡ ★ ⬡ ⬡   ── wejście do regionu ──►    │ siatka 1 m × 1 m      │
  ⬡ ⬡ ⬡ ⬡                                 │ teren, budynki, ludzie│
  hex = symbol regionu                     └──────────────────────┘
```

- **Mapa kontynentu**: hexy są *symbolami* regionów. Służą do eksploracji (mgła, odkrycia), wyboru miejsca na osadę, szlaków handlowych między regionami, ekspedycji. Dane: `ContinentMap` → lista `RegionInfo` (biom, cechy, odkryty?, osada?).
- **Region = osobna instancja/mapa** z własnym terenem generowanym z `seed regionu + typ terenu + cechy`. Gracz wchodzi do regionu, żeby budować i oglądać osadę.
- **Siatka budowlana: 1 m × 1 m** (10 × 10 voxeli). Budynki mają **dowolne prostokątne footprinty** (np. szopa 3×4, dom 6×8, młyn 10×12), co daje bardzo swobodne budowanie. Drogi też na siatce 1 m (np. ścieżka 2 m, droga 3 m szerokości).
- **Jeden region = jedna osada/miasto** (DECYZJA D11). Osada nie ma osobnych granic: jej obszarem jest cały region. To upraszcza model (`settlement_id == region_id`).
- **Duże regiony** (DECYZJA D12): bazowo **1024 × 1024 m (≈1 km², ~1 mln komórek)**, z architekturą przygotowaną na 2048 × 2048 m. Rozmiar jest parametrem generatora, więc w prototypie (M2) zaczynamy od małego regionu i powiększamy po testach wydajności.

#### Co oznacza duży region technicznie

| Obszar | Rozwiązanie |
|---|---|
| Teren | Dane wysokości to tylko kilka MB. Mesh w chunkach 32×32 m (~1000 chunków), **LOD per chunk** (dalekie chunki w niższej rozdzielczości), widoki chunków budowane i usuwane w miarę ruchu kamery. |
| Pathfinding | Jeden `AStarGrid2D` na milion komórek jest za ciężki do częstych zapytań, szczególnie na telefonie. **Pathfinding hierarchiczny:** graf dróg (węzły = skrzyżowania, `AStar2D`) do dalekich tras + lokalne A* na siatce tylko dla pierwszego i ostatniego odcinka. Trasy dom↔praca w cache. |
| Budynki | Statyczne budynki scalane w mesh per chunk (mniej draw calli); pojedynczy mesh tylko dla budynków z animacją (młyn, dźwig). |
| Daleki zoom | Mocno uproszczone LOD budynków i drzew; mieszkańców i drobnych rekwizytów w ogóle nie rysujemy powyżej pewnej wysokości kamery. |
| Symulacja | Rozmiar regionu prawie nie wpływa na koszt symulacji — zależy on od liczby budynków, mieszkańców i zdarzeń. |

**Konsekwencja dla symulacji:** wszystkie regiony z osadami są symulowane **cały czas** (to tylko dane), ale wizualnie załadowany jest tylko jeden region naraz. Dzięki rozdziałowi sim/view osada, której nie oglądasz, normalnie produkuje, rośnie i handluje. Przejście do innego regionu = zniszczenie widoków starego i zbudowanie widoków nowego — stan symulacji się nie zmienia.

**Konsekwencja dla transportu między osadami:** wozy/karawany/statki między regionami istnieją w symulacji jako zadania z czasem podróży po mapie kontynentu; wizualnie można je pokazać jako ikonki na mapie hexów oraz jako wjeżdżające/wyjeżdżające jednostki na krawędzi regionu.

### 8a. Porty i statki (DECYZJA D13)

Porty mają być rozbudowane i piękne — to jedno z miejsc, gdzie gracz będzie najczęściej przybliżał kamerę. Dlatego port **nie jest pojedynczym budynkiem**, tylko kompleksem budowanym z modułów:

| Moduł | Rola |
|---|---|
| Nabrzeże (quay) | stawiane odcinkami wzdłuż linii brzegowej, jak drogi; podstawa portu |
| Pomost / molo (pier) | wychodzi w wodę, wyznacza **miejsca cumowania** |
| Miejsce cumowania (berth) | określa, jak duży statek może przybić (wynika z długości pomostu i głębokości wody) |
| Dźwig portowy | przyspiesza załadunek; animowany |
| Magazyn portowy | bufor towarów na eksport/import |
| Stocznia | budowa statków (pochylnia z widocznym, rosnącym kadłubem) |
| Latarnia morska | dekoracja + bonus (np. bezpieczniejsze trasy) |
| Urząd portowy | zarządzanie szlakami morskimi |
| Dekoracje | beczki, skrzynie, sieci, łodzie rybackie, mewy |

W danych: `PortModuleDef extends BuildingDef` (z wymaganiami typu „na brzegu", „na wodzie o głębokości ≥ X") oraz `ShipDef` (klasa statku, pojemność, prędkość, wymagana długość/głębokość miejsca cumowania, model, żagle).

W symulacji: `PortSystem` wie, jakie moduły tworzą port, ile ma miejsc cumowania i jakiej wielkości, oraz jak szybki jest załadunek. Statek to zadanie transportowe (jak wóz), ale z fazami: **podpływanie → cumowanie → rozładunek/załadunek → odpływanie**. Kolejka statków czekających na wolne miejsce.

W prezentacji (tu jest „wow"):

- **Statki** to szczegółowe modele voxelowe z osobnymi częściami: kadłub, maszty, żagle, flagi. Żagle i flagi animowane shaderem (wiatr), kołysanie na falach, żagle zwijane podczas cumowania.
- Statek podpływa z krawędzi regionu po wyznaczonym torze wodnym, zwalnia, cumuje; tragarze i dźwig przenoszą skrzynie.
- **Woda**: dedykowany shader (fale, piana przy brzegu i pomostach, odbicia nieba w uproszczonej formie zgodnej z rendererem Mobile). Teren pod wodą ma głębokość, która wpływa na kolor wody i na to, gdzie mogą pływać duże statki.
- Nocą: światła w oknach, latarnie na nabrzeżu, światło latarni morskiej.

Wymaganie dla generatora regionów: regiony nadbrzeżne muszą mieć ciekawą linię brzegową z różną głębokością (płycizny, głęboka zatoka = „naturalny port" z wizji).

#### Plan portu i pierwszego statku (przyjęty przez autora 2026-12-22)

Stan wyjściowy: morze to ok. 1/5 regionu, a dno jest najwyżej 2 m pod wodą (wysokości są obcinane do 0).

| Rodzaj | Wysokość nad wodą | Dla kogo |
|---|---|---|
| Niski pomost (drewno) | ok. 0,75 m | łodzie, małe statki |
| Wysoki pomost (grube pale) | ok. 2 m | średnie statki |
| Niskie nabrzeże (kamień) | ok. 0,75 m | łodzie, rynek rybny |
| Wysokie nabrzeże (kamień) | ok. 2–2,5 m | średnie i duże okręty |

- Rysowanie linią jak drogi, nabrzeża także prostokątem. Pale i ściany sięgają dna; koszt rośnie z głębokością.
  Między poziomami same powstają rampy lub schody; wozy wjeżdżają na nabrzeże.
- **Zasięg budowy = głębokość dna** (np. 4 m → 7 m → bez limitu), nie odległość od brzegu. Na początku stały limit;
  ulepszenia razem z eksportem do stolicy.
- **Kamień** z nowego kamieniołomu na skałach, a na start trochę przywiezione statkiem.
- **Handel pierwszym statkiem:** wymiana towar za towar, bez pieniędzy.
- Pierwszy statek: dwumasztowy **bryg kupiecki** ok. 20 m pod flagą Starego Królestwa (`assets/concepts/ships/brig.md`).

Kolejność (każdy krok osobno do pogrania):
1. ✅ **Morze i kamień (2026-12-22, zob. notatki z realizacji):** głębia do 8–10 m, naturalna zatoka, więcej morza za krawędzią mapy, kolor wody od głębokości,
   kamieniołom. Ląd bez zmian; zapisy mają działać dalej (region powstaje z ziarna, więc sprawdzić stare zapisy).
2. ✅ **Pomosty i nabrzeża (2026-12-22, zob. notatki z realizacji):** cztery rodzaje.
3. ✅ **Pierwszy statek (2026-12-22, zob. notatki z realizacji):** przypłynięcie, cumowanie, osadnicy, wymiana.
4. ✅ **Życie portu (2026-12-22, zob. notatki z realizacji):** latarnie, mewy, rekwizyty, mieszkańcy na nabrzeżu.

Stocznia z kutrem jest od 2026-12-23. Potem: dźwig, latarnia morska, wielkie okręty.

### 8b. Dekoracje, prestiż, zamki (DECYZJA D21)

- **Dekoracje** to lekkie obiekty bez symulacji: `DecorationDef` (model, koszt, wpływ na zadowolenie w promieniu).
  Stawiane na **siatce 0,25 m** z obrotem co 15°, osobna siatka zajętości od budynków (dekoracja nie blokuje
  pola na 1 m, tylko własny ślad). Rysowane jako MultiMesh na rodzaj i kawałek terenu — tysiące drobiazgów
  bez kosztu wydajności. Zapis: lista (def, pozycja, obrót).
- **Domy rosnące z rodziną**: warianty modelu wybierane z zadowolenia i zamożności rodziny (sama prezentacja +
  jedna liczba w sim).
- **Prestiż**: wartość osady liczona z budowli prestiżowych, okrętów, dekoracji i kolekcji; wpływa na przybycia
  osadników i statków, zamówienia oraz etapy osady. Liczony rzadko (np. raz na dzień gry), nie co tick.
- **Okręty**: każdy statek to encja z nazwą, typem, wyglądem (żagle, galion, flaga) i kosztem utrzymania; duże
  typy są celem na długo. Cumują w porcie modułowym (sekcja 8a).
- **Zamki** budowane tak jak porty: moduły na siatce — **mury rysowane linią** (segmenty z automatycznym łączeniem
  narożników i dopasowaniem do terenu), wieże i bramy w węzłach muru, budynki zamkowe wewnątrz, garnizon jako
  pracownicy. Ten sam mechanizm „rysowania linią” posłuży drogom, płotom i murom miejskim.
- **Kronika**: lista wpisów (tick, typ, ID osób/budynków) w zapisie gry; tekst składany w UI. Pomniki wskazują
  osobę z kroniki.

### Klimat wizualny (później, ale z miejscem w architekturze)

- Dzień/noc: `DirectionalLight3D` + `WorldEnvironment` sterowane czasem z SimClock (czysta prezentacja).
- Pory roku: globalny parametr shadera (`season` 0..1) — kolor trawy/liści, śnieg na powierzchniach zwróconych do góry. Jeden materiał, zero podmiany modeli.
- Pogoda: cząsteczki GPU + parametry shadera; logiczna pogoda (jeśli wpływa na produkcję) osobno w sim.
- Dym z kominów: cząsteczki włączane, gdy budynek produkuje (view czyta stan budynku).

---

## 9. Podjęte decyzje

Ustalone z autorem 2026-12-21. Zmiana którejkolwiek = aktualizacja tej sekcji.

| # | Temat | Decyzja | Konsekwencje |
|---|---|---|---|
| D1 | Siatka (uzupełnia D20) | Hexy na mapie kontynentu = symbole regionów. W regionie siatka **1 m × 1 m**, budynki o dowolnych prostokątnych footprintach. | Bardzo swobodne budowanie; więcej komórek do pathfindingu (dlatego region ma ograniczony rozmiar). |
| D2 | Rozmiar komórki | **1 m** (10 × 10 voxeli). | Drogi i budynki mają różne szerokości w metrach; teren też na siatce 1 m. |
| D3 | Organizacja świata (uzupełnia D20) | **Każdy region to osobna instancja/mapa.** Mapa kontynentu jest strategiczna. | Symulacja wszystkich osad działa stale, widok ładuje jeden region naraz. Transport międzyregionalny to zadania na mapie kontynentu. |
| D4 | Logistyka | **Hybryda:** bufory budynków + zadania transportowe z czasem zależnym od drogi; tragarz/wóz to wizualizacja zadania. | Prototyp zaczyna od magazynu osady z zasięgiem, zadania transportowe w M10. |
| D5 | Skala czasu | 1 tick = 1 minuta gry; **dzień ≈ 7 min** realnych przy 1×; pora roku 5–7 dni; **dorastanie ≈ 1 h** gry przy 1×. Wszystko w `BalanceConfig`. | Pokolenia widoczne w jednej sesji gry. |
| D6 | Rodziny | Para = **kobieta + mężczyzna**. Dorosłe dzieci mieszkają z rodzicami do czasu utworzenia pary. Pojemność zależy od budynku: mały 3–4, średni 4–5, duży 5–6, **dom miejski 2–3 mieszkania po 5–6 osób**. Rzadkie **statki z osadnikami jako nagroda** od stolicy. | Jednostka mieszkalna = `Dwelling` (mieszkanie), nie budynek. Lekkie wyrównywanie płci przy narodzinach. Szczegóły w sekcji 6. |
| D7 | Kamera | **Swobodny obrót 360°** + zoom + przesuwanie. | Modele voxelowe muszą wyglądać dobrze z każdej strony. Warto dodać przycisk „wyrównaj do północy". Na dotyk: obrót dwoma palcami. |
| D8 | Ruch mieszkańców | Wszędzie, ale drogi szybsze *(rekomendacja, bez sprzeciwu — do potwierdzenia przy M7)*. | Koszt komórki w `AStarGrid2D` zależny od nawierzchni. |
| D9 | Renderer | **Mobile.** | Kolory w wierzchołkach, prosty materiał, ograniczone cienie; ten sam renderer na PC i telefonie. |
| D10 | Narzędzia | **Własny lekki framework testów** (jak w Voxel RPG, `tests/test_base.gd`) zamiast gdUnit4; gotowy importer `.vox` na start; ścisłe typowanie GDScript (nietypowane deklaracje = błąd). | Testy bez dodatków, ten sam sposób co w drugiej grze autora; `tests/test_project.gd` pilnuje reguł zależności. |
| D11 | Osady w regionie (uzupełnia D20) | **Jeden region = jedna osada/miasto.** | `settlement_id == region_id`; brak granic osad wewnątrz regionu. |
| D12 | Rozmiar regionu | **Duży: bazowo 1024 × 1024 m**, architektura gotowa na 2048 × 2048 m. Prototyp zaczyna mniejszym regionem. | Chunki terenu z LOD, pathfinding hierarchiczny (graf dróg + lokalne A*), scalanie statycznych meshy. Szczegóły w sekcji 8. |
| D13 | Porty i statki | **Rozbudowane, modułowe porty i dopracowane wizualnie statki** — jedna z wizytówek gry. | Osobny system `PortSystem`, modułowe definicje, shader wody wysokiej jakości. Szczegóły w sekcji 8a. |
| D14 | Grafika koncepcyjna | Koncepty i referencje modeli generowane w **Gemini (Nano Banana 3)**. | Proces opisany w [ART_PIPELINE.md](ART_PIPELINE.md). |
| D15 | Aktualizacje | **Aktualizacja z menu gry od pierwszej wersji** — updater z Voxel RPG: CI publikuje wydanie `nightly`, gra pobiera paczkę `.pck`. | `BASE_LEVEL` w `src/core/updater.gd` przy zmianach, których paczka nie przeniesie. Szczegóły w README. |
| D16 | Epoka i świat | **Fikcyjna mieszanka średniowiecza i kolonializmu.** | Wczesne osady drewniane (palisady), duże miasta kamienne (mury, zamek, katedra); żaglowce i porty od początku. Opis w STYLE_GUIDE.md. |
| D17 | Flagi i symbole | **Wyłącznie fikcyjne** flagi, herby i państwa. | Własna flaga stolicy i kolonii; prompty zawsze zastrzegają brak podobieństwa do realnych państw. |
| D18 | Ustawienia nowej gry | Gracz **dostosowuje grę przy tworzeniu**: osadnicy na start, towary na start, rozmiar regionu, ziarno, tempo budowy/dorastania, tryb swobodny itd. Gotowe zestawy + ręczna konfiguracja. | Wszystkie wartości startowe żyją w `GameSetup` (Resource, zestawy w `data/setup/`), przekazywanym do `Simulation` — nigdy na sztywno w kodzie. Ekran „Nowa gra” po M5 (gdy są już osadnicy i towary). |
| D19 | Budowanie na zboczach | **Teraz:** budynek sam się wyrównuje — wkopuje się w stok do 0,5 m (`max_cut`, teren pod nim zostaje obniżony) i stoi na kamiennym fundamencie do 1,5 m (`max_fill`) po niższej stronie; razem do 2 m różnicy. **Później (propozycja, do potwierdzenia):** płatne prace ziemne — narzędzie „Wyrównaj teren” kosztujące złoto/towary i czas pracy robotników, z limitem nachylenia brzegów. | Zmiany wysokości trzyma `RegionMap.height_edits` (zapis: ziarno + zmiany, jak wycięte drzewa); widok przebudowuje tylko dotknięte kawałki terenu. Prace ziemne po wprowadzeniu złota i robotników (po M6). |
| D20 | Jeden świat z regionów (zmienia D1, D3, D11; 2026-12-21) | Rozważony jeden wielki otwarty świat — odrzucony (telefon, symulacja wszystkich osad, zapis, rozwój krokami). Zamiast tego **regiony zostają miejscami budowy i symulacji, ale są wycinkami jednego spójnego kontynentu**: teren z jednego szumu świata (rzeka płynie przez kilka regionów, brzegi się zgadzają), **na krawędzi regionu widać uproszczonych sąsiadów** (teren, nocą światła ich osad), a **oddalenie kamery płynnie przechodzi w mapę kontynentu** (statki, karawany w drodze), przybliżenie innej osady przenosi do niej. Podróż i przeprowadzka zostają wydarzeniem. | Generator regionu bierze współrzędne regionu na kontynencie i próbkuje wspólny szum świata (zmiana przed etapem „druga osada”, do tego czasu jeden region). Widok sąsiadów: tanie meshe niskiej szczegółowości. Zostawia możliwość połączenia sąsiednich regionów w przyszłości. |
| D21 | Co przyciąga do gry (2026-12-21) | Przyjęte wszystkie pomysły z `VISION.md`, sekcja 16: imiona i rodziny, kronika, pomniki, wydeptane ścieżki, domy rosnące z rodziną, zima z mechaniką, **opcjonalne dekorowanie** (jak najwięcej szczegółów), **prestiż** (drogie okręty jako inwestycja, **modułowe zamki**, rezydencja gubernatora, wielkie budowle, gabinet osobliwości), mapa-pergamin, listy ze Starego Kontynentu, flaga i herb, tryb dioramy, ekran powrotu, mody. | Imiona i więzi rodzinne od M5 (dane), ślady ruchu od M7. Reszta po prototypie, każde jako osobny etap. Technicznie: sekcja 8b. |
| D22 | Widoczna praca (życzenie autora 2026-12-21, mieszanka przyjęta przez autora) | Mieszanka: **wiaty** dla ciężkiego rzemiosła (tartak, kuźnia, szkutnia), **stanowiska na zewnątrz** (pola, rąbanie drewna, kram przed piekarnią) i **zdejmowany dach** po wybraniu zamkniętego budynku; razem z dachem znikają **dwie ściany między kamerą a wnętrzem** (pomysł autora). | Definicja budynku dostaje listę stanowisk (miejsce, kierunek, animacja), wspólną dla wszystkich trzech sposobów. Wnętrza są częścią modelu, bez osobnych scen. |
| D23 | Handel ze Starym Kontynentem (2026-12-25) | **Listy** (dobrowolne prośby z nagrodą) i **Księga Przywilejów** (drzewko postępu w 5 zakładkach), oba spłacane towarami, które statek naprawdę zabrał. **Złoto** istnieje tylko w handlu i na rzeczy prestiżowe (okręty, wojsko), nigdy między osadnikami. Obecne budynki nie zostają zamknięte. Szczegóły: `VISION.md`, sekcja 9. |

### Otwarte kwestie (do ustalenia później, nie blokują M0–M3)

- Jak dokładnie wygląda wejście/wyjście z regionu dla wozów i statków.
- **Nowe modele budynków** (przyjęte przez autora 2026-12-22, przed rybołówstwem): ✅ domy z wariantami → warsztaty →
  magazyn, wozownia, drobiazgi. Zaglądanie do środka zostaje. Prompty do Gemini: `assets/concepts/buildings/houses.md`.
- ✅ **Ogród warzywny** (wybór autora, zrobione 2026-12-23); koncepty `vegetables_v01`, `garden_poses_v01`:
  - Osobna karta `garden` (`BuildingDef.field` + `garden`), rysowana jak pole. Gracz wybiera przy rysowaniu i w panelu (`CropPicker`, `SetCropCommand`):
    marchew, cebulę, fasolę, dynie, kapustę, rzepę albo po trochu wszystkiego (`Crops`). Zmiana działa od następnego sadzenia (`Building.crop`, `planted`, `previous`).
  - Te same etapy co pole (`Farming`), ale dwa razy w roku: zbiór 2 dni po początku lata i jesieni, żeby nie wchodził na żniwa. Zimą odpoczywa.
    Inna uprawa niż ostatnio daje **+15%**, ta sama nie jest karana, mieszanka jest bez premii. Rzepy jest najwięcej, dynia jest najdroższa w porcie.
  - Warzywa je się od razu; idą na stół przed rybami, mięsem i chlebem. To nie są żniwa: nie wywołują święta plonów.
  - Widok: `GardenNode` (grządki, ścieżki, płotek z wikliny, beczka, kompost, wiata, słoneczniki, wrona na strachu), `GardenModels`, `garden.gdshader`;
    pozy 138-145. Podlewanie jest tylko ozdobą (robi to ktoś bez zajęcia). Co siódme warzywo wyrywa się z upadkiem i mikromarchewką.
  - Testy: `test_garden.gd`; zrzuty: `garden_look`, `garden_kinds`, `garden_work`, `garden_ui`.
- ✅ **Spichlerz** (`granary`, zrobione 2026-12-23; `granary_v01.jpg`): pierwszy budynek, który nie jest prostokątem.
  - Obrys: `BuildingDef.gaps` (części planu, których budynek nie zajmuje) i `door` (kratka przed drzwiami). Prawdziwe kratki liczy
    `BuildingSystem.cells_at()`, zapisują się w `Building.shape` (puste = zwykły prostokąt, więc stare zapisy działają bez zmian). Wolny zaułek 5×4 jest gracza.
  - Skład tylko na jedzenie, zboże i mąkę (`food_only`, `LogisticsSystem.is_food`). Reszta idzie do magazynu, a dopóki go nie ma, do obozu.
    Zapas osady jest dalej jeden, wspólny; kilka spichlerzy pokazuje go po równo. Jedzenie się nie psuje.
  - Spichlerznicy noszą tylko jedzenie (worki na ramieniu), a co drugi raz zostają chwilę przy pracy: worek na linie, szuflowanie, wsypywanie do
    skrzyni, kot. Bez zboża liczą pustki albo głaszczą kota. Sama praca przy zbożu jest ozdobą. Pozy 146-155.
  - Zapas widać w skrzyniach na podwórku, a po otwarciu także w skrzyniach, wieży, na półkach i pod belkami (`GranaryWork.inside`).
  - Dwa **koty** (`CatMeshes`, `GranaryWork.cats`): chodzą, siedzą, śpią, zimą jeden siedzi w środku. Czasem przebiega mysz. Na wieży kurek w kształcie kota.
  - Testy: `test_granary.gd`; zrzuty: `granary_look`, `granary_inside`, `granary_work`, `granary_carry`, `granary_ui`.
- ✅ **Dobudówki domów i piekarni oraz koty w porcie** (życzenie autora, zrobione 2026-12-24):
  - Średni dom ma skrzydło ze spiżarnią (plan L, zaułek 3×3 dla gracza), duży wieżyczkę ze schodami i lunetą, piekarnia okrągły domek pieca.
    Mały dom zostaje prosty. Koszty, liczba miejsc i praca bez zmian; dobudówki są ozdobą. Rysuje je `AnnexModels`.
  - `BuildingDef.body` = gdzie w planie stoi właściwa bryła; jej środek (`Building.middle()`) jest zerem modelu, więc łóżka, stół, piec i miejsca pracy
    się nie ruszyły. **Budynki ze starych zapisów** (dawny rozmiar, puste `shape`) nie mają dobudówki i zostają co do kratki takie jak były.
  - Koty portu (`PortCats`, do 3 zależnie od długości brzegu): chodzą po krawędzi nabrzeży, śpią w nocy, obracają się za najbliższą mewą; jeden czeka przy każdej
    chacie rybackiej i sieciarni. Tylko widok, nic się nie zapisuje.
  - Stuknięcie kota (portowego, ze spichlerza albo z magazynu): miauknięcie (`purr`), dymek z imieniem; panel budynku się nie otwiera.
  - Testy: `test_annexes.gd`; zrzuty: `annex_medium|large|bakery` (z końcówką `_in`, `_site`), `port_cats`.
  - Do uzgodnienia: koty na targu i przy domach.
- ✅ **Magazyn na planie U** (zgoda autora, zrobione 2026-12-24; `StoreWings`): dawny magazyn 7×9 (`body`) i dwie otwarte wiaty wysunięte 3 m przed front;
  całość 13×12, wolne są podwórze (7×3) i oba tylne rogi. Koszt nowego bez zmian; dawny dostaje wiaty przez „Dobuduj” (6 drewna, 4 deski).
  Pod wiatami leży prawdziwy zapas (`StoreWings.goods`, magazyny dzielą się nim po równo; jedzenie tylko, gdy nie ma spichlerza). Półki w środku budynku są na razie ozdobą.
  Testy: `test_annexes.gd`; zrzuty: `annex_storehouse`, `annex_storehouse_in`, `extend_storehouse`.
- ✅ **Tragarze pod wiatami i kot magazynowy** (zgoda autora, zrobione 2026-12-24; `StoreWork`): gdy nie ma czego nosić, każdy z czterech robi co innego:
  przekłada deski ze stosu na stos, przestawia skrzynkę na regale, liczy kamień albo głaszcze kota. Ruszają tylko to, co naprawdę leży, i po rundzie (90 ticków) wszystko
  wraca na miejsce; to sam obraz, symulacja o tym nie wie. Bez towaru stoją w budynku jak dawniej. Kot śpi na pierwszym stosie desek i chodzi wygrzewać się przed wiatę.
  Miauknięcia `purr_a` i `purr_b` grają na zmianę (`SoundBook.IN_TURN`, życzenie autora). Testy: `test_porters.gd`; zrzuty: `porters`, `porters_right`, `porters_open`.
- ✅ **Chata drwala na planie L** (zgoda autora, zrobione 2026-12-24; `HutModels`, `HutWork`): stara chata 5 × 5 plus boczna wiata 3 × 3 (`annex`,
  można ją dobudować za samo drewno i odbić). Nowa chata dalej nic nie kosztuje. Przyniesione drewno liczy się przy drzwiach jak dotąd, a `Citizen.splits`
  mówi, że drwal jeszcze je rąbie (pierwszy na pieńku, drugi piłą na kozłach). Potem układa je na sągu; sąg to `output` minus to, co jeszcze w robocie.
  Czas pracy i bilans drewna bez zmian. Dach wiaty wspólny z tartakiem: `AnnexModels.lean_roof`. Chaty bez wiaty wyglądają i działają jak przedtem.
  Testy: `test_hut.gd`; zrzuty: `splitting`, `annex_hut`, `annex_hut_in`, `annex_hut_site`.
- ✅ **Chata rybacka na planie L** (zgoda autora, zrobione 2026-12-24; `FisherModels`, `FishWork`): stara chata 6 × 8 plus z boku, od frontu, drewniany pomost
  na palach 3 × 4 (`annex`, można dobudować i odbić). Od następnego kroku może stać nad wodą (niżej). Ryby liczą się przy drzwiach jak dotąd, a `Citizen.splits` mówi,
  ile z nich rybak jeszcze oprawia przy stole, niesie w koszu i wiesza; na suszarni wisi `output` minus to, co jeszcze w robocie (24 miejsca = bufor).
  Kto nie ma ryb, naprawia sieć. Czas pracy i bilans bez zmian. Mewy: słupki pomostu to żerdzie (`PortLifeView`, `DECK_REACH`), a gdy nie ma jeszcze portu
  ani stoczni, 3 mewy mieszkają przy pierwszej takiej chacie. Chaty bez pomostu wyglądają i działają jak przedtem.
  Testy: `test_drying.gd`; zrzuty: `drying`, `annex_fisher`, `annex_fisher_in`, `annex_fisher_site`.
- ✅ **Latarnia na kładce i ogródki przy domach** (zgoda autora, zrobione 2026-12-24; `HomeGardens`, `GardenPlot`): na końcu pomostu nad wodą stoi latarnia
  (świeci nocą, także bez portu; mewa ma na niej miejsce). Rodzina, która mieszka już 2 dni, zakłada przy domu ogródek 3×2 z płotkiem i otwartą furtką
  (3 płotki, 3 zestawy roślin; osobny wygląd co pół pory roku, zimą słoma). Miejsce należy do symulacji i jest w zapisie: tylko wolny, równy grunt, nie przy
  drzwiach, zawsze z przejściem dookoła; ludzie go obchodzą, drzewa na nim nie odrastają, a każda budowa ma pierwszeństwo. Ktoś z rodziny w wolnej chwili
  pieli i podlewa (`Citizen.Act.TEND`, jedna osoba naraz, nie zimą). Daje tylko radość dla oka. Kwiaty w skrzynkach pod oknami i róże znikają na zimę.
- ✅ **Pomost chaty nad wodą** (życzenie autora, zrobione 2026-12-24; `LandingStage`): chata stoi na suchym, ale kratki pomostu mogą być wodą, gdy jej podłoga
  jest najwyżej `HIGHEST` = 6 kroków nad wodą. Gdzie jest miejsce na dwie łódki i dokąd pływać, dochodzi niska kładka 1 × 4 (`BuildingDef.landing`, `Building.stage`,
  `pier`; zapisywane) i `FishingGrounds.stage`: tam cumują łódki i tam się je rozładowuje. Ludzie idą stałą drogą przez podwórko i pomost (`landing_way`, `walkway`);
  dla innych te kratki są zajęte, a `BuildingSystem.decks` mówi, że to nie woda. Gdy ktoś zabuduje wodę przed kładką, łódki wracają na brzeg.
  Narzędzie budowania samo szuka takiego miejsca do 4 m od wskazanego (`nearest`); „Obróć” i „Odbij” wybierają inne ustawienie, a gdy go nie ma, obracają zwyczajnie.
  „Dobuduj” też działa nad wodą. Chaty, które już mają pomost na lądzie, zostają bez zmian. Testy: `test_landing.gd`; zrzuty: `stage`, `stage_4`, `stage_4_unload`.
- ✅ **Drobiazgi przy domach i ostrzenie pił** (zgoda autora, zrobione 2026-12-24; `HomeLife`, `HomeYard`, `HomesView`):
  - Rzeczy przybywają z czasem mieszkania (`Household.settled_tick`): doniczka od razu, ławka po dniu, druga doniczka po dwóch, beczka na deszczówkę
    po trzech; konik, gdy jest małe dziecko; doniczki i dynia według pory roku. Tylko ławka coś znaczy w symulacji: wolni dorośli na niej
    odpoczywają (`Act.REST`, najwyżej dwoje, nie zimą). Reszta to widok.
  - Sznur z praniem staje na wolnych kratkach obok domu lub za nim (`find_line`), niczego nie zajmuje i znika, gdy gracz tam buduje. Bez miejsca nie ma sznura.
    Pranie co drugi dzień (zimą co czwarty, sztywne): ubrania tej rodziny w jej kolorach, prześcieradło i jedna skarpeta. Wiesza się je rano i zdejmuje
    wieczorem według zegara, także gdy nikogo akurat nie ma w domu. Kołysze je `laundry.gdshader`.
  - Tartak: gdy brakuje drewna, trzeci tracz ostrzy piłę na kamieniu pod boczną wiatą (bez wiaty nie ma kamienia).
  Testy: `test_homes.gd`; zrzuty: `homes`, `homes_early`, `homes_evening`, `homes_winter`, `sharpening`.
- ✅ **Tartak na planie L** (życzenie autora, zrobione 2026-12-24; `SawmillModels`, `SawWork`): stary tartak 8 × 10 plus boczna wiata na deski
  (`annex`, można ją dobudować i odbić). Budowa dalej kosztuje samo drewno, żeby brak desek nikogo nie zablokował; deski kosztuje tylko dobudówka.
  Dwoje tnie kłodę na podwórzu (rzaz pogłębia się z postępem), trzeci kręci korbą piły ramowej i odnosi dwie deski na stos dokładnie wtedy, gdy symulacja
  je dolicza. Kłody i deski to prawdziwy zapas budynku (jedna kłoda na 2 drewna). Gdy trzeci akurat coś nosi, piła stoi. Bez kota (życzenie autora).
  Testy: `test_sawmill.gd`; zrzuty: `sawing`, `sawing_open`, `annex_sawmill`, `extend_sawmill`.
- ✅ **Odbicie lustrzane i „Dobuduj”** (zgoda autora, zrobione 2026-12-24):
  - `Building.flip`: przycisk „Odbij” (klawisz F) przy stawianiu, tylko dla budynków niesymetrycznych (`BuildingDef.flips()`). Kratki liczy `BuildingSystem.turned(…, flip)`.
    Odbite są siatki (`BuildingModels.mirrored`), nigdy transformacje węzłów; rzeczy i ludzie w środku stoją przez `BuildingModels.within()` / `at()`.
  - `ExtendBuildingCommand`: dawny budynek (dawny rozmiar, puste `shape`) dostaje dobudówkę z lewej albo z prawej za `annex_cost`, w czasie `annex_time`.
    W trakcie (`Building.adding`) dalej się w nim mieszka i pracuje; bryła i drzwi stoją w miejscu, ziemia pod dobudówką jest zajęta od razu.
    Z drugiej strony cały budynek staje się swoim lustrzanym odbiciem. Rozbiórka w trakcie zwraca koszt dobudówki.
  - W panelu: „Dobuduj …”, zapowiedź na ziemi (`AnnexPreview`), „Z drugiej strony”, „Buduj”. Testy: `test_annexes.gd`; zrzuty: `extend_medium|large|bakery`, `extend_large_place`.
- Len i konopie dopiero, gdy będzie z nich pożytek (tkacz, powroźnik).
- **Mniej budynków na planie prostego prostokąta** (życzenie autora 2026-12-23): nowe budynki projektujemy na planie L, T, U, z przybudówką
  albo wieżyczką; obecne domy i warsztaty dostają takie kształty stopniowo (domy i piekarnia gotowe; następne: magazyn na planie U i warsztaty, `building_shapes_v01.jpg`). Budynek zajmuje tylko
  kratki pod sobą, a w zaułku można coś postawić (silnik gotowy od spichlerza). Przy zmianie obecnych budynków stare zapisy muszą dalej działać.
- ✅ **Pola rysowane po terenie** (pomysł autora, zrobione 2026-12-22, opis w notatkach na końcu). Zostało na później:
  inne zboża, len i konopie (koncept `fields_v01.jpg`), powiększanie istniejącego pola, prace ziemne (D19).
- ✅ **Zboże według pór roku i święto plonów** (plan autora z 2026-12-22, zrobione 2026-12-23; opis też w `src/sim/farm/`):
  - `Farming`: siew latem lub jesienią, zaraz po zbiorach; zimą zielone pędy, od pierwszego dnia lata żniwa, raz w roku. Pole 80 m² daje 576 zboża
    (tyle co dawne 24 dni). Pole założone wiosną czeka do lata z siewem, więc pierwsze żniwa są po roku (**bez ulgowego roku**, decyzja autora).
    `Building.sown_tick`, `grown`, `harvested`; dojrzałe zboże czeka, nic nie przepada. `Farming.put` ustawia pole w dowolnym momencie roku (testy, zrzuty).
  - Rolnicy mają miejsca na polu tylko przy siewie i żniwach (`WorkforceSystem.places`), poza tym pracują gdzie indziej. Na żniwa przychodzą
    pomocnicy bez zajęcia (`extra_places`, do 2 na rolnika), wiosną jedna osoba z motyką.
  - Jedna chata rybaka karmiła startowe 8 osób cały pierwszy rok na 4 sprawdzonych mapach, bez głodu.
  - **Stare zapisy** (bez klucza `farming`): pola są od razu zasiane, a do składu trafia tyle zboża, ile dałyby do żniw (`from_daily_harvests`).
  - Panel mieszkańców: na ile dni starczy zboża i mąki oraz za ile dni żniwa. Panel pola: co się na nim dzieje.
  - `HarvestFeast`: wieczorem po ostatnim snopku, od końca pracy do 0:40, najwyżej **32 gości** (całe rodziny, najbliższe najpierw), więc praca nie staje.
    Plac szukany po jednym pierścieniu na tick; gdy ktoś na nim zbuduje, spotkają się innego dnia. Pierwsi goście wszystko rozstawiają.
    Widok: `FeastView` (ognisko, stoły z tym, co jest w składzie, girlandy, wieniec, taniec w kole z przerwami), pozy 68-79 w `citizen.gdshader`.
    Święto to na razie tylko nastrój, bez premii, i nie zużywa zapasów.
    Od kroku „dźwięki" (2026-12-23) `FeastView.SONG` = 98 ticków (14 taktów melodii przy 1×), a taniec idzie za prawdziwą muzyką (`FeastView.song`).
- **Dźwięki (2026-12-23)**: tylko ozdoba, symulacja nic o nich nie wie.
  - `SoundBook` (`src/view/sound/`): lista nagrań, głośności, szyn i **chwil uderzenia w pozach** (`STRIKES`, te same numery co w `citizen.gdshader`).
    Nowa poza z narzędziem = dopisz tu jej uderzenie. Odrzucone nagranie = usuń nazwę z listy i plik.
  - `SoundView`: `CitizensView` mówi mu pozę każdego rysowanego człowieka (`hear`), a on gra, gdy poza mija chwilę uderzenia; 14 głosów, zasięg 62 m;
    ucho (`AudioListener3D`) jest w 72% drogi od kamery do celu. Praca cichnie: 1× 100%, 2× 60%, 4× 28%, 8× i pauza 0. Pętle (młyn, ogień, statek, wóz): po dwie najbliższe.
  - `Ambience`: tło z tego, co leży 26 m wokół celu kamery (morze, rzeka, drzewa, domy, port, noc, pora roku).
  - `UiSound`: przyciski, dzwon, dobre wieści. `SoundSettings` (`src/core/`): szyny tworzone w kodzie i pięć suwaków w `user://settings.cfg` (nie w zapisie gry).
  - Nagrania z PixelLab (opis i identyfikatory: `assets/audio/README.md`), wyrównane do jednej głośności; razem poniżej 8 MB (pilnuje `tests/test_sound.gd`).
  - Testy: `test_farming.gd`, `test_feast.gd`; zrzuty: `seasons`, `harvest`, `feast`, `feast_near`.
- **Duże skały i kamieniołomy przy nich** (pomysł autora, zrobione 2026-12-22, ląd w wersji 3): skała to po prostu wysoki teren
  o stromych ścianach (`RegionShape.rocks`, komórki w `RegionMap.crags`), 2–7 na region, pierwsza zawsze blisko obozu (zwykle 20–50 m), z miejscem
  na co najmniej 3 kamieniołomy (zwykle 5–8). Skała, obóz i zatoka są w miarę możności po tej samej stronie rzeki. Nikt się na nią nie wspina, drogi ją omijają. Kamieniołom (`RockFace`) stoi tyłem w skale
  i przodem na płaskim; budowa wycina w terenie podłogę i dwie półki, więc ściany są prawdziwą skałą. Narzędzie budowy samo szuka
  najbliższego miejsca do 12 m od palca i obraca budynek, „Obróć" przeskakuje na inny bok skały. Kamień jest nieskończony, ograniczona
  jest liczba miejsc. Regiony starszych gier mają swój ląd i starą zasadę (płaska skała, 24 komórki); ich kamieniołomy dostają
  własny mały pagórek. Dźwig (`QuarryCrane`, tylko widok) chodzi w rytm
  `ProductionSystem.progress`: podnosi dwa bloki z półki i odkłada je, gdy kamień jest gotowy; stos obok to `output` (do 12 bloków).
  Kamera unosi się, gdy weszłaby w skałę. Na później: skały z piaskowca.
- **Ustawienia grafiki** (przyjęte przez autora 2026-12-22): jakość dla słabszych telefonów (cienie, odległość wersji uproszczonych, gęstość drobiazgów
  i zboża, limit FPS), zapisywana dla urządzenia, nie w zapisie gry. Punkt odniesienia: test na S25 Ultra (kompilacja 44), 539 osób, 61 FPS z góry, 72 z bliska.
- **Rybołówstwo w dwóch krokach** (pomysł autora 2026-12-22): (1) rybacy nabrzeżni: wędka z nabrzeża lub mała łódka, także na rzece
  i przyszłych jeziorach; (2) rybacy morscy: kuter ze stoczni, głęboka woda, sieć wciągana na pokład **z widocznymi rybami**.
  - ✅ **Krok 1: chata rybacka** (`fisher_hut`, 4 osoby, stać na nią od pierwszego dnia). `FishingGrounds` wylicza z terenu miejsca z wędką
    (suchy brzeg albo niski pomost, dojście bez moczenia nóg), przystań na 1–2 łódki i wody, na które wypływają; nic z tego nie jest
    zapisywane. Bez co najmniej 2 miejsc z wędką chaty nie da się postawić (`NO_WATER`). Co drugi rybak ma łódkę (`Act.BOAT`), reszta
    wędkę (`Act.FISH`), wszyscy noszą połów do chaty (`Act.CATCH`). **Każda ryba jest naprawdę złowiona i przyniesiona** (życzenie autora
    2026-12-22): rybak łowi (`Citizen.fish_since`; wędka na brzegu 150 ticków na rybę, z łódki 75), ryby leżą w łódce albo w koszu,
    przy brzegu je wyładowuje (`Act.UNLOAD`), a w chacie przybywa ich dopiero, gdy doniesie kosz. Pełna załoga: ok. 17 ryb dziennie.
    Przepis chaty podaje tylko tempo (`recipe_time`), `ProductionSystem` nic tu nie wytwarza. Ryby się nie kończą. `balance.foods`: najpierw ryby, potem chleb.
- **Żywa praca, osadnicy i stroje** (pomysł autora 2026-12-22; kolejność przyjęta: nowi osadnicy → stroje zawodów →
  animacje pracy po 2–3 zawody → dopiero potem stocznia; prompty: `assets/concepts/people/settlers.md`): praca ma być immersyjna i ładnie animowana
  we wszystkich zawodach, obecnych i przyszłych; wcześniej ładniejsze modele osadników; każdy zawód ma charakterystyczne ubranie.
  Zasada: towar przybywa wtedy, gdy ktoś go na oczach gracza zrobi albo przyniesie (wzór: rybacy).
  - ✅ **Osadnicy i stroje (2026-12-22):** `PersonMeshes` składa postać z części: ciało w stroju (`OUTFITS`), fryzura, broda,
    narzędzie; każda część to jeden MultiMesh w `CitizensView` (`_put`), a kolory i poza idą w danych instancji. Stawy (biodra, pas,
    szyja, barki, łokcie, kolana) liczy `citizen.gdshader`: `UV.y` = kość, `UV.x` = skąd kolor. Dalej niż `DETAIL_DISTANCE`
    cała postać to jedna prosta siatka (~250 trójkątów zamiast ~800). Strój wynika z budynku, w którym ktoś pracuje
    (`TRADES`, pilnuje tego `tests/test_people.gd`); w domu ubranie codzienne. Nowy zawód = wpis w `TRADES`, `OUTFITS` i `clothes()`.
    Zimą szaliki. Na później: kapelusze i płaszcze na pory roku, strój budowniczego, zabawy dzieci.
  - ✅ **Drwal, piekarz i ptaki (2026-12-23):** drzewo pada w `FELL_AT` cyklu (`Building.felled_tick`), tylko gdy drwal przy nim stoi;
    potem leży i jest okrzesywane i cięte, a na końcu drwal niesie kłody do chaty (`Citizen.wood`, `Act.BRING`) i dopiero tam
    przybywa drewna. Leżące drzewo i kłody w rękach są w zapisie; czas pracy skrócony ze 120 do 110 min, żeby wydajność została ta sama.
    Wygląd liczy `FellingView` z postępu pracy chaty (nic nie pamięta, więc zapis wygląda tak samo); drzewo pod siekierą
    rysuje on, a `RegionView` je pomija (`left_out`). Piekarz: `Bakery` (etapy z postępu cyklu, w otwartym budynku); symulacja
    bez zmian. Ptaki: `BirdsView`, tylko ozdoba przy kamerze: siedzą na drzewach, dziobią na ziemi, uciekają przed ludźmi; z drzewa,
    przy którym drwal zaczyna, wylatuje czasem ptak lub stado; jesienią i wiosną przelatuje klucz gęsi.
    Testy: `tests/test_living_work.gd`, zrzuty: `felling`, `baker`, `birds`.
  - ✅ **Rolnik, kamieniarz i wrony (2026-12-23):** rok pola to etapy (`Farming.SOWN`, `MOW_FROM`, `GATHER_FROM`;
    te same liczby w `crop.gdshader`): siew z torby, pielenie, kosa, znoszenie snopków. Zboże przybywa snopek po snopku
    (`_gather`, `Building.gathered` w zapisie), razem tyle co dawniej; w czasie znoszenia rolnicy nie idą na przerwę. `FieldNode.job(rank, p, pick)`
    mówi, gdzie rolnik stoi i co robi; każdy ma swój pas pola (`share_out`). Snopki przy bramie = zboże czekające na wóz.
    Kamieniołom: `StoneWork` (kilof, łomy, sygnał dla dźwigu, dłuto przy stole) w rytmie `QuarryCrane`; tylko wygląd, symulacja bez zmian.
    Wrony siadają na zasianym i skoszonym polu, omijają stracha (`SCARECROW`) i uciekają przed ludźmi; nic nie zjadają.
    Zrzuty: `harvest`, `masons`.
  - ✅ **Stocznia i kuter (2026-12-23):** gracz **sam zamawia kuter i nadaje mu imię** (decyzja autora; `OrderShipCommand`, `ShipOrder`).
    Stocznia przykleja się do brzegu: na plaży wcina się w piasek (`ShoreFace`), na kamiennym nabrzeżu stoi równo (`Building.paved`).
    Siedem etapów, na każdy drewno i deski muszą zostać przyniesione. `FleetSystem` prowadzi budowę, wodowanie (w dzień)
    i kutry (`Boat`: zjazd, żegluga po głębokiej wodzie według `SeaChart`, cumowanie); wszystko jest w zapisie.
    Wodowanie ogląda **najwyżej 15 osób** (`CROWD`), tylko tych, którzy mają wolne; ludzie mają `GATHER` minut na dojście
    (decyzja autora: gospodarka nie może stanąć, a w dużym mieście nie schodzi się całe miasto).
    Wygląd: `ShipyardModels`, `ShipOnStocks` (statek z postępu pracy, nic nie pamięta), `ShipWork` (kto gdzie stoi i co robi),
    `CutterMesh`, `CutterRig`, `FleetView`.
    Testy: `tests/test_shipyard.gd`, zrzuty: `shipyard`, `shipyard_late`, `shipyard_quay`, `shipyard_ui`, `launch`.
  - ✅ **Rybacy morscy (2026-12-23):** budynek **Sieciarnia** (`net_house`, `harvest = sea_fish`) dostaje najbliższy wolny kuter
    (`Boat.home`). `SeaFishing` prowadzi rejs: załoga (co najmniej 2 osoby) wchodzi na pokład przy pomoście, do którego da się dojść
    suchą nogą, kuter płynie na głęboką wodę, zarzuca sieć w kręgu, wciąga ją i wysypuje do ładowni (do 3 razy, ładownia 48),
    po czym wraca przed końcem pracy. **Ryby liczą się dopiero, gdy załoga zaniesie je w koszach do Sieciarni** (`RoutineSystem._sailor`).
    Cały rejs jest zaplanowany przy wyjściu (`Boat.track`, `Boat.casts`), więc widok wynika z zapisu: `SeaWork` (kto co robi na pokładzie),
    `NetsView` (pływaki, sieć z rybami, ładownia), ryby w skrzynkach przed Sieciarnią (`WorkshopModels.fish_in_crates`).
    Kuter na kotwicy sam przechodzi do pomostu, gdy taki powstanie. Testy: `tests/test_sea_fishers.gd`, zrzuty: `trip_shore`, `trip_net`, `trip_hold`.
  - ✅ **Dzika zwierzyna i myśliwi (2026-12-23):** `WildlifeSystem` trzyma stada jeleni i dzików, zające i bażanty: pasą się, śpią w nocy,
    wędrują po łąkach i lasach, uciekają przed ludźmi i hałasem budowy, rodzą młode. Stary zapis dostaje zwierzęta przy wczytaniu.
    Pierwsze stado każdego gatunku mieszka tam, dokąd z obozu da się dojść suchą nogą. **Chata myśliwych** (`hunter_lodge`, 2 osoby):
    `Hunting` prowadzi polowanie (`Hunt`: tropienie, podchodzenie, celowanie, strzał, wiązanie, niesienie), oszczędza młode i ostatnie pary
    (`may_hunt`), a po kilku nieudanych próbach myśliwi wracają z niczym. Dużą zwierzynę biorą tylko we dwoje. **Mięso i skóry liczą się
    dopiero przy chacie.** Bez krwi. Lis, wiewiórki, jeże i sowy (`WildlifeView`) oraz kaczki (`DucksView`) to tylko ozdoba, nikt na nie nie poluje.
    Wygląd: `AnimalMeshes`, `animal.gdshader`, `HunterWork`; skóra na ramie i szynki w wędzarni tylko wtedy, gdy naprawdę są w chacie.
    Testy: `tests/test_hunters.gd`, zrzuty: `hunt_herd`, `hunt_lodge`, `hunt_go`, `hunt_home`.
  - ✅ **Garbarz, szewc i buty (2026-12-23):** `tannery` (1 skóra → 2 wyprawione) i `shoemaker` (1 wyprawiona → 1 para) to zwykłe warsztaty
    z przepisem. `ShoeSystem`: dorosły bez dobrych butów (`Citizen.shoes_until`, ok. 24 dni) sam idzie po parę z lady szewca albo do
    najbliższego składu (`Act.SHOES`), **najwyżej 3 osoby naraz**. Tragarze zostawiają na ladzie tyle par, ilu ludzi na nie czeka.
    W butach chodzi się o 15% szybciej (`shoe_pace`), bez nich nic złego się nie dzieje. Dzieci na razie butów nie potrzebują.
    Wygląd: `LeatherModels` (kalenica wzdłuż frontu), `LeatherWork` (kto, gdzie i z czym według postępu pracy), `PersonPose` (te same kąty
    co w pozach 112 i 114 w `citizen.gdshader`), pozy 108–119, sloty koloru 7 i 8 = but i cholewka (+64 w danych osoby = buty zdarte).
    Testy: `tests/test_shoes.gd`, zrzuty: `leather_houses_tan`, `leather_houses_shoes`, `leather_tan`, `leather_shoes`, `leather_people`.
  - ✅ **Krawiec, kożuchy i lekka kara za zimno (2026-12-23):** `tailor` (1 surowa skóra + 1 wyprawiona → 1 kożuch). Wspólna część butów
    i kożuchów to `WearSystem` (kto potrzebuje, skąd bierze, najwyżej 3 osoby naraz), na nim `ShoeSystem` i `CoatSystem`.
    Kożuch starcza na ok. 48 dni, czyli dwie zimy (`Citizen.coat_until`). Kto zimą go nie ma, chodzi o 10% wolniej (`cold_pace`), a w pracy
    **na dworze** (drwal, tartak, kamieniołom, stocznia, pole) odpoczywa co dziesiąty tick (`cold_rest_every`, `ProductionSystem._hands`).
    Rybacy, zbieracze i myśliwi tylko wolniej chodzą. Pierwsza zima bez kary (stare płaszcze), dzieci bez kary, nikt nie choruje.
    Ogrzanie przy ognisku (`Act.WARM`, najwyżej 4 osoby, do 45 m) pomaga na 4 godziny (`warm_until`); ognisko pali się całą zimę.
    Wygląd: `TailorModels`, `TailorWork`; kożuch, czapka i znak zawodu to części na ubraniu (`PersonMeshes.winter_piece`, slot koloru 9);
    pozy 120–137. Dzieci mają kożuszki zawsze (ozdoba). Testy: `tests/test_winter.gd`, zrzuty: `leather_houses_tailor`, `leather_tailor`, `winter_*`.
  - **Skóra dalej** (pomysł autora 2026-12-23): dużo później skórzane pancerze; skór dołożą też zwierzęta hodowlane.
  - **Zwierzęta hodowlane** (plan przyjęty przez autora 2026-12-24, następny etap): kury → pastwiska i owce → świnie → krowy; zasady w `VISION.md`.
  - ✅ **Zbieracze i dary lasu (2026-12-23):** `ForageSystem` rozstawia z ziarna regionu borówki, maliny, grzyby, zioła, leszczyny i dzikie
    jabłonie; stan rośliny (młoda, kwitnie, dojrzała, zebrana, zimowa) wynika z kalendarza (`TIMES`), w zapisie jest tylko to, co zebrano.
    Zioła rosną wiosną, jagody latem, grzyby, orzechy i jabłka jesienią, zimą nic: zbieracze noszą wtedy towary. **Chata zbieraczy**
    (`gatherer_hut`, 3 osoby): idą do prawdziwego krzaka, zrywają (roślina zostaje pusta na kilka dni, orzechy i jabłka do następnego roku),
    a **jedzenie liczy się dopiero, gdy kosz jest w chacie**. `balance.foods` zaczyna się od darów lasu. Wygląd: `ForageMeshes`, `ForageView`
    (siatki po 64 m), pozy 64 i 66 w `citizen.gdshader`, na stołach leży tylko to, co jest w chacie (`WorkshopModels.TRAYS`).
    Testy: `tests/test_gatherers.gd`, zrzuty: `forage_hut`, `forage_pick`, `forage_year`.
  - Do piekarza kiedyś: chleb zanoszony na stragan.
- Obrona osady jako „zły sen” (`VISION.md`, sekcja 17): bitwa na kopii stanu osady (`to_dict`/`from_dict`), prawdziwa osada nietknięta.
- Wcielenie się w postać, sterowanie okrętami i wyprawy wojenne dla króla (`VISION.md`, sekcja 17): zakres i kolejność.
  Wstępnie: spacer to tylko kamera i postać w widoku, a wyprawa to osobna scena z własną symulacją, która dostaje listę
  okrętów lub żołnierzy i zwraca wynik (uszkodzenia, łupy). Symulacja osady nie zna szczegółów bitwy.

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
| Duży region (1–4 km²) | tysiące chunków, długie ścieżki | widoki chunków tylko w zasięgu kamery, LOD terenu, pathfinding hierarchiczny |
| Szczegółowe statki | dużo części, animacje | części jako osobne meshe tylko na zbliżeniu; dalej jeden uproszczony mesh |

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
│   │   ├── updater.gd           # autoload: aktualizacje z menu (paczki .pck z wydania nightly)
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
│   │   ├── world/               # continent_map.gd, region_map.gd, world_generator.gd, exploration.gd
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
│   ├── game/                    # klej: scena gry, SimRunner (zegar czasu rzeczywistego → step())
│   ├── view/                    # prezentacja 3D
│   │   ├── world/               # terrain_chunk_view.gd, region_overlay.gd
│   │   ├── buildings/
│   │   ├── citizens/            # citizen_renderer.gd (MultiMesh)
│   │   ├── environment/         # day_night.gd, seasons.gd, weather.gd
│   │   └── camera/
│   ├── ui/                      # HUD, panele, menu budowania
│   ├── input/                   # abstrakcja wejścia: mysz/klawiatura/dotyk → akcje (CameraInput)
│   └── save/                    # save_system.gd
├── assets/
│   ├── concepts/                # koncepty i referencje z Gemini (patrz ART_PIPELINE.md)
│   ├── vox/                     # źródła z MagicaVoxel
│   ├── meshes/
│   ├── shaders/
│   ├── materials/
│   ├── audio/
│   └── fonts/
├── scenes/
│   ├── main.tscn                # menu / bootstrap
│   └── game.tscn                # Simulation runner + widoki + UI
├── tests/                       # testy headless: test_*.gd + test_base.gd, run_tests.sh / .ps1
├── tools/                       # build.sh (eksport), ci/ (Godot, publikacja, BASE_LEVEL), android/ (klucz testowy)
└── .github/workflows/ci.yml     # testy → build → wydanie nightly (z main)
```

Organizacja „po warstwie, potem po funkcji" sprawia, że reguła zależności jest widoczna w ścieżce: plik w `src/sim/` nigdy nie odwołuje się do `src/view/`.

---

## 12. Zapis i odczyt gry

- Każdy system symulacji ma `to_dict() -> Dictionary` i `from_dict(d: Dictionary)`.
- Plik zapisu (`SaveFiles`): znacznik, wiersz JSON z opisem (wersja, nazwa, data, ludność, suma kontrolna), stan jako JSON
  skompresowany ZSTD i miniatura JPG.
- **Nie zapisujemy gry jako `.tres`** — wczytanie zasobu Godota może wykonać osadzony skrypt (ryzyko przy wymianie zapisów między graczami) i wiąże format zapisu z wewnętrzną strukturą klas.
- Pole `version` od pierwszego dnia; brakujące pola dostają w `from_dict` wartości domyślne, a zmiana znaczenia danych podbija
  `SaveFiles.VERSION` i dodaje migrację. Zapis z nowszej gry jest odrzucany z wyjaśnieniem.
- Teren nie musi być zapisywany w całości: zapisujemy seed + listę zmian.

---

## 13. Kolejność implementacji (kamienie milowe)

Każdy krok kończy się czymś, co da się uruchomić i sprawdzić. Nie idziemy dalej, dopóki poprzedni nie działa.

| # | Krok | Co sprawdzamy |
|---|---|---|
| M0 ✅ | Szkielet projektu: foldery, ustawienia typowania, testy, `DefDatabase`, pierwsze `GoodDef`, **updater + menu + CI** | projekt się otwiera, test „hello" przechodzi, baza wykrywa błędne odwołania |
| M1 ✅ | `SimClock` + kalendarz + harmonogram + UI prędkości (pauza/1×/2×/4×) + panel debug | czas płynie niezależnie od FPS; test: N ticków = ten sam stan |
| M2 ✅ | Jeden region (np. 128×128 m, siatka 1 m) z seeda, 4–5 typów terenu, prosty voxelowy render terenu, kamera (pan/zoom/swobodny obrót) z abstrakcją wejścia | ten sam seed = ta sama mapa; płynna kamera |
| M3 ✅ | Stawianie budynków przez komendy, walidacja (teren, zajętość), plac budowy, modele zastępcze (kolorowe bryły) | nie da się postawić na wodzie/na innym budynku |
| M4 ✅ | Towary, magazyn osady, łańcuch 1: Las → Drwal → Tartak → Deski (pracownicy jeszcze jako liczba) | produkcja zgodna z recepturą i czasem |
| M5 ✅ | Populacja w danych: mieszkańcy **z imionami i więziami rodzinnymi** (D21), gospodarstwa, domy, dorastanie, pary, narodziny; panel debug populacji | test headless: bez wolnych domów liczba gospodarstw stoi w miejscu |
| M5b ✅ | Ekran „Nowa gra”: zestawy (Spokojna / Normalna / Piaskownica) i ręczne ustawienia z `GameSetup` (osadnicy, towary, rozmiar regionu, ziarno, tempo) | każde ustawienie trafia do symulacji; ten sam zestaw + ziarno = ta sama gra |
| M6 ✅ | Workforce: przydział mieszkańców do pracy, produkcja zależna od obsady | brak ludzi = brak produkcji |
| M7 ✅ | Widoczni mieszkańcy: rutyna dnia, ścieżki, MultiMesh, dzieci mniejsze od dorosłych; **ślady ruchu → wydeptane ścieżki** (D21) | ludzie chodzą dom↔praca, dziecko „rośnie" wizualnie |
| M7b ✅ | Widoczna praca (D22): wiaty, stanowiska na zewnątrz, zaglądanie do budynków | pracowników widać na stanowiskach, a rodzinę w otwartym domu |
| M8 ✅ | Łańcuch 2: Zboże → Młyn → Mąka → Piekarnia → Chleb + konsumpcja żywności wpływająca na narodziny | głód wstrzymuje narodziny, nie zabija |
| M9 ✅ | Zapis/odczyt | zapis → odczyt → identyczny stan |
| M10 ✅ | Logistyka v1: bufory budynków + zadania transportowe | odległość od magazynu ma znaczenie |

Po prototypie (kolejność do ustalenia): dzień/noc i pory roku (wizualnie), **dekorowanie**, **kronika i pomniki**, **domy rosnące z rodziną**, **zima z mechaniką i święta**, **prestiż i wielkie budowle**, **zamki modułowe**, **rezydencja gubernatora**, **gabinet osobliwości**, **listy ze Starego Kontynentu**, **flaga i herb**, **mapa-pergamin**, **tryb dioramy**, **ekran powrotu**, **wsparcie modów**, etapy osad, eksploracja i mgła, druga osada + przenoszenie rodzin, handel między osadami, **porty i statki (duży, osobny etap)**, stary kontynent i technologie, pogoda, zwierzęta, frakcje i militaria, sterowanie dotykowe.

Notatki z realizacji:
- **M2:** region 128 × 128 m generuje się w ok. 60 ms (GDScript). Przy docelowych 1024 × 1024 m to kilka sekund —
  przed powiększeniem regionu: generowanie w wątku w tle i budowanie widoku tylko dla kawałków przy kamerze (LOD).
  Wysokość terenu w krokach 0,25 m; wzór voxeli 10 cm rysuje shader, nie geometria.
- **M3:** `BuildingSystem` (sim) sprawdza: region, woda, teren (`TerrainDef.buildable`, `allowed_terrain`), nachylenie
  (`max_slope` w krokach 0,25 m), zajętość (siatka `occupancy`) i koszt; plac budowy kończy zdarzenie w harmonogramie
  (`build_time` × `GameSetup.build_time_multiplier`). Budynek stoi na poziomie najwyższego pola, fundament wypełnia do
  najniższego. Drzewa pod budynkiem znikają (zapis trzyma `removed_trees`). Rozbiórka placu budowy zwraca cały koszt,
  gotowego budynku — połowę. Start gry z `GameSetup` (`data/setup/`: normal, peaceful, sandbox; D18), wybór w M5b.
  Modele zastępcze (`BuildingModels`): kamienny fundament, ściany z belkami, schodkowy dach dwuspadowy, komin;
  plac budowy rośnie z postępem. Wskazywanie pola: promień kamery maszerujący po mapie wysokości (`TerrainPicker`),
  bez fizyki. `BuildTool`: mysz — duch idzie za kursorem, klik stawia; dotyk — stuknięcie przesuwa ducha, drugie
  stuknięcie w to samo miejsce (lub „Postaw”) stawia.
- **Po M3:** palcem można przeciągać podgląd budynku (kamera wtedy stoi — `CameraInput.touch_filter`); wokół podglądu
  siatka 1 m, czerwone pola blokują budowę. Budynki wkopują się w zbocza (D19). Cienie: atlas 4096 (telefon 2048),
  miękki filtr, 2 podziały, bias 0,1 (telefon 0,15 — mniejszy dawał paski na trawie), zasięg zależny od przybliżenia, a słońce obraca się skokami co 0,2° — ruch światła co klatkę
  powodował drżenie krawędzi cieni.
- **M4:** `ProductionSystem` (sim): cykl = wejścia z bufora budynku → praca w roboczogodzinach (`recipe_time` × pracownicy,
  tylko w godzinach pracy 6:00–20:00 z `BalanceConfig`) → wyjścia do bufora. Mniej pracowników = wolniej. Drwal ścina
  najbliższe wolne drzewo w promieniu (rezerwacja, żeby dwóch nie cięło tego samego), drzewo odrasta po 3 dniach
  (zdarzenie w harmonogramie). Stany: pracuje, czeka na surowce, brak drzew, pełny, wstrzymany, po godzinach — problem
  pokazuje „!” nad budynkiem. **`InstantLogistics` to zaślepka do M10:** wyjścia od razu do magazynu osady, wejścia od
  razu z niego (do pojemności bufora = 2 cykle); M10 podmieni ją na tragarzy, produkcja się nie zmieni. Bilans: drwal
  7 drewna/dzień, tartak zużywa ~9 drewna i daje ~18 desek/dzień — jeden tartak potrzebuje dwóch drwali.
  Do M6 każdy gotowy budynek ma pełną obsadę.
- **M5:** `PopulationSystem` (sim): `Citizen` (imię, nazwisko, nazwisko rodowe, płeć, narodziny, etap, rodzice,
  partner, gospodarstwo), `Household` (para + dzieci w domu, także dorosłe), `Dwelling` (mieszkanie z
  `BuildingDef.dwellings`: mały dom 4, średni 5, duży 6 miejsc). Dorastanie zaplanowane w harmonogramie
  (`childhood_days` 8 ≈ 1 h gry przy 1×, potem `adulthood_days` 48 do etapu „starszy”; nikt nie umiera). Co godzinę
  rodziny z obozu wprowadzają się do wolnych mieszkań (najmniejsze, w którym się mieszczą). O 21:00 pary (kobieta +
  mężczyzna z różnych rodzin) — tylko gdy czeka wolne mieszkanie — i narodziny (miejsce w mieszkaniu, najwyżej 3 dzieci,
  2 dni odstępu, szansa 35%/dzień; płeć lekko wyrównywana). Osadnicy startowi z `GameSetup.starting_families` /
  `starting_children` mieszkają w obozie, dopóki nie powstaną domy. Losowość z ziarnistego `Simulation.rng`
  (stan w zapisie) — ta sama gra toczy się tak samo. **Kronika** (`Chronicle`, D21) zapisuje narodziny, pary,
  dorastanie, przeprowadzki i ukończone budowy; UI składa zdania. Imiona: `data/names/names_default.tres`.
  Próba: 4 rodziny + domy → po 83 dniach 65 osób w 19 rodzinach, 49% kobiet.
- **M5b:** `NewGameScreen` składa jeden `GameSetup` (zestaw + własne zmiany: nazwa osady, rodziny, dzieci, zapasy,
  region 128/192/256/512 m, ziarno jako liczba albo słowo, tempo budowy i dorastania, długość dnia, budowanie za darmo) i
  przekazuje go przez `GameLaunch`. Tempa działają przez `GameSetup.apply_to()` — kopię `BalanceConfig` na czas tej gry,
  więc systemy czytają tylko `sim.balance`. Całe ustawienia są w zapisie gry. Podgląd mapy (`RegionPreview`) generuje
  region w wątku roboczym. Region 256 m startuje ok. 4 s na rendererze programowym (na telefonie niesprawdzone).
- **M6:** `WorkforceSystem` sam obsadza budynki dorosłymi i starszymi (także z obozu): najpierw wyższe pierwszeństwo,
  a przy równym po kolei najsłabiej obsadzone. Ludzie trzymają się swojej pracy; wolne miejsce dostaje ten, kto mieszka
  najbliżej. Gracz ustawia liczbę miejsc i pierwszeństwo (`SetWorkersCommand`), wstrzymany budynek oddaje ludzi.
  Przeliczanie tylko po zmianie (500 dorosłych, 90 budynków: ok. 17 ms, pierwsza obsada ok. 80 ms na desktopie).
  `Simulation.apply_commands()` wykonuje polecenia także podczas pauzy. Budowa na razie nie wymaga robotników.
- **M7:** `RoutineSystem` planuje dzień (praca, przerwa, ścinka przy drzewie, zabawa, spacer, dom), `PathGrid` liczy
  trasy (`AStarGrid2D`) i pamięta ślady: przejście +6, odrost −6 na dobę, od 40 ścieżka, od 110 wydeptana (szybsza, więc
  przyciąga kolejnych). Poziomy ścieżek zmieniają się o północy, żeby wczytana gra wybierała te same trasy.
  `Walk` zna tylko komórki i czasy; `CitizensView` wylicza pozycje i rysuje ludzi w MultiMeshach (chód w shaderze).
  Wodę bez mostu pokonuje się łódką (duży koszt trasy). Rodziny bez domu mają namioty wokół ogniska.
  Produkcja liczy zatrudnionych, nie obecnych na miejscu (od M10: bez tych, którzy akurat noszą towary). 300 osób i 54 budynki: ok. 1–2 ms
  na tick na desktopie, pojedyncze skoki do ok. 11 ms; na telefonie niesprawdzone.
- **M7b:** definicja budynku ma podwórze (`yard`), wiatę (`open_walls`) i stanowiska (`work_spots`, `work_poses`).
  `BuildingModels.parts()` dzieli budynek na podstawę z wnętrzem, cztery ściany i dach; `OpenedBuilding` chowa dach i dwie
  ściany od strony kamery (obrót kamery je zamienia). Otwiera się budynek wybrany w panelu. Kto w środku i co robi, wynika
  z rutyny; miejsce w środku i dojście do niego liczy tylko widok (`CitizensView`). Nowe budynki (M8) od razu dostają
  stanowiska: pilnuje tego `tests/test_visible_work.gd`.
- **M8:** pole (10×8, 24 zboża dziennie przy pełnej obsadzie) → młyn (1:1, starcza na dwa pola) → piekarnia (1:1).
  `FoodSystem` (`src/sim/needs/`): raz dziennie o 20:30 (`BalanceConfig.meal_minute`) dorosły zjada bochenek, dziecko pół;
  liczone w połówkach (`leftover`). Gdy brakuje, pierwsze jedzą rodziny głodne najdłużej. `Household.hungry_days` > 0
  wstrzymuje tylko narodziny; nikt nie umiera. Pasek ostrzega, gdy zapasu jest na mniej niż 3 dni. Pole (`field`) nie ma
  ścian ani wnętrza, zboże rośnie z postępem pracy (20 stadiów); śmigła młyna (`sails`) kręcą się tylko podczas pracy.
- **M9:** dowolna liczba zapisów gracza (życzenie autora: nie jeden slot) w `user://saves`, do tego 3 autozapisy na zmianę
  **osobno dla każdej gry** (`game` = losowe ID gry). Autozapis (`GameSaver`): co 5 minut grania, przy wyjściu do menu, przed
  wczytaniem innej gry, przy zamykaniu okna i gdy telefon odkłada aplikację. Plik powstaje obok (`.tmp`) i dopiero gotowy
  zastępuje stary. Scena gry wczytuje stan **przed** utworzeniem widoków. Nowy stan w systemie symulacji = dopisz go do
  `to_dict`/`from_dict`; `tests/test_saves.gd` porównuje cały stan po wczytaniu i dobę później.
- **M10:** `LogisticsSystem` zamiast zaślepki `InstantLogistics` (jej działanie zostało jako `instant` dla testów produkcji).
  Kurs (`Haul`): do 8 sztuk (`carry_capacity`) z wyjścia budynku do najbliższego składu albo ze składu na wejście budynku; trwa
  tyle, co droga, więc odległość się liczy. Noszą **tragarze** (do 4 miejsc pracy w magazynie, `BuildingDef.store`) i **ludzie bez
  pracy**; gdy budynek stoi, idzie jego własny pracownik i wtedy nie pracuje, więc nic nie blokuje się na stałe. Bufor mieścił co
  najmniej 12 sztuk. Bez magazynu składem jest obóz. Uproszczenia do zmiany później: wszystkie składy mają **jeden wspólny
  zapas**, koszt budowy i jedzenie schodzą z niego od razu (bez noszenia), nie ma dostaw wprost między budynkami.
  Towary w budynkach i w rękach nie liczą się do zapasu. „!” pojawia się dopiero po 90 minutach postoju.
- **Po prototypie (2026-12-22, uwagi autora z gry):** jeden młyn i jedna piekarnia przerabiają plony **sześciu pól**
  (144 sztuki dziennie). **Nie można się zablokować bez desek:** chata drwala jest za darmo, a tartak kosztuje tylko drewno
  (test zaczyna od pustego magazynu). Ładunek 8 sztuk, magazyn ma do 4 tragarzy. Ziemia, po której danego dnia nikt nie szedł,
  zarasta 3× szybciej (`wear_regrow_unused`). **Test wydajności** (`src/game/benchmark.gd`, przycisk w menu): stałe ziarno,
  region 256 m, wioski ok. 40–480 osób, wynik w `user://benchmark.txt`; niczego nie zapisuje jako gry.
- **Przyspieszenie symulacji (2026-12-22, po teście na Galaxy S25 Ultra: 539 osób, 4,98 ms/tick):** sumy obiecanych towarów
  liczone na bieżąco (`LogisticsSystem._count`: wołaj przy **każdej** zmianie kursu), lista budynków z czymś do noszenia ważna przez
  jeden tick, drzwi i najbliższy skład zapamiętane dla `BuildingSystem.version`, przydział pracy przez sortowanie. **Drzewa ścięte
  i odrosłe trafiają na mapę dróg o północy** (`PathGrid.new_trees`, w zapisie), więc zapamiętane trasy żyją cały dzień.
- **Drogi, mosty i wozy (2026-12-22):** `RoadSystem` (rodzaj, kierunek i wysokość pomostu na komórkę; szerokość 2 m). Gracz
  przeciąga linię (`RoadTool` → `BuildRoadCommand`), `RoadSystem.plan()` liczy skutek i dla podglądu, i dla budowy. Gruntowa za
  darmo, z desek 1 deska/m; nad wodą linia się prostuje i powstaje **most** łukiem od brzegu do brzegu (2 deski i 1 drewno na metr,
  do 40 m). Budowa jest natychmiastowa, usunięcie zwraca połowę, most znika w całości. Chód: gruntowa 0,6, deski i most 0,5 czasu
  łąki. Wysokość do chodzenia bierz z `RoadSystem.height_m()`, a wodę z `PathGrid.is_water()` (most to nie woda).
  **Wozownia** (`BuildingDef.carts`): 2 woźnice, wóz bierze 32 sztuki i jedzie 1,5× szybciej, ale tylko drogą (`PathGrid.cart_way`,
  zjazd do drzwi do 5 m). Budynek z dojazdem zostawia towar wozom, chyba że bufor jest prawie pełny albo zaraz stanie. Wóz jest
  na zewnątrz, gdy woźnica jest w `LogisticsSystem.carts`. Bufor budynku mieści teraz co najmniej 24 sztuki. Drogę gruntową rysuje shader terenu
  (zielony kanał `wear_map`), deski i mosty `RoadsView`, konia z wozem `cart.gdshader`. Dwa palce zawsze ruszają kamerą.
  Na stopniach terenu `RoadsView` rysuje rampy (niższa komórka wznosi się do wyższej); to tylko widok, teren w symulacji się nie
  zmienia. Wysokość postaci i wozów na drodze: `RoadsView.surface()`.
  Do zrobienia później: bruk (gdy będzie kamień), budowa dróg trwająca w czasie.
- **Morze i kamień (2026-12-22):** kształt terenu liczy `RegionShape` (także poza regionem), a `RegionGenerator` robi z niego
  komórki. Region ma **wersję** (`region_version` w zapisie): 1 = gry sprzed portów (ląd bez zmian, pogłębione tylko morze),
  2 = szersze morze, zatoka z 4 m wody najdalej 10 m od brzegu i skała na kamieniołom,
  3 = zamiast niej duże wystające skały. **Zmiana wyglądu lądu = nowa wersja**
  (pilnują tego `OLD_LAND` i `BAY_LAND` w `test_world`). Dno sięga 10 m pod wodę, więc `RegionMap.heights` może być ujemne; wysokość
  powierzchni (ląd albo woda) daje `surface_m()`. `Surroundings` rysuje ląd i morze 256 m wokół regionu, tylko w widoku.
  Woda: `RegionView.show_sea()` podaje shaderowi głębokość i odległość od brzegu; to, co pod wodą (dno, pale, mury),
  przyciemnia i porasta glonami `terrain.gdshader`. Kamera sięga 40 m w głąb morza.
  **Kamieniołom** (`rock_cells`, `pit`): co najmniej 24 komórki skały pod budynkiem, 3 kamieniarzy, złoże bez końca.
- **Pomosty i nabrzeża (2026-12-22):** to kolejne rodzaje dróg w `RoadSystem` (`PIER_LOW/HIGH` 0,75 / 2 m, `QUAY_LOW/HIGH`
  0,75 / 2,25 m nad wodą), więc chodzenie, wozy i zapis działają bez zmian; wysokość pokładu trzyma `decks` jak przy mostach
  (`has_deck()` = da się stać nad wodą). Pomost to linia o szerokości 3 m (sam kończy się na granicy głębokości), nabrzeże to
  prostokąt. Zjazd na ląd (25 cm/m) i schody między niskim a wysokim pokładem (50 cm/m, tylko dla pieszych) powstają same.
  Narysowane w odstępie 1 kratki od innego pokładu wypełniają tę kratkę i stoją równo przy ścianie, bez schodów (życzenie
  autora; bity kierunków w `RoadSystem.flush`); ponowne narysowanie „na styk" albo z odstępem przełącza schody, a przycisk
  „Schody: auto / tak / nie" (`RoadSystem.Stairs`) wymusza jedno albo drugie. Przy ścianie
  jest drabinka: ludzie wchodzą po niej niechętnie, wozy wcale. Niski pokład nie zastępuje wysokiego.
  Koszt rośnie z głębokością. Granica: `BalanceConfig.harbour_depth` = 8 m, później podniosą ją ulepszenia stolicy.
  Rysuje je `HarbourView` (pale i mury do dna, łuki, pachołki tam, gdzie są 3 m wody). Dno zatoki opada szybko do 4,5 m,
  a dalej łagodnie (`RegionShape.SHELF`), żeby dało się budować daleko od brzegu.
- **Pierwszy statek (2026-12-22):** `HarbourSystem` (jeden statek naraz) sam szuka miejsca (`Berth`): co najmniej 7 m prostej
  krawędzi wysokiego pomostu lub nabrzeża, 3 m wody wzdłuż statku, koło na obrót i prosty tor na otwarte morze. Szuka
  ponownie tylko po zmianie dróg. Rejs (`Ship.track`) jest planowany w całości jak spacer (czas, miejsce, kąt), widok tylko
  odczytuje położenie. Póki statek jest w regionie, jego tor i miejsce są zajęte (`reserved`, `Problem.SHIP`).
  Pierwszy statek przypływa rano po powstaniu portu, następne co `BalanceConfig.ship_gap_days` = 6 dni; stoi do następnego
  dnia do 16:00. Osadnicy (`Act.ABOARD`, potem `bundle`) schodzą po trapie i niosą tobołki do obozu; można ich nie przyjmować
  (`WelcomeCommand`). Wymiana (`TradeCommand`): wartości w `trade_values`, kupiec oddaje 85% wartości, towar trafia do zapasów
  po rozładunku. Pierwszy statek przywozi w darze kamień i deski.
  `ShipMesh` składa bryg z voxeli 20 cm (ok. 15 tys. trójkątów), `ShipView` rusza żaglami, cumami, trapem i załogą.
- **Życie portu (2026-12-22):** `PortLayout` ustawia latarnie, rekwizyty i łódki. Wynika wyłącznie z kształtu portu, więc
  nie jest zapisywany i zmienia się sam po każdej przebudowie. Miejsce cumowania zostaje wolne. Zajęte komórki (`blocked`)
  są droższe dla ścieżek, więc ludzie i wozy je omijają. Czynność `Act.WATCH`: tłum przychodzi do przypływającego statku,
  w zwykłe dni dzieci siadają nad wodą (na niskich nabrzeżach część z wędką, na razie tylko dla ozdoby).
  `PortLifeView` rysuje wszystko jednym meshem; mewy liczy sam widok (omijają statek, mury, drzewa i dachy). Światło latarni to plamy na pokładzie i wodzie
  (`lamp_light.gdshader`), a prawdziwe światła dostają tylko 4 latarnie najbliższe kamerze (limit renderera Mobile).
- **Eksport (2026-12-21):** Godot 4.7.2 gubi w wyeksportowanej grze wartości typu `Packed…Array` z plików `.tres` (na
  telefonie znikały imiona i mieszkania w domach). W definicjach używamy tablic typowanych (`Array[int]`, `Array[String]`),
  a `tests/test_export.gd` eksportuje paczkę i porównuje wszystkie dane ze źródłem.

Uwaga: zapis gry jest w M9, ale **projektujemy pod niego od M1** (stan jako dane, ID zamiast referencji) — wtedy jego implementacja to kilka godzin, a nie przepisywanie projektu.
- **Nowe domy (2026-12-22):** `HouseModels` (`src/view/buildings/house_models.gd`) buduje trzy wielkości po trzy odmiany według
  `assets/concepts/buildings/`. Odmiana wynika z ID budynku (`look_of`), więc nie jest zapisywana, a podgląd stawiania pokazuje właściwą
  (`BuildingSystem.next_id()`). Takie same domy współdzielą mesh (`finished`). Od 75 m rysuje się wersja uproszczona (ok. 5 razy mniej
  trójkątów; `visibility_range`). Budowa ma pięć etapów. Duży dom ma piętro: łóżka stoją na antresoli (`bed_level`).
  Okna mają alfę `GLASS`; świecą w materiale `RegionView.lit_material`, na który `BuildingsView` przełącza domy, w których ktoś nie śpi.
  Dym z kominów to jeden MultiMesh animowany w `smoke.gdshader`. 17 domów z bliska: ok. 200 tys. trójkątów z cieniami, z daleka ok. 40 tys.
- **Nowe warsztaty (2026-12-22):** `WorkshopModels` (`src/view/buildings/workshop_models.gd`): chata drwala, tartak, młyn, piekarnia, magazyn
  i wozownia, po dwie odmiany (młyn trzy), z klocków z `HouseModels` (`_slopes`, `_window`, `_stones`…). Też mają prostą wersję z daleka
  (`BuildingModels.has_far_form`), etapy budowy i części do otwierania. Podwórze jest na poziomie podłogi, bo stoją na nim ludzie; rzeczy muszą
  pasować do `work_spots` (pilnuje `test_workshops`: przy stanowisku musi być miejsce). Kamieniołom zostaje stary do czasu dużych skał.
- **Pola (2026-12-22):** pole to `Building` z własną listą kratek (`cells`) i furtką (`gate`); zwykłe budynki dalej zajmują prostokąt. `FieldTool`
  zamienia ruch palca na kratki (prosto = prostokąt, dookoła = kształt), a `BuildingSystem.plan_field` omija wodę, skały, stromizny (ponad 2 stopnie),
  drogi, ognisko i pas 1 m przy budynkach i bierze największy spójny kawałek (20–400 m²). Definicja opisuje pole 80 m²: koszt, obsada, plon
  i praca rosną z powierzchnią (`ProductionSystem.share`). Teren się nie zmienia. Przez pole można przejść, ale szukanie drogi go unika
  (`PathGrid.FIELD_COST`), więc pole nikogo nie zamknie. Pola ze starych zapisów stają się swoim prostokątem.
  Widok (`FieldNode`): gleba i płot to jeden mesh, zboże to MultiMesh na kratkę; rośnie, dojrzewa i jest koszone w `crop.gdshader`
  (parametr `growth` na pole), bez przebudowy meshy. Od 55 m zboże to jeden klocek na kratkę.
- **Bezczynność i dymki (2026-12-23):** gesty stojących to tylko widok: `Idling` wybiera pozę 80–104 w `citizen.gdshader` (każda zaczyna się i kończy
  zwykłym staniem). Symulacja dokłada jedno: w wolnej chwili część osób podchodzi do kogoś, kto stoi sam (`RoutineSystem._company`), zawsze najwyżej
  we dwoje. Teksty są w `SpeechLines` (formy `[m|ż]`, nazwy w `{}`), sytuację i kwestię wybiera `Chatter` (tylko czyta symulację, ma własne losowanie),
  a rysuje `SpeechBubbles`. Kwestia wraca po 45 innych albo po 5 minutach; słowa do gracza najwyżej raz na 40 dymków.
  Częstość w ustawieniach (`TalkSettings`). Dymki wycięte z `assets/concepts/ui/parts_v01.jpg` leżą w `assets/ui/`. Nowa kwestia: dopisz ją w `SpeechLines`.
- **Nowy interfejs, krok 1 (2026-12-23):** wygląd całości jest w `UiTheme` (dołączany do domyślnego motywu silnika, bo motyw nie przechodzi przez
  `CanvasLayer`). `TimeBar` = tabliczka z porą roku, przyciski czasu, kompas i menu; `GoodsBar` = ludzie, jedzenie razem, drewno, deski, kamień
  oraz wiadomości pod datą (`alerts`); dotknięcie otwiera `StockPanel` ze wszystkimi towarami w grupach. `BuildBar` = skrzynia: `GROUPS` mówi, które
  kategorie i budynki leżą w której grupie, karty to `BuildCard`. Otwarta skrzynia chowa panele i odwrotnie. Skrzynia zajmuje najwyżej ćwiartkę ekranu
  (pilnuje `test_interface`, razem z obrazkami i tym, że każdy budynek jest w dokładnie jednej grupie).
  **Nowy budynek albo towar potrzebuje obrazka:** `tools/make_icons.gd` robi zdjęcia modeli, a `tools/cut_interface.py` przycina je
  i wycina ramki z konceptów do `assets/ui/`. Czcionki (licencja OFL, obok w `assets/fonts/`): Alegreya Sans i Grenze.
- **Nowy interfejs, krok 2 (2026-12-23):** panele budynku, ludności i portu, ustawienia, zapisy i „Nowa gra" są na pergaminie albo desce z `UiTheme`
  (`ribbon`, `seal_close`, `lines`, `board`). Tekst paneli to BBCode z obrazkami (`UiStyle.goods_text`, `UiTheme.inline`); wszystko, co wpisał gracz,
  idzie przez `UiTheme.plain`. Długi opis się przewija, a panel mieści się między górną belką a brzegiem (`test_interface`).
  Kronika ma symbol dla każdego rodzaju wieści (`ChronicleText.symbol`).
- **Menu główne (2026-12-23):** `main_menu.gd` układa wszystko według obrazka `menu_v01` (współrzędne 2576 × 1159 razy wysokość ekranu).
  Tło `menu_back.jpg` ożywia `menu_picture.gdshader` (fale, błyski, kołysanie brygu, latarnia) według maski `menu_mask.png`, a mewy z modelu z gry
  rysuje `MenuGulls` z arkusza `gulls.png`. Szyld, przyciski, maskę i arkusz robi `tools/cut_interface.py`. Test wydajności jest teraz w Ustawieniach menu.
- **Kury i kurnik (2026-12-24):** symulacja zna stado (`Flock` w budynku: wiek i odmiana kur, jajka w gniazdach, lęgi, zajęcie opiekuna, skrzynka)
  i prowadzi je `Poultry`; wielkość stada ustawia `SetFlockCommand`. Pierwsze kury przypływają skrzynką i opiekun musi po nią pójść;
  jajka liczą się dopiero, gdy je zbierze. **Gdzie kura stoi i co robi, wie tylko widok** (`HensView`), więc nie ma tego w zapisie gry.
  `CoopWork` ustawia opiekuna i rzeczy przy kurniku, `CoopModels` to budynek. Piekarnia ma drugi przepis (`second_inputs`/`second_outputs`
  w `BuildingDef`): placki z mąki i jajek, gdy są jajka. Testy: `test_hens` (zasady), `test_hens_view` (chodzenie, rampa, gniazda).
- **Pastwisko i owce (2026-12-25):** pastwisko rysuje się jak pole (`BuildingDef.pasture`, najmniejsze `least_cells`), ale nic na nim nie rośnie: to, co dotyczy
  uprawy, pyta o `def.sown()`, nie o `def.field`. Stado (`FarmHerd` w budynku) prowadzi `Shepherding`: 12 m² na owcę (3–20), strzyżenie wiosną i jesienią,
  siano koszone latem i jesienią tylko na własną zimę (**siano nie jest towarem**, leży na pastwisku), jagnięta, mięso z nadwyżki, nawóz na pobliskie pole (+15% raz).
  Pierwsze owce schodzą po trapie za osadnikami, a bez portu zostawia je wędrowny pasterz; pasterz sam je przyprowadza.
  `PastureNode` sam znajduje miejsce na wiatę (5 × 5 m na planie L, gdy się zmieści), koryto, paśnik i stóg; `SheepView` wie, gdzie stoi każda owca (tego nie ma w zapisie).
  Wędrówki ludzi omijają pastwiska (`PathGrid.FENCE_COST`). Krawiec ma drugi przepis: 3 wełny → płaszcz. Testy: `test_sheep`, `test_sheep_view`.
- **Zagroda świń (2026-12-25):** `PigKeeping` dziedziczy po `Shepherding` (przypłynięcie, prowadzenie do domu, nawóz) i ma własne zasady: 10 m² na świnię
  (3–14, do tego najwyżej 10 młodych na tucz), miot 3–5 prosiąt, dorastanie 5 dni, z nadwyżki 20 mięsa i skóra. `Simulation.herder(def)` mówi, kto prowadzi stado.
  Świniarz raz dziennie idzie z wiadrem do składu: bierze warzywa tylko ponad jedno na mieszkańca, inaczej same obierki (mniejszy miot i 12 mięsa); bez wiadra nie ma prosiąt.
  Widok: `PigPenNode` (chlew `StyModels` na planie L, błotko zależne od pory roku: jesienią największe, latem schnie i jest podlewane, zimą zamarza), `PigsView` na bazie `SheepView`.
  Błotko zna porę roku i deszcz (patrz niżej). Błoto i drapanie niczego nie zmieniają w zasadach. Testy: `test_pigs`, `test_pigs_view`.
- **Krowy, mleko i ser (2026-12-25):** `CowKeeping` dziedziczy po `Shepherding`: 26 m² na krowę (3–10 sztuk), cielę rośnie 12 dni, dojenie rano i po południu
  (2 mleka od krowy, głodna 1), siana zjada więcej niż owca, z nadwyżki stada mięso i skóry. `Sheep.wool` liczy u krów ticki od dojenia. Serowarnia: 4 mleka → 5 serów.
  Widok: `CowPastureNode` (obora `CowModels` na planie L), `CowsView` na bazie `SheepView`. Krowa jest dojona tam, gdzie stoi: `CowsView` podaje węzłowi jej miejsce
  (`cow`, `flank`, `lead`), a węzeł stawia przy niej krowiarza. Raz dziennie jedna nie chce iść na linie (`Chore.TUG`, tylko żart, nic nie daje).
  `DairyModels` + `DairyWork` (przez `LeatherWork`, jak krawiec): kocioł, forma i prasa stoją na dziedzińcu, więc pracę widać bez otwierania budynku.
- **Test wydajności nr 2 (2026-12-25):** etapy po 1, 2, 4, 7 i 10 jednostek (ok. 40–400 osób). Do `UNIT` dochodzi po kolei jeden zestaw z `MORE`, a na początku port
  (nabrzeże, pomost, stocznia z gotowym kutrem, dom sieci), drogi i pomosty. Stada są od razu pełne (`Shepherding.settle`, `Poultry.settle`). Nowe kolumny:
  zwierzęta i FPS w porcie. **Nowy rodzaj budynku trzeba dopisać do `MORE` albo `PORT`**: pilnuje tego `tests/test_benchmark.gd`. Gdy test zacznie mierzyć coś
  nowego, podbij `Benchmark.TEST`, bo wyników o różnych numerach nie wolno porównywać.
- **Deszcz i kałuże (2026-12-25):** `Weather` (`src/sim/world/weather.gd`): najwyżej jedna ulewa dziennie; czy, kiedy i jak mocna, wynika z ziarna świata i numeru
  dnia, więc nie ma jej w zapisie. Wiosną ok. połowy dni, latem co trzeci, jesienią trochę częściej niż co drugi, zimą i pierwszego dnia nigdy; czeka, aż skończy się
  święto plonów. **Deszcz niczego nie psuje**: minuta deszczu na rosnącej uprawie przybliża zbiór o 2 minuty (`Building.rained`, najwyżej dzień; zboże liczy tylko
  wiosnę), błotko świń napełnia się samo, a kto spędza wolny czas na dworze, zawraca do domu (`RoutineSystem.on_rain`). Praca i noszenie towarów trwają. Co trzecie
  dziecko (co dzień inne, `splashes`) zostaje skakać po kałużach.
  Widok: `RainView` (jedna siatka 1500 smug, cały ruch w `rain.gdshader`), mokra ziemia, kałuże i kręgi w `terrain.gdshader` i `water.gdshader`, chmury w `DayNightView`.
  Kałuże leżą tylko na równym: `RegionView._find_puddles` liczy je raz i trzyma w niebieskim kanale mapy ścieżek. Peleryny to `PersonMeshes.WINTER` 9 i 10.
  Pranie jest zdejmowane, kury idą do kurnika, w oknach pali się światło. `Weather.forced` ustala pogodę na stałe (testy, zdjęcia, test wydajności).
  Ozdobą są: kaptury, kałuże, pranie, kury i skakanie. Test wydajności ma teraz nr 3 i kolumnę „FPS w deszczu”; wszystko inne mierzy przy suchej pogodzie.
  Testy: `test_rain`; testy liczące dni upraw mają `weather.forced = 0`.
- **Tańsi osadnicy (2026-12-25, po teście kompilacji 94 na telefonie autora):** zasady gry i wygląd się nie zmieniły, tylko koszt.
  Widok (`CitizensView`): kto jest poza kadrem, tego wcale się nie liczy (`_out_of_picture`; zapas 7 m dla idących z powodu cieni, 18 m dla pracujących, bo ich słychać
  i poruszają rzeczami w warsztatach). Idący dalej niż 55 m i stojący dalej niż 80 m od kamery są liczeni co trzecią klatkę, a pomiędzy przesuwani dalej (`Drawn`, `_again`).
  Kto robi coś poza swoim polem mapy (pokład, polowanie, święto), jest liczony zawsze: nowa taka czynność **nie może** trafić do `AT_THEIR_CELL`.
  Rzeczy przy warsztatach rysuj tylko po sprawdzeniu `_unseen(b, zasięg)`. Wysokości gruntu są zapamiętane na czas rysowania (`_hold_levels`).
  Symulacja: droga powrotna to ta sama droga odwrócona (`PathGrid.route`, zawsze szukana od niższego numeru pola, więc wynik nie zależy od kolejności pytań);
  drogi dom–praca są szukane z wyprzedzeniem, po jednej na tick (`RoutineSystem._think_ahead`), a nie wszystkie rano naraz; rodziny, które dostają domy
  w tej samej chwili, ruszają w ciągu `MOVE_SPREAD` ticków. `WorkforceSystem.workers_of` pamięta załogi do najbliższej zmiany pracy: kto ustawia `workplace_id` poza tym
  systemem, musi wywołać `_forget_teams()`. Testy: `test_crowd`. Zostało: ok. 0,1 s o północy (ścieżki) i przy planowaniu rejsu kutra.
- **Listy ze Starego Kontynentu (2026-12-25, pierwszy krok sekcji 9 wizji):** treści i liczby są w `data/letters/*.tres` (`LetterDef`, robi je `tools/make_data.gd`, złoto wylicza `_letter`),
  liczby dla 50 osób, w grze skalowane do liczby mieszkańców. Zasady: `Letters` (src/sim/harbour). Kapitan oddaje do 2 listów przy każdej wizycie, na tablicy są najwyżej 3;
  o towar, którego osada nie ma ani nie robi, nikt nie prosi. Przyjęty list zamienia nabrzeże w cel dla tragarzy: `Haul.building_id = Letters.QUAY` (−1), a wszystko, co zbędne, wraca do magazynu tą samą drogą.
  Marynarze ładują po 10 sztuk; **liczy się dopiero `Letter.sent`**, reszta czeka na następny statek. Nagrodę wynoszą od razu, rodziny (`guests`) przypływają następnym statkiem.
  Jedzenie na 3 dni zostaje w osadzie (`spare`), a przy głodzie wraca z nabrzeża. Gotowy ładunek przyspiesza statek, najwcześniej 2 dni po poprzednim.
  Złoto to zwykły towar (`gold`) w magazynie; kupiec sprzedaje za nie jedną rzecz na wizytę. Bez `letter_defs` (stare testy) symulacja działa bez listów.
  Widok: `CargoView` (stos odpowiada `letters.quay`, biurko z daszkiem), marynarze i pisarz w `ShipView`, tablica `LettersPanel`. Portrety i papier wycina `tools/cut_interface.py letters`. Testy: `test_letters`, `test_interface`.
- **Księga Przywilejów (2026-12-25, drugi krok sekcji 9 wizji):** strony w `data/privileges/*.tres` (`PrivilegeDef`, robi je `tools/make_data.gd`): zakładka, miejsce medalionu (3 × 3), `needs`, `cost`, `effects`;
  bez ceny = `planned`, czyli tylko zapowiedź. Zasady: `Privileges` (src/sim/harbour). Naraz zbieramy na jeden przywilej; jest on dla portu zwykłym zleceniem (`Letter` o numerze 0, `Letters.orders()`: najpierw przyjęte listy, potem Księga),
  więc raty, nabrzeże i marynarze działają jak przy listach. Po zmianie strony to, co odpłynęło, zostaje policzone. Granice czytamy przez `Privileges.value(efekt, podstawa)`, nigdy mniej niż podstawa:
  `field_cells` (`BuildingSystem.most_cells`, 400 → 800, bez pastwisk) i `harbour_depth` (`RoadSystem.harbour_depth`, 8 → 12 m). W piaskownicy przywileje są za darmo.
  Nowy przywilej z liczbą = tylko nowy plik; z nową zasadą = nowa nazwa efektu. Ekran: `BookPanel`; obrazki stron robi `tools/screenshot.gd` (część `book_pictures`) i `tools/cut_interface.py book <folder>`. Testy: `test_privileges`, `test_interface`.
- **Koga i sprzedaż nadwyżek (2026-12-25, pierwszy krok planu floty):** rodzaje statków to `data/ships/*.tres` (`ShipDef`, robi je `tools/make_data.gd`): cena etapu, ładownia, szerokość, `fishes` albo `trades`, imiona.
  `ShipOrder` pamięta rodzaj i cenę, `Boat.kind` rodzaj; bez `ship_defs` (stare testy) i w starych zapisach wszystko jest kutrem. Zasady handlu: `SeaTrade` (src/sim/harbour), jedna lista `sale` dla całej osady: towar → ile zostawić.
  Nadwyżka (`surplus`) = zapas − to, co zostaje − jedzenie na 3 dni − czego brakuje do przyjętych listów. Cena = 0,6 wartości (0,9 dla trzech towarów szukanych w danej porze roku, `wanted`), zawsze mniej, niż bierze kupiec, więc wożenie w kółko nic nie daje.
  Tragarze noszą prosto na statek: `Quayside` to wspólne „miejsce przy wodzie” dla portu (`Letters`, −1) i ładowni (`SeaTrade.Dock`, `place_id` = −1 − numer statku) w `LogisticsSystem`; ładowanie ma niższe pierwszeństwo niż warsztaty (`SALE_METRES`).
  Rejs: pełna ładownia albo co najmniej 10 sztuk i 5 godzin bez nowego towaru, za dnia → `VOYAGE` → `AWAY` (za horyzontem, 2 dni) → `SAIL` do pomostu. Zysk jest ustalony przy wypłynięciu, a **złoto liczy się dopiero w magazynie**. Miejsce przy pomoście czeka na statek.
  Widok: `ShipLook` = wygląd rodzaju statku dla `FleetView`, stoczni i ikon; `HullLook` buduje kadłub etapami z samych linii (`side`, `top`, `deck`), więc następny statek to nowa klasa jak `CogLook` i ożaglowanie `ShipRig`.
  W ładowni leży to, co naprawdę jest na statku; dwaj marynarze kogi są ozdobą. Ekran: `TradePanel`. Testy: `test_sea_trade`, `test_interface`.
- **Karawelka pocztowa (2026-12-25, drugi krok planu floty):** `ShipDef.mails` i `speed` (1,5). Zasady: `SeaMail` (src/sim/harbour): gdy na tablicy jest miejsce, w porcie jest postój dla brygu i ktoś miałby o co prosić,
  płynie za dnia po list, wraca następnego ranka i odpoczywa 10 godzin; list wychodzi więc co ok. 2 dni. List bez miejsca czeka w torbie (`Boat.mail`). Listy z karawelki wybiera `Letters._choose(told)`: najpierw takie, na które mamy w magazynach
  co najmniej połowę towaru. Przywozi też wieści: `SeaTrade.known` = pora roku, której `wanted` pokazuje już `TradePanel`. Towarów nie wozi (listy nadal zabiera bryg).
  Wspólne dla kogi i karawelki pływanie na kontynent jest w `SeaVoyage` (`sail`, `vanish`, `come_back`, `foot`). `FleetSystem.has_sailors` = statek bez załogi z sieciarni.
  Widok: `CaravelLook` (na liniach kogi, węższa), `CaravelRig` (skośne reje; żagiel podciąga się do rei pochyleniem siatki). Marynarze, gołębie, mapa i luneta są ozdobą. Testy: `test_sea_mail`, `test_interface`.
- **Duża stocznia i brygi (2026-12-25, trzeci krok planu floty):** ten sam mechanizm co mała stocznia, inne wymiary: `ShoreFace.Yard` (`yard(b)`, `yard_of(deep)`) trzyma tor, pochylnię, miejsce statku i wodę do spływania.
  Duża jest zawsze brukowana, a jej pochylnia schodzi pod wodę (`step_at` może być ujemny, `carve` pogłębia dno). `ShipDef.big` mówi, w której stoczni statek powstaje (`ShoreFace.builds`), `half_long` i `depth` jak długi i głęboki jest.
  `SeaChart` ma drugą mapę dla dużych statków (`FleetSystem.chart_for`): 3 m wody i więcej miejsca. Bryg (240 sztuk) cumuje tylko przy wysokich nabrzeżach i pomostach.
  Widok: `BigYardModels` (z części `YardParts`: dachy, ściany, koło), `BigShipOnStocks`, `BigYardWork` (ludzie na rusztowaniach, w kole dźwigu, przy kowadle i długiej pile), `BrigLook` i `BrigRig` na liniach `ShipMesh`, zielone zamiast niebieskich.
  Koło, hak i człowiek w kole ruszają się z jednej liczby (`BigYardWork.rope`). Kuźnia, staw na maszty, parnik i żaglownia są ozdobą. Test: `test_big_shipyard`.
- **Magazyn portowy i dźwig (2026-12-25):** `BuildingDef.docks` (dokerzy), `on_quay` (może stać na nabrzeżu), `crane` (tylko na skraju nabrzeża, przodem do wody).
  `Building.quay` = stoi na płytach; wtedy nic nie kopiemy, poziom bierze się z pokładu (`HarbourCranes.quay_level`), a `HarbourSystem.on_quay_changed` układa port na nowo.
  Zajętych płyt nie da się rozebrać. `HarbourCranes` (`sim.cranes`) mówi, który dźwig stoi przy statku (`at`), ile razy więcej można donieść (`lift`: 2, z przywilejem 3) i co dźwig ma teraz podnosić (`job`).
  Dokerzy: `_for_the_ships` przed zwykłymi kursami, `DOCKER_LOADS`. Nasze statki handlowe wolą miejsce przy dźwigu (`CRANE_WORTH`), królewski trzyma się swojego.
  Dźwig nie teleportuje towaru: liczy się to, co ktoś przyniósł, a `HarbourCraneView` pokazuje ten sam rodzaj towaru w swoim tempie (jeden obrót = 34 ticki). Koło, lina i nogi ludzi idą z jednej funkcji `rope`.
  Widok: `DockModels`. Pasek budowania: nabrzeża i pomosty mają teraz własną grupę, bo karty portu nie mieściły się naraz. Test: `test_dockers`.
- **Obce statki kupieckie (2026-12-26, czwarty krok planu floty):** kupcy w `data/merchants/*.tres` (`MerchantDef`: czego chce, co daje, ile z wartości oddaje), ich statki to `ShipDef.foreign` (nikt ich u nas nie buduje; robi je `tools/make_data.gd`).
  Zasady: `SeaGuests` (`fleet.guests`): najwyżej jeden gość naraz, do 3 ofert (trzecia za złoto), okazja ×1,5 na co trzeciej wizycie. Gość bierze miejsce tylko wtedy, gdy zostaje jeszcze postój dla naszych statków w drodze (`free_piers`).
  Gracz zgadza się albo nie (`GuestCommand`); tragarze i dokerzy noszą wtedy jak na nasze statki (`SeaGuests.Dock` to kolejne `Quayside`), tylko z nadwyżki (`SeaTrade.above`). Zapłata jest proporcjonalna do tego, co już na pokładzie, i też trzeba ją znieść na ląd; statek nie odpłynie, póki jest coś winien.
  Towary z daleka: `HomeComforts` (`sim.comforts`): szyby i drzewka przy domach. Ktoś z rodziny idzie do magazynu i niesie rzecz do domu (`Act.ERRAND`, `Citizen.errand`), najwyżej dwie osoby naraz. Przyprawy zużywa `FoodSystem._season`.
  Widok: `GuestStyle` = bandera, kolory i rzeczy na pokładzie; `GuestCogLook` i `GuestCaravelLook` biorą kadłub kogi i karawelki, `GuestRig` farbuje ich żagle. Nowy kupiec = dane + wpis w `GuestStyle` + ubranie załogi w `PersonMeshes.clothes`.
  Szyby: `HouseModels.glazed`; w shaderze terenu jasne szyby świecą nocą własnym kolorem. Załoga i rzeczy na pokładzie są ozdobą, ładownia pokazuje prawdziwy towar. Ekran: `GuestPanel`. Testy: `test_sea_guests`, `test_interface`.
  Dźwięk dźwigu: `loop_crane_a` gra, gdy koła się kręcą (`BuildingsView.turning_cranes`), `load_down_a`, gdy ładunek siada (`loads_down`). Test: `test_dockers`.
- **Galeon (2026-12-26, finał planu floty):** `ShipDef` ma trzy nowe pola: `privilege` (bez niego `FleetSystem.order` odmawia, `may_order`), `seaward` (o ile bliżej wody stoi na pochylni niż bryg, `ShoreFace.stocks`) i `renown` (o ile lepiej płacą kupcy, `SeaTrade.worth`).
  Statek dłuższy od zwykłych w danej stoczni dostaje własną długość toru i miejsce do spłynięcia (`float_place`, `lane`, `afloat` biorą `half_long` zamówionego statku). Duże statki obracają się dalej od nabrzeża (`clear_of`), żeby dziób nie przeszedł przez mur; w ciasnym basenie robią to jak dawniej, 4 m od niego.
  Widok: `GalleonLook` (na `HullLook`) i `GalleonRig`; rusztowania mają wymiary z wyglądu statku (`boards_at`, `board_ends`, `keel_from`, `keel_to`). Przy ustawianiu żagli czterech marynarzy chodzi wokół kabestanu, w bocianim gnieździe stoi człowiek z lunetą (poza 168 w `citizen.gdshader`), na wodowanie są proporczyki (`dressing`).
  Załoga, szalupa, dzwon i lampy są ozdobą; towary na pokładzie są prawdziwe. Testy: `test_galleon`, `test_sea_trade`.
- **Sad i chmielnik (2026-12-26, pierwszy krok karczmy i trunków):** uprawy wieloletnie to `BuildingDef.orchard` / `hops` (`perennial()`), zasady dalej w `Farming`: jedno sadzenie (wiosna–jesień), potem ten sam cykl wraca do „rośnie”, nie do siewu.
  Chmiel dojrzewa co roku 10. dnia roku, jabłka 15. dnia, pierwszy raz zawsze w następnym roku; `grown_up` = jak duże są drzewka. `fields()` (zboże, Święto Plonów) ich nie obejmuje.
  Widok: `OrchardNode` i `HopNode` na `FieldNode`; `crop` to komórki drzew albo pnączy, więc podział na pasy i kolejki (`_turn`) działa bez zmian. Wygląd (`look_of`) wynika z kalendarza i z tego, co już zebrano; jeden MultiMesh na każdy wygląd, z daleka prostsza bryła.
  Drabina i stołek stoją tam, gdzie mówi `Job.own`. Szczudła, hak i kosze rysuje `CitizensView._orchard_pose` (pozy 170–177 w `citizen.gdshader`).
  Chmiel na razie tylko się sprzedaje (koga, kupcy z Północy, list Admirała); od wytwórni idzie też na piwo. Puste kosze, podpórki i opadłe jabłka są ozdobą, skrzynki i kosze przy pracy pokazują prawdziwy zbiór. Test: `test_orchard`.
- **Wytwórnia trunków (2026-12-26, drugi krok):** `brewery` ma dwa przepisy (`second_inputs`), robi je na zmianę. `BuildingDef.luxury` = bierze tylko nadwyżki: `LogisticsSystem.to_spare` zostawia zboże na `KEEP_GRAIN_DAYS` (10) dni, a resztę liczy jak listy (`letters.spare`).
  Cydr i piwo to towary, nie jedzenie (`balance.foods` ich nie zna): idą na sprzedaż, do listów i na święto.
  Święto: `HarvestFeast.rollers` (kto idzie po beczkę) i `barrels` (co stoi na miejscu). Beczka (do 8 sztuk) schodzi ze składu, gdy ktoś ją zabiera, a gdy święto przepadnie, wraca. Używa `Citizen.errand` i `Act.ERRAND` jak `HomeComforts`, więc trunki obsługuje `feast.brings`, zanim zapyta się `comforts`. Bez trunków nic się nie psuje.
  Widok: `BreweryModels` (bryła) i `BreweryWork` (kto gdzie stoi, młyn, prasa, kocioł, toczenie beczki; wszystko z postępu pracy), wpięte przez `LeatherWork`. Pozy 178–185 w `citizen.gdshader`. Beczka na stojaku = 2 sztuki prawdziwego towaru; studnia, wózek i wnętrze są ozdobą. Test: `test_brewery`.
- **Karczma portowa (2026-12-26, trzeci krok):** `BuildingDef.tavern`, budynek `tavern` może stać na nabrzeżu. Symulacja: `TavernLife` (`sim.tavern`). Marynarz (`Guest`) schodzi ze statku stojącego w porcie, siada, dostaje jedną rzecz na rundę i wraca; `recall(ship)` wstrzymuje odpłynięcie, aż wszyscy będą na pokładzie.
  Karczma nie ma cyklu produkcji: `ProductionSystem` pyta o `tavern.status`, a tragarze donoszą trunki, rybę i ser jak do warsztatu, tylko z nadwyżek. Zapłata zbiera się w `till` (setne części złota) i trafia jako złoto do `b.output`; płacą tylko marynarze z obcych statków.
  Wieczorem (od 20:00) `_invite` wybiera najwyżej `EVENING` (5) dorosłych mieszkających do 100 m, których prowadzi `Act.TAVERN`: para do tańca, skrzypek, reszta do stołów. W deszcz nikogo nie zaprasza.
  Widok: `TavernModels` (bryła), `TavernWork` (miejsca, drogi do nich, karczmarze, pozy), `TavernView` (marynarze, naczynia, światło tarasu), `Parrot`. Gdy pada i zimą wszystko dzieje się w środku i widać to tylko po zajrzeniu do budynku. Pozy 186–195 w `citizen.gdshader`.
  Dźwięk: gwar, stuk kufli, papuga i dwie szanty (`SoundBook.SHANTIES`), do których taktu gra skrzypek i tańczy para. Chleb w koszyku i jego kradzież to ozdoba. Test: `test_tavern`.
- **Gospoda dla osadników (2026-12-26, czwarty krok):** `BuildingDef.inn` (razem z `tavern`), budynek `inn`. Ta sama `TavernLife`: `evening` to osadnik → [budynek, miejsce, od, do], więc jeden osadnik jest danego wieczoru tylko w jednym lokalu. Limit: `EVENING_INN` (9) i najwyżej co czwarty mieszkaniec (`SHARE`); kto był niedawno, ustępuje innym.
  Na przemian są tańce i kręgle (`dances(day)`; w środku zawsze tańce). Dzieci przychodzą z rodzicem, dostają sok (z jabłek) i idą do domu o `BEDTIME` (21:30). Po południu dwoje starszych bez pracy gra w warcaby. Co trzeci marynarz z obcego statku idzie do gospody (najwyżej `SAILORS_INN`), i tylko on płaci.
  Widok: `InnModels` (bryła, lipa, ganek, piekarnik, kręgielnia, wnętrze) i `InnWork` (miejsca, drogi, karczmarze, kręgle, pionki, wieża z klocków), rysuje `TavernView`. Pozy 196–207 w `citizen.gdshader`. Rzut, toczenie kuli i padające kręgle są tylko widokiem i wynikają z czasu.
  Dach nad kręgielnią osłania tylko stronę od domu, a fotel stoi przed gankiem, żeby z góry było widać grę i śpiącego. Dźwięki wspólne z karczmą i świętem (limit 10 MB jest wykorzystany). Tarta, warcaby i klocki to ozdoba. Test: `test_inn`.
- **Ożywienie portu i „wypoczęci” (2026-12-26):** `HarbourChores` (`sim.chores`, zapisywane). **Latarnik** to prawdziwy osadnik (najchętniej starszy bez pracy): o 16:30 układa obchód od najbliższej do najbliższej latarni (`tour`, najwyżej `MOST_LAMPS`), `lit` mówi, ile już świeci.
  Bez latarnika, po drugiej stronie wody i po 20:00 latarnie palą się same, więc nikt nic nie traci. Widok: numer latarni w kolorze wierzchołków (`lamp_glass.gdshader`, `lamp_light.gdshader`) i jedna liczba `lit`, bez przebudowy siatek.
  **Naprawa żagli:** dwoje marynarzy ze statku przy pomoście siada przy `PortLayout.Prop.SAIL`; statek czeka z odpłynięciem, aż wrócą (`recall`, tak jak z karczmy). **Sieci:** rybacy morscy bez zajęcia (`Act.MEND`) siadają przy `Prop.NETS`. W deszczu i zimą nikt nie siedzi.
  Rekwizyt SAIL zastępuje jeden ze zwykłych, więc układ istniejących portów się nie przesuwa. **Szorowanie pokładów** (`HarbourWork`, 7:00–10:30) jest tylko widokiem. Pozy 208–211 w `citizen.gdshader`; `Tint.GLOW` świeci (płomyk, rozgrzane żelazo).
  **Wypoczęci:** `Citizen.rested_until` ustawia `TavernLife` wieczorem (do końca następnego dnia pracy); krok × `rested_pace` (1,05), a co `rested_every` (10) minuta pracy liczy się podwójnie (`TavernLife.brisk`). Nie ma nowych dźwięków. Test: `test_chores`.
- **Targ rybny (2026-12-27):** `FishMarket` (`sim.market`, zapisywany), budynek `fish_market` (`BuildingDef.market`, może stać na nabrzeżu). Ryby noszą tragarze i sprzedawcy, najwyżej `KEEP` (24), tyle samo jest miejsc na ladach.
  **Zakupy:** raz dziennie jedna osoba z rodziny (najchętniej bez pracy, starsze dzieci też; pracujący tylko w południe) idzie z koszykiem (`Act.SHOP`, `errand = fish`). Najwyżej `AT_ONCE` (4) osoby naraz, `PLACES` (3) przy ladach. Ryba liczy się rodzinie dopiero w domu: `Household.larder` w połówkach bochenka.
  Jedna świeża ryba to `FEEDS` (3) połówki, ze składu 2. `FoodSystem` przy kolacji najpierw bierze spiżarnię rodziny, resztę ze składów, więc bez targu nic się nie zmienia. **Kucharz** obcego statku raz dziennie kupuje 8 ryb za złoto, gdy jedzenia jest na ponad `KEEP_FOOD_DAYS`; statek czeka na niego (`recall`).
  Widok: `FishMarketModels` (ośmiokątna hala z dzwonem, dwie lady, wolne narożniki działki), `MarketWork` (miejsca, wykładanie 6:10–7:00, pozy 212–219), `MarketView` (tyle ryb, ile jest w budynku; dzwon; mewy) i `MarketGull`. Kradzione ryby nie znikają ze stanu, to tylko widok. Lady stoją przed dachem, a markizy kończą się nad sprzedawcą, żeby z góry było widać ryby i ludzi. Nie ma nowych dźwięków. Test wydajności ma numer 8. Test: `test_fish_market`.
- **Kapitanat z tablicą (2026-12-27):** `HarbourOffice` (`sim.office`, zapisywany), budynek `harbour_office` (`BuildingDef.office`: „pracuje”, choć niczego nie wytwarza; może stać na nabrzeżu). `lines()` składa tablicę ze wszystkich statków (król, goście, nasze) i działa też bez budynku.
  Gdy ktoś jest w środku, `SeaGuests.expected` losuje się `KNOWN` (3 dni) wcześniej, a nie dopiero przy wypłynięciu; kupiec przypływa ten sam, chyba że nie ma już nic, co lubi. Duży statek czeka na powitanie najwyżej `PATIENCE`; kapitan idzie do trapu (`Act.WELCOME`), potem wpisuje statek na tablicę.
  Widok: `HarbourOfficeModels` (ośmioboczna wieża, skrzydło, maszt, tablica) i `OfficeView`: kapitan chodzi po galerii, schodach i dziedzińcu w sekundach widoku, a kreda na tablicy i bandera na maszcie zmieniają się dopiero, gdy naprawdę tam dojdzie. Symulacja o tym nie wie.
  UI: `BoardPanel` („Tablica portu”) otwierany z panelu budynku i z panelu portu; pozostałe panele bez zmian. Nowych dźwięków brak (budżet 10 MB jest pełny). Test wydajności ma numer 9 (doszedł kapitanat).
- **Duża mapa, krok 1: 512 m (2026-12-27):** `GameSetup.REGION_SIZES` ma teraz 512 („ogromny”), kilometr dojdzie po sprawdzeniu na telefonie. Mniejsze regiony i stare zapisy są dokładnie takie jak były (pilnuje tego suma kontrolna w `test_big_region`).
  **Widok:** regiony większe niż `RegionView.STREAM_FROM` (256) rysują się z trzech rodzajów kawałków (`RegionChunk`): NEAR = każda komórka i całe drzewa, MIDDLE = bloki 2 m i proste drzewa, FAR = bloki 4 m z koronami w siatce terenu. FAR jest zawsze w pamięci, resztę dorabia jedno zadanie w `WorkerThreadPool`, gdy kamera się przesunie.
  Pod osadą (budynki, drogi, zmieniony teren: `keep_near…`) zawsze jest NEAR, bo domy i drogi leżą na prawdziwym gruncie. Boki kawałków schodzą `SKIRT` pod ziemię, więc między różnymi blokami nie ma szpar. `settle()` dorabia wszystko od razu (testy, zrzuty).
  Nad dużym regionem kamera wznosi się wyżej (`CameraRig.farthest`), a mgła rzednie. Morze po zbudowaniu nabrzeża liczy się od nowa tylko wokół niego (`show_sea(kinds, cells)`).
  **Szybkość:** GDScript na kilku wątkach naraz nie przyspiesza (wątki czekają na siebie przy wywołaniach funkcji; zmierzone też na wydaniu release), więc zamiast tego jest mniej pracy na komórkę: `RegionShape.begin_row`, `PathGrid._read_all` (20×), `SeaChart._flood` (8×, i tylko gdy zmieniło się coś na wodzie), ciasne pętle w `TerrainMesher`.
  Szukanie dróg w dużych regionach jest „niecierpliwe” (`PathGrid.EAGER`): dwa razy szybsze, drogi dłuższe najwyżej o kilka procent. Hierarchicznych dróg na razie nie trzeba. Dzikich stad przybywa z pierwiastkiem powierzchni.
  Pomiary (kontener, 1024 m): symulacja 12,3 s → 2,2 s, krok 1318 → 335 µs, rysowanie 9,8 mln trójkątów → 3,3 mln w pamięci.
  **Wczytywanie:** `LoadingScreen` + `LoadProgress` (kto pracuje, mówi `part`; pasek nie cofa się). `GameLaunch.enter` pokazuje ekran jeszcze w menu, `GameScene._load_slowly` liczy symulację w osobnym wątku, a kawałki po `SLICE_MS`. `GameLaunch.at_once` (domyślnie headless) = scena gotowa w pierwszej klatce, jak dawniej.
  **Test wydajności:** drugi przycisk „Ogromna mapa” (`Benchmark.big`): 2 etapy na 512 m, widok z najwyższa, lot kamery i czas wczytania. Zwykły test bez zmian (nadal numer 9).
  Kraina w dużym regionie to nadal dawny kształt, tylko z dłuższymi zatokami (`_stretch`). Zatoki, wyspy, jeziora i góry (krok 2) będą nową wersją `RegionShape`, więc gry zaczęte teraz zachowają swój ląd.
- **Ciekawsza kraina, krok 2 dużej mapy (2026-12-27):** wersja lądu 4. `CoastSites` = długie południowe wybrzeże kontynentu z ziarna: co 2 km miejsce na osadę (`site`, od 0), każde z charakterem z `GameSetup.LANDS` (zwyczajna, kamienista, pojezierze, wyspy, puszcza; każde pięć kolejnych miejsc ma wszystkie pięć).
  Region jest oknem na to wybrzeże: `CoastShape` (podklasa `RegionShape`) liczy wszystko w metrach od miejsca (u na wschód, v na południe), więc mały region to dokładnie środek dużego, a w połowie drogi sąsiednie miejsca widzą ten sam brzeg (`test_lands`). Kształt zawsze przez `RegionShape.make(...)` albo `RegionShape.of(map)`.
  Morze to odległość od brzegu (`inland`), nie funkcja x, dlatego zatoki, wyspy i zatoczki mogą mieć dowolny kształt; `coast_z(x)` zostało dla starych pytań o brzeg. Jeziora, rzeka i dopływ mają wspólny poziom wody. Góry rosną od 235 m od brzegu (w kamienistej od 105 m), powyżej ok. 25 m leży śnieg (tylko kolor).
  **Skały:** w zwykłej krainie dokładnie jedna, z boku, na spacer od obozu; dużo ich jest tylko w kamienistej (życzenie autora). Na zboczach gór na razie nie da się postawić kamieniołomu.
  **Obóz** stoi 16–45 m od morza (`RegionMap.heart`, tam też patrzy kamera na początku); wokół niego polana, po obu stronach rzeki zagajnik na start. Wyspy omijają wyjście z zatoki, więc duże statki zawsze mają drogę (`test_lands`).
  Zapis: `region_site`, w ustawieniach `land`. Stare zapisy (wersje 1–3, także 512 m) mają swój ląd bez zmian. Test wydajności ma numer 10, bo mierzy się na innym lądzie.
- **Wybór miejsca na osadę (2026-12-27, krok 3a):** przycisk „Wybierz miejsce na mapie" w nowej grze otwiera `SiteScreen`: stół kapitana z mapą wybrzeża i pinezkami w pięciu miejscach (`CoastSites`, site 0–4). Miejsce = `GameSetup.land`, bo pierwsze pięć miejsc ma po jednym każdego rodzaju; w ustawieniach nic nowego nie zapisujemy.
  `CoastChart` liczy na wątku „obraz z liczb" (metry do morza, do słodkiej wody, wysokość, las) z tego samego `CoastShape` co regiony, a `coast_chart.gdshader` maluje z niego tusz i akwarelę (mnożenie, więc widać papier pod spodem). Mapa całego brzegu **przerysowuje** zatoki, rzeki, jeziora i wyspy, bo w skali miałyby po 2 piksele; obrazek na karcie jest wierny.
  Karta mówi, co naprawdę jest w regionie wybranej wielkości (`CoastChart.facts`). Obrazek stołu, stemple i mewa z konceptów: `tools/cut_map.py` → `assets/ui/map/`. Mewa (`CabinGull`) to tylko żart.
  Brzeg wygina się teraz mocniej **między** miejscami (`CoastSites.LEVELS`), ale wzgórza i lasy jadą razem z nim (`CoastShape._shear`), więc w promieniu 520 m od miejsca ląd jest co do metra taki jak w kompilacji 117 i w kroku 3a nie zmieniła się wersja lądu (`test_site_map` pilnuje sum kontrolnych).
  Pułapka: `Control` o rozmiarze zero, który tylko rysuje w `_draw`, znika przy innej skali ekranu; dawać mu rozmiar.
- **Krainy bez rzeki (2026-12-27):** wersja lądu 5: na każde pięć kolejnych miejsc dwa nie mają rzeki ani dopływu (`CoastSites.has_river`, `DRY`), losowo z ziarna i niezależnie od rodzaju krainy. Jezioro, które leżało na rzece, zostaje zwykłym jeziorem.
  Bez rzeki `CoastShape.river_x` leży daleko poza mapą (`NOWHERE`), więc cała kraina jest „po stronie obozu" i nic innego nie musi o tym wiedzieć. Miejsca z rzeką są takie same jak w wersji 4; zapisy wersji 4 zachowują rzekę. Karta na mapie wybrzeża pisze „bez rzeki".
- **Oddalanie do pergaminu z mgłą (2026-12-27, krok 3b):** powyżej `CameraRig.farthest` widok przechodzi w mapę (`highest`, `map_part()`): pierwszy ruch zatrzymuje się na szczycie, dopiero dalszy (`PULL`) wchodzi na mapę, a w połowie drogi kamera nigdy nie zostaje. Tam patrzy prosto w dół, północ u góry; `target` zostaje w regionie, a patrzenie poza niego to `drift`.
  `ParchmentView` rysuje mapę tą samą kamerą (macierz ziemia → ekran), więc rysunek leży dokładnie na świecie i jedno przechodzi w drugie plamami. Gdy pergamin zakrywa wszystko, świat 3D się nie rysuje (`disable_3d`), symulacja idzie dalej.
  `LandChart` liczy w wątku pole liczb (z `CoastShape`; dla regionów sprzed wersji 4 z samego gruntu) i drzewka w pięciu poziomach gęstości (jeden MultiMesh na poziom); wycięty las znika też z mapy. Budynki i statki to ikonki z modeli przerobione shaderem `ink_drawing` na rysunek. Z daleka zastępuje je jeden obrazek osady (obóz, wioska z chatami, wieś z młynem, port, miasto) zależnie od domów, ludzi i nabrzeża.
  Znane jest 380 m wokół regionu (`known_land.gdshaderinc`); odkrywanie dalszych ziem to krok 4. Zapis gry pamięta widok nad ziemią, nie nad mapą.
- **Zwiadowcy i statki badawcze (2026-12-27, krok 4):** `WideLand` to ląd daleko wokół regionu (z tych samych `CoastShape` co regiony, 6 × 5,4 km, kratki mgły po 32 m) i osobliwości na nim (`sights()`): zatoki, wyspy, jeziora, góry, ruiny, kamienne kręgi, dęby, źródła, wodospady, wraki, wiry i miejsca na przyszłe osady. Jest ruchomy w środku (pamięta wynik), więc każdy wątek ma swój.
  `Explorers` prowadzi wyprawy: dwoje zwiadowców pieszo albo **każdy nasz statek oprócz kutra** (decyzja autora). Prowiant jest prawdziwy: zwiadowcy biorą go ze spichlerza, na statek wnoszą go tragarze. Droga to A* po lądzie albo po wodzie; statki trzymają się brzegu, bo tam coś widać. Zwiadowcy śpią w nocy. Większy statek widzi dalej (`ShipDef.lookout`), a statek na wyprawie nie handluje ani nie wozi poczty.
  Znaleziska: złoto z ruin i wraków (skrzynię z wraku rozładowują tragarze), sadzonki spod dębu, dobry humor ze źródła. Nikt nie ginie i nie choruje; „Zawróć" działa zawsze.
  Widok: `WideChart` rysuje na wątku kwadraty 512 m dopiero wtedy, gdy ktoś je zobaczył; maska `seen` odsłania mgłę w `known_land.gdshaderinc`. `ParchmentView` rysuje osobliwości, nazwy (bez nachodzenia na siebie) i wyprawy ze śladem, a znaki zapytania stoją **mniej więcej** tam, gdzie coś czeka. `ExplorePanel` to trzy karty: kogo wysłać, jak idzie wyprawa, jak nazwać miejsce.
  Regiony sprzed wersji lądu 4 nie mają lądu dookoła, więc wypraw w nich nie ma (`possible()`).
  Wycinanie symboli: białe pola **zamknięte** wewnątrz rysunku (kompas, liny statków, laski zwiadowców) usuwa `pockets` w `tools/cut_map.py`; piany i pary nie ruszać.
- **Druga osada (2026-12-27, krok 5a):** `Realm` trzyma wszystkie osady jednej gry; każda to osobna `Simulation` z własnym regionem na tym samym wybrzeżu (D3). **Wszystkie liczą się w pełni, minuta w minutę**, na głównym wątku; widok pokazuje `Realm.active`. Nic nie jest przybliżane ani „doganiane".
  Założenie: karta miejsca z pinezką → `SettleCommand` → wyprawa (`Expedition.families`, `cargo`, `site`): tragarze ładują zapasy, rodziny idą z tobołkami na statek (`BOARD`), a na miejscu (`LAND`) `Realm` tworzy krainę na wątku i przenosi ludzi z nowymi numerami (`take_family` / `add_family`). Jadą całe rodziny, najpierw te z obozu. Do chwili zejścia na ląd ich dom czeka, więc „Zawróć" nic nie psuje.
  Nowa osada ma `GameSetup.founded`, `site`, `land_version`, `first_site`; **miejsca mają też numery ujemne**, więc „brak" to `GameSetup.NOWHERE`, nie -1. Wspólne są pogoda (z ziarna i dnia), przywileje i wiedza o świecie (`Explorers.learn_from`, przy założeniu i przy każdym przejściu). Kratki mgły i osobliwości liczą się od pierwszej osady (`WideLand._first`), żeby wszystkie widziały to samo.
  Przejście: `GameLaunch.go_to` oddaje żywy `Realm` nowej scenie (bez zapisu i odczytu); przedtem `SimEvents.forget_listeners()`. Zapis: `sim` = osada, w której jest gracz, `realm` = pozostałe; stare zapisy czytają się bez zmian.
  Handel między osadami: następny punkt.
- **Rejsy między osadami (2026-12-27, krok 5b):** statek handlowy może zamiast na kontynent kursować do drugiej osady (`FerryCommand` → `Ferries`, dane w `FerryLine`). Linię ma osada, do której należy statek; na czas postoju druga osada dostaje własną `Boat` (`visitor`) i linię `guest`. Między portami przenosi je tylko `Realm` (`_pass_on`), więc symulacje dalej nic o sobie nie wiedzą.
  Tragarze ładują i wyładowują w obu portach przez ten sam `SeaTrade.Dock`. Statek bierze najwyżej to, czego jest za dużo (`SeaTrade.above`: zostaje zapas jedzenia, towar obiecany w listach i to, co gracz kazał zostawić). Rusza z pełnym ładunkiem albo po 5 godzinach czekania, za dnia, i tylko gdy po drugiej stronie jest wolny pomost; gdy pomostu zabraknie w drodze, po dobie wraca ze wszystkim.
  Rodziny: przy następnym rejsie jedzie do trzech w każdą stronę (`Explorers.volunteers`, najpierw te z obozu), w domu zostają co najmniej dwie; na morzu są w `FerryLine.aboard`. Po „Zakończ" statek najpierw wyładowuje resztę w domu, żeby nie popłynęła na sprzedaż.
- **Lżejsze rysowanie dużej mapy (2026-12-28):** test nr 10 na S25 Ultra (kompilacja 124): 180 osób, 65 FPS z góry, 98 z bliska, 71 z najwyższa, ale **22 w locie** (GPU ok. 21 ms, 2,3 mln trójkątów). Samo dorabianie kawałków w locie kosztuje wątek główny tylko ok. 0,3 ms na klatkę (pomiar w kontenerze), lecz patrz niżej.
  Trójkąty w tym samym miejscu lotu (widok + cienie): 1,84 mln → 0,79 mln; nad obozem 1,34 → 0,50 mln. Co je zjadało: krajobraz wokół regionu był jedną siatką (326 tys., zawsze cała) → `Surroundings` w kwadratach po 256 m; krzaki po 600–900 trójkątów widoczne ze 150 m → `ForageMeshes.far` od 80 m;
  cienie całych drzew → `TreeMeshes.shade` (tylko cień, schowany w koronie), gdy kamera jest dalej niż 70 m; każda komórka łąki osobno → `TerrainMesher.Slabs` i `Walls` łączą równe komórki. Odcień każdego metra liczy teraz shader (`terrain.gdshader`), więc nie wypalać go w kolorach gruntu.
  Płyty zachodzą na siebie o włos (`OVERLAP`), a ściany wchodzą w ziemię (`SUNK`), żeby w szparach nie błyskało niebo.
  Zacięcia: `ForageView` ogląda rośliny kwadrat po kwadracie (było 17 ms co 0,4 s), nagrania czyta wątek podczas wczytywania (`SoundBook.fetch`; pierwsza dłuższa piosenka zatrzymywała grę na ok. 0,1 s albo dłużej).
  Raport testu ma pod tabelą wiersz na etap: GPU, średni czas skryptów i trójkąty osobno dla każdego widoku. Numer testu bez zmian (mierzy to samo).
  Kompilacja 125 na S25 Ultra: lot 63 FPS przy 52 osobach, ale 24 przy 180, choć trójkątów mniej. Dlatego kawałków **nie dorabia już wątek**: GDScript na dwóch wątkach naraz spowalnia wszystkie skrypty (w kontenerze o ok. 35% w locie, na telefonie prawdopodobnie dużo bardziej), a praca to tylko 1–3 ms na klatkę (`RegionView.BUDGET_USEC`, `RegionChunk.Job.step`). Podczas gry nie puszczać długich skryptów na wątku.
  Kompilacja 126: lot 56 / 29 FPS. W locie przy 180 osobach GPU **i** skrypty są ok. 2× wolniejsze niż w innych widokach, czego w kontenerze nie widać (także z prawdziwym rysowaniem), a pora dnia nic nie zmienia. Podejrzenie: telefon sam się przyhamowuje. Raport podaje więc dla każdego widoku „próbkę tempa telefonu” (ta sama mała suma w każdej klatce) i skrypty, które w locie liczą najdłużej (`Benchmark.Stopwatch`).
- **Mapa kilometr na kilometr (2026-12-29):** `REGION_SIZES` ma 1024 („olbrzymi”); reszta wielkości bez zmian. Pomiary w kontenerze (512 → 1024 m): symulacja powstaje 2,1 → 7,0 s, krok z 8 osobami 0,25 → 0,42 ms, zapis 48 → 62 kB, całe wczytywanie 11,7 → 17,3 s, trójkąty z najwyższa najwyżej 1,9 mln, w locie i nad obozem prawie tyle samo.
  Rosło z mapą i zostało pocięte: przegląd kawałków (`RegionView._look_over`, `SCAN` na klatkę), rośliny (`ForageView` trzyma tylko kwadraty bliżej niż `GONE`), tekstura ścieżek (na 1024 m co 3 s, bo wysyła się cała).
  Podgląd w nowej grze powyżej 512 m to szkic z samego kształtu lądu (`RegionPreview.draw_shape`). Test wydajności: „Mapa 512 m” i „Mapa 1024 m” (`Benchmark.big_size`).
  **Telefon (kompilacja 128, S25 Ultra):** wczytywanie 7,3 s, 180 osób: 85 FPS z góry, 91 z bliska, 66 z najwyższa, 34 w locie, pełne ×8. Ta sama próbka tempa trwa z góry 20 µs, a w locie 63: telefon sam zwalnia zegary, więc żaden pomiar w kontenerze tego nie pokaże. Dorabianie terenu brało wtedy 10 ms na klatkę; potem mniejsze kroki, średnie klocki do 230 m zamiast 300 i tylko tyle czasu, ile trzeba (`FLOOD`).
  Sprawdzone i nieprzydatne: łączenie trójkątów w paczki w `MeshBuilder` i rozwijanie pętli w `TerrainMesher.Near` nic nie przyspieszają.
  Zasłonięte obiekty: tyłów ścian nie malujemy (`cull_back`), tego co poza kadrem nie rysujemy, wnętrza ziemi nie ma w siatkach. **Occlusion cullingu nie ma celowo:** z góry prawie nic się nie zasłania, zasłonięte i tak musi rzucać cień, a sprawdzanie kosztuje procesor.
- **Krainy z charakterem** (2026-12-29): `LandGifts` (`Simulation.gifts`) daje każdemu rodzajowi krainy więcej z wybranych zawodów: zwyczajna pola, ogrody, sady, chmiel i pastwiska +25%; kamienista kamień +100%; pojezierze chata rybacka +75%, kutry +25%; wyspy kutry +60%, chata rybacka +40%; puszcza drewno, dziczyzna i zbieractwo +50%, świnie +25% (oraz gęściej rośnie runo i na starcie jest więcej stad).
  **Tylko więcej, nigdy mniej niż dotąd**, więc stare osady nic nie tracą, a kara za krainę nie istnieje. Dodatek liczy się tam, gdzie towar trafia do budynku; ułamki czekają w `Building.spare`. Regiony sprzed wersji 4 są zwyczajne. Testy gospodarki ustawiają `gifts.land = &"none"`.
  Obrazki (`LandGifts.KNOWN_FOR`, `GiftRow`): karta i pinezki przy wyborze miejsca, nowa gra, mapa z odkryciami i osadami, karty odkrytego miejsca i osady, metka na karcie budynku i linijka w jego panelu.
- **Skarby krain, pierwszy: miód** (2026-12-29): `LandGifts.TREASURE` mówi, co jest tylko w jednej krainie, a `BuildingDef.land` przywiązuje do niej budynek (`Problem.NOT_HERE`, karta z metką „skarb”; w innych krainach karty nie ma). Tylko nowe budynki. `LandGifts.signs` = obrazki krainy na mapach, skarb na końcu.
  Pasieka (`apiary`, `ApiaryModels`, `ApiaryWork`): `harvest = &"bees"`, zimą stan `WINTERING`; pszczoły to siatki po pięć sztuk krążące wokół uli, nie latają w deszczu i po godzinach. Nowe budynki warsztatowe z pracą w kilku miejscach dopisuje się w `LeatherWork`.
  Budynek może mieć trzy przepisy (`BuildingDef.recipes()`, `Building.recipe`; `second` = każdy poza pierwszym): wytwórnia trunków robi miód pitny jak piwo, tylko z miodem zamiast chmielu, a piekarnia pierniki. Przepisy idą na zmianę, jak starcza surowców. Test: `test_apiary`.
- **Pszczoły przy sadach i miś** (2026-12-29): `Pollination` liczy z odległości, czy do sadu albo ogrodu sięga gotowa pasieka (`work_radius` 40 m); dodatek +20% wchodzi w `LandGifts.harvest`, więc widać go też przy rysowaniu sadu. Druga pasieka nic nie dodaje, brak pasieki nic nie zabiera. W kwitnącym sadzie latają pszczoły (tylko obraz).
  `BearVisits` (`Simulation.bear`): od wiosny do jesieni, najwyżej co cztery dni, gdy osada ma co najmniej cztery garnki miodu, miś wychodzi po południu z lasu, siada przy ulach (`SEATS`, w polach pasieki przed obrotem), wyjada **jeden** garnek i wraca z nim na nosie. Nikomu nie robi krzywdy; gdy po drodze na kogoś wpadnie, ucieka i próbuje następnego dnia. Rysuje go `BearView` (`AnimalMeshes.Model.BEAR…`). Losuje z haszy, nie z `rng` symulacji. Test: `test_bear`.
- **Trufle i świnia na smyczy** (2026-12-29): `Truffles` (`Simulation.truffles`) wybiera z haszy drzewa w lesie, pod którymi rosną trufle (7 na 100, w puszczy 11); każde miejsce daje raz w roku i tylko, póki stoi drzewo. Jesienią i zimą świniarz po nakarmieniu stada raz dziennie idzie z najstarszą lochą do najwyżej trzech miejsc do 60 m od zagrody (`Citizen.basket_good = LEASH`, `basket` = 1 + znalezione). Co piąte–szóste znalezisko świnia zjada. Trufle liczą się dopiero w zagrodzie, skąd bierze je tragarz.
  Miejsca, do których nie ma drogi, są pomijane przez pięć dni. Zastosowania: kupcy, nasze statki, list kucharza i danie w karczmie oraz gospodzie (`TavernLife.TREAT`, co trzecia porcja); nie są zwykłym jedzeniem na kolację. Rysują to `PigsView` (locha, obroża w `collars`) i `CitizensView._on_leash` według `TruffleWork`; poza 226 w `citizen.gdshader`. Test: `test_truffles`.
- **Sztorm i bursztyn** (2026-12-29): `Weather` ma jeden sztorm każdej jesieni, wiosną i latem tylko w niektóre lata, zimą żadnego; po południu, zawsze przed północą, wszystko z haszy dnia (`Shower.gale`, `gale_at` 0..1, `forced_gale` do testów i zrzutów). **Niczego nie niszczy i nie zabiera**: od pięciu godzin przed nim do 6:00 rano (`rough()`) nikt nie wypływa ani nie przybija, kutry i łódki wracają wcześniej (`back_by()`), statki stoją w porcie. `forced >= 0` wyłącza też sztormy.
  `Amber` (`Simulation.amber`): po sztormie na piasku nad morzem blisko domów leży do 15 bryłek, najdłużej trzy dni; co piąta to zwykły kamyk, co szósta liczy się za dwie. Rano szuka ich najwyżej sześć osób: dzieci i najwyżej dwoje dorosłych bez zawodu (`Citizen.Act.BEACH`). Liczy się dopiero w magazynie.
  Zastosowania: kupcy, nasze statki, list uczonego i **słońce na dziobie** statku handlowego (`AdornShipCommand`, `Boat.sun`, 8 bursztynu raz na zawsze, ceny tego statku +10%); w osadzie pojawia się w panelu handlu, gdy znaleziono pierwszy bursztyn.
  Obraz: `RainView.gale` (statyczne) pcha fale, pianę, drzewa, zboże, dym, ukośny deszcz, kołysanie statków i łódek; mewy z portu siadają na dachach (`PortLifeView.on_roof`). Dźwięk to dotychczasowe pętle wiatru, morza i deszczu, bo budżet dźwięków jest pełny. Bryłki rysuje `AmberView`. Test: `test_storm`.
- **Skarb wysp: sól** (2026-12-29): `salt_works` (`SaltModels`, `SaltWork`), `harvest = &"salt"`: musi stać najwyżej 7 m od morza (`Problem.NO_SEA`, `RegionMap.sea_within`). Morze to szeroka woda: z danej komórki co najmniej w trzech z ośmiu kierunków woda na 6, 12 i 20 m, więc rzeka nie wystarcza. Pracuje także zimą.
  Trzy przepisy: drewno → sól, ryby + sól → solone ryby, kapusta + sól → kiszona kapusta (z 6 sztuk robi się 9). Budynek zostawia u siebie z własnego wyrobu tyle, ile potrzebują jego inne przepisy (`ProductionSystem._finish`), więc sól nie wędruje do magazynu i z powrotem. Mleczarnia ma drugi przepis z solą (7 serów zamiast 5), dzięki czemu przywieziona sól przydaje się w każdej krainie.
  Solone ryby i kapusta są na końcu `BalanceConfig.foods`: jedzone na końcu, czyli zostają na zimę. Listy: `cook_salt`, `captain_salted`; kupcy i nasze statki biorą wszystkie trzy towary.
  Pozy 228–233 w `citizen.gdshader` (korba, próbowanie soli, nosidło). Wiatrak jest ozdobą. Test wydajności ma nr 12, bo doszła warzelnia (szuka miejsca przy porcie).
- **Skarb pojezierza: glina** (2026-12-29): `pottery` (`PotteryModels`, `PotteryWork`), trzy przepisy: nic → glina, glina + drewno → naczynia, glina + drewno → cegły i dachówka. Gliny nie kopie się na zapas: przepis bez surowców czeka, gdy leży jej dość na inne przepisy (`ProductionSystem._dug_enough`).
  **Naczynia** (`HomeComforts.dishes`): rodzina zabiera dwa ze składu, starczają na rok (24 dni); co szósta porcja kolacji takich domów nie ubywa ze składu (`saved`, reszta przechodzi na następny dzień). Bez naczyń nie ma żadnej kary.
  **Dach z dachówki** (`TileRoofCommand`, `HomeComforts.ROOFS`): gracz wybiera kolor w panelu domu, rodzina znosi 12 sztuk po cztery, stosik widać przy ścianie, potem dach się zmienia. Płaci się raz; rezygnacja oddaje to, co już przyniesiono. Pod takim dachem ciepło do 13:00 jak przy szybach, a z jednym i drugim cały dzień. Przyciski widać w każdej krainie, gdy w składzie jest dachówka.
  Glinianka jest naprawdę niżej niż podwórko (`PotteryModels.floor_at` podaje podłogę pod nogami). Pozy 234–239 (ugniatanie, koło, krzywy dzbanek). Listy: `builder_bricks`, `aunt_pots`. Test wydajności ma nr 13. Test: `test_pottery`.
  Panel handlu pokazuje towary w trzech zakładkach (`TradePanel.GROUPS`), bo wszystkie naraz przestały się mieścić na ekranie.
- **Dom miejski z cegły** (2026-12-29): `town_house` „Kamienica” (`TownModels`), działka 7 × 12 z wolnym kątem podwórka, dwa mieszkania po 6 osób, jedno nad drugim. Dostępna w każdej krainie, ale kosztuje cegły (własne z garncarni albo przywiezione).
  Boczne ściany są gładkie i stoją równo na brzegu działki, więc domy tworzą ulicę. Wygląd (pięć odmian) wynika z miejsca (`look_of`: x + z), dzięki czemu sąsiedzi co 7 kratek zawsze się różnią; w podglądzie widać go przed postawieniem.
  Pierwsza rodzina budynku (`HomeLife.family`) mieszka na dole i dba o ławkę, pranie i rzeczy przed domem, druga ma łóżka i stół na piętrze. Naczynia i szyby kosztują dwa razy tyle, bo starczają obu rodzinom. `BuildingDef.bricks`: mury z cegły grzeją jak szyby albo dachówka.
  Gdy zagląda się do domu w szeregu, sąsiednie kamienice od strony kamery opadają razem ze ścianami (`BuildingsView._bow`). Belka z liną pod szczytem i kram odmiany z markizą to na razie ozdoba. Test wydajności ma nr 14. Test: `test_town_house`.
- **Smoła dla portu.** Smolarnia (`tar_yard`, `TarModels` / `TarWork`) daje z 3 drewna 2 beczki smoły i może stać w każdej krainie. Mielerz przechodzi w jednej partii pięć stanów (pusty, ułożone drewno, darń, dym, otwarty z węglem); przy okazji zostaje 1 węgiel drzewny (`coal`, od kroku z hutą).
  `HullTarring` (`sim.tarring`): nasz statek, który stoi w porcie i nie był smołowany od roku (24 dni), a w magazynach jest dość smoły (`ShipDef.tar`: karawela 3, koga 4, bryg 6, galeon 8), smołuje sobie kadłub. Dwóch marynarzy nosi beczki między 7:00 a 14:00, potem maluje; po 16:00 i w deszczu nikt nie zaczyna. Jeden statek naraz.
  Rejs ma pierwszeństwo: `recall` odwołuje noszących (beczki zostają na pokładzie na następny raz), a zaczęte malowanie jest kończone. Nasmołowany statek płynie 20% szybciej i wraca z kontynentu dzień wcześniej (nigdy krócej niż dzień). Brak smoły nic nie psuje.
  Wygląd: ciemny pas nad wodą w `ship.gdshader` (`tar`, `tar_reach`, `tar_top`, `tar_side`), rośnie w trakcie pracy od środka ku dziobowi i rufie. Kutry nie są smołowane. Stan widać w oknie handlu (`TradePanel.hull_text`). Test wydajności ma nr 15. Test: `test_tar`.
- **Winnica i tłocznia, pierwsza żyzność** (2026-12-29): `LandGifts.fertile` (winogrona, oliwki albo przyprawy) jest niezależne od rodzaju krainy; z każdych trzech sąsiednich miejsc wybrzeża każde ma inną, a mapy sprzed wybrzeża mają winogrona. `BuildingDef.fertile` przywiązuje do niej tylko nowe budynki (`vineyard`, `winery`); oliwki i przyprawy pokażemy na mapach dopiero, gdy będzie je można uprawiać (`GROWN`).
  Winnica (`vines`, `VineNode` na bazie `HopNode`, `VineModels`): pole do obrysowania, także na stoku do trzech stopni między kratkami (`FieldPlan.TERRACE`). Rzędy idą w poprzek stoku, pod każdym stopniem jest murek z kamieni, na końcach rzędów róże, a od 90 m² okrągła chatka z kamienia (ozdoba). Gdy między najniższym a najwyższym miejscem jest co najmniej 1,5 m, zbiór jest o 20% większy (`sunny`). Sadzonki rodzą już pierwszej jesieni. Zbieracze obchodzą rzędy dookoła, nigdy przez krzaki (pilnuje tego `tests/test_vineyard.gd`).
  Tłocznia (`winery`, `WineryModels`, `WineWork`): wino z deptania we dwoje w kadzi i prasy albo rodzynki na tacach; bierze tylko nadwyżkę winogron. Wino idzie do karczmy, gospody, na święto plonów, dla kupców i na statki; winogrona i rodzynki są jedzone i sprzedawane. Listy: `king_wine`, `aunt_raisins`. Pozy 244–249 (podjadanie z niewinną miną, deptanie z ręką na ramieniu drugiej osoby; stopy barwi na fioletowo shader). Test wydajności ma nr 16.
- **Kopalnia rudy i huta żelaza** (2026-12-29): skarb kamienistej krainy (`LandGifts.TREASURE`), oba budynki przywiązane przez `BuildingDef.land`. Kopalnia (`ore_mine`, `MineModels` / `MineWork`) ma własną skałkę w modelu, więc nie musi stać przy skale z terenu; ruda się nie kończy (4 na partię). Huta (`iron_works`, `IronModels` / `IronWork`) robi 3 żelaza z 4 rudy i 2 drewna albo 4 żelaza z 4 rudy i 1 węgla drzewnego (`coal`) ze smolarni; bez węgla działa dalej.
  Wózek i taczka jadą ciągle według postępu pracy (`on_rails`, `with_barrow`), a wysokość podłogi na rampie, pomoście i w kole podaje `IronModels.floor_at`. Koło deptakowe, miechy i ich drąg liczą się z jednego kąta. Alfa `HouseModels.GLOWS` (0,03) w `terrain.gdshader` oznacza rzecz rozżarzoną: świeci zawsze, także w dzień; używa jej żelazo i wszystkie płomienie (`glow`).
  Żelazo idzie za morze (Kapitan Gruda, Kapitan Szafran, nasze statki, listy) i do kuźni.
- **Kuźnia i podkuwanie koni** (2026-12-29): `forge` (`ForgeModels` / `ForgeWork`), w każdej krainie, bo żelazo może przypłynąć. Na zmianę 2 narzędzia albo 2 okucia z 2 żelaza i 1 drewna. Wszystko jest premią: bez kuźni nic nie działa gorzej niż dotąd.
  **Narzędzia** (`ToolKits`, `sim.tool_kits`): warsztaty z `USERS` dostają komplet (2 sztuki) przyniesiony jak każdy towar i przez 12 dni wykonują co piąty tick pracy podwójnie (+20%). Są wśród nich też szkutnie i kopalnia.
  **Okucia** (`HullFitting`, `sim.fitting`) dziedziczą po `HullTarring`: dwóch marynarzy znosi skrzynki (`ShipDef.fittings`: koga 4, bryg 6, galeon 10) i przybija je raz na zawsze; ładownia rośnie o 1/4 (`hold`). Smołowanie i okuwanie nigdy nie idą naraz. Pasy na burtach rysuje `ship.gdshader` (`bands`).
  **Podkuwanie** (`HorseShoes`, `sim.horse_shoes`): każdy woźnica ma swojego konia (`riders`, numer w wozowni; imię i maść z `name_of` / `coat`). Rano, gdy w kuźni leży żelazo, prowadzi go tam (`Citizen.Act.LEAD`), kowal odchodzi od kowadła na 60 ticków, zużywa 1 żelazo i wóz przez 12 dni jeździ o 1/4 szybciej. Z wozowni wychodzi najwyżej jeden koń, w kuźni stoi najwyżej jeden, a czeka się na kowala najdłużej 90 ticków. Co trzeci koń zjada kapelusz ze słupka (`Visit.hat`).
  Konia bez wozu rysuje `HorsesView`: idzie na linie za woźnicą, podchodzi pod słupek, a wóz czeka w wozowni. `CartMesh.build(with_horse, with_cart)` daje obie części osobno; `cart.gdshader` obraca głowę i zgina podniesioną nogę. Pozy 252–255 (przy kopycie, przy dźwigni miechów). Test wydajności ma nr 18. Test: `test_forge`.
- **Stadnina, skarb zwyczajnej krainy** (2026-12-29): `stud` (`LandGifts.TREASURE`), pastwisko do obrysowania; `HorseKeeping` dziedziczy po stadach (`FarmHerd`), konie przychodzą lub przypływają jak krowy: ogier, dwie klacze i źrebak. Źrebak rośnie 10 dni i trzy razy ćwiczy na długiej linie; potem jest towarem `horse`, który czeka na pastwisku. Mięsa ani skór z koni nie ma. Limit stada 3–8 (32 kratki na konia).
  **Zaprzęg** (`HorseTeams`, `sim.horse_teams`): woźnica z wozowni przychodzi po drugiego konia i prowadzi go do siebie; wóz bierze wtedy 48 zamiast 32 sztuk. To czysta premia: wozownie i ich konie działają jak dotąd w każdej krainie. Drugi koń ma w `HorseShoes` własny numer (`numer + HorseTeams.SECOND`), imię, maść i podkowy (+10% prędkości).
  Drugie zastosowanie: sprzedaż za morze (jeden koń na linie na raz, na dźwigu i pokładzie w skrzyni z łbem na wierzchu) i listy `king_horse`, `admiral_horse`.
  Stajnia (`StudModels`, `StudNode`) jest w kształcie litery L. `StudView` dziedziczy po `CowsView`: galop, tarzanie się, picie, spanie na stojąco w boksach, praca na lonży. Wozy mają teraz te same konie co stadnina (`cart.gdshader`). `MeshBuilder.append` odwraca trójkąty przy lustrzanych przekształceniach. Pozy 256–257 (czesanie). Dźwięku rżenia nie ma, bo budżet dźwięków jest pełny. Test wydajności ma nr 19. Testy: `test_stud`, `test_stud_view`.
- **Gaj oliwny i olejarnia, druga żyzność** (2026-12-29): `olive_grove` (`BuildingDef.olive_trees`) to uprawa wieloletnia: owocuje już w pierwszym roku, dojrzewa 16. dnia roku. `Building.harvests` liczy zbiory,
  a `LandGifts.aged` dodaje po każdym 5%, najwyżej 25%. `oil_mill` robi na zmianę oliwę (4 oliwki → 2) i mydło (3 oliwki i drewno → 4); mydło jest z oliwek, a nie z gotowej oliwy, bo przepisy idą
  na zmianę i mydło zużywałoby całą oliwę. Bierze tylko nadwyżki (`luxury`). Rodziny noszą do domu dzban i kostkę na 12 dni (`HomeComforts.oils`, `soaps`): oliwa oszczędza jedzenie jak naczynia,
  mydło w dniu prania daje premię „wypoczęci". Widok: `OliveNode` dziedziczy po `OrchardNode` (drzewa co 5 m, płachty i grabie; noszący skrzynki omijają pnie także w sadzie), `OilMillModels`, `OilWork`,
  poza 258 to nalewanie na jednej nodze. Tylko ozdobą są: słuchanie starych drzew, lampka przy drzwiach i balia z pianą.
- **Gorące źródło i łaźnia** (2026-12-30): `HotSpring` (`sim/world`) stoi w każdej krainie: kwadrat 7 × 7 kratek 36–200 m od obozu, z ziarna
  mapy i numeru miejsca, zawsze tak, by zmieściła się przy nim łaźnia i dało się dojść suchą nogą. W siatce `occupancy` jego kratki mają wartość
  `MARK` (−1), więc nic innego tam nie stanie i nikt przez nie nie przejdzie. Zapis bez źródła dostaje je na wolnym gruncie. `bathhouse`
  (`BuildingDef.bath`, `pool` = które kratki budynku są sadzawką) wolno postawić tylko na źródle; `BuildTool` sam ustawia tam ducha, a „Obróć" i „Odbij"
  wybierają następne ustawienie, na które jest miejsce. Goście (`BathLife`): po południu dwoje starszych, wieczorem najwyżej 8 osób, najpierw ci, którzy najdłużej nie byli;
  nikt nie idzie tego samego dnia do karczmy i do łaźni. Kąpiel daje `rested_until` do jutra, z mydłem dzień dłużej (kostka na 4 osoby); bez mydła
  łaźnia też działa. `BathView` rysuje wodę i parę (na dziko i w łaźni), `BathWork` ruchy łaziebnych i gości, `BathModels` bryłę. Kawałki ludzi w `CitizensView` mają
  teraz po 200 numerów na rodzaj (`KIND`), bo strojów jest ponad 50.
- **Ogród przypraw i suszarnia, trzecia żyzność** (2026-12-30): `spice_garden` (`BuildingDef.spice_beds`) sadzi się raz, a zbiera dwa razy w roku
  (`Farming._yearly_ripe`: koniec wiosny i koniec lata). `spice_house` suszy świeże przyprawy (4 → 2) albo szyje z wełną woreczki na mole; na woreczki wełny
  używa się dopiero, gdy starcza jej na płaszcze. Suszone przyprawy to ten sam towar `spices`, który dotąd przywozili kupcy, więc działa też stara przyprawiona kolacja.
  Nowe użycia: czwarty przepis piekarni (`fourth_inputs`; te same pierniki bez miodu) i grzaniec (`TavernLife.MULLED`: szczypta na 4 kubki, od jesieni do końca zimy i w deszcz,
  goście z portu płacą więcej, osadnikom jest ciepło do południa). Woreczek (`HomeComforts.sachets`) co rano oddaje płaszczom domowników 8 godzin, czyli noszą się o połowę dłużej.
  `SpiceNode` dziedziczy po `GardenNode` (przesłania rodzaje i kształty roślin) i prowadzi ludzi łukiem dookoła stawku (`_on_way`); `SpiceWork` i `SpiceHouseModels` to praca i bryła suszarni.
- **Pole urzetu i farbiarnia** (2026-12-30): rosną w każdej krainie. `woad_field` (`BuildingDef.woad_rows`) sadzi się raz, liście zbiera się w połowie lata i w połowie jesieni.
  `dye_house` robi niebieską farbę (4 urzet + drewno → 2) albo z wełną błękitne sukno (3 + 2 → 2; wełna dopiero wtedy, gdy starcza jej na płaszcze).
  Farba: worek na dom na niebieskie drzwi i okiennice (`HomeComforts.painted`, na zawsze; wiosną i latem jedzenie starcza tam na dłużej, bo muchy omijają błękit). Sukno: trzeci przepis krawca
  (`blue_coat`, nosi się dłużej; wymienia się je dopiero, gdy płaszcz ma już każdy, a dni starego płaszcza się nie marnują) i błękitne żagle (`SeaTrade.dye`, `DyeSailsCommand`, `ShipDef.cloth`):
  raz na zawsze, dla każdego naszego statku, a statki handlowe dostają o 5% lepsze ceny. `WearSystem` obsługuje kilka rodzajów rzeczy naraz (`choices`).
  Widok: `ShipRig.dye()` podmienia kolory płótna w siatkach (flagi zostają), błękitny płaszcz to ósmy kolor `COATS` w `citizen.gdshader`, a niebieska dłoń na policzku jest rysowana w tym samym shaderze.
- **Las na życzenie gracza** (2026-12-30): `Forestry` trzyma drzewa do wycięcia, miejsca do sadzenia, sadzonki i oczyszczone pola (tam `ProductionSystem` nie odnawia pniaków).
  `plan()` mówi, co zrobi pociągnięcie palcem, a `OrderTreesCommand` to wykonuje. Praca to `Citizen.Act.FOREST` ze stanem w `Forestry.jobs`; ekipa `most()`: połowa ludzi bez zawodu, 2–8.
  Posadzone drzewa są w `RegionMap.added_trees` (dopisane do `tree_cells`, osobno w zapisie), a dopóki rosną, leżą też w `removed_trees`, więc dla reszty gry jeszcze ich nie ma.
  Widok: `FellingView.Cut` to wspólny opis ścinanego drzewa dla drwali i zleceń, `ForestryView` rysuje wstążki, paliki i rosnące drzewka, `ForestTool` dziedziczy po `FieldTool`.
- **Park** (2026-12-30): `ParkLife` trzyma chronione drzewa (także sadzonki i zaplanowane miejsca), ławki i gości. `ProductionSystem` pomija te drzewa przy wyborze i w liczniku zasięgu.
  Zaznacza się je tym samym `OrderTreesCommand` (`Kind.PARK`). Goście to `Citizen.Act.PARK`: wybór w `_leisure`, limit `most()`, miejsce na ławce w `visitors`. Kwiaty i ławki rysuje `ForestryView`.
- **Spacer gubernatora** (2026-12-30): tylko widok, symulacja o nim nie wie. `StrollMode` (`src/game`) łączy: `Stroll` (ruch w sekundach rzeczywistych,
  kolizje z `PathGrid`, pniami, ogniskiem i namiotami, próg `STEP`, `sight()` dla kamery), `GovernorView` (jedna instancja na `citizen.gdshader`, pozy 278 i 280),
  `GovernorLook` (wygląd zapisany na urządzeniu obok głośności, wspólny dla wszystkich gier), `StrollControls` (dżojstik i okrągłe przyciski obsługiwane
  wprost z dotyku, bo `Button` nie czuje drugiego palca) i `GovernorPanel`. `CameraRig.walk()` sprowadza kamerę za postać; `distance` i `target` są nadal prawdziwe,
  więc LOD, cienie i dźwięk działają bez zmian, a zapis pamięta widok z góry. `RegionView.see_through()` tylko na czas spaceru podmienia shader drzew na wersję
  z `#define HOLES` (`discard` spowalnia telefony). `SkyView` (słońce, księżyc, gwiazdy, chmury) też widać tylko na spacerze. Test wydajności mierzy spacer w osobnym wierszu.
  **Prace gubernatora:** `Angling` (maszyna stanów w sekundach rzeczywistych, losuje sama) i `AnglingView` (wędka, kosz, mewa) żyją w widoku; do symulacji trafia dopiero
  `GovernorBringsCommand` → `GovernorDeeds.bring()` przy składzie (tylko dozwolone towary, najwyżej jeden kosz naraz, licznik w zapisie). Kosz w rękach nie jest zapisywany.
  Rąbanie: `Chopping` (moment ciosu) i `ChoppingView` (kloce i siekiery przy wszystkich chatach, podest, szczapy; widać je też z góry). `GovernorSplitsCommand` zużywa kloc
  (`GovernorDeeds.knots()`, 5 na chatę dziennie), a `bring()` przyjmie tylko tyle drewna, ile naprawdę rozłupano. Poza 282 w `citizen.gdshader`: ułamek to wysokość siekiery.
  Skrzynie: `GovernorDeeds.lift()` bierze towar z `Quayside` tak samo jak tragarz (`crate_good`, `crate_count`: w niczyich zapasach), `put_down()` oddaje do składu albo na nabrzeże
  (także przy końcu spaceru i po wczytaniu gry). Towar statku króla kładzie `HarbourSystem.leave_on_quay()` do `letters.quay`, a `_clear_quay()` sprząta resztę przed odpłynięciem.
  Widok: `CrateView`, `StowawayGull`, siatki `crated_<towar>` w `CitizenMeshes`.
  Ster okrętu: `GovernorHelm` (`sim.governor.helm`), faza `Boat.Phase.HELM`. `GovernorBoardsCommand` (najpierw `recall` załogi, dlatego widok ponawia prośbę), `GovernorSteersCommand` (tylko położenie:
  skoki powyżej 40 m, ląd i pełne morze odrzucone), `GovernorDocksCommand` → `sail_to_place()`. Statek bez sternika (np. po wczytaniu) wraca sam, a jego miejsce przy pomoście czeka. Pływanie liczy `Helm`
  w sekundach (widok, bez uszkodzeń), `HelmMode` łączy je ze spacerem, `FleetView.show_aboard()` stawia statek dokładnie tam, gdzie jest ster. Skrzynie w zatoce wynikają z ziarna świata i dnia;
  wyłowione leżą w `helm.hold` (nie w `boat.cargo`, żeby kupiec ich nie sprzedał), a po zacumowaniu trafiają na `leave_on_quay()`. Widok: `DriftView`.
  Kciuki na morzu: `StrollControls.sail(true)` zostawia lewemu tylko ster (`rudder()`), a po prawej pokazuje suwak żagli (`sails`: 1..0 żagle, -1 wstecz).
- **Palce** (`src/input/fingers.gd`): kto liczy palce na ekranie, używa `Fingers.Held`, nigdy zwykłego licznika. Podniesienie palca nad przyciskiem, w menu albo podczas spaceru
  nie dociera do narzędzi i licznik uznawałby każde tapnięcie za drugi palec (błąd z kompilacji 154). Pilnuje tego `tests/test_touch.gd` prawdziwymi dotknięciami.
  Przycisk środkowy (`StrollControls.offer`) pokazuje, co tu można zrobić; następne prace dokładaj w `StrollMode._offer()` i `act()`.
  `ChildTail`: dzieci idą po śladach gubernatora tylko w obrazie, `CitizensView` podmienia im miejsce i pozę, a dla symulacji bawią się dalej tam, gdzie były.
  Testy: `tests/test_stroll.gd`, zrzuty: `stroll_fish`, `stroll_chop`, `stroll_crate`, `stroll_tail`, `stroll_bench`, `stroll_village`, `stroll_wood`, `stroll_port`, `stroll_port_night`, `stroll_ui`.
- **Fale i ślad za statkiem** (2026-12-30): jedna suma trzech fal liczona dwa razy tak samo: w `waves.gdshaderinc` (woda, piana) i w `Waves` (`src/view/world/waves.gd`: `height()`, `ride()`
  daje podniesienie i przechył kadłuba danej wielkości). Kto coś kładzie na wodzie, pyta `Waves`, zamiast wymyślać własne bujanie. Fale cichną przy murach, brzegu i w rzekach (`room()`),
  w sztormie rosną 2,7 raza, a daleko od kamery i na skraju mapy woda jest płaska (tam siatka jest rzadka). Fale nie odbijają się od nabrzeży, a statki nie spiętrzają wody. Symulacja o nich nie wie.
  `WakeView`: jeden MultiMesh na wszystkie statki i łodzie; drobiny piany zostają tam, gdzie statek je zostawił, więc ślad sam wygina się w zakrętach. Test: `test_waves`, zrzuty: `wake`, `wake_gale`, `wake_<statek>`.
- **Miejsca przy pracy**: obchód wszystkich warsztatów (2026-12-30) poprawił traczy w dużej stoczni, cieśli po szyję w wodzie, motyki za płotem i osoby stojące jedna w drugiej (spichlerz bez zboża, sad, gaj, wytwórnia trunków).
  Nowe miejsca pracy oglądaj z bliska z dwóch stron, przy pełnej obsadzie i na kilku etapach pracy.
- **Strażnica** (2026-12-30): `NightWatch` (`src/sim/guard`) liczy zmiany: codziennie ktoś inny ma noc (19:00–2:00) i śpi do 10:00, reszta pracuje w dzień; jedna osoba sama ma 13:00–1:00.
  `posts` = kto stoi przy budce (zmiana co 3 h), `rounds` = obchody (`Act.PATROL`): w dzień 5 miejsc, w nocy 7 domów, najpierw te najdłużej nieodwiedzone. Dom w promieniu 15 m od przystanku ma spokojną noc:
  mieszkańcy są rano `rested`, jak po karczmie. Bez straży nic złego się nie dzieje, strażnica nic nie zużywa. Do trojga dzieci przychodzi na zmianę warty w południe (`show_for`).
  Kto zejdzie ze zmiany w połowie obchodu, traci go (inaczej blokowałby następnych).
  Co strażnicy robią na placu, wybiera tylko widok: `WatchView` (`src/view/guard`), czas w sekundach jak w `OfficeView`; miejsca w `PLACES`, drogi między nimi w `path()`. Pozy 284–305 w `citizen.gdshader`.
  `WatchHouseModels` oznacza wnętrza własnym `_mark`, który omija szyby (inaczej nie świecą w nocy). Latarnie patroli to 3 prawdziwe światła najbliżej kamery. Nowa grupa „Straż” w `BuildBar` czeka na proch, działa i zamek.
- **Czarny proch** (2026-12-30): `BlackPowder` (`sim.powder`, `src/sim/production`). Przywilej `black_powder` (`BuildingDef.privilege`, `BuildingSystem.allowed()`; w menu budowy widać go od razu z napisem „przywilej”).
  Prochownia ma dwa przepisy: obornik → saletra i saletra + węgiel → proch. Obornik i saletra to `inner_goods`: nie wychodzą z budynku. Obornik przywozi krowiarz albo świniarz.
  Prochownia i domy albo budynki z ogniem trzymają `SAFE` metrów odstępu w obie strony (`NEAR_HOMES`, `NEAR_POWDER`), ale to, co już stoi, zostaje.
  Kamieniołom ma `extra_inputs`: bez prochu pracuje jak dotąd, a z beczułką raz dziennie robi odstrzał (`since(b)`: LAID, HIDDEN, BANG, OVER) i dostaje `STONE` bloków naraz.
  Jedna beczułka zostaje zawsze w składzie na fajerwerki święta plonów (`HarvestFeast.show_since()`). Wypadki są tylko śmieszne: `sooty` = kto jest w sadzy (do powrotu do domu).
  Widok: `PowderMillModels`, `PowderWork`, `BlastWork` (tarcza, lont, dym, kamienie), `FireworkView`. Pozy 306–317 w `citizen.gdshader`, dalej działa; +128 w `INSTANCE_CUSTOM.y` = sadza.
  Odgłosy `boom_a`, `rocket_a`, `rocket_b` są zsyntetyzowane; słychać je dalej niż inne (`SoundBook.FAR_AWAY`). Test: `test_powder`, zrzuty: `powder_look`, `_site`, `_open`, `_work`, `_work2`, `_bed`, `_puff`, `_blast`, `_near`, `_show`, `_book`.
- **Działa i bateria** (2026-12-31): `Battery` (`sim.battery`, `src/sim/guard`). Bateria (`BuildingDef.battery`, `at_edge()` jak dźwig) stoi na skraju wysokiego nabrzeża, przed nią `FIELD` metrów wolnej wody
  (`Problem.IN_FIELD`; `FleetSystem` niechętnie cumuje przed lufami). Działa w baterii to `b.input[&"cannon"]`, najwyżej trzy. Towar z listy `LogisticsSystem.SINGLE` nosi się po jednym, a działo do danej baterii jedzie zawsze tylko jedno
  naraz i powoli (`Battery.burden()`). Huta ma trzeci przepis (`third_inputs/outputs`), którego używa tylko przy `b.casting`: czeka bateria albo gracz włączył zapas (`ReserveCommand`).
  Salwa to ticki od `Salute.tick`: THERE, PULLED, BEFORE, RAMMED, BEHIND, OUT, READY, FIRE, potem `bang(i)` i odpowiedź statku `answer(s, i)`. Zaczyna się tak, żeby huk wypadł tuż przed cumowaniem. Koszt: jedna beczułka.
  Nasze okręty wita się tylko powyżej `FOR_GUESTS` beczułek. Przycisk „Salutuj!” = `SaluteCommand`.
  Widok: `BatteryModels`, `BatteryView` (musztra według ticków, codzienne zajęcia w sekundach; `things()` rysuje `CitizensView`), odlewanie w `IronWork` (`gun = true`). Pozy 318–329, **następna wolna 330**; 318 (kapelusz) robi też kapitan portu.
  Nowe działo wtacza na rampę kanonier (`Does.BRING`). Test wydajności: `TEST` 26. Testy: `test_battery`, `test_battery_view`, zrzuty: `battery_look`, `_site`, `_drill`, `_salute`, `_hat`, `_haul`, `_peek`, `_clean`, `_rub`, `_heap`, `_glass`, `_sit`, `_ui`, `iron_gun`.
  Pozy w `citizen.gdshader` są w trzech osobnych łańcuchach `if` (powyżej 167,5, poniżej 63,5 i reszta): jeden łańcuch z ponad 75 członami gubił ostatnie pozy (60 = klęczenie) i ludzie stali. Pilnuje tego `test_people`.
- **Okręty wojenne** (2026-12-31): `Gunnery` (`sim.gunnery`, `src/sim/harbour`). To nie osobne rodzaje statków, tylko `Boat.guns`; `ShipDef.guns`, `arms_cost` (na etap) i `powder` mówią, ile i za co (tylko deski i działa: żelaza nikt nie sprzedaje, a działa ma statek króla, więc da się to zrobić i w krainie bez rudy).
  `ArmShipCommand` zajmuje pochylnię zwykłym `ShipOrder` z `ship != 0` (`refits()`, `stages()`: 4 przy uzbrajaniu, 2 przy zdejmowaniu dział). Dopóki `waits`, okręt jest w `fleet.boats`: `Phase.TO_YARD`, potem `HAUL`
  (tylko gdy w stoczni są co najmniej dwie osoby, przed 17:00). Na pochylni żyje jako `order.boat` (słownik zapisu) i nie ma go w `boats`; `released()` oddaje ten sam okręt przy wodowaniu. Rezygnacja (`called_off`) i rozbiórka stoczni
  nie gubią ani okrętu, ani dział, przepada najwyżej połowa desek. `awaited(id)` = nikt inny nie może go teraz używać: nowe zadania dla statków muszą o to pytać.
  Salwa: `fire(boat, side)`, `bang(i)` od rufy do dziobu (dym zostaje z tyłu, więc od dziobu wszystkie chmury wychodziłyby z jednego miejsca). Jedna beczułka na salwę, żadnych szkód. `PowderStowing` dziedziczy po `HullTarring`; przy statkach naraz trwa tylko jedna taka praca.
  Burty są osobne: `Boat.fired[Gunnery.at(side)]` i `Boat.shots` (cel `Cannonade.aim()`), beczułka starcza na obie burty (`open_keg`), każda ładuje się sama. `Cannonade` (sim) liczy zasięg, skręt dział, miejsca upadku i `clear()`: gdy na drodze
  lub za celem jest ląd, nabrzeże albo statek, `fire_at_helm()` strzela bez kul. Widok liczy z tego lot (`CannonadeView`: kule, słupy wody, śledź, kręgi) i dodatkowo pilnuje łódek, które są tylko w obrazie. `HelmMode._aim()`: burta z kierunku kamery, odległość z jej
  pochylenia; `CameraRig.eye` / `eye_part` przenosi wtedy kamerę między maszty (`ShipLook.gun_eye`). Zrzuty: `stroll_helm_brig_aim`, `stroll_helm_galleon_aim`.
  `Practice` (`sim.gunnery.practice`): tarcze istnieją tylko wtedy, gdy gubernator jest na wodzie na uzbrojonym okręcie. `shot_at()` zapisuje tik i miejsce upadku każdej kuli, a trafienie liczy symulacja, nie widok (`PracticeView`: beczki, klepki, mewa). Rządek jest tak gęsty jak salwa (`GAP`). Przejechane beczki się nie liczą.
  W zrzutach przestawiony okręt trzeba przestawić także w `boat.track`, bo `steer()` odrzuca skoki powyżej 40 m. Zrzuty: `stroll_helm_brig_barrels`, `stroll_helm_galleon_barrels`.
  Bateria wita uzbrojony okręt o `EARLIER` ticków wcześniej, żeby zdążył odpowiedzieć przed murem; na salwę gubernatora odpowiada raz dziennie (`Battery.echo()`).
  Widok: `ShipGuns` (furty, klapy i lufy jako MultiMesh, używa go okręt i pochylnia), `ShipLook.gun_ports()`, `painted_ports()`, `war_hull()` (tylko inne kolory), `FleetView._arm()` i `smoke()`, `ShipOnStocks._refit()`, kabestan w `BigShipOnStocks._haul()`.
  Testy: `test_warships`, `test_warship_looks`, zrzuty: `war_haul`, `war_yard`, `war_yard2`, `war_port`, `war_sea`, `war_fire`, `war_powder`, `war_ui` (z `_gal` galeon) i `stroll_helm_brig_war`.
- **Bitwa na otwartym morzu** (2026-12-31): osobny mały świat z własnymi krokami, `SeaBattle` (`src/sim/battle`, czysta symulacja). Krok = 0,05 s, `STEPS` (6) kroków = jeden tick dział, więc `Gunnery.bang`, `Cannonade.flight` i dym działają bez zmian na `battle.time()`.
  Okręty to kopie (`BattleShip.boat`), a osada stoi: `GameScene._on_open_sea()` zatrzymuje `SimRunner` i chowa świat (`_stowed`). Do osady wraca tylko `GovernorBattlesCommand` (beczułka prochu, `gunnery.won` / `lost`, kronika). Trwającej bitwy nie zapisujemy: w zapisie okręt jest w zatoce.
  `WarHull` = zarys kadłuba do trafień; `BattleShip.holes` = najwyżej 12 dziur na burtę, razem do 1/5 burty; `Captain` = AI z celowymi błędami, pierwsza salwa zawsze za krótka. Wynik zależy tylko od ziarna i poleceń (`test_sea_battle`).
  Sterowanie: `BattleMode` (część `HelmMode`, `ship.sea`): kurtyna, celowanie z pomocą `helped()`, zielone kręgi gdy `would_hit()`, powrót. Z bitwy nie wychodzi się przez „wstecz”, tylko do menu, a menu ją zatrzymuje.
  Widok: `FleetView.go_to(battle)` podmienia statki, `SeaBattleView` rysuje morze (kołowa siatka wokół gracza), kule, dym, maszt i szalupę, `Splinters` lecące klocki (jeden MultiMesh, najwyżej 260), `RavenLook` / `RavenRig` okręt Bractwa (przemalowany bryg).
  Dziury: siatki zostają całe, `ShipWounds` zapisuje komórki 20 cm obu burt w małym obrazku, a `ship_wounded.gdshader` (wspólny kod w `ship.gdshaderinc`) wycina je i pokazuje połamane deski i ładownię. Zwykłe statki nie płacą za to nic. Fale: `Waves.open()`.
  Zrzuty: `stroll_helm_brig_sea`, `stroll_helm_galleon_sea`.
- **Zlecenia króla i łatanie okrętów** (2026-12-31): `CommissionDef` (`data/commissions`, z `make_data.gd`): poziom 1–3, statki Bractwa, wytrzymałość, celność i szybkość ładowania ich kapitanów, złoto, teksty. `Commissions` (`sim.commissions`) trzyma jedno zlecenie na poziom i liczbę zwycięstw;
  tablica (`board_cell()`, `cells()`) stoi na nabrzeżu od pierwszego okrętu wojennego. `GovernorBattlesCommand` niesie zlecenie i uszkodzenia; złoto idzie do ładowni gubernatora (`GovernorHelm.bring`) i dopiero przy pomoście na brzeg.
  `Boat.holes` / `torn` / `mast_down` żyją w osadzie i w następnej bitwie (`BattleShip` zaczyna z dziurami i trochę słabszy). `HullMending` dziedziczy po `HullTarring`: deski niosą marynarze, dziury zamykają się po jednej, na końcu maszt; `recall()` kończy pracę od razu. `patches` do `patched_until` = jasne klepki.
  Widok: `ShipWounds.dress()` (0,12 w obrazku = nowe deski), `take_top()` wspólne dla bitwy i portu, `FleetView._wounds()` / `_as_new()`, `TavernView._mending()`, `HarbourWork.stage_*`, `KingBoard`, `CommissionsPanel`, `KingPanel`. Dwa Kruki w bitwie trzymają odstęp `SeaBattle.FRIENDS`.
  Trudność mierzymy pojedynkami dwóch kapitanów w `test_commissions`. Zrzuty: `war_mend`, `war_mend_gal`, dwa okręty: `stroll_helm_brig_sea`.
- **Flota w bitwie** (2026-12-31): `Gunnery.mates()` mówi, kto może płynąć (przy pomoście, uzbrojony, z prochem, nie czeka na stocznię), `CommissionsPanel` pozwala wybrać (`MATES` 4), `SeaBattle.meeting(…, mates)` ustawia ich w rzędzie. `Commissions.ships_of()` / `gold_of()` = ile Kruków i złota przy takiej flocie; bez towarzyszy dokładnie tyle, co w definicji.
  `SeaBattle.orders` (FOLLOW, ATTACK, BACK) słuchają tylko nasi kapitanowie. `Captain`: `_choose()` rozdziela cele (`TAKEN`), `_follow()` trzyma się kilwateru poprzednika (`line()`, `before()`), `_keep_back()` zostaje poza zasięgiem dział, `_around()` omija kadłuby. `friend_in_way()` wstrzymuje ogień kapitanów i gubernatora. Od czterech okrętów kapitanowie myślą co drugi krok.
  `flag` = okręt gubernatora, `take_over()` przesiada na najzdrowszy; w `BattleMode` to stan `SWAP` z kurtyną, a `BattleMode.boat()` jest okrętem, na którym gubernator stoi w bitwie (w zatoce zawsze `HelmMode._boat`). `BattleShip.real` = numer okrętu w osadzie; `GovernorBattlesCommand.with` niesie uszkodzenia towarzyszy.
  Przyciski rozkazów i paski okrętów: `StrollControls.command()`, `show_fleet()`, klawisze 1–3. Gdy otwarta jest tablica albo list króla, przyciski spaceru znikają (`StrollMode.reads`). Testy: `test_fleet_battle`, zrzuty: `stroll_helm_brig_fleet`.
- **Warsztat okręciarza** (2026-12-31): `ShipDress` = katalog (miejsca, możliwości, ceny), strój to słownik miejsce -> możliwość, brak = jak ze stoczni. `Boat.dress` = co widać, `wish` = co zamówione, `gear` = farby na pokładzie; w zapisie jeden opcjonalny klucz `dress`.
  `HullDressing` (`sim.dressing`) dziedziczy po `HullTarring`; złoto i towary schodzą przy zamówieniu (`to_pay()` oddaje za to, czego jeszcze nie zrobiono), więc `_left/_take/_put_back` nic nie biorą z magazynu. `plan` idzie po kolei, `recall()` nigdy nie wstrzymuje statku. Kutry też (`_ships()`), choć nie mają marynarzy.
  Widok: `ShipPaint.hull()` robi kopię siatki kadłuba z nowymi kolorami. Rolę ściany (deski, pas, złocenia, galion, latarnia) rozpoznaje po miejscu i kolorze, więc nowy statek potrzebuje tylko pól `figure…`, `lamps…`, `board` w `ShipLook` i `pennant` w `ShipRig`. Wzory żagli rysuje `ship.gdshaderinc` (`dressed`, `tile`, `dress`; UV = godło, UV2 = metry). `Finery` = galiony, latarnie, proporce, rzeźby. `DressingWork` = gdzie stoją marynarze.
  `ShipStand` to pierwszy `SubViewport` w grze (własny świat, rysuje tylko przy otwartym panelu), `ShipWorkshopPanel` = panel. Obrazki ozdób: `make_icons.gd` (`dress_*`). Testy: `test_ship_dress`, `interface`; zrzuty: `dress_stand_<statek>[_war]`, `dress_work[_big][_late]`, `dress_ui`, bitwa: `stroll_helm_brig_dressed_sea`.
- **Szkuner i kanonierka** (2026-12-31): `ShipDef.bow_gun` = jedno działo na dziobie, `last_cost` = dodatkowe towary na ostatni etap (`ShipOrder.last_cost`, przy odwołaniu wracają całe). `Boat.guns == 1` to kanonierka.
  Działo dziobowe jest trzecią „burtą": `Cannonade.AHEAD` (2). `Gunnery.ways(boat)` mówi, w które strony statek strzela, i tego trzeba używać zamiast pętli po `[-1, 1]`; `Gunnery.sides()` = ile dział na stronę. Duża kula: `Practice.BIG_HIT` (promień na beczki), `BattleShip.BIG_HIT` (siła) i `SeaBattle.BIG_LOADS`.
  Odrzut: w bitwie `BattleShip.thrown_back()` zmienia prędkość w symulacji (`kicked` mówi o tym widokowi), w zatoce robi to `HelmMode._throw_back()`; kołysanie dziobu i plusk to `FleetView._kicked()`, ruch działa po saniach `BowGun.back_by()`. `Captain._point()` ustawia dziób na wroga i odpływa na czas ładowania.
  Uzbrajanie działa w obu stoczniach: `Gunnery.candidates(yard)` wybiera statki tej, która je buduje; w małej wciągają je dwie pary na linach (`ShipWork.haul`). Nowe klasy widoku: `GaffSail`, `SchoonerLook/Rig`, `GunboatLook/Rig`, `BowGun` (z `ShipGuns`), `Oars`. Wioślarze: `ShipLook.rowers`.
  Testy: `test_small_warships`; zrzuty: `small_*`, `dress_stand_<statek>`, `dress_work_<statek>[_late]`, `stroll_helm_gunboat_aim` / `_sea` / `_fleet`.
- **Bitwa próbna** (2026-12-31): `BattlePlan` (kto z kim, `kinds()` = wszystko, co ma działa, `SKILL`), `SeaBattle.trial()`, `TrialPanel` (plansza), `TrialBattle` (ekran). `GameLaunch.trial` uruchamia zwykłą scenę gry na małej krainie, której nikt nie widzi; zapisywanie jest wyłączone, zostaje tylko plan w `user://trial_battle.json`.
  `BattleMode.trial`: kurtyna otwiera się od razu na morzu (`try_out()`), a po bitwie leci sygnał `tried` zamiast `GovernorBattlesCommand`. Bez wroga bitwa trwa, aż gracz ją skończy, a kapitanowie płyną za gubernatorem.
  Kruk każdego rodzaju: bryg ma własny `RavenLook`, reszta to nasz statek w kolorach `ShipPaint.RAVEN` z flagą z `ShipRig.hoist()`; `ShipRig.give_up()` ściąga ją i wciąga koszulę. Zrzuty: `trial`, `trial_<statek>`; testy: `test_trial_battle`, `interface`.
  Krok w zrzutach działa tylko przy widocznych przyciskach (`StrollMode.step` w bitwie czeka, gdy są schowane).
- **Fregata i korweta** (2026-12-31): wspólna baza `SlimLook` (kadłub, maszty, olinowanie, rufa) i `SlimRig` (żagle z tabeli `squares` / `heads` / `gaff`); `FrigateLook` i `CorvetteLook` to prawie same miary i galion. Następny trzymasztowiec bez kasztelu powinien wyjść z tej samej bazy.
  Zwrotność: `ShipDef.nimble` (ster w zatoce, `Helm.nimble`) i `WarHull.nimble` (bitwa) muszą być równe, pilnuje tego `test_frigate`. `ShipDef.seaward` przesuwa statek na pochylni w stronę wody, żeby galion nie wchodził w żaglownię.
  `Captain.PATIENCE`: kapitan, który za długo stoi blisko wroga i nie strzela, ustawia burtę tam, gdzie wróg będzie; bez tego szybki statek krążący wokół dużego był bezkarny.
  `ShipPaint`: na statku z dużymi żaglami rejowymi godło noszą one, nie sztaksle. `tools/ci/publish.sh` ponawia wysyłkę, bo błąd GitHuba w połowie zostawiał wydanie bez paczek.
  Zrzuty: `fri_*` i `cor_*` (jak `gal_*`: `_work`, `_late`, `_port`, `_sea`, `_ui`), `trial_frigate`, `dress_stand_frigate[_war]`; testy: `test_frigate`.
- **Fluita i jacht** (2027-01-01): `FluytLook` na bazie `SlimLook` / `SlimRig` (nowe: `lateen`, `sill`, `panel`, dowolna liczba `heads`, ujemne słońce na żaglu = ser); `YachtLook` na `HullLook` z własnym `YachtRig`. `ShipLook`: `chimney` (dym w `FleetView._comforts`), `awning()` (tylko na postoju w porcie, nie w wichurze), `armchair`, `angler`, `hooker`, `crates`, `leans` (pochylone burty: malują się też górne krawędzie klepek).
  `ShipDef.hook` (ile metrów dalej sięga się po skrzynie) i `ShipDef.rod` (wolno łowić z pokładu). Łowienie to ta sama `Angling` / `AnglingView`, prowadzi je `HelmMode`, a ryby trafiają do ładowni komendą `GovernorCatchesCommand`. `HookView` tylko pokazuje to, co symulacja już złapała (`GovernorHelm.latest`). Pozy 330..333: fotel.
  Logistyka: stocznia czeka też na małą resztę towaru spoza zwykłej receptury (`urgent` przy `def.slip`); inaczej dwie ostatnie monety za jacht nigdy by nie dojechały.
- **Karaka i zdobyczny Kruk** (2027-01-01): `CarrackLook` na `SlimLook` (`FORE_DECK`, `POOP`, tarcze z kilku pudełek, małe działa tylko w `war_hull`). `ShipDef.steady` = statek nie czeka na pogodę (`SeaVoyage.may_sail(boat)`, `steady(boat)`), `ShipDef.prize` = nie ma ceny, zamówienia, stroju ani rozbrajania. `RavenPrize` (w `Gunnery`, zapisywany) pilnuje jedynej nagrody i tłumku na nabrzeżu. W bitwie `BattleShip.trusted` zdejmuje z niego wzrok Kruków do pierwszej salwy (zdarzenie `known`). `PrizeLook` / `PrizeRig` rozszerzają wygląd Kruka; to, czyj jest `raven`, rozstrzyga `ShipLook.look_of`.
  Kapitanowie: kto długo widzi wroga i nie strzela (`Captain.BORED`), odpływa i podchodzi od nowa; inaczej dwa okręty potrafiły krążyć wokół trzeciego bez końca.
  Kolory desek muszą mieścić się w progach `ShipPaint._roles_of` (zielony < 0,66 czerwonego, czerwony < 0,72), bo inaczej farba omija część klepek.
  Zrzuty: `flu_*`, `small_look_yacht`, `small_yard_yacht`, `stroll_helm_yacht`, `trial_fluyt`, `dress_stand_<kind>`; testy: `test_yacht`, `test_frigate`.
- **Okręt liniowy** (2027-01-01): `LinerLook` na `SlimLook` (id `liner`). Działa stoją na dwóch pokładach, gdy jest ich na burcie więcej niż `Gunnery.TIER` (8): najpierw numery dolnego rzędu, potem górnego, strzelają parami (`Gunnery.bang`), górne niosą o `Cannonade.UPPER` dalej, a szerokość salwy liczy się z jednego rzędu (`Gunnery.row`). `WarHull.admiral` + `SeaBattle.pace` = reszta drużyny ładuje szybciej, dopóki flagowiec się nie poddał. Obraz na żaglu: siódmy element w `squares` (wiersze `#`, `GalleonRig._sail`). Panel stoczni nigdy nie pokazuje więcej niż dwóch rzędów kart, żeby opis dało się przeczytać.
  Zrzuty: `small_look_liner`, `small_war_liner`, `lin_*`, `trial_liner`, `stroll_helm_liner_aim`, `dress_stand_liner`; testy: `test_liner`.
- **Ciężar, kamera i muzyka bitew** (2027-01-01): wszystko tylko w widoku, `SeaBattle` o tym nie wie. `ShipSway` (sprężyna przechyłu, po jednej na okręt, `Ship3D.sway`), `BowSpray` (kostki wody spod dziobu), `SeaBattleView.kick` / `shake` i `CameraRig.tips` / `wider` dla kamery. Zwolnienie czasu: `SeaBattleView.moments` → `BattleMode._slowed`; `Waves.hold` zatrzymuje w tym czasie morze (wszystko, co się na nim kołysze, liczy czas z `Waves.clock()`). `BattleMusic` (w `SoundView.battle`): nastrój ustawia `BattleMode._play_along`, utwory przechodzą jeden w drugi. Limit dźwięków podniesiony z 11 do 15 MB.
  Zrzuty: `trial_<kind>_show`; testy: `test_battle_show`.
- **Manewry w bitwie** (2027-01-01): `Manoeuvres` (zryw i kotwica, w prawdziwych sekundach) podaje `Helm.haste` i `Helm.swing`; tylko przy sterze gubernatora. Taran liczy symulacja: `SeaBattle.rams(o)` mówi, że nikt już nie ustępuje (wtedy `BattleMode` nie podaje tego kadłuba sterowi jako przeszkody), `_crash` zadaje szkody i odrzuca (`BattleShip.shoved`, `bounced`). Salwa w rufę: `_from_behind` w `_strike`, `would_rake` dla napisu „W rufę!" na guziku. Lina kotwicy, deski i dźwięki `anchor` / `gust` / `ram`: `SeaBattleView`. Odłamki mają kolor farby okrętu (`ShipPaint.chip`).
  Zrzuty: `trial_<kind>_moves` (przed zderzeniem trzeba przeliczyć `fleet_view`, bo statki są tam przestawiane); testy: `test_manoeuvres`.
- **Żywa bitwa** (2027-01-01): symulacja zna tylko ognie i proch: `ShipFire` (rośnie, gaśnie sam po `OUT`, parzy za `SeaBattle.SINGED`, nigdy nie zabiera ostatniej siły) i lont (`BattleShip.fuse`, `keg_gone`; tylko Kruki z pokładem działowym, raz na okręt). Losują z własnych numerów, więc decyzje kapitanów się od nich nie zmieniają. Zdarzenia `fire`, `fire_out`, `fuse`, `keg`.
  Widok: `DeckPlan` mierzy z siatki kadłuba, gdzie da się chodzić (raz na rodzaj statku; otwarty luk `HullLook.hatch` jest zablokowany), `BattleCrew` biega po tej mapie (dalej niż `PLAIN` prostsze postacie i ruch co drugą klatkę), `Swimmers` pływają do końca bitwy. Okrzyki: `ShoutLines` i `ShipShouts` (dymki; przy ustawieniu „tylko po stuknięciu" milczą). Pozy 334–341.
  Test wydajności bitwy: `Benchmark.battle`, floty w `FLEETS`, `TEST` 27; prowadzi `TrialBattle` z `led`, nikt w nim nie przegrywa, zawsze coś się pali, a czasu nic nie zwalnia. `SeaBattleView.watched` / `spent` mierzy części widoku.
  Zrzuty: `trial_<kind>_life`, `trial_<kind>_keg`; testy: `test_battle_life`, `test_battle_benchmark`.
- **Sceneria bitew** (2027-01-01): `SeaSky` (pogoda, jak daleko widać, jak bardzo drżą celowniczy, `scatter()` rozkłada skały) ustala `CommissionDef.sky` / `rocks` albo `BattlePlan`; `SeaBattle.rocks` to koła (x, z, promień). Kapitanowie omijają najpierw statki, potem skały, a `_sail` na końcu i tak wypycha ze skały. Widok: `SeaRocks`, `SeaStorm`, `DayNightView.sea_sky`, `SkyView.over()`, `Waves.open(yes, much)`. Kostki, które nie mają świecić ani się farbować, potrzebują w materiale osadników alfy koloru 0.
  Zrzuty: `trial_<kind>_sky<n>`; testy: `test_sea_sky`.
- **Abordaż** (2027-01-01): `Boarding` liczy wszystko w krokach bitwy (haki, przyciąganie, pojedynek, koniec), `SeaBattle.to_board()` mówi, czy wolno, `board()` i `cut_loose()` są od gracza. Kadłuby pary nie mają w tym czasie kapitana ani steru, nikt do nich nie strzela, a lont czeka. Szarża Kruka: `Captain._dares()` (raz na okręt) i `SeaBattle._rammed_by()`.
  Widok: `BoardingView` (liny, skoki, miejsce pojedynku wybrane z `DeckPlan` tak, żeby nic nie stało między walczącymi a kamerą), pozy 342–359, `BattleCrew.watch()`, `WatchPose`, kamera w `BattleMode.place_duel()`, guziki w `StrollControls.duel()`. Ludziki trzymają narzędzia w ręce po stronie +x, więc cios „z ich ręki" gubernator widzi z prawej. Złoto z kajut: `Commissions.CABIN`, liczy je `Gunnery.back_from_sea()`.
  Zrzuty: `trial_<kind>_board`; testy: `test_boarding`.
- **Mury zamku** (2027-01-01): `WallSystem` (`sim.walls`) trzyma kratki murów osobno od dróg: rodzaj, wysokość pokładu w cm (`tops`) i tę samą bez dobudowanych schodków (`bases`). Poziom muru liczy się z wyrównanego gruntu (najwyżej 0,5 m na metr), więc nie zależy od tego, jak gracz ciągnął linię; plac (`block`) jest zawsze równy. W `buildings.occupancy` mur to `MARK` (−2), **nie numer budynku**: kto czyta `occupancy`, niech sprawdza `walls.has()`.
  Droga i mur na jednej kratce to przejście (`is_arch`): chodzi się po ziemi, a gdy droga zniknie, mur jest znów cały. Zwykły mur nie blokuje ścieżek, tylko jest bardzo drogi (drabina), więc nikt nie zostanie zamknięty. Blanki stoją od strony, z której da się dojść od brzegu mapy (`inside` / `ring_mark`). Skosy 45°: `cut()` ścina ząbki. Morzu mury podaje `walls.shore()`, statkom `SeaChart.taken_water`.
  Palisada nie wymaga przywileju, reszta wymaga `castle`. Widok: `WallsView` (kawałki, prostsza siatka z daleka), narzędzie: `RoadTool` z `walls()` i `block`. Zamek jest w teście wydajności (`Benchmark._build_castle`). Zrzuty: `castle`, `castle_walk`, `castle_walk2`, `castle_plan`, `castle_splash`, `castle_night`; testy: `test_walls`.
- **Rzadszy, wyższy las i drewno na budowę** (2027-01-02): `RegionGenerator._thin` przerzedza każdy region po wygenerowaniu, także w starych zapisach (z sąsiadów zostaje jedno drzewo). Usunięte pamięta
  `RegionMap.thinned_cells`, dzięki czemu stary park odzyskuje swoje (`keep_old_tree`). Wysokość koron: `TreeMeshes.LEAVES`, `NEEDLES`, `TOPS`. Tartak i smolarnia pytają `TimberReserve` (`sim.timber`,
  `KeepTimberCommand`), ile wolno im wziąć; wtedy mają status `WOOD_KEPT`.
  Własne drzewo gubernatora: `GovernorDeeds` trzyma wybrane drzewo (`tree`, drwale je omijają), leżące kłody (`trunks`), kłody w rękach i przy chatach; komendy `GovernorFellsCommand`, `GovernorLogsCommand`.
  Ruchy to `Lumbering` (czysta logika w sekundach), a `TreeWork` łączy ją ze spacerem i z `FellingView.governors` (drzewo z własnym czasem `Cut.clock`). Zrzuty: `stroll_lumber`, `stroll_lumber_fir`, `timber_ui`; testy: `test_lumber`.
- **Gdy nie ma kto nosić** (2027-01-02, uwaga autora): gdy na jednego noszącego (tragarz, osoba bez pracy) przypada ponad 5 czynnych warsztatów, załogi nie czekają na zapchany budynek.
  Odnoszą każde pełne naręcze, a przez ostatnie 80 minut pracy także resztki i towar z budynków, w których nikt nie pracuje (`LogisticsSystem.short_of_hands`, `own_load`, `forsaken`). Panel budynku o tym mówi. Test: `test_transport`.
- **Gubernator w kuźni** (2027-01-02): `Smithing` (czysta logika w sekundach: żar, miech, młot, woda, kamień, oceny) i `ForgedPiece` (rzecz jako rząd odcinków z celem dla każdej części pracy; siatka rośnie z ich stanu).
  `SmithWork` łączy je ze spacerem i kamerą, `SmithView` rysuje żelazo (`hot_iron.gdshader`), iskry, parę i światło, `SmithPanel` wybór, termometr i oceny. Gdy gubernator kuje, kowale robią miejsce (`ForgeWork.lent` i sąsiednie zmienne, tylko dla widoku).
  Symulacja zna tylko wynik: `GovernorForgesCommand` → `GovernorForge` (`sim.governor.smith`): zużyte żelazo, rzecz w rękach, rekordy na tablicę. Zaczęta sztuka nie jest zapisywana w zapisie gry.
  Dźwięki kuźni policzone, nie nagrane: `tools/make_smithy_sounds.py`. Ikony: `tools/make_smithy_icons.gd` i `cut_smithy_icons.py`. Zrzuty: `stroll_smith0`–`3`, z `_night`; testy: `test_smithy`.
- **Gubernator przy kole garncarskim** (2027-01-02): wspólne dla rzemiosł gubernatora są `CraftWork` (który budynek, przyjście i odejście, kamera) i `CraftPanel` (karty, termometr, wynik); dziedziczą po nich `SmithWork` / `SmithPanel` i `PotterWork` / `PotterPanel`, a `StrollMode.crafts` pyta je po kolei. Następne rzemiosło to kolejna para.
  `Throwing` to czysta logika w sekundach (środek, toczenie, malowanie, piec), `ThrownPot` to naczynie: 25 promieni, wysokość i 48 × 24 kropki farby. Glina idzie za tym, o ile palec się **przesunął**, a nie za miejscem, w którym jest. `PotView` ma jedną stałą siatkę, którą `pot.gdshader` wypycha do kształtu, więc toczenie nie buduje siatek.
  Dłonie: pozy `PersonPose.around` (384 siedzi, 386 stoi, 388 idzie) liczą ramię i łokieć z miejsca dłoni w `citizen.gdshader`; w jednej liczbie jest wysokość (albo krok) i szerokość.
  Symulacja: `GovernorPotsCommand` → `GovernorPots` (`sim.governor.potter`); wygląd naczyń przechowuje jako słownik, do którego nie zagląda. Ławę rysuje `PotBench`. Niedokończone naczynie nie jest zapisywane. Dźwięki są te, co już były.
  Ikony: `tools/make_pot_icons.gd`. Zrzuty: `stroll_potter0`–`3`, z `_night` i `_flip`; testy: `test_potter`.
- **Gubernator w piekarni** (2027-01-02): trzecia para po `CraftWork` / `CraftPanel`: `BakerWork` / `BakerPanel`. `Baking` to czysta logika w sekundach (wyrabianie, rośnięcie, układanie, posypka, piec), `BakedLoaf` to wypiek: kreski palca co 1 cm z wysokością każdego punktu, posypka i zrumienienie obu stron. `LoafView` buduje wałek tylko wtedy, gdy się zmienił;
  bochen to jedna stała siatka, a nacięcia są obrazkiem 48 × 48 w `dough.gdshader`. W odbitej piekarni wypieku nigdy się nie odbija, żeby litery zostały literami. Dłonie na stole: pozy 390–395 (`PersonPose.over`).
  Symulacja: wspólne dla garncarza i piekarza jest `GovernorWares`, dziedziczą `GovernorPots` i `GovernorLoaves` (`sim.governor.baker`, zapis `_baker`). Wystawy przed budynkiem: `WaresShow`, po nim `PotBench` i `LoafStall`. Budynek otwiera się jak domek dla lalek (`BuildingsView.open`), piekarz ustępuje miejsca (`Bakery.lent`), a kto wchodzi w kadr, tego się nie rysuje.
  Wnętrze pieca jest prawdziwą wnęką (`WorkshopModels._oven`). Dźwięki są te, co już były. Ikony: `tools/make_bread_icons.gd`. Zrzuty: `stroll_baker0`–`3`, z `_night` i `_flip`; testy: `test_baker`.
- **Wieże zamku** (2027-01-01): `CastleTowers` (`sim.walls.towers`) trzyma `CastleTower`: kształt jako wypukły obrys z odcinków (`pieces`), piętra, górę i obrót co 45°. Kratki wieży to mury rodzaju `TOWER`, a ich wysokość to poziom izby, równy najwyższemu chodnikowi, który do niej wpada, więc po murach idzie się przez wieżę na wylot (`open_at`, przejścia w `doors`, drzwi na ziemi w `gate`). Co stało na tych kratkach wcześniej, pamięta `under` i oddaje przy rozbiórce. Druga wieża narysowana na tej samej ją przebudowuje i kosztuje tylko różnicę.
  Widok: `TowersView` składa każdą wieżę z trzech części (`TowerModels`: dół z izbą, piętra, dach), a `look_in()` chowa to, co zasłania gubernatora. Szczyt wieży to drugi poziom nad tą samą kratką, dlatego spacerowicz ma `Stroll.perch`. Mur dochodzi do okrągłej ściany dzięki `WallsView._joint`. Wybór kształtu: `TowerPicker`.
  Zrzuty: `towers`, `towers_near1`, `towers_near2`, `towers_walk`, `towers_plan`; testy: `test_towers`.
- **Bramy zamku** (2027-01-01): brama to grupa wież (`CastleTower.Form`, `group` = numer prowadzącej): `GATE` sama, `TWIN` = środek `MID` i dwie okrągłe, `WATER` = dwie ośmiokątne i łańcuch `CHAIN` (nie ma ścian, ale domyka pierścień). Wszystkie stawia i przebudowuje `CastleTowers.plan_gate` / `build_gate` (`BuildGateCommand`), a rozbiera razem.
  Przejazd to zwykła droga w kratkach bramy (`owned`, poprzednią pamięta `laid`), więc ścieżki, wozy i `is_arch` działają bez wyjątków; nad nią biegnie chodnik, dlatego spacerowicz ma dwa poziomy nad jedną kratką (`Stroll.level`). Most zwodzony to kratki `BRIDGE` z `spans`. Furtka (`Postern`) to wąski łuk w murze, tylko dla pieszych (`narrow`).
  `GatesView` rusza kratą, skrzydłami, kołowrotem, mostem i łańcuchem: to **tylko obraz**. Dla symulacji brama jest zawsze przejściem, a nocą i po „Zamknij” (`ShutGateCommand`) otwiera się przed każdym, kto podejdzie. Dla okrętów jest łańcuch, a nie krata, bo maszty nie przeszłyby pod stropem.
  Wybór rodzaju: `GatePicker`. Zrzuty: `gates1`, `gates2`, `gates_night`, `gates_walk`, `gates_plan`; testy: `test_gates`.
- **Fosy, pale i kaczki** (2027-01-01): `MoatSystem` (`sim.moats`) trzyma zlecenia (`dig` / `fill` = docelowa wysokość, `posts`), to co wykopane (`dug` = teren sprzed kopania, więc zasypanie oddaje go co do kroku) i `stakes`. Kopią wolni ludzie jak w `Forestry` (`Act.DIG`, `jobs`): kawałek `PIECE`², trzy warstwy. Przed rozliczeniem planu fosa domyka szparę do 2 kratek do muru, wody i innej fosy. Metr ziemi dookoła wieży zostaje (`_under_tower`), bo jej szeroka stopa wisiałaby w powietrzu; mur nad fosą rysuje się do dawnego poziomu gruntu (`was_m`).
  Woda: kratka poniżej `water_level`, która sąsiaduje z wodą, zmienia się w `WATER` (`_flow`, czoło `_front`), ale czeka, aż ludzie z niej wyjdą; kawałki trzymające wodę kopie się na końcu (`DAM`). Rodzaj terenu nie jest częścią `height_edits`, dlatego wodę w fosach zapisuje i odtwarza `MoatSystem`, i to **przed** odświeżeniem ścieżek. Siatka ścieżek dowiaduje się o zmianach paczkami co `SETTLE` ticków.
  Nikt nie zostaje zamknięty: suchą fosę da się przejść (ławki po 0,75 m), mokrą przebrnąć, pale tylko dużo kosztują. Drogi nad fosą, także suchą, to mosty (`RoadSystem._wet` pyta o `moats.has`).
  Widok: `RegionMap.bare` = goła ziemia i muliste dno, `RegionView.dig_area` odświeża ziemię najwyżej co 0,3 s, a w mapie morza fosy mają udawaną małą głębokość (`CALM`), dzięki czemu nie ma w nich fal ani piany. `MoatsView` rysuje rośliny, sznurki, kopce i wlewającą się wodę kwadratami 16 m. `DucksView`: najwyżej dwie rodziny w fosach i jedna gdzie indziej, tylko przy kamerze; kaczątka płyną śladem matki (`trail`).
  Narzędzie: `RoadTool.digs()` (`wide`, `undo`, `block`), komenda `DigCommand`. Zrzuty: `moats1`, `moats2`, `moats_dig`, `moats_plan`, `moats_ducks`; testy: `test_moats`, `test_ducks`.
- **Działa i machiny na zamku** (2027-01-01): `EngineSystem` (`sim.engines`) trzyma `CastleEngine` (rodzaj, miejsce w cm, obrót, etap, cele). `plan()` sprawdza miejsce i liczy koszt, `EngineCommand` stawia, obraca, zabiera i zwołuje ćwiczenia, `GovernorShootsCommand` strzela. Cele losują się z numeru machiny, więc po obróceniu są zawsze te same.
  Załoga to wolni ludzie (`Act.ENGINE`, `jobs`), najwyżej dwie naraz. Zwykłe ścieżki nie prowadzą na mury, dlatego `way_of()` daje miejsce przy ziemi (`foot`) i dalej punkty: po drabinie albo wnętrzem wieży przez klapę. Kto jest w drodze na górę, tego rysuje `EnginesView.look()`, a nie zwykłe chodzenie. Przebieg strzału to stałe w `CastleEngine` (`ROUND`, `AFTER`): symulacja zna tylko chwilę strzału i miejsce upadku, a widok dopasowuje do tego ruch ramienia i ludzi.
  `short()` mówi baterii i warsztatom, ile dział brakuje. Proch na ćwiczenia, których gracz nie zwołał, kończy się na `SPARED`. Blanka przed działem i balistą się nie rysuje (`EngineSystem.opens`).
  Widok: `EngineModels` (części), `EnginesView` (wszystko w `MultiMesh`, strzały, cele, obręcz wybranej machiny). Na spacerze: `EngineSeat` (kamera nad ramieniem przez `CameraRig.eye`). Narzędzie: `EngineTool`, `EnginePicker`. Machiny są w zamku z testu wydajności.
  Zrzuty: `engines`, `engines_work0`–`3`, `engines_build0`–`3`, `engines_sea`, `engines_plan`, `engines_seat0`–`3`; testy: `test_engines`.
- **Donżon i załoga zamku** (2027-01-01): `Garrison` (`sim.garrison`) trzyma liczbę chętnych (`wanted`, `GarrisonCommand`), żołnierzy (`soldiers`: ekwipunek i wprawa), dawnych żołnierzy (`rested`) i zajęcia (`posts`). Żołnierz to zwykły `Citizen` bez warsztatu, `Act.SOLDIER`. Miejsca zajęć (`Spot`) wystawiają budynki (`OFFERS`), mury, wieże i bramy; `next()` wybiera według `LIKES` (ranek, południe, wieczór), pogody i tego, co było ostatnio. Nowe zajęcie = wpis w `Does`, `OFFERS`, `LASTS`, `LIKES`, ruch w `GarrisonView` i słowa w `SpeechLines` (`castle_…`).
  Drogi na mury: `CastleWays` i `CastleWay`, wspólne z machinami. Obchód idzie drugą stroną chodnika niż warta (`along(…, beside)`).
  Ekwipunek: `GearSystem` (dziedziczy po `WearSystem`), towary `gambeson` i `arms`; warsztat robi je tylko wtedy, gdy komuś brakuje (`Building.arming`).
  Koszary, kuchnia i kaplica: zajęcia `DINNER`, `BUNK`, `BOOTS`, `WASH`, `PEW`, `BELL`. Zupa (`soup`) jest towarem wewnętrznym kuchni (`inner_goods`): nie trafia do magazynu, miska znika z `output` dopiero przy stole. `fed` pamięta, kto dziś jadł (wprawa ×1,5, mniejsza kolacja w `FoodSystem`), `drops_in` przyprowadza sąsiadów, `to_bunk` kieruje na pryczę, `bell_waits` wysyła kogoś do dzwonu na czas, `far_away` liczy świeczki. Widok: `CastleHouseModels`, `KitchenWork`; test: `test_castle_houses`; zrzuty: `keep_<barracks|kitchen|chapel>`, `garrison_<dinner|bunk|boots|chapel|bell|cook|houses>`.
  Pochodnie: `CastleTorches` (`garrison.torches`) wylicza miejsca z murów i bram przy każdym `_look_around`, więc w zapisie są tylko te zapalone dziś przez ludzi (`lit`). `burns()` mówi, czy pochodnia się pali: ręcznie zapalona; po `LAST` (20:10, bez załogi `ALONE`) każda, do której nikt nie idzie (`awaited`); do `OUT` rano. Obchody z żerdzią (`TORCH`) planuje raz dziennie `_plan_rounds`: spacer `along` od pierwszej nieobjętej pochodni, `marks` = metr drogi przy każdej z nich, `on_round` = gdzie ktoś jest po tylu tickach. Dalej niż `FARTHEST` nikt nie chodzi; gdy do schodów jest ponad `STAIRS` metrów, przystawiają drabinę, a na koniec schodzą najbliższą drogą (`Spot.home`). Idą żwawiej niż zwykle (`BRISK`).
  Zmiana warty: `GuardRelief` (`garrison.relief`) o 9:40 wybiera osoby i plac 7 × 5 m przy donżonie; każdy wychodzi tak, żeby zdążyć (`sets_out`). Nocna zmiana zamku zaczyna się o 16:00 (`Garrison.DUSK`), strażnica miejska ma nadal swoje godziny. Układ kroków to czysta funkcja czasu `ReliefShow.look(rola, sekundy)`; po ceremonii ludzie stoją w kratkach po drugiej stronie.
  Światło pochodni: `TorchesView` rysuje trzy wspólne siatki (stojaki, płomienie, blask), a tablica `burns[128]` w `torch_flame.gdshader` i `torch_light.gdshader` mówi, które się palą. Prawdziwe światła to nadal tylko cztery najbliższe kamery z `GarrisonView`. Zrzuty: `garrison_relief`, `garrison_torch`; test: `test_castle_torches`.
  Specjaliści: `SoldierCrafts` to same reguły; stan jest w `Garrison.Soldier` (`bent` = skłonność nadana przy naborze, `craft` = kim już jest, `bow`/`gun` = ticki przy tarczy i przy machinach, `chore` = dzień ostatniej codziennej czynności). `MASTER` ticków w swojej skłonności i pełny strój robią mistrza. Kolejność skłonności przesuwa się co trzy osoby, bo nocne warty też idą co trzecią: inaczej wszyscy kanonierzy spaliby w te same poranki. Gdy zaczyna się ćwiczenie, `calls_gunners` odwołuje kanonierów z innych zajęć, a `yields` trzyma dla nich ostatnie miejsce w załodze przez `FIRST` ticków. Celność w danej chwili to `EngineSystem.sureness(e)` (`skill` + kanonier w załodze + `CastleEngine.tended` dziś). Doglądanie machin to miejsca `TEND` o kluczach od −130000000; gracz, który woła na ćwiczenia, zwalnia je przez `clears`.
  Weteran: `KingsVeteran` (`garrison.veteran`), komenda `VeteranCommand`. To mieszkaniec bez rodziny (`PopulationSystem.add_guest`, `household_id` 0), więc nie liczy się do domów ani do wolnych rąk, a `garrison.has()` mówi o nim „tak”, choć nie ma go w `soldiers`: **przed każdym `soldiers[c.id]` trzeba o tym pamiętać**. Plan dnia ma własny (`next`), ląduje w `HarbourSystem._sail` ze statkiem, który przycumował po zaproszeniu. `rank_of`: 5 łucznik, 6 kanonier, 7 weteran (sierżant zostaje 4). Zrzuty: `garrison_crafts`, `garrison_veteran`, `garrison_veteran_night`; test: `test_soldier_crafts`.
  Miejsca warty: `GuardPlaces` (`garrison.places`), komenda `GuardPlaceCommand`, narzędzie `GuardTool`. Każde miejsce to zwykły `Garrison.Spot` z `Does.POST` i kluczem `PLACES - id`; wysokość liczy się na nowo przy każdej przebudowie, więc miejsce bez muru po prostu czeka. `_to_place` idzie przed losowaniem zajęć, `_call_guards` co 7 ticków prosi jedną osobę z luźnym zajęciem do pustego miejsca, a `_held` pomija kogoś, kto zaraz schodzi, żeby następca wyszedł wcześniej (dlatego dwie osoby mogą mieć ten sam klucz). Własne miejsca `GUARD`/`TOP` i pochodnie ustępują wskazanym. **Po każdej przebudowie `spots()` od razu szuka drogi tym, którzy są na górze**: inaczej widok przez chwilę nie ma trasy obchodu.
  Szopa zbrojowni (`castle_armoury`): zajęcia z listy `Garrison.CARES` zapisują w `Soldier.cared` dzień, `cares()` daje ×5/4 do ćwiczeń, `in_racks()` liczy stojaki, `GearSystem.SPARE_SHED` większy zapas. Model: `ArmouryModels`, drogi, pozy i to, co się rusza: `ArmouryWork` (toczydło pożycza od `SawWork`). Poza 374 w `citizen.gdshader` to hełm jako lustro. Zrzuty: `garrison_armoury`, `garrison_armoury_night`, `garrison_armoury_work`; test: `test_armoury`.
  Musztra: `GuardDrill` (`garrison.drill`) wybiera ludzi o 5:00 na placu `GuardRelief` (`find_ground`), `odd` to osoba, która się myli (zapisywana); kroki to czysta funkcja czasu `DrillShow.look(rola, sekundy, id, myli się)`. Pranie: `CastleLaundry` (`garrison.laundry`) szuka sznurów w `look_around()` razem z miejscami zamku, `Line.share` (0..1) mówi, ile wisi, i rośnie z tickami osoby przy bloczku (przerwana praca zostaje w połowie); rysuje `LaundryWork`. Zrzuty: `garrison_drill`, `garrison_laundry`; test: `test_drill`.
  Widok: `KeepModels`, `CourtyardModels`, `GarrisonView` (ruch, kocioł, studnia, kukły, strzały, światła). Zrzuty: `keep`, `keep_inside`, `keep_site`, `garrison`, `garrison_night`, `garrison_<walls|yard|table|cards|fire|keep|well|map|panel>`; testy: `test_garrison`.
