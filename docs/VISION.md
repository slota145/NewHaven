# NewHaven — wizja projektu

> Główny dokument wizji. Wracamy do niego przy każdej większej decyzji projektowej.
> Architektura techniczna: [ARCHITECTURE.md](ARCHITECTURE.md).

## 1. Ogólna koncepcja gry

Gra strategiczno-ekonomiczna typu City Builder / Colony Simulator z grafiką voxelową (jeden voxel ≈ 10 cm w świecie gry).

Docelowo: PC oraz urządzenia mobilne.

Główne założenie: kolonizacja nieznanego kontynentu, rozwijanie niewielkich osad w rozbudowane miasta, zarządzanie gospodarką, tworzenie łańcuchów produkcyjnych oraz stopniowe odkrywanie nowych technologii i możliwości.

Własna tożsamość poprzez połączenie:

- eksploracji nieznanego świata,
- rozwoju osad i miast,
- zarządzania populacją,
- rozbudowanej gospodarki,
- produkcji i logistyki,
- handlu między osadami,
- długoterminowej progresji,
- lekkiego aspektu militarnego.

Najważniejszy cel: gracz buduje własny, żyjący świat. Nie chodzi wyłącznie o maksymalną liczbę mieszkańców czy produkcję surowców — gracz ma się przywiązać do swoich osad i obserwować, jak rozwijają się przez wiele godzin rozgrywki.

## 2. Klimat i styl wizualny

Przyjemny, spokojny, **cozy** klimat. Grafika voxelowa, kolorowa i przyjazna dla oka. Świat ma sprawiać wrażenie żywego.

- zmieniające się pory roku,
- cykl dnia i nocy,
- zmienne warunki pogodowe,
- animowani mieszkańcy,
- zwierzęta,
- dym unoszący się z kominów,
- statki wpływające do portów,
- mieszkańcy spacerujący po ulicach,
- wizualnie rozwijające się osady.

Gracz powinien mieć przyjemność z obserwowania miasta — czasem po prostu przybliżyć kamerę i oglądać codzienne życie mieszkańców.

**Epoka:** fikcyjna — mieszanka średniowiecza i kolonializmu (zamki, mury, gotyckie kościoły obok palisad, fortów i żaglowców). Wszystkie flagi, herby i państwa są fikcyjne.

Gra nie opiera się na ciągłej presji, karaniu gracza ani agresywnych limitach czasowych.

## 3. Świat i eksploracja

Świat składa się z pól (hexy lub kwadraty); każde pole reprezentuje fragment terenu.

Rodzaje terenu: lasy, łąki, góry, rzeki, jeziora, wybrzeża, bagna, żyzne doliny. Każdy ma własne właściwości i zasoby.

Unikalne cechy pól, np.: szczególnie żyzna gleba, bogate złoża minerałów, rzadkie gatunki drzew, naturalne porty, starożytne ruiny, gorące źródła.

Świat ma dwa poziomy:

- **Mapa kontynentu** — hexy są symbolami regionów (eksploracja, wybór miejsca na osadę, szlaki handlowe).
- **Region** — osobna, **duża** mapa (rzędu 1–4 km²) z siatką budowlaną 1 m, na której można zbudować naprawdę duże miasto. **W jednym regionie jest jedna osada/miasto.** Regiony są wycinkami **jednego spójnego kontynentu**:
  rzeki i brzegi przechodzą z regionu do regionu, z krawędzi widać sąsiednie ziemie (nocą światła ich osad),
  a oddalenie kamery płynnie przechodzi w mapę kontynentu (decyzja D20).

Początkowo gracz zna tylko niewielki fragment mapy; kolejne obszary odkrywa poprzez eksplorację. Odkrywanie jest ważną częścią progresji.

## 4. Kolonizacja i rozwój osad

Start: niewielka ekspedycja ze starego kontynentu — kilku osadników, podstawowe zasoby, ograniczona infrastruktura.

Etapy rozwoju: **Obóz → Wioska → Miasteczko → Miasto**.

### Nowa gra na własnych zasadach

Przy tworzeniu nowej gry gracz może **dostosować świat do swojej fantazji**, np.:
liczba osadników na start (i ile wśród nich par i dzieci), ilość towarów na start, rozmiar regionu, ziarno mapy,
tempo budowy, tempo dorastania i przyrostu, tryb swobodny (budowanie bez kosztów). Gotowe zestawy (np. „Spokojna”,
„Normalna”, „Piaskownica”) plus pełna ręczna konfiguracja.

Rozwój zależy od: liczby mieszkańców, żywności, infrastruktury, dostępu do surowców, budynków usługowych, zadowolenia mieszkańców, technologii.

Gracz może wracać do wcześniej założonych osad i rozwijać je w dowolnym momencie.

Specjalizacje osad (z lokalizacji i zasobów): rolnicza, górnicza, leśna, rybacka, handlowa, przemysłowa. Osady są od siebie zależne ekonomicznie.

## 5. System populacji — naturalny przyrost

Jeden z najważniejszych elementów projektu.

- **Brak klasycznej migracji.** Populacja rośnie przez rozmnażanie mieszkańców.
- Każdy mieszkaniec jest widoczną jednostką w świecie.
- Mieszkaniec: ma dom, zawód, przemieszcza się po osadzie, korzysta z infrastruktury, ma rodzinę, dorasta.

### System rodzin

Podstawowa jednostka populacji: **gospodarstwo domowe**.

1. Dwoje dorosłych tworzy parę.
2. Para zajmuje wolny dom.
3. Rodzina może mieć maksymalnie troje dzieci.
4. Dzieci dorastają.
5. Dorosłe dzieci mogą tworzyć własne pary.
6. Nowe pary zajmują wolne domy i zakładają kolejne rodziny.

### Ważne zasady

- **Brak śmierci ze starości.** Starsi mieszkańcy zostają w świecie i mogą nadal pracować.
- Brak niekontrolowanego wzrostu populacji.
- **Dostępność mieszkań jest głównym ograniczeniem** liczby rodzin. Brak wolnych domów = brak nowych gospodarstw.
- Żywność i zadowolenie mogą wpływać na tempo przyrostu.
- Dzieci są widoczne i z czasem wizualnie przechodzą w dorosłych.
- Na start nie potrzeba skomplikowanej symulacji życia — populacja ma wydawać się żywa i rosnąć naturalnie.

## 6. Mieszkańcy i codzienne życie

Mieszkańcy są widocznymi jednostkami na mapie, nie tylko liczbą w UI. Chcę widzieć: rolników na polach, drwali przy drzewach, górników w kopalniach, rzemieślników w warsztatach, kupców na rynku, mieszkańców przenoszących towary, dzieci bawiące się przy domach, mieszkańców odpoczywających i spacerujących.

**Praca ma być widoczna** (życzenie autora, 2026-12-21): chcę móc obserwować osadników przy pracy także w warsztatach — przez otwarte budynki (wiaty), stacje robocze na zewnątrz albo możliwość zajrzenia do środka budynku. Przyjęte wszystkie trzy, zależnie od budynku (D22 w `ARCHITECTURE.md`); w otwartym budynku znika dach i dwie ściany od strony kamery.

Każdy mieszkaniec ma dom, zawód i miejsce pracy — ale nie musi wykonywać kosztownych obliczeń w każdej klatce.

System projektowany pod wydajność i duże populacje. **Logika symulacji ekonomicznej oddzielona od wizualnych zachowań jednostek.**

## 7. System ekonomiczny i produkcja

Budynki produkują i przetwarzają surowce.

- Las → Drwal → Tartak → Deski → Stolarz → Meble
  - Las (po graniu autora od początku, 2027-01-02): drzew jest ok. trzy razy mniej, za to są półtora raza wyższe, a drwal ma z jednego dwa drewna. Dwa drzewa nigdy nie stoją
    obok siebie, więc wszędzie da się przejść. Tartak i smolarnia zostawiają w składach drewno na budowy gracza (domyślnie 20; do wyboru 0, 20, 40, 80).
- Pole zboża → Młyn → Mąka → Piekarnia → Chleb

Każdy budynek ma: koszt budowy, wymagane surowce, wymaganą liczbę pracowników, czas produkcji, produkowane towary, ewentualne wymagania technologiczne.

Produkcja zależy od dostępności pracowników, surowców i transportu.

## 8. Transport i logistyka

Osady współpracują przez system transportowy: drogi, szlaki handlowe, porty, magazyny, stacje przeładunkowe.

Sama produkcja nie wystarczy — trzeba zadbać o przewóz. W przyszłości: wozy, karawany, statki.

### Porty i statki — wizytówka gry

- **Budowa portów ma być rozbudowana**: port to kompleks złożony z modułów (nabrzeża, pomosty, miejsca cumowania, dźwigi, magazyny portowe, stocznia, latarnia morska, urząd portowy, dekoracje).
- **Porty mają wyglądać pięknie** — to miejsce, gdzie gracz chętnie przybliża kamerę: statki wpływające i cumujące, rozładunek skrzyń, mewy, światła nocą.
- **Statki również mają być dopracowane wizualnie**: szczegółowe modele voxelowe, animowane żagle i flagi, kołysanie na falach, różne klasy statków.

### Port — przyjęte pomysły (2026-12-22)

- Nabrzeża i pomosty budujemy **daleko w głąb wody**; stoją **na dnie** (widać je przez wodę), nie na wodzie, i są wysokie.
- Niskie na łodzie i małe statki, wysokie na średnie i duże okręty. Ulepszenia ze stolicy pozwalają budować **głębiej**.
- Pierwszy statek to **wydarzenie**: pojawia się na horyzoncie, dzwoni dzwon portowy, wolni mieszkańcy idą popatrzeć,
  statek zwija żagle, cumuje, schodzą osadnicy z tobołkami, załoga i mieszkańcy noszą skrzynie. Odpływa aż za horyzont.
- Kołysanie na prawdziwych falach (te same fale niosą wodę, statki i łódki), kilwater wyginający się za statkiem, piana przy dziobie i palach; mokre, porośnięte glonami drewno i kamień przy wodzie.
- Port sam obrasta życiem: beczki, skrzynie, liny, sieci, pachołki tam, gdzie coś się dzieje; mewy zrywają się przy cumowaniu.
- Latarnie nocą odbijają się w wodzie. Kamera „śledź statek”. Dźwięki (fale, mewy, skrzypienie) jako osobny krok.

## 9. Stary kontynent i progresja technologiczna

Gracz pozostaje ekonomicznie i technologicznie powiązany ze stolicą. Eksport towarów do starego kontynentu odblokowuje: nowe budynki, technologie, łańcuchy produkcyjne, narzędzia, możliwości transportowe, typy statków, budynki usługowe i dekoracyjne.

Stolica może wysyłać **zamówienia królewskie** — opcjonalne, bez presji, jako dodatkowa ścieżka progresji.

### Listy i Księga Przywilejów (plan przyjęty przez autora 2026-12-25)

**Listy: prośby z kontynentu**
- Statek przywozi list od kogoś konkretnego (król, ciotka osadnika, kapitan, kucharz). Żartobliwie, ale bez parodii.
- Gracz wybiera, co przyjmuje; najwyżej 3 listy naraz, **bez terminów i kar**.
- Nagrody: ludzie, złoto albo towary, także takie, których osada jeszcze nie robi.

**Księga Przywilejów: drzewko postępu**
- Król nadaje osadzie przywileje, każdy jako dokument z pieczęcią. Za przywilej wysyła się różne towary i złoto.
- Pięć zakładek: **Port i okręty** (głębsza woda, dźwigi, latarnia morska, plany statków), **Pola i zwierzęta** (większe pola, uprawy, stada),
  **Rzemiosło** (warsztaty, rozbudowy), **Osada** (domy miejskie, ratusz, wielkie budowle), **Ozdoby** (parki, fontanny, posągi).
- Większość ceny jest w towarach, żeby liczyła się cała osada, a nie jeden towar sprzedawany w kółko.
- Większe dostawy można wysyłać na raty, w kilku rejsach.

**Wspólne zasady**
- Liczy się dopiero to, co tragarze zaniosą na nabrzeże i statek naprawdę zabierze.
- **Nic, co gracz już ma, nie zostaje zamknięte**: obecne budynki są dostępne od startu, przywileje dają nowe i lepsze. Stare zapisy nic nie tracą.
- **Złoto** (zmienia dawną zasadę „bez monet”): zdobywane z listów i sprzedaży nadwyżek na kontynent. Wydawane na przywileje, sprowadzane towary
  i **rzeczy prestiżowe: wspaniałe okręty, wojsko** i podobne (pomysł autora). Osadnicy nie płacą nim za jedzenie ani mieszkanie.
  Bez złota da się spokojnie żyć i rozwijać osadę. Widać je w świecie jako skrzynię noszoną z portu.

**Kolejność:** ✅ 1. listy, ładowanie na statek i złoto (2026-12-25) → ✅ 2. Księga z zakładkami i pierwszymi przywilejami: większe pola, głębszy port, plan nowego statku (2026-12-25) → nowy statek do tego planu
→ 3. sprzedaż nadwyżek i kolejne przywileje → później rzeczy prestiżowe za złoto. Etapy osady (sekcja 4) mogą otwierać kolejne strony Księgi.
Prompty do Gemini: `assets/concepts/ui/letters.md`.

### Flota i dwie stocznie (zamówienie autora 2026-12-25; role i kolejność potwierdzone tego samego dnia)

- **Mała stocznia** (jest): kuter rybacki, a do tego dwa nowe małe statki, ok. 12 m: **koga** (wozi niewielkie ładunki na kontynent, pierwszy własny handel)
  i **karawelka pocztowa** (szybka; częstsze listy, później zwiad wzdłuż wybrzeża).
- **Duża stocznia** (jest, kamienna, 28 × 36 m, przy głębokiej wodzie): **brygi** (20 m), **galeony** (30 m) i kolejne wielkie okręty.
- Kolejność: **1. koga i sprzedaż nadwyżek (zrobione)** → **2. karawelka pocztowa (zrobione)** → **3. duża stocznia i brygi (zrobione)**, a zaraz po nich magazyn portowy i dźwig **(zrobione)** → **4. obce statki po prowiant i na handel (zrobione)** → **5. galeon jako finał, otwierany w Księdze Przywilejów (zrobione)** → **6. karczma portowa z trunkami (zrobione)**.
- Własne statki handlowe sprzedają nadwyżki za złoto. Gracz nadaje im nazwy; później kolory kadłuba i żagli.
- Prompty: `assets/concepts/ships/big_shipyard.md`.

### Port jak w metropolii (pomysł autora 2026-12-25, po galeonie)

Cel: port z dużym ruchem, w którym naraz dzieje się wiele różnych rzeczy.

- **Karczma portowa (jest od 2026-12-26):** przesiadują w niej marynarze ze statków, a wieczorem też osadnicy (z limitem osób, żeby cała osada się nie schodziła). Zużywa trunki, a bez nich podaje rybę i ser. Złotem płacą tylko marynarze z przyjezdnych statków; nasze załogi, załoga królewskiego statku i osadnicy dostają wszystko za darmo. W deszcz i zimą wszyscy siedzą w środku. Wieczorem skrzypek gra szanty, jedna para tańczy, a papuga kradnie chleb (to tylko ozdoba, nic nie ubywa).
- **Magazyn portowy (jest):** stoi na lądzie albo na nabrzeżu, dokerzy obsługują najpierw statki i wożą taczkami podwójnie, a na rampie widać towary na sprzedaż.
- **Dźwig portowy (jest):** stoi na skraju nabrzeża, dwie osoby w kołach. Przy statku pod dźwigiem każdy przynosi podwójnie, królewski statek rozładowuje się dwa razy szybciej. Przywilej „Mocniejsze dźwigi” robi z tego trzy razy. Dostępny od razu, nic nie jest zamknięte.

- **Obce statki po prowiant i na handel (są od 2026-12-26)** (pomysł autora 2026-12-25): kupcy pod obcymi banderami zawijają na dzień lub dwa,
  kupują prowiant (chleb, ryby, ser, warzywa, woda) za złoto i mają na pokładzie coś na wymianę.
  Zdanie Claude'a: dobry pomysł, bo żywność dostaje drugie zastosowanie, a w porcie rośnie ruch.
  Trzy zasady, żeby się nie znudziło ani nie bolało: statek bierze tylko to, na co gracz się zgodzi i co zostaje ponad zapas osady; każdy kupiec ma swój charakter
  (inna bandera, inne potrzeby, inny towar), a dobra okazja trafia się od czasu do czasu, nie co dzień; odmowa nic nie kosztuje, statek po prostu płynie dalej.
  Na wymianę dają rzeczy, których osada nie robi (przyprawy, szkło, sadzonki, ozdoby), a nie zwykłe drewno czy kamień.
  **Jest czterech kupców:** Kapitan Szafran z Wysp Korzennych („Wonny Wiatr”, przyprawy), Mistrzyni Brzdęka z Lśniącej Zatoki („Nie Dotykać”, szkło),
  Pani Konwalia z Zielonych Wysp („Pływający Ogródek”, sadzonki) i Kapitan Gruda z Mroźnych Fiordów („Zimny Nos”, płaci złotem). Przypływają co 4–7 dni i zostają do popołudnia następnego dnia.
  Do czego są ich towary: przyprawy sprawiają, że kolacja syci na dłużej; ze szkła rodziny robią kolorowe szyby (zimowe poranki bez kożucha są wtedy znośne); z sadzonki wyrasta w ogródku drzewko, z którego co jesień są jabłka.
  Każdy z nich można też sprzedać naszymi statkami i czasem ktoś prosi o niego w liście. **Ozdoby** odkładamy, aż będzie można swobodnie stawiać dekoracje, bo dziś nie miałyby gdzie stanąć.

Propozycje Claude'a:
- Kolejność (potwierdzona 2026-12-25): magazyn i dźwig **razem z brygami, przed galeonem**, bo duże ładownie noszone w rękach napełniałyby się wieki. Karczma z trunkami po galeonie, jako osobny krok.
- Trunki: cydr z jabłek i piwo ze zboża (krótkie łańcuchy), a zanim powstaną, karczma podaje rybę i ser. Złotem płacą tylko przyjezdni marynarze, osadnicy nigdy.
- Kolejność: **1. sad i chmielnik (zrobione)** → **2. wytwórnia trunków (zrobione)** → **3. karczma portowa (zrobione)** → **4. gospoda dla osadników (zrobione)**.
- **Gospoda dla osadników (jest od 2026-12-26, życzenie autora):** zwykła karczma w środku osady, osobna od portowej; goście z portu też mogą do niej zajrzeć. Pod lipą, z gankiem, kręgielnią i tańcami. Limit osób, jak na święcie, żeby osada się nie schodziła. Osadnicy nie płacą, złoto zostawiają tylko marynarze. Trunki dla dorosłych, dzieci piją sok. Na jeden wieczór każdy wybiera **jedną** karczmę, więc obie żyją, a większość osady siedzi w domach. Prompty: `assets/concepts/buildings/inn.md`.
- Sad i chmielnik (pomysł autora 2026-12-26), rysowane przeciąganiem jak pola. Propozycja: **sad** jabłoni rośnie kilka pór roku do pierwszych zbiorów, potem rodzi co jesień (do tego czasu jabłka noszą zbieracze z dzikich jabłoni);
  **chmielnik** to wysokie tyczki z pnączem, zbiory pod koniec lata. Jedna **wytwórnia trunków**: jabłka → cydr, zboże i chmiel → piwo. Trunki idą do karczmy, na Święto Plonów i na sprzedaż. Tylko dla dorosłych, na wesoło, bez kar za ich brak.
- Dokerzy: nowy zawód z własnym strojem. Noszą, toczą beczki po deskach i odbierają ładunek spod dźwigu.
- Ruch na wodzie: obce statki kupieckie wpadające na dzień lub dwa, łódź pilota wypływająca po duży okręt, szalupy między statkiem na kotwicy a pomostem.
- ✅ Targ rybny przy nabrzeżu (2026-12-27): stragany, wykładanie połowu, po jednej osobie z rodziny z koszykiem, kucharz z obcego statku płaci złotem, mewy kradną ryby. Tylko plus: świeża ryba syci mocniej, a bez targu wszyscy jedzą jak dotąd.
- ✅ Kapitanat z tablicą (2026-12-27): wieża z galerią, kapitan portu z lunetą, bandera gościa na maszcie i jedna tablica ze wszystkimi statkami. Tylko plus: trzy dni naprzód wiadomo, który kupiec płynie i co lubi; bez kapitanatu wszystkie dotychczasowe informacje są jak dawniej.
- Powroźnia i żaglownia (len, wełna). ✅ Latarnik zapalający światła o zmierzchu (2026-12-26).
- ✅ Wypoczęci (2026-12-26): kto był wieczorem w karczmie albo gospodzie, następnego dnia chodzi i pracuje odrobinę żwawiej. Tylko plus, bez kary dla reszty.
- Drobiazgi: ✅ szorowanie pokładu, naprawa sieci i żagli na nabrzeżu (2026-12-26), szanty wieczorem z karczmy, papuga karczmarza.

## 10. Aspekt militarny

Obecny, ale nie dominuje. Wojsko służy do: ochrony osad i szlaków handlowych, zabezpieczania ekspedycji, ochrony przed bandytami, eksploracji niebezpiecznych ruin, zabezpieczania nowych terenów.

Możliwe kontakty z lokalnymi frakcjami i konflikty terytorialne — rozwiązywalne także handlem i dyplomacją.

### Plan wojskowości (przyjęty przez autora 2026-12-30)

1. ✅ **Strażnica i strażnicy** (2026-12-30): granatowe płaszcze ze złotem, warta i jej zmiana, nocny patrol z latarnią, trening na kukłach; ktoś czasem przysypia. Wystarczy 2–4 osoby na osadę, zawsze z wyboru gracza.
   Bez straży nie ma żadnej kary; ze strażą są spokojniejsze noce i ładniejszy port.
2. ✅ **Czarny proch** (pomysł autora, 2026-12-30), odblokowywany w Księdze Przywilejów: węgiel drzewny od smolarza i **saletra** z obornika krów i świń, bez siarki, żeby łańcuch był krótki. Prochownia stoi z dala od domów i ognia;
   wypadki tylko śmieszne (prochmistrz w sadzy). Zastosowania: odstrzał w kamieniołomie (wszyscy kucają, więcej kamienia naraz), fajerwerki na święto plonów, działa.
3. ✅ **Działa** (2026-12-31) odlewane w hucie z dwunastu sztabek: bateria trzech dział na nabrzeżu salutuje statkowi króla, obcym kupcom i naszym dużym okrętom. Powitani goście dają o 1/10 więcej, a czasem odpowiadają salwą. Huta leje działa tylko wtedy, gdy ktoś na nie czeka (albo na zapas, gdy gracz tak chce); w krainach bez rudy sprzedaje je statek króla za złoto. Bez baterii nic się nie traci.
4. ✅ **Wojenny bryg i galeon** (2026-12-31): duża stocznia przebudowuje nasz zwykły okręt. Sam przypływa na pochylnię, szkutnicy wciągają go kabestanem, potem cztery etapy: furty, działa z dźwigu, malowanie. Bryg ma 8 dział, galeon 12 (jego górny rząd furt jest tylko namalowany, dla postrachu). Zabiera o 30% mniej towaru, a kupcy płacą mu o 10% więcej. Marynarze noszą proch na pokład. Odpowiada baterii salwą burtową, a gubernator za sterem ma przycisk „Ognia!”. Gdy patrzy wprost, działa odzywają się na wiwat z obu burt; gdy zerknie na burtę, celuje tylko ona: na wodzie widać kręgi, w które polecą prawdziwe kule (najdalej 90 m). W stronę brzegu, nabrzeży i statków kul nie ma nigdy, tylko wiwat. Działa można zdjąć, wracają do magazynu. Bitwy dopiero na wyprawach.
5. ✅ **Tarcze z beczek** (2026-12-31): gdy gubernator steruje okrętem wojennym, w zatoce pływają trzy rządki po trzy beczki z proporczykami. Kręgi celownika zielenieją, gdy kule sięgną beczki. Trening niczego nie wymaga i kosztuje tylko proch.
6. **Wyprawy na otwarte morze** (pomysł autora 2026-12-31, przed zamkiem): na zlecenie króla płyniemy za mapę walczyć z wrogimi okrętami. Zabieramy tyle naszych okrętów, ile chcemy; jednym steruje gubernator, resztą ich kapitanowie (AI), a gracz daje im proste rozkazy.
   - **Zlecenia króla** (autor, 2026-12-31) nie przychodzą w listach: zawsze czeka kilka do wyboru, o różnej trudności, bez terminu i bez kary za niewybranie. Bitwy lądowe będą później działać na tej samej zasadzie.
   - Wróg: **Bractwo Kruka** (przyjęte 2026-12-31), pechowi korsarze z zielonymi żaglami i krukiem ze złotą łyżką na fladze. Rozkazy dla naszych kapitanów: „za mną”, „atakuj”, „trzymaj się z tyłu”.
   - **Fale** na otwartym morzu są zdecydowanie większe niż przy brzegu; w zatoce zostają takie jak dziś.
   - **Kule naprawdę wybijają klocki** z burt, relingów i żagli, a te odlatują z impetem. Okręt nie traci kształtu: jest granica ubytków, a stępka, zarys kadłuba i maszty zostają (najwyżej odłamie się czubek).
   - Okręt nigdy nie przepada: po powrocie szkutnicy łatają go w porcie, a wybite klocki wracają na miejsce. Pokonany wróg spuszcza flagę i odpływa w szalupach.
   - **Przegrana** to nie porażka: król pisze z podziękowaniem, że osłabiliśmy wroga albo odciągnęliśmy jego uwagę i dzięki temu sam się z nim uporał. Nic nie tracimy; złoto i zdobyczne flagi są tylko za wygraną.
   - ✅ **Krok 1** (2026-12-31): z zatoki przycisk „Na morze!” (okręt z działami i prochem, bez sztormu) zabiera nas na otwarte morze przeciw jednemu brygowi Bractwa. Wielkie fale, wybijane klocki, dziury w burtach i żaglach, odłamany czubek masztu, dym, koszula kucharza zamiast flagi i szalupa z korsarzami. Osada stoi wtedy w miejscu. Wyprawa kosztuje beczułkę prochu, burty są na razie całe zaraz po powrocie, a nagrody jeszcze nie ma.
   - ✅ **Krok 2** (2026-12-31): na nabrzeżu stoi tablica z trzema zleceniami króla (łatwe, średnie, trudne z dwoma okrętami Bractwa). Bez terminów i kar, po wykonaniu lub przegranej wisi nowe, po odwrocie zostaje to samo. Za zwycięstwo złoto (10, 20, 36) w ładowni i zdobyczna flaga nad tablicą, po przegranej list z podziękowaniem. Dziury, żagle i maszt wracają z nami do portu, a dwóch marynarzy łata je przy pomoście, na desce zwieszonej z burty; jasne klepki widać jeszcze jakiś czas. Bez desek w magazynie też załatają. Okręt można zabrać w każdej chwili, także z dziurami. Własne dźwięki trafień.
   - ✅ **Krok 3** (2026-12-31): cała flota. Przy tablicy, za sterem, wybieramy, które uzbrojone okręty z prochem płyną z nami (najwyżej cztery oprócz okrętu gubernatora). Prowadzą je kapitanowie, a gubernator wydaje wszystkim naraz jeden z trzech rozkazów: „Za mną!”, „Atakuj!”, „Z tyłu!”. Im większa flota, tym więcej Kruków przypływa (do sześciu) i tym więcej złota daje król. Nikt nie strzela przez swoich. Gdy okręt gubernatora ma dość, szalupa wiezie go na inny i bitwa trwa; przegrana dopiero wtedy, gdy dość mają wszyscy. Do domu wracają wszystkie okręty, każdy ze swoimi dziurami, a załogi łatają je po kolei. Kto pływa jednym okrętem, ma zlecenia takie jak dotąd.
   - Kolejność: najpierw jeden wróg, okręt gubernatora i jeden kapitan AI, potem całe floty. Prompty: `assets/concepts/military/sea_battles.md`. Zasady z sekcji 17.
   - **Więcej okrętów** (życzenie autora 2026-12-31, przed zamkiem): plac zabaw dla okręciarzy. Pewne: **szkuner** (mała stocznia, szybki, mało ładunku, tani okręt na początek), **fregata** (szybka łowczyni), **okręt liniowy** (dwa pokłady dział, największy, długie nabrzeże) i **warsztat okręciarza** (malowanie, żagle, figury dziobowe, latarnie; tylko ozdoba, bez premii). Przyjęte (2026-12-31): **kanonierka** (jedno wielkie działo i odrzut), **korweta** (najzwrotniejsza w bitwie), **fluita** (gruba, powolna, wozi dużo i tanio), **jacht gubernatora** (zabawka na zatokę), **karaka** (stary pływający zamek, powolny i pancerny), **zdobyczny okręt Kruka** (nie do zamówienia, nagroda za trudne zlecenie). Kolejność: warsztat okręciarza → szkuner i kanonierka → fregata i korweta → fluita i jacht → karaka i zdobyczny Kruk → okręt liniowy → zamek. Miary: mała stocznia mieści kadłub do 12 m, duża (36 m razem z halą) do ok. 36 m, z dziobem nad wodą. Każdy statek ma pływać i służyć inaczej; liczba statków zależy tylko od miejsca przy pomostach. Prompty: `assets/concepts/ships/new_ships.md`.
   - ✅ **Warsztat okręciarza** (2026-12-31): każdy nasz statek, od kutra po galeon, stoi w panelu na podstawce i obraca się pod palcem. Do wyboru 8 malowań kadłuba, 8 żagli, 10 galionów (mewa obowiązkowo), 6 latarni, 6 proporców i 4 rzeźby na rufę; najpierw przymiarka, potem zamówienie. Płacimy raz, złotem i towarami, powrót do wyglądu ze stoczni jest darmowy. Marynarze przynoszą farby, malują kadłub od środka ku końcom i wieszają resztę po kolei, malarz galionu na huśtawce przy dziobie. Strój widać w porcie, w zatoce i w bitwie. Tylko ozdoba, bez premii; błękitne płótno i bursztynowe słońce zostają ze swoimi. Złota Łyżka to zdobycz za pierwszą wygraną bitwę.
   - ✅ **Szkuner i kanonierka** (2026-12-31), oba z małej stoczni. **Szkuner**: dwa pochylone maszty, najszybszy handlowiec (1,45 zwykłej prędkości), zabiera 36 towarów i kosztuje mniej niż kuter; mała stocznia wciąga go z powrotem na linach i zakłada mu cztery działa. **Kanonierka**: jedno wielkie działo na dziobie (żelazo z trzech armat w ostatnim etapie budowy), wiosła, nie wozi towarów. Celuje się dziobem, a po strzale działo jedzie po saniach, dziób idzie w górę, łódź odjeżdża do tyłu i klapie o wodę. Wielka kula trafia kilka beczek naraz i robi w burcie dziurę jak drzwi, za to ładuje się długo.
   - ✅ **Fregata i korweta** (2026-12-31), obie z dużej stoczni i bez przywileju. **Fregata**: 28 m, długa i niska, trzy maszty i jedenaście żagli, po dziewięć furt na burcie (osiem prawdziwych dział, jedna furta malowana), złoty chart na dziobie; szybsza od brygu i galeonu, zabiera 150 towarów, z jej masztu widać najdalej. **Korweta**: 22 m, najniższa, jasne klepki i jeden niebieski pas, złota jaskółka na dziobie; cztery działa na burcie, 90 towarów i najszybszy zwrot ze wszystkich, przy sterze w zatoce tak samo jak w bitwie. W pojedynku kapitanów: szkuner < korweta < bryg < fregata < galeon.
   - ✅ **Fluita i jacht gubernatora** (2027-01-01). **Fluita** z dużej stoczni, bez przywileju: 24 m, z przodu wygląda jak gruszka (7 m przy wodzie, 4,4 m na pokładzie), ser na żaglu, złoty śledź na dziobie, kajuta z firankami, kwiatami i dymiącym kominem. Najwolniejsza, ale za małe pieniądze wozi 340 towarów; w wersji wojennej sześć furt na burcie (cztery prawdziwe działa, dwie malowane). Dźwig na jej pokładzie jest na razie ozdobą. **Jacht** z małej stoczni, za trochę złota: 9 m, najszybszy i zwrotny, bez towarów i dział. Gubernator steruje z fotela, załoga wyławia skrzynie bosakiem z większej odległości i kładzie je na pokładzie, a gdy jacht stoi, można łowić ryby z burty. W porcie rozwija się markiza.
   - ✅ **Karaka i zdobyczny Kruk** (2027-01-01). **Karaka** z dużej stoczni, bez przywileju: 26 m, zamek na dziobie wychylony nad wodę i wyższy na rufie z białym domkiem kapitana, blanki, niebieskie tarcze ze słońcem, olbrzymi żagiel i złoty niedźwiedź śpiący na dziobie. Zabiera 380 towarów, znosi najwięcej trafień, skręca najgorzej i jako jedyna wypływa w sztormie. Działka na zamkach są ozdobą. **Zdobyczny Kruk**: nie da się go zamówić; przypływa do portu po pierwszym wygranym trudnym zleceniu (także w dawnych osadach, które już takie wygrały), gdy jest miejsce przy nabrzeżu, a część mieszkańców przychodzi mu pomachać. Zachowuje imię pokonanego okrętu i działa, nosi naszą flagę i niebieski pas, który nie doszedł do rufy, bo skończyła się farba. Inne Kruki biorą go za swojego i nie strzelają, dopóki sam nie wypali. Jest tylko jeden.
   - ✅ **Okręt liniowy („Liniowiec")** (2027-01-01). Z dużej stoczni, bez przywileju, najdroższy: 36 m, dwa rzędy furt (16 dział na burcie, po 4 furty w rzędzie malowane), dwie galerie z balkonami i trzy latarnie na rufie, okręt w koronie na głównym żaglu, na dziobie koronowany lew z chochlą. Salwa dwa razy liczniejsza niż u fregaty, górny rząd niesie trochę dalej. **Flagowiec:** dopóki walczy, reszta naszej floty ładuje o 1/5 szybciej. Więcej trafień wytrzymuje nadal karaka. W pokoju wozi 300 sztuk i targuje się jak admirał; potrzebuje ok. 39 m wysokiego nabrzeża. Plan „Więcej okrętów" jest ukończony; następny jest zamek.
   - **Bitwy morskie jak widowisko** (życzenie autora 2027-01-01, przed zamkiem), po kolei:
     1. ✅ **Ciężar, kamera i muzyka** (2027-01-01): okręt kładzie się po własnej salwie, od trafień, w ostrym skręcie i na dziurawą burtę; dziób rozbija fale w pianę; kamera czuje salwy i trafienia, horyzont się przechyla, przy pełnych żaglach widok się poszerza; gdy pęka maszt albo poddaje się ostatni Kruk, czas na moment zwalnia. Muzyka idzie za walką: „Kruki na horyzoncie" → po pierwszym wystrzale „Wielka salwa" i „Skrzypki i proch" na zmianę → fanfara albo melodia na pocieszenie.
     2. ✅ **Manewry** (2027-01-01): „Zryw" (5 s na wszystkich żaglach, potem załoga odpoczywa), „Kotwica" (okręt obraca się na linie prawie w miejscu, tam gdzie skręcony jest ster, albo w stronę Kruka; drugie stuknięcie puszcza linę), taran dziobem (im szybciej i im większy okręt, tym mocniej; sobie robi się mniej szkody i nigdy nie przegrywa się własnym taranem), salwa w rufę boli 2,5 raza bardziej (w nas 1,5 raza). Kapitanowie, nasi i Kruki, na razie sami nie taranują i nie rzucają kotwicy; w spokojnej zatoce tych guzików nie ma.
     3. ✅ **Żywa bitwa** (2027-01-01): załoga stoi przy burcie od strony wroga, zatyka uszy przy salwie, biega po proch i kule do stosu na środku pokładu i podaje je działonom. Trafienie czasem zaprósza mały pożar: marynarze lecą z wiadrami i zawsze go gaszą, a ogień nigdy nie kończy bitwy. Kruki trzymają proch obok świeczki: porządnie ostrzelany okręt może zasyczeć i zrobić BUM (raz w bitwie, zostają dziury w obu burtach), a część załogi ląduje w wodzie cała, mokra i obrażona. Z bliska kapitanowie przekrzykują się w dymkach. Bieganie z prochem jest ozdobą, nie przyspiesza ładowania; na kanonierce nikt nie biega, bo wszyscy wiosłują. Do tego „Bitwa" w teście wydajności.
     4. ✅ **Sceneria i finał** (2027-01-01): każde zlecenie ma swoją pogodę: pogodnie, zachód słońca, mgła (nikt nie strzela dalej niż widzi, 62 m) albo burza (wysokie fale, deszcz, łagodne błyskawice i grzmot, wszyscy gorzej celują); skały, za którymi można się schować, bo zatrzymują i kule, i okręty. **Abordaż**: burta w burtę z Krukiem i przy podobnej prędkości pojawia się „Abordaż!": lecą haki, gubernator i troje ochotników przelatują na linach, a na pokładzie jest pojedynek na chochle z kapitanem w garnku na głowie. Każdy cios widać wcześniej (lewa, góra, prawa), zasłona we właściwą stronę odsłania kapitana na „Pac!". Im bardziej postrzelany Kruk, tym mniej guzów mu trzeba. Wygrana = okręt poddany i 6 złota z kajuty (przy wygranym zleceniu), przegrana = trzy guzy i powrót na linie, bez żadnej szkody; liny można puścić w każdej chwili. Kanonierka nie bierze udziału (za mały pokład). Odważniejsze Kruki raz w bitwie próbują nas staranować: nam robi się mała dziura, im łamie się maszt.
   - ✅ **Bitwa próbna** (życzenie autora 2026-12-31): deska w menu głównym. Wybieramy do pięciu swoich okrętów i do sześciu Kruków dowolnego rodzaju (albo puste morze), do tego jak groźne są Kruki, i od razu jesteśmy na otwartym morzu. Po bitwie „Jeszcze raz!” albo do menu. Niczego nie zapisuje i niczego nie zmienia w osadach. Każdy nowy okręt trafia tu sam.
7. **Zamek** (plan przyjęty przez autora 2027-01-01), odblokowywany w Księdze Przywilejów, na początek z jasnego szarego kamienia (piaskowiec i cegła później). Mury i wieże za kamień i drewno, złoto raz i tylko za rzeczy na pokaz. Po kolei:
   1. ✅ **Mury** (2027-01-01) rysowane palcem na lądzie i w wodzie (forty nad wodą, pochyła podstawa do dna), dwie wysokości (ok. 4 i 7 m), blanki wysunięte do przodu na wspornikach. Mury obok siebie zlewają się w platformę z blankami tylko na zewnątrz; schody tam, gdzie chce gracz. Drewniana palisada jako tani początek, dostępna od startu bez przywileju, do przebudowy na kamień. Zrobione także: przejście tam, gdzie mur przecina drogę (wrota i krata w kroku 3), ostrzeżenie przy zamknięciu domów murem. Na razie po murach chodzi tylko gubernator; załoga przyjdzie z krokiem 6.
   2. ✅ **Wieże** (2027-01-01) w kilku kształtach (okrągła, kwadratowa, ośmiokątna, półokrągła, niski szeroki bastion) i 2–3 wysokościach; góra do wyboru: blanki, stożkowy dach, drewniany ganek. Zrobione także: izba na poziomie murów z przejściem na wylot, drzwi na ziemi, wejście gubernatora na szczyt, wieże samotne i w wodzie, mewy na blankach. Później: smukła wieżyczka obserwacyjna ze schodami dookoła (z obrazka).
   3. ✅ **Wieże bramne** z broną i wrotami, most zwodzony do wyboru (tak/nie); brama wodna z kratą albo łańcuchem dla okrętów; furtka w murze. W czasie pokoju bramy są otwarte; gra ostrzega, gdy mur odetnie drogę, i na drodze sama proponuje bramę.
   4. ✅ **Fosy, pale i kaczki** (2027-01-01): linia 5 albo 8 m szeroka lub cały staw, kopane łopatami przez ludzi bez pracy, warstwa po warstwie. Połączona z wodą napełnia się sama, kratka po kratce; inna zostaje sucha i można wbić w niej pale (da się je wbić też na łące, jeden nosi czyjąś skarpetę). Droga nad fosą od razu dostaje most, brama bez zwodzonego kładkę. Wszystko można zasypać i wraca łąka. Nie wymaga przywileju, więc kaczki mogą mieć staw od pierwszego dnia. Ograniczenie: poziom wody jest w grze jeden, więc na wysokim terenie fosa jest zawsze sucha. W mokrych rosną trzciny i lilie, stoją łódki, a kaczki przylatują, nurkują, trzepoczą skrzydłami i wiosną prowadzą kaczątka w rządku (kaczki, łódki i rośliny są ozdobą).
   5. ✅ **Działa i machiny** (2027-01-01): działo, balista, mangonela i trebusz stawiane i obracane ręcznie na murach, wieżach, bastionach i platformach (trebusz potrzebuje placu 6 × 6 m albo bastionu). Składają je i obsługują ludzie bez pracy: wchodzą po drabinie albo przez drzwi wieży i klapę. Co jakiś czas sami ćwiczą do tratwy ze słomianymi Krukami i beczek na wodzie, a na lądzie do wyciętego z desek okrętu; z każdym ćwiczeniem trafiają częściej. Prochu na co dzień nie zużyją do końca (trochę zostaje dla okrętów), a bez niego krzyczą „BUM". Gubernator może na spacerze sam stanąć przy machinie i strzelać. Cele wypływają tylko na ćwiczenia. Machiny na razie nikogo nie bronią, bo nikt nie napada. Opcjonalne najazdy jako „zły sen" później.
   6. 🔨 **Donżon, dziedziniec i garnizon:** koszary, studnia, kuchnia, kaplica, pochodnie, warta, mewy na blankach. Życzenie autora: bez sztywnego limitu żołnierzy i bez przypisywania ich do budynków; żołnierze naprawdę żyją w zamku (doglądają sprzętu, patrolują, trzymają straż, chodzą do kuchni po posiłek, trenują przy kukłach, ostrzą broń i wiele innych zajęć). Zajęcia wystawiają mury, wieże, działa i kuchnia, a żołnierze wybierają je według pory dnia, głodu i zmęczenia; gracz może wskazać miejsca warty, ale nie musi.
      - **Nabór** (przyjęty przez autora 2027-01-01): „Ogłoś nabór" i liczba chętnych; sierżant bębni na placu, ochotnicy podchodzą sami. Żołnierz to zwykły osadnik z imieniem, domem i rodziną, w każdej chwili wraca do dawnego zawodu. Gra tylko ostrzega, że zabraknie rąk do pracy.
      - **Jedyny hamulec to ekwipunek**, naprawdę zrobiony i przyniesiony: przeszywanica z wełny lub skóry, hełm i broń z kuźni. Kto czeka, ćwiczy drewnianym mieczem i z wiadrem na głowie. Łóżka w koszarach są dla chętnych i niczego nie ograniczają.
      - Żołnierze są nasi; czasem za złoto przypływa **weteran od króla**, który szybciej uczy innych.
      - **Ćwiczenie czyni mistrza:** rekrut → żołnierz → specjalista (łucznik, kanonier, obsługa machin) → sierżant, widać to po stroju. Mała załoga pilnuje najważniejszych miejsc, bez żadnej kary.
      - **Strażnica** zostaje posterunkiem miejskim, strażnicy mogą zmieniać się z załogą zamku.
      - ✅ **Pierwsza paczka** (2027-01-01): donżon (sala z mapą, pokój króla z widokiem na morze, taras), plac ćwiczeń, studnia, długi stół z kotłem, ognisko (dla wszystkich, bez przywileju). Nabór w panelu donżonu, ochotnicy przychodzą sami, sierżantem zostaje najbardziej doświadczony żołnierz. Osiemnaście zajęć: warta na murach i wieżach, obchód, straż przy bramie, taras, kukły, łuk, szermierka, pompki z mewą, ostrzenie, polerowanie, studnia, zupa, karty, ognisko, drzemka na ławce, narada nad mapą, bęben. Żołnierze obsługują też machiny. Śpią w swoich domach, zupa nie zużywa jeszcze zapasów, a załoga nikogo nie odpiera, bo nikt nie napada. Zbroję szyje krawiec, hełm i włócznię kuje kuźnia; można je też sprzedać, a broń kupić od statku króla.
      - ✅ **Druga paczka** (2027-01-01): koszary (osiem prycz dla tych, którzy nie mają domu, mieszkają sami albo wracają z nocnej warty; pastowanie butów, pranie na sznurze; prycze niczego nie ograniczają), kuchnia (kucharz robi z czterech porcji ryb, grochu, kapusty albo grzybów sześć misek gęstej zupy; żołnierz po niej ćwiczy o połowę szybciej, resztę zjadają sąsiedzi i nie jedzą już wieczorem w domu) i kaplica (dla każdej osady, bez przywileju: dzwon w południe, o 18:00 i gdy statek wraca z daleka, świeczka za każdy nasz statek w drodze, wieczór w ławce daje wypoczęty następny dzień). W kaplicy świeci słońce z naszego herbu, bez symboli prawdziwych religii.
      - ✅ **Trzecia paczka** (2027-01-02): **pochodnie** co kilka metrów na murach i po obu stronach bram. Stoją same, nic nie kosztują i palą się w każdym zamku, także bez załogi; gdy jest załoga, po zmroku ktoś obchodzi mury z długą żerdzią i zapala je po kolei, a czego nie zdąży, zapala się samo. **Zmiana warty** codziennie o 17:30 przed donżonem (od trzech żołnierzy): do trzech par, sierżant z rozkazami, bęben, latarnia z ręki do ręki, sąsiedzi z dziećmi na widowni i mewa w szeregu.
      - ✅ **Czwarta paczka** (2027-01-03): **łucznicy i kanonierzy** wyrastają z ćwiczeń, nikt ich nie wyznacza i nic nie kosztują. Każdy ma swoją skłonność, a zamek pilnuje, żeby było po trochu wszystkich. Łucznik (niebieski kaptur, kołczan) stoi na warcie z łukiem, robi strzały i nie chybia; na razie to ozdoba, bo nikt nie napada. Kanonier (skórzany fartuch, niebieska chusta) codziennie czyści i smaruje działo albo machinę i idzie pierwszy na ćwiczenia: z nim w załodze celność rośnie o 15 punktów, a wyczyszczona tego dnia machina trafia częściej o 10. **Weteran od króla** (raz, 20 złota i przeszywanica, potrzebny donżon i pomost dla statku króla) przypływa z kufrem, śpi w królewskim łóżku, je z załogą i uczy na placu: kto ćwiczy pod jego okiem, uczy się dwa razy szybciej. Nie zajmuje domu, nie jest żołnierzem ani wolną ręką do pracy i zostaje na zawsze.
      - ✅ **Miejsca warty** (2027-01-03): gracz wskazuje palcem, gdzie ktoś ma stać: na murze, na wieży, przy bramie, na nabrzeżu albo w środku osady (do 40 miejsc, za darmo, do 160 m od donżonu). Obraca strzałkę, wybiera porę (dzień i noc, w dzień, w nocy) i w każdej chwili może miejsce zabrać. Nikogo nie przypisujemy: kto ma służbę, idzie tam, gdzie najdłużej nikogo nie było, najwyżej 6 na 10 ludzi na służbie naraz, reszta żyje po swojemu. Przy każdym miejscu stoi słupek z naszym proporczykiem i latarenką, która świeci po zmroku; gdy przychodzi następny, obaj sobie salutują. Gdy mur zniknie, miejsce czeka na nowy. Drobny pożytek: wartownik w pobliżu pasieki płoszy misia. Nad ranem (2–6) śpi cały zamek.
      - ✅ **Szopa zbrojowni** (2027-01-04): dach z desek na słupach, mur tylko z tyłu i z boku, w kącie palenisko. Pięć zajęć dla wolnych: ostrzenie miecza na toczydle, klepanie hełmu na kowadle, polerowanie hełmu i oglądanie się w nim, struganie drzewca, wycieranie i liczenie kul (bo mewa bierze je za jajka). W stojakach stoi tyle włóczni i hełmów, ile jest naprawdę: zapas i broń tych, którzy mają wolne. Kto zadbał o sprzęt, do końca następnego dnia ćwiczy o ćwierć szybciej, a zamek trzyma w zapasie po 4 sztuki broni i przeszywanic zamiast 2. Bez szopy nic się nie pogarsza.
      - ✅ **Pranie i musztra** (2027-01-02): między dwiema basztami z otwartym szczytem (od ok. 5 do 24 m od siebie, nic wyższego po drodze, najwyżej trzy sznury) załoga sama rozciąga **sznur na bloczkach**. Rano ktoś wnosi kosz, przypina sztukę po sztuce i przesuwa sznur, po południu wszystko wraca do kosza, a gdy zacznie padać, ktoś biegnie ratować pranie. Gacie króla mają korony, skarpety nigdy nie są do pary, zimą wszystko jest sztywne, a na sznurze siada mewa. **Musztra** codziennie o 14:30 przed donżonem, gdy nie pada i są co najmniej trzy osoby bez nocnej warty (wskazane miejsca warty i zupa mają pierwszeństwo): zwroty, marsz i salut; jedna, zawsze ta sama osoba skręca w złą stronę i goni resztę, a gdy ma nocną wartę, myli się za nią mewa. Dzieci obok naśladują rozkazy. Musztra liczy się jako ćwiczenia, pranie jest tylko ozdobą.
      - **Następnie:** więcej zajęć (pranie na sznurze między basztami, zbroje ze skóry, musztra).
      - Zajęcia dodajemy partiami, każde z własną animacją: służba (warta, patrol, zmiana warty, brama i krata, nocny obchód), sprzęt (ostrzenie, polerowanie, działa, smarowanie machin, kule i proch), trening (kukły, łuki, sparing, musztra, obsługa machin), codzienność (kolejka po zupę, wspólny stół, pranie, drzemka, karty, ognisko) i małe scenki.
   Zamek trafia od razu do testu wydajności. Prompty: `assets/concepts/military/castle.md`.
8. **Bitwy na lądzie** na wyprawach, według zasad z sekcji 17; osada zostaje bezpieczna.

Zasady: nic, co gracz ma, nie zostaje zamknięte; wojsko nie dominuje i nie kosztuje utrzymania w złocie. Latarnia morska z łodzią pilotową czeka na swoją kolej. Prompty: `assets/concepts/military/military.md`.

## 11. System czasu

Czas rzeczywisty z możliwością: pauzy, normalnego tempa, kilku poziomów przyspieszenia.

Czas wpływa na: produkcję, potrzeby mieszkańców, rutyny dnia, wzrost dzieci, przyrost naturalny, transport, pory roku, cykl dnia i nocy.

System czasu jest centralnym elementem architektury. **Logika symulacji nie zależy od liczby klatek na sekundę.**

## 12. Architektura i technologia

Godot 4.7.2 + GDScript, z pomocą Claude Code. Projekt modularny, czytelny, łatwy do rozbudowy.

Oddzielenie:

- danych od logiki,
- symulacji od prezentacji,
- populacji od budynków,
- produkcji od transportu,
- generowania świata od zarządzania osadami.

Preferowane: Godot Resources dla definicji (budynki, surowce, technologie…), modularne systemy, sygnały tam, gdzie uzasadnione, centralny czas, zapis/odczyt stanu, unikanie zbędnych zależności. Wydajność ważna (setki–tysiące mieszkańców): aktualizacje w odstępach czasu, optymalizacja jednostek poza kamerą.

### Grafika koncepcyjna

Koncepty i referencje do modeli 3D autor generuje w **Gemini (Nano Banana 3)**, żeby osiągnąć jak najlepsze i spójne wyniki. Proces: [ART_PIPELINE.md](ART_PIPELINE.md).

## 13. Platformy

PC i mobile. UI i sterowanie projektowane z myślą o przyszłym dotyku, ale bez poświęcania architektury mobile'owi na starcie.

## 14. Filozofia projektowa

- Swoboda rozwijania świata we własnym tempie.
- Osady żywe.
- Naturalny rozwój populacji.
- Specjalizacje osad.
- Gospodarka oparta na współpracy osad.
- Eksploracja przynosi ciekawe odkrycia.
- Progresja daje długoterminowe cele.
- Militaria nie dominują nad cozy charakterem.
- Gra nagradza planowanie.
- Architektura pozwala stopniowo dodawać mechaniki.

## 15. Pierwszy prototyp

Rozwój iteracyjny, zaczynając od małego działającego prototypu:

- mała mapa (hexy lub kwadraty),
- kilka rodzajów terenu,
- stawianie budynków,
- podstawowe surowce,
- 1–2 łańcuchy produkcyjne,
- pierwsi widoczni mieszkańcy,
- prosty system domów i rodzin,
- podstawowy system czasu z pauzą i przyspieszaniem.

Kolejne systemy dodajemy dopiero po sprawdzeniu tych mechanik.

## 16. Co sprawia, że chce się grać (pomysły zaakceptowane 2026-12-21)

Gracze cozy gier lubią **wyrażać siebie** (dekorować, nazywać, projektować), **posiadać i kolekcjonować** rzeczy,
na które się zapracowali, **widzieć postęp** w świecie (nie w tabelkach) i **opiekować się** ludźmi z historią.
Te pomysły celują w każdą z tych potrzeb. Żaden nie jest obowiązkowy do grania — to nagrody i zabawki, nie kary.

**Ludzie i ich historie**
- **Imiona, rodziny, drzewa genealogiczne** — każdy mieszkaniec ma imię, rodziców, małżonka, dzieci.
- **Kronika osady** — sama zapisuje śluby, narodziny, przybycia statków, ukończone budowle; na koniec roku podsumowanie.
- **Pomniki zasłużonych** — z kroniki: posąg pierwszego osadnika, najstarszej mieszkanki, kapitana pierwszego statku.

**Osada, która żyje i rośnie sama**
- **Wydeptane ścieżki** — ludzie wycierają trawę tam, gdzie chodzą; z ścieżek jednym ruchem robi się drogę.
- **Domy rosną z rodziną** — zadowolona rodzina dodaje kwiaty w oknach, płotek, ogródek, ławkę, przybudówkę.
  Zrobione 2026-12-24: doniczki, ławka, beczka, zabawka i pranie na sznurze (przybywa ich z czasem mieszkania). Zostały płotek, ogródek i przybudówka.
- ✅ **Święto plonów** (przyjęte 2026-12-22, zrobione 2026-12-23): po żniwach ognisko, stoły i tańce na placu; razem z sezonowym zbożem.
- **Zima z mechaniką** — drewno na opał, zamarznięta rzeka (statki stoją), roztopy, dożynki i święta sezonowe;
  ozdoby sezonowe (zimowe światełka, wieńce dożynkowe).

**Dekorowanie (opcjonalne, im więcej szczegółów, tym lepiej)**
- Swobodnie stawiane drobiazgi: płoty, murki, latarnie, ławki, studnie, beczki, skrzynie, wozy, kwietniki, drzewa
  i krzewy, rabaty, fontanny, posągi, flagi, mostki. Parki i ogrody. Drobna siatka (gęstsza niż 1 m) i obrót.
- Dekoracje lekko podnoszą zadowolenie okolicy, ale nigdy nie są warunkiem rozwoju.

**Las tam, gdzie chce go gracz** (pomysł autora 2026-12-30)
- ✅ W grupie „Drogi, las i park”: „Wytnij las”, „Posadź las” i „Park”. Obrysowuje się miejsce palcem albo dotyka jednego drzewa; to samo jeszcze raz odwołuje zlecenie.
  Pracują ludzie bez zawodu (najwyżej połowa z nich) i tragarze bez zajęcia, a drwale najpierw biorą zaznaczone drzewa w swoim zasięgu. Drewno liczy się dopiero w magazynie.
  Wycięte tak miejsce już nie zarasta; posadzone drzewka rosną 5 dni. Sadzenie nic nie kosztuje, do wyboru las mieszany, liściasty albo iglasty.
- ✅ Park (2026-12-30): zaznaczonych drzew drwale nie ruszają, a gracz nadal może je wyciąć sam. Pod drzewami rosną kwiaty, na każde 5 drzew staje ławka (najwyżej 8).
  W wolnej chwili zagląda tam najwyżej 8 osób naraz; dorośli po takim odpoczynku są wypoczęci do południa następnego dnia. Niczego nie wymaga i nic nie kosztuje.

**Prestiż — drogie, wymarzone rzeczy**
- **Okręty jako inwestycja** — statki same w sobie drogie, a duże (np. trójmasztowiec) to bardzo kosztowny cel.
  Kilka wielkich okrętów zacumowanych w porcie ma dawać ogromną satysfakcję. Nazywanie statków, kolor żagli,
  galion (figura dziobowa), flaga osady na maszcie.
- **Zamki budowane modułowo** — rysujemy mury, wyznaczamy wieże i bramy, stawiamy budynki zamkowe (donżon, kaplica,
  koszary, stajnie), zatrudniamy garnizon. Wizytówka jak port, łączy się z aspektem militarnym (sekcja 10).
- **Rezydencja gubernatora zamiast pałacu** — w epoce kolonialnej lepiej pasuje rezydencja/pałac gubernatorski,
  rozbudowywany razem z etapami osady (dworek → rezydencja → pałac z ogrodami).
- **Wielkie budowle** — katedra, latarnia morska, ratusz z wieżą zegarową: budowane długo, widać każdy etap.
- **Gabinet osobliwości** — kolekcja rzadkich rzeczy z wypraw i handlu (egzotyczne rośliny, mapy, instrumenty);
  pełna kolekcja to cel na długo.
- **Prestiż osady** — liczony z tych rzeczy; przyciąga osadników i statki, odblokowuje wyższe etapy i rzadkie zamówienia.

**Świat i przygoda**
- **Mapa kontynentu jak pergamin kartografa** — zwiadowcy i statki dorysowują ziemie; nazwy nadaje gracz.
  Plan „duża mapa i kontynent” (przyjęty 2026-12-27; prompty: `assets/concepts/map/continent_map.md`):
  1. ✅ technika: region 512 m, daleki teren prościej, szybsze drogi, ekran wczytywania (✅ 1024 m od 2026-12-29, sprawdzone na telefonie: płynnie do 180 osób);
  2. ✅ ciekawsza kraina: kilka zatok, wyspy, jeziora, ośnieżone góry i lasy jako wycinek kontynentu; obóz bliżej morza; pięć rodzajów krain do wyboru; jedna duża skała w zwykłej krainie, dużo w kamienistej;
  3. mapa kontynentu: ✅ w nowej grze wybiera się miejsce na osadę (stół kapitana, pinezki, mewa i herbatnik); ✅ w grze oddalanie zamienia osadę w rysunek na pergaminie, a dalej jest mgła (odkrywanie jej to krok 4);
  4. ✅ zwiadowcy i statki (każdy nasz oprócz kutra) dorysowują ziemie, znajdują osobliwości i miejsca na osady, gracz je nazywa;
  5. druga osada: ✅ statek (każdy oprócz kutra) wiezie rodziny i zapasy na odkryte miejsce, obie osady żyją równocześnie, na mapie przechodzi się z jednej do drugiej; ✅ stałe rejsy między osadami z towarami i rodzinami.
  6. ✅ krainy z charakterem: każda ma swoje dary (więcej kamienia, ryb, drewna albo plonów), nigdy mniej niż zwykle.
  7. **skarby krain i żyzności** (przyjęte 2026-12-29; prompty: `assets/concepts/buildings/treasures.md`). Po jednym, zawsze w całości; każdy towar ma co najmniej dwa zastosowania, a do krainy przywiązane są tylko **nowe** budynki.
     *Skarb* zależy od rodzaju krainy: ✅ puszcza: miód (miód pitny, pierniki; później świece z wosku); ✅ wyspy: sól (solone ryby, kiszona kapusta, więcej sera; peklowane mięso później); ✅ pojezierze: glina (naczynia do domów i na sprzedaż, dachówka na dachy w kolorze do wyboru; ✅ cegła na kamienice); kamienista: ✅ ruda (✅ kopalnia → ✅ huta żelaza → ✅ kuźnia: narzędzia, okucia statków, a woźnice przyprowadzają konie do podkucia; hutę i podkuwanie zaproponował autor). ✅ zwyczajna kraina: konie (stadnina ze źrebakami; drugi koń w zaprzęgu, sprzedaż za morze; później jeźdźcy).
     *Żyzność* (pomysł autora) każde miejsce ma własną, niezależnie od rodzaju krainy: ✅ winogrona (wino, rodzynki), ✅ oliwki (oliwa do kuchni i domowych lampek, mydło na dzień prania; latarnie portowe na oliwę ewentualnie później) albo ✅ przyprawy (pierniki korzenne, grzaniec na chłodne wieczory, woreczki na mole, drogi towar).
     *Dalsze pomysły, przyjęte przez autora 2026-12-29:* ✅ pszczoły pomagają sadom i ogrodom w pobliżu; ✅ miś przychodzi czasem na jeden garnek miodu; ✅ trufle wywąchane przez świnię na smyczy; ✅ bursztyn na plaży po sztormie (dzieci szukają go rano; bursztynowe słońce na dziób statku); ✅ urzet na błękit płaszczy, okiennic i żagli; ✅ smoła do statków (smolarz robi przy tym ✅ węgiel drzewny, z którego w hucie wychodzi więcej żelaza, ale huta działa też na zwykłym drewnie); ✅ gorące źródło z łaźnią (w każdej krainie; ✅ drugie zastosowanie mydła); konie jako skarb zwyczajnej krainy; dużo później perły.
  Istniejące osady zostają takie, jakie są; mniejsze mapy pozostają do wyboru.
- **Listy ze Starego Kontynentu** — zamówienia („prześlijcie 200 desek”), w zamian osadnicy, technologie, rzadkie towary.
- **Flaga i herb osady do zaprojektowania** z gotowych elementów (fikcyjne, decyzja D17).

**Wygoda i dzielenie się**
- **Tryb dioramy** — bez interfejsu, efekt miniatury, swobodne ujęcia do zdjęć.
- **Ekran powrotu** — „pod twoją nieobecność: 2 śluby, 1 narodziny, tartak stał bez drewna”.
- **Dane gotowe na mody** — gra wczytuje dodatkowy folder z budynkami, towarami i dekoracjami.

**Pętla motywacji:** krótko — zamówienia, budowa, narodziny; średnio — etapy osady, nowe łańcuchy, port; długo —
prestiż, okręty, zamek, wielkie budowle, kolekcja, druga i kolejne osady.

## 17. Wcielenie się w postać i wyprawy dla króla (pomysły autora, 2026-12-22)

Zapisane jako kierunek na później; szczegóły i kolejność do ustalenia z autorem.

**Spacer po własnym mieście**
- Gracz wciela się w swojego ludzika i ogląda wioskę lub miasto **z pierwszej albo trzeciej osoby**.
- **Zrobione 2026-12-30:** spacer w trzeciej osobie osobnym ludzikiem, gubernatorem w kapeluszu z piórem (nie osadnikiem). Gracz sam go ubiera
  (garderoba: pan lub pani, fryzura, zarost, cera, włosy, płaszcz, kapelusz, pióro). Chodzi, biega i macha, ludzie kłaniają się i zagadują, mewy ustępują z drogi.
  Świat płynie dalej. Do środka domów i na statki jeszcze nie wchodzi.
- **Proste prace w wiosce** (przyjęte przez autora 2026-12-30), dla zabawy, nigdy z obowiązku. Towar trafia do osady, a osada świetnie radzi sobie i bez tego.
  - **Zrobione: łowienie ryb** z brzegu, pomostu i nabrzeża. Spławik znika, trzeba w porę pociągnąć; czasem trafi się stary but. Ryby liczą się dopiero po zaniesieniu kosza do składu.
    Zazdrosna mewa siada przy koszu i tylko patrzy.
  - **Zrobione: rąbanie drewna** na pieńku przy chacie drwala. Kółko zwęża się na klocu i trzeba trafić w moment; czysty cios rozłupuje od razu, słabszy nadpęka.
    Przy każdej chacie leży codziennie 5 sękatych kloców, których drwale nie chcą ruszyć, więc gubernator nie podbiera im drewna. Szczapy liczą się dopiero w składzie.
  - **Zrobione (2027-01-02): własne drzewo od pnia do szczap.** Przycisk „Zetnij” przy drzewie: kilka ciosów w pień na kółko, „Uwaga, leci!”, potem szybkie obrąbywanie gałęzi
    i dwa cięcia na kłody. Kłody niesie się do chaty drwala i rąbie na pieńku po staremu (z jednej dwie szczapy, czyli 6 drewna z drzewa) albo oddaje prosto do składu (3 drewna).
    Drzewo odrasta jak po drwalu, drzew w parku i zajętych przez drwali gubernator nie rusza. Gdy przy pieńku nie da się rąbać, gra mówi dlaczego.
  - **Zrobione (2027-01-02, życzenie autora): gubernator w kuźni.** Przy gotowej kuźni przycisk „Kuj”: hak okrętowy, podkowa, siekiera albo miecz. Miechem rozgrzewa się żelazo (kolor mówi temperaturę, przegrzane iskrzy i się pali),
    na kowadle palec wskazuje miejsce, a przytrzymanie unosi młot wyżej. Pręt naprawdę zmienia kształt pod ciosami, stygnie i wraca do ognia. Potem wiśniowy kolor i do wody, na koniec szlifowanie na kamieniu. Cztery oceny: kształt, ogień, hart, połysk.
    Jedna sztaba żelaza daje jedną rzecz (hak i podkowa to okucia, siekiera to narzędzie, miecz to broń), mistrzowska liczy się za dwie. Liczy się dopiero w składzie, dokąd trzeba ją zanieść. Bez żelaza kuje się ze złomu, tylko dla wprawy.
    Najlepsze dzieło każdego rodzaju wisi na tablicy w kuźni. Nic nie przepada i nie ma kar; odejść można w każdej chwili i wrócić do tej samej sztuki.
  - **Zrobione (2027-01-02, życzenie autora): gubernator przy kole garncarskim.** Przy gotowej garncarni przycisk „Tocz”: miska, dzban, wazon albo własny pomysł bez wzoru. Spokojna dłoń ustawia bryłę na środku,
    potem palec ciągnie brzeg w górę i ugina ścianki do złotych linii, a glinę trzeba zwilżać. Za szybkie ręce: klap, naczynie siada i podnosi się je od nowa. Potem malowanie (cztery farby, pędzel na obracającym się kole, stempel mewy i okrętu), którego nikt nie ocenia,
    i wypał: dokładanie drewna tak, by żar został w złotej ramce. Oceny: kształt, ręka, wypał. Jedna glina to jedno naczynie, mistrzowskie liczy się za dwa, liczy się w składzie; bez gliny lepi się dla wprawy.
    Najlepsze naczynie każdego rodzaju stoi na ławie przed garncarnią dokładnie takie, jakie wyszło: z kształtem i malunkiem gracza.
  - **Zrobione (2027-01-02, życzenie autora): gubernator w piekarni.** Przy gotowej piekarni przycisk „Piecz”: bochen, chałka, precel albo własny wypiek bez wzoru. Ciasto odpycha się palcem za każdym razem z innej strony, a gdy się klei, trzeba podsypać mąki.
    Potem rośnie (złapać w złotej ramce), i palec układa wałki na stole albo nacina bochen nożem. Ciasto leży dokładnie tam, gdzie przeszedł palec. Mak, ziarna albo mąka z wierzchu dla ozdoby, nikt tego nie ocenia. W piecu od ognia piecze się szybciej, więc w połowie trzeba obrócić.
    Oceny: ciasto, kształt, skórka. Jedna mąka to jeden wypiek, mistrzowski liczy się za dwa, liczy się w składzie; bez mąki piecze się dla wprawy. Najlepszy wypiek każdego rodzaju leży na pochyłej ladzie przed straganem piekarni, taki, jaki wyszedł.
    Piec ma prawdziwe wnętrze z ogniem, także wtedy, gdy piecze piekarz.
  - **Pomysły na następne prace gubernatora:** doktor koni albo działonowy na ćwiczeniach.
  - **W planach (pomysł autora, 2027-01-02): walka bronią białą na arenie w zamku.** Ćwiczymy z naszymi żołnierzami, a później to samo przyda się w bitwach lądowych.
    - Dwa przyciski: atak i blok. Kolejne naciśnięcia ataku robią serię ciosów zależną od broni w ręku; miecz, halabarda, włócznia i rapier mają każde inną animację.
    - Przytrzymany blok zasłania sam. Naciśnięty w idealnym momencie daje kontratak. Przeciwnik też czasem się odsłania i wtedy atak w dobrej chwili to szybki cios.
    - Odsłonięcie i szansa na kontratak pokazuje ikonka nad przeciwnikiem i dźwięk.
    - Propozycje do uzgodnienia: broń ćwiczebna i nikomu nic się nie dzieje (przegrany siada na piasku i się śmieje); każda broń ma też inny charakter, nie tylko ruch; ciągły blok męczy ręce; dwie różne ikonki i dwa różne dźwięki; żołnierze mają własne style i imiona,
      weteran uczy, kucharz walczy chochlą; widzowie na ławach; drabinka pojedynków z nagrodą do powieszenia, bez kar i bez wpływu na siłę załogi. Najpierw jedna broń i jeden przeciwnik na próbę na telefonie, potem reszta.
  - **Zrobione: noszenie skrzyń ze statku.** Ładunek królewskiego statku (oprócz jedzenia) czeka w skrzyniach na nabrzeżu i liczy się dopiero w składzie. Noszą go tragarze i gubernator,
    który nosi też złoto i towary z naszych i obcych statków przy pomostach. Czego nikt nie zdąży zanieść, donoszą marynarze przed odpłynięciem. Na skrzyni czasem jedzie mewa na gapę.
  - **Zrobione: ster okrętu w zatoce.** Przy naszym zacumowanym statku (każdym, od kutra po galeon) gubernator wchodzi na pokład, załoga wraca z karczmy i wyprowadza statek, a gracz steruje:
    lewy kciuk kręci kołem, a osobny suwak po prawej stawia i zwija żagle (na samym dole wstecz). Mielizna i inne statki tylko zatrzymują, nic się nie psuje. W zatoce dryfują codziennie 3 skrzynie; wyłowione załoga wystawia
    na nabrzeże po powrocie. „Do portu” oddaje koło sternikowi, w sztorm przejmuje je sam. Na otwarte morze jeszcze się nie wypływa.
  - **Zrobione przy okazji:** siadanie na ławce w parku i ogonek dzieci maszerujący za gubernatorem.
- Potem: wojskowość według planu z sekcji 10 (strażnica → proch → działa → okręty wojenne → wyprawy i bitwy morskie → zamek → bitwy na lądzie); latarnia morska z łodzią pilotową później.
- Propozycje do dyskusji: wejście na pokład zacumowanego statku, zdjęcia ze spaceru.

**Za sterem okrętu**
- Gracz przejmuje stery i wypływa **na otwarty ocean**, także z całą swoją flotą, i bierze udział w **bitwach morskich**.
- **Okrętów nie traci się na zawsze**: zatopiony wypada tylko do końca wyprawy, a potem jakiś czas naprawia się w porcie.

**Zadania od króla**
- **Opcjonalne**: uporać się z piratami, wspomóc króla w wojnie.
- **Bitwy lądowe** na podobnej zasadzie: wysyłamy żołnierzy na bitwy, które wyznacza król.
- Na długo: **wyzwanie rzucone samemu królowi** i starcie z jego ogromnymi armiami.

**Zasady przyjęte przez autora (2026-12-22)**
- Bitwy toczą się na wyprawach, a osada jest bezpieczna i cozy (zgodnie z sekcją 10: wojsko nie dominuje).
- Żołnierze jak okręty: ranni wracają do domu i zdrowieją, nikt z imieniem i rodziną nie ginie.
- Łupy z wypraw widać w mieście: zdobyte flagi, działa na nabrzeżu, pomnik po wygranej bitwie.
- Spacer, pływanie statkiem i wyprawy robimy **dużo później**.

**Obrona osady (pomysł autora)**
- **Opcjonalne** najazdy, żeby mury, wieże i zamki miały sens. Bez zgody gracza nikt nie napada; gra zostaje cozy.
- Niezależnie od wyniku osada wraca do stanu sprzed najazdu, np. okazuje się, że to był **tylko zły sen**.

**Propozycje do dyskusji (jeszcze nieprzyjęte)**
- Sen uruchamia gracz (np. „Noc próby” w koszarach lub na wieży); rano zostaje pamiątka i wpis w kronice, porażka nic nie kosztuje.
- Drugi wariant bez snu: ćwiczenia garnizonu albo manewry zapowiedziane przez króla.
- W czasie wyprawy osada stoi albo żyje dalej spokojnie; do wyboru w ustawieniach.
- Kolejność: spacer → sterowanie statkiem w zatoce → otwarte morze → piraci → flota i zadania króla → bitwy lądowe → bunt.

## 18. Menażeria (plan przyjęty przez autora 2026-12-23, na **zdecydowanie później**)

- Gracz **kolekcjonuje zwierzęta w menażerii** (koncept: `assets/concepts/buildings/menagerie_v01.jpg`).
- **Lekka nuta fantasy**: zwierzęta fantasy, których rzadkie jaja można jakoś zdobyć i wyhodować w menażerii
  (koncept: `assets/concepts/buildings/menagerie_fantasy_v01.jpg`).

**Plan**
- Zwykłe zwierzęta przypływają statkami (kupcy, dar od króla), mają opiekunów, karmę i zwiedzających. Przestronne wybiegi zamiast małych klatek.
- Fantasy rzadko i jako wielkie wydarzenie: na początek jedno lub dwa stworzenia (np. gryf i wąż morski w basenie przy porcie), jedno jajo, wysiadywanie i dorastanie na oczach gracza, bez wpływu na gospodarkę;
  przełącznik przy zakładaniu nowej gry.
- Kolejność: źródła jedzenia → zwierzęta w ogóle (hodowla) → menażeria → pierwsze jajo.

## Zwierzęta hodowlane (plan przyjęty przez autora 2026-12-24)

**Pomysł autora:** kury (jajka), owce (wełna), krowy (mleko, skóra) i świnie. Każde może dać mięso, ale najlepszym źródłem są świnie, bo najszybciej się mnożą.

**Plan**
- **Kury: sam kurnik, bez zagrody.** Biegają luzem w pobliżu, uciekają przechodniom, wieczorem wracają spać; nie wchodzą do ogródków.
- **Owce, krowy, świnie: pastwisko rysowane palcem jak pole.** Płotek, furtka, koryto i szopa w rogu powstają same; większe pastwisko = większe stado.
  Większy budynek przez „Dobuduj” (dojarnia, stodoła na siano), na planie L.
- Różnice: kury tanie, na start; świnie dużo mięsa i trochę skóry, ale jedzą warzywa; owce strzyżone wiosną i jesienią; krowy drogie, rosną wolno i chcą miejsca.
- Dwa zastosowania każdego towaru: jajka do jedzenia i do placków z piekarni; mleko do picia i na ser na zimę; wełna na zimowe ubrania bez polowania, później na koce.
- Pierwsze zwierzęta przypływają statkiem i schodzą po trapie.
- Gracz ustawia wielkość stada, mięso jest tylko z nadwyżki. Ubój poza widokiem, para na rozmnożenie zawsze zostaje.
- Zimą jedzą siano. Głodne nie zdychają, tylko dają mniej. Nawóz poprawia plony na polach. Małe rodzą się i dorastają na oczach gracza.
- Stada mają limit (płynność na telefonie); po kurach test na telefonie autora.
- Na później: kozy na strome zbocza, kaczki i gęsi przy porcie, ule, pies pasterski, osiołek do wozu.
- **Kolejność:** ✅ 1. kury i kurnik (2026-12-24) → ✅ 2. pastwiska i owce (2026-12-25; koce z wełny później) → ✅ 3. świnie i błotko (2026-12-25) → ✅ 4. krowy, mleko i ser (2026-12-25) → ✅ prawdziwy deszcz i kałuże (2026-12-25) → test wszystkiego naraz na telefonie autora.
- Prompty do Gemini: `assets/concepts/nature/livestock.md`.

## 18. Dźwięki, interfejs, humor i dużo towarów (2026-12-23)

**Pomysły autora**
- **Dźwięki i muzyka** z PixelLab: gra bardzo ich potrzebuje.
- **Nowy interfejs** odtworzony według konceptu z Gemini (`assets/concepts/ui/ui.md`), do tego ikony towarów.
- **Kilka wariantów animacji bezczynności** dla mieszkańców.
- **Dymki mieszkańców**: komentują to, co się dzieje, same z siebie albo po tapnięciu. Przyjaźnie i żartobliwie, okazjonalnie burzą
  czwartą ścianę i mówią wprost do gracza. **Humor jest bardzo ważny, ale gra nie ma być parodią.**
- **Bardzo dużo różnorodnych towarów**, które mają sens i pasują do sielskiego klimatu.

**Zasady przyjęte przez autora (2026-12-23)**; kolejność: ✅ zboże i święto plonów → ✅ dźwięki (autor wybrał nagrania 2026-12-23; muzyka ma brzmieć **średniowiecznie albo fantasy, nie współcześnie**) → ✅ bezczynność i dymki → interfejs i ikony (✅ krok 1: belki, przyciski, skrzynia z kartami; ✅ krok 2: panele, ustawienia i menu główne) → ✅ garbarz, szewc i buty → ✅ krawiec i zimowe ubrania
- Dźwięki: otoczenie zależne od miejsca kamery (morze, las, wieś), odgłosy pracy równo z animacją, cicha muzyka co jakiś czas;
  osobne suwaki; przy szybkim czasie odgłosy pracy cichną.
- Ikony towarów i budynków renderowane z modeli z gry; z Gemini tylko symbole i ramki.
- Dymki: mało naraz, bez powtórek, teksty wynikają z prawdziwej sytuacji (zawód, pogoda, połów, nazwa kutra);
  czwarta ściana najwyżej raz na kilkadziesiąt dymków; wyłączane w ustawieniach.
- Towary: **mało potrzeb, dużo sposobów na ich spełnienie**. Mieszkaniec chce „coś do jedzenia”, nie konkretnie jagód; różnorodność
  cieszy (weselszy dom, kwiaty w oknach), a jej brak nie karze.
- Każdy towar ma co najmniej dwa zastosowania i widać go w świecie. Łańcuch ma najwyżej trzy kroki.
- Region ma swoje specjały, reszta przypływa statkiem albo z innych osad (sekcja 8).
- Na górnym pasku grupy zamiast wszystkich towarów, po tapnięciu szczegóły; album odkrytych towarów z żartobliwymi opisami.
