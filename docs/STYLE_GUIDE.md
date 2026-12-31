# NewHaven — przewodnik po stylu

> Na podstawie pierwszych konceptów z Gemini (`assets/concepts/style/`, 2026-12-21).
> Proces tworzenia grafiki: [ART_PIPELINE.md](ART_PIPELINE.md).

## Obrazy-kotwice

| Plik | Do czego służy |
|---|---|
| `village_summer_v01.jpg` | **główna kotwica stylu** — dołączaj do każdego nowego promptu |
| `village_spring_v01.jpg`, `village_autumn_v01.jpg`, `village_winter_v01.jpg` | ta sama wioska w czterech porach roku — wzór dla shadera pór roku |
| `port_day_v01.jpg`, `port_night_v01.jpg` | duże miasto portowe, dzień i noc — wzór oświetlenia nocnego |
| `ship_arrival_v01.jpg` | statek wpływający do portu, woda, nastrój zachodu słońca |
| `ship_sheet_v01.jpg` | arkusz referencyjny trójmasztowca (rzuty, żagle rozwinięte/zwinięte, części osobno) |
| `../ships/brig_sheet_v01.jpg` | **pierwszy statek — główny arkusz**: rzuty z żaglami i bez, kadłub, maszty, żagle, flagi; 20 × 6 m, zanurzenie 2,5 m, maszt 18 m |
| `../ships/brig_details_v01.jpg` | **pierwszy statek**: pokład, rufa nocą, dziób ze słońcem, trap, ładunek, załoga |
| `../ships/brig_arrival_v01.jpg` | bryg przy nabrzeżu — wzór całej sceny: niska platforma, szerokie schody, wysokie nabrzeże |
| `../port/quays_v01.jpg` | pomosty i nabrzeża z przekrojami do dna, rampa, schody, pachołki, latarnia, dźwig |
| `../port/quay_arrival_big_v01.jpg` | bogaty kamienny port (cel na później) |
| `../port/buildings_v01.jpg` | na później: tawerna, magazyn portowy, dźwig, mała i duża stocznia |
| `../port/decorations_v01.jpg` | na później: wędzarnia, stragan rybny, sieci, pomnik kotwicy i inne dekoracje |
| `../ui/screen_v01.jpg` | **interfejs — główny wzór**: tabliczka z porą roku, belka towarów, skrzynia z kartami budynków, pergaminowy panel, dymek nad osadniczką |
| `../ui/parts_v01.jpg` | **części interfejsu** na magencie do wycięcia: panele, przyciski w czterech stanach, karty, zakładki, dymki, wstążka, pieczęć, suwak, paski |
| `../ui/symbols_v01.jpg` | **24 symbole** na magencie: kategorie, pory roku, rodzina, kronika, pauza i prędkości, ustawienia, dźwięk |
| `../buildings/house_small_v01.jpg`, `house_medium_v01.jpg`, `house_large_v01.jpg` | **domy**: rzuty, po trzy warianty i wnętrze. Na arkuszach wszystkie trzy mają tę samą bryłę; w grze trzymamy wymiary z definicji (średni i duży są większe, duży ma prawdziwe piętro) |
| `../buildings/town_house_v01.jpg` | **dom miejski** (w grze: `TownModels`, pięć odmian z cegłą na parterze) w czterech odmianach, przekrój z mieszkaniami i cała uliczka ściana w ścianę |
| `../buildings/house_details_v01.jpg` | drobiazgi przy domach, okno w dzień i w nocy, dym, **pięć etapów budowy** |
| `../buildings/woodcutter_v01.jpg`, `sawmill_v01.jpg`, `mill_v01.jpg`, `bakery_v01.jpg` | **warsztaty**: rzuty, warianty, wnętrza i drobiazgi (w grze: `WorkshopModels`) |
| `../buildings/storage_v01.jpg` | **magazyn i wozownia**, przekroje, skrzynie, beczki, worki, wozy, siano |
| `../buildings/quarry_v01.jpg` | **kamieniołom wcięty w wystającą skałę** (`QuarryModels`): półki, dźwig, drabiny, wiata, bloki, taczka; piaskowcowy na później |
| `../buildings/fields_v01.jpg` | **pola rysowane po terenie** i sześć upraw w czterech etapach (pszenica, jęczmień, len, konopie, kapusta, rzepa) |
| `../buildings/menagerie_v01.jpg` | pomysł na później: **menażeria** ze zwykłymi zwierzętami (lwy, słoń, niedźwiedzie, zebry, ptaszarnia) |
| `../buildings/menagerie_fantasy_v01.jpg` | pomysł na później: **menażeria ze zwierzętami fantasy** (gryfy, hipogryfy, smok, wąż morski) |
| `../people/settlers_v01.jpg`, `ages_v01.jpg` | **osadnicy**: sylwetka z podziałem na części, twarze, fryzury, brody, dzieci i starsi, ubrania na pory roku (w grze: `PersonMeshes`) |
| `../people/clothes_land_v01.jpg`, `clothes_town_v01.jpg` | **stroje zawodów** i ich narzędzia; budowniczy na później |
| `../people/work_poses_v01.jpg` | klatki ruchu: chód, noszenie, siekiera, kosa, ciasto, dłuto, wiosła — wzór dla animacji pracy |
| `../people/settlers_scene_v01.jpg` | cała osada przy pracy: nastrój, do którego dążymy |
| `../nature/wildlife_v01.jpg`, `wildlife_poses_v01.jpg` | **dzika zwierzyna**: jelenie, dziki, zające, bażanty, a dla klimatu lis, wiewiórka, jeż, sowa i kaczki; klatki ruchu (w grze: `AnimalMeshes`, `WildlifeView`) |
| `../nature/livestock_v01.jpg`, `livestock_poses_v01.jpg` | **zwierzęta hodowlane**: kury i kogut, owce, krowy, świnie z młodymi; klatki ruchu (w grze: `AnimalMeshes`, `HensView`, `SheepView`, `PigsView`, `CowsView`) |
| `../nature/livestock_arrival_v01.jpg` | **zwierzęta schodzą ze statku** po trapie (kury w skrzynce i owce już przypływają) |
| `../buildings/livestock_buildings_v01.jpg` | **kurnik i pastwiska** (w grze: `CoopModels`, `PastureModels`, `StyModels`, `CowModels`, `DairyModels`) |
| `../buildings/livestock_goods_v01.jpg` | **towary od zwierząt**: jajka, placki, mleko, ser, wełna, siano |
| `../people/livestock_work_poses_v01.jpg` | **praca przy zwierzętach**: karmienie, zbieranie jajek, strzyżenie, dojenie (w grze: `CoopWork`, `PastureNode.shepherd`, `PigPenNode.shepherd`, `CowPastureNode.shepherd`, `DairyWork`) |
| `../nature/forage_v01.jpg` | **dary lasu**: krzaki, grzyby, zioła, leszczyna i dzika jabłoń w pięciu stanach (w grze: `ForageMeshes`) |
| `../nature/forest_scene_v01.jpg` | las z myśliwymi i zbieraczami: nastrój, do którego dążymy |
| `../buildings/hunter_gatherer_v01.jpg` | **chata myśliwych** i **chata zbieraczy** (w grze: `WorkshopModels`) |
| `../people/hunter_poses_v01.jpg` | praca myśliwych (`HunterWork`) i zbieraczy: klatki ruchu |
| `../people/clothes_future_v01.jpg` | szkutnik, marynarz, rybak morski, myśliwy, zbieraczka; na później: kowal, karczmarz, kapitan portu |
| `../ships/cutter_sheet_v01.jpg` | **kuter rybacki — główny arkusz** (w grze: `CutterMesh`, `CutterRig`) |
| `../ships/cutter_stages_v01.jpg` | **siedem etapów budowy kutra** na pochylni |
| `../ships/launch_v01.jpg` | wodowanie: plusk, chorągiewki, mewy i mały tłumek |
| `../ships/cutter_fishing_v01.jpg` | **rybacy morscy** z siecią na kutrze (w grze: `NetsView`, `SeaWork`) |
| `../port/shipyard_beach_v01.jpg`, `shipyard_quay_v01.jpg` | **mała stocznia** na plaży i na kamiennym nabrzeżu (`ShipyardModels`) |
| `../people/shipwright_poses_v01.jpg` | praca szkutników: młotek, uszczelnianie, smoła, cieślica, kołowrót, noszenie desek (`ShipWork`) |
| `../buildings/orchard_v01.jpg` | **sad jabłoni**: drzewa od sadzonki do starej jabłoni w każdej porze roku, płot, drabina, skrzynki (w grze: `OrchardModels`, `OrchardNode`) |
| `../buildings/hop_garden_v01.jpg` | **chmielnik**: tyczki, sznury, pnącza od pędów do szyszek, murki, szczudła i hak (w grze: `HopModels`, `HopNode`) |
| `../people/tavern_orchard_poses_v01.jpg` | **stroje i praca**: sadownicy, chmielarze i piwowarzy (w grze); karczmarze i marynarze przy piwie też (`TavernWork`) |
| `../buildings/brewery_v01.jpg` | **wytwórnia trunków** (w grze) |
| `../port/tavern_v01.jpg`, `tavern_details_v01.jpg`, `tavern_evening_v01.jpg` | **karczma portowa**: bryła, wnętrze, sprzęty i wieczorny nastrój (w grze: `TavernModels`, `TavernView`, `Parrot`; prompty: `tavern.md`) |
| `../buildings/inn_v01.jpg`, `inn_details_v01.jpg`, `inn_evening_v01.jpg` | **gospoda dla osadników**: bryła, sprzęty, karczmarze i jesienny wieczór pod lipą (w grze: `InnModels`, `InnWork`; prompty: `inn.md`) |
| `../military/raven_ships_v01.jpg` | **Bractwo Kruka**: okręt, bandera z krukiem i złotą łyżką (w grze: `RavenLook`, `RavenRig`) |
| `../military/sea_damage_v01.jpg` | **ślady bitwy**: dziury, połamane deski, czubek masztu, dym (w grze: `ShipWounds`, `Splinters`); zdobyczne flagi na później |
| `../military/sea_people_v01.jpg` | **korsarze** i obrażony kapitan w szalupie (w grze); nasi kapitanowie i tablica zleceń na krok 2 i 3 |
| `flags_v01.jpg` | **flagi Starego Królestwa i kolonii** (opis i prompty: `flags.md`) |
| `palette_v01.png` | paleta poniżej |

## Co w konceptach działa i zostaje

- **Budynki:** dom szachulcowy (jasny tynk + ciemnobrązowe belki), kamienna podmurówka, dachy czerwone i ochrowe, kamienne kominy z dymem z voxeli, okiennice, małe ganki, beczki i skrzynie przy domach.
- **Drzewa** jako „kule" z wyraźnych bloków voxeli, z kilkoma odcieniami w koronie; świerki stożkowe. Wiosną różowe kwitnące drzewa, jesienią pomarańcz/żółć/czerwień.
- **Detale życia:** płoty, grządki z dyniami i kapustą, pola zboża, owce i krowy, wóz z koniem, dzieci przy drodze, kobieta z koszem. To dokładnie ten poziom „żywego świata", o który chodzi w wizji.
- **Drogi** to udeptana ziemia z miękkim brzegiem do trawy; w mieście bruk.
- **Światło:** ciepłe, złote, miękkie cienie, lekki efekt miniatury (tilt-shift). Kamera wysoko, widok 3/4.
- **Noc:** ciepłe światło w oknach, pochodnie i latarnie, snop latarni morskiej, odbicia na wodzie, chłodne granatowe niebo. W grze: kolory „świecące" w palecie + emisja włączana nocą.
- **Woda:** turkus na płyciźnie, głęboki niebieski dalej, biała piana przy brzegu, pomostach i dziobie statku. Kolor wody zależny od głębokości — potwierdza plan z ARCHITECTURE.md (8a).
- **Statek:** ciepły drewniany kadłub, granatowy pas ze złotymi zdobieniami, kremowe żagle, latarnie na rufie. Arkusz już rozdziela kadłub, maszty, żagle i flagi — tak jak będą animowane w grze.

## Na co uważać przy kolejnych konceptach

- **Pory roku zmieniają tylko kolory, nie kształty.** Cztery koncepty wioski to ta sama scena — tak też zrobimy w grze (shader pór roku + śnieg na górnych ścianach voxeli), bez osobnych modeli.
- **Epoka (DECYZJA):** świat jest **fikcyjny — mieszanka średniowiecza i kolonializmu**. Obok siebie mogą stać kamienne zamki z blankami, gotyckie kościoły i mury miejskie oraz drewniane palisady, forty z bastionami, żaglowce kolonialne i porty handlowe. Nie trzymamy się żadnego realnego kraju ani dokładnej daty. Przykładowo: wczesna osada = palisada i drewno (klimat kolonialny), duże miasto = kamienne mury, zamek, katedra (klimat średniowieczny), a statki i port = złota era żaglowców.
- **Flagi (DECYZJA):** wszystkie flagi, herby i symbole są **fikcyjne**. Koncepty z flagami przypominającymi realne państwa (np. trójkolorowe pasy) traktujemy tylko jako referencje kształtu. Wybrane flagi: `flags_v01.jpg`, opis do wklejania w prompty: `assets/concepts/style/flags.md`.
- **Skala statku:** trójmasztowiec 30 m to ok. 300 voxeli długości. Model będzie duży — potrzebne LOD i osobne części (już zaplanowane). Na start warto mieć też mniejsze statki (łódź rybacka, slup, bryg).
- Obrazy z Gemini to referencje kształtu, proporcji i kolorów — nie są „prawdziwymi" voxelami w skali 10 cm.

## Paleta v01

![paleta](../assets/concepts/style/palette_v01.png)

Ułożona ręcznie według materiałów z konceptów (automatyczne uśrednianie dawało szare, błotniste kolory).
Na start ok. 54 kolory; w MagicaVoxel trzymamy się tej palety, żeby wszystkie modele do siebie pasowały.

| Grupa | Kolory |
|---|---|
| Dachy | `#8e2f22` `#b4432f` `#cf6a45` `#a8761f` `#c99636` `#5d6878` |
| Drewno | `#3b2415` `#5a3a22` `#7a5232` `#9c6e45` `#c09062` `#ddb98a` |
| Tynk/kamien | `#f0e3c8` `#dcc9a3` `#5f5b57` `#88837c` `#b0aba2` `#d2cec6` |
| Trawa/liscie | `#3e5a23` `#5c7f2c` `#7ea83a` `#a6c552` `#2f4a2c` `#4f6f3e` |
| Jesien/kwiaty | `#d35a1f` `#e8892c` `#f2b933` `#9c2f24` `#e3a3bd` `#f6e7a8` |
| Ziemia/pola | `#6e4a2c` `#9b7148` `#c49a64` `#d9b25a` `#e6cc7a` `#e8873a` |
| Woda | `#1f5d73` `#2f8aa0` `#4fb3bf` `#8fd3d0` `#d7f0ee` `#102c45` |
| Statki/ludzie | `#f3ead6` `#2c4a7a` `#c9a23e` `#b33a30` `#3f6fb0` `#e8c9a0` |
| Noc/swiatlo | `#141c33` `#26345c` `#ffb84a` `#ffd98a` `#f5f1e6` `#2e3036` |

Kolory z grupy „Noc/światło" (`#ffb84a`, `#ffd98a`) są zarezerwowane dla rzeczy, które świecą nocą (okna, latarnie, pochodnie) — po tym shader rozpozna, gdzie włączyć emisję.
