class_name ChronicleText
extends RefCounted
## Sentences for chronicle entries ({t, k, p}: tick, kind, names).


static func line(entry: Dictionary) -> String:
	var p: Array = entry.get("p", [])
	var a: String = str(p[0]) if p.size() > 0 else ""
	var b: String = str(p[1]) if p.size() > 1 else ""
	var c: String = str(p[2]) if p.size() > 2 else ""
	match String(entry.get("k", "")):
		"founded":
			return "Założono osadę %s (rodzin: %s, osób: %s)." % [c, a, b]
		"born_girl":
			return "Urodziła się %s (matka: %s, ojciec: %s)." % [a, b, c]
		"born_boy":
			return "Urodził się %s (matka: %s, ojciec: %s)." % [a, b, c]
		"couple":
			return "%s i %s zostali parą." % [a, b]
		"moved_in":
			return "Rodzina %s zamieszkała w nowym domu." % a
		"to_camp":
			return "Rodzina %s straciła dom i wróciła do obozu." % a
		"grew_up_f":
			return "%s jest już dorosła." % a
		"grew_up_m":
			return "%s jest już dorosły." % a
		"hunger":
			return "Zabrakło jedzenia. Głodne rodziny: %s." % a
		"fed":
			return "Wszyscy znów jedzą do syta."
		"port_ready":
			return "Port może przyjąć statek! Pierwszy powinien przypłynąć niedługo, rano."
		"ship_sighted":
			return "Na horyzoncie widać statek! To „%s”." % a
		"ship_moored":
			return "Statek „%s” zacumował w porcie." % a
		"settlers_landed":
			return "Nowi osadnicy schodzą na ląd (rodzin: %s, osób: %s)." % [a, b]
		"letter_came":
			return "Statek „%s” przywiózł list ze Starego Kontynentu!" % a
		"letters_came":
			return "Statek „%s” przywiózł listy ze Starego Kontynentu!" % a
		"letter_done":
			return "Prośba spełniona! %s dziękuje i przysyła nagrodę." % LettersPanel.WRITERS.get(StringName(a), ["Ktoś"])[0]
		"privilege":
			return "Król przybił pieczęć! Nowy przywilej: %s." % a
		"ship_left":
			return "Statek „%s” odpłynął." % a
		"ship_ordered":
			return "W stoczni zamówiono statek „%s”." % a
		"ship_ready":
			return "Statek „%s” jest gotowy! Zaraz będzie wodowanie." % a
		"ship_launched":
			return "Statek „%s” zjechał na wodę!" % a
		"trade_left":
			return "„%s” wypływa z towarem na Stary Kontynent. Pomyślnych wiatrów!" % a
		"scouts_left":
			return "%s i %s idą zobaczyć, co jest za mgłą. Chleb spakowany, mapa jeszcze pusta." % [a, b]
		"scouts_back":
			return "%s i %s wrócili z wyprawy! %s" % [a, b, _brought(p.slice(2))]
		"survey_left":
			return "„%s” rusza badać nieznane wybrzeże. Kartograf już wychyla się za burtę." % a
		"survey_back":
			return "„%s” wraca z wyprawy! %s" % [a, _brought(p.slice(1))]
		"colony_left":
			return "„%s” odpływa z osadnikami (%s)! Cel: %s. Ktoś na pewno zapomniał czajnika." % [a, b, c]
		"colony":
			return "%s: nasza nowa osada! Osób na nowym brzegu: %s. Listy pisać długie." % [a, b]
		"ferry_here":
			return "Do portu wpływa „%s” z osady %s! Towarów na pokładzie: %s." % [a, b, c]
		"ferry_back":
			return "„%s” wraca z osady %s. Towarów na pokładzie: %s, plotek dwa razy tyle." % [a, b, c]
		"ferry_turned":
			return "„%s” zawraca z całym ładunkiem: w osadzie %s nie znalazł się wolny pomost." % [a, b]
		"movers_left":
			return "Przeprowadzka! Statkiem „%s” odpływa osób: %s. Kierunek: %s." % [c, a, b]
		"movers_came":
			return "Nowi sąsiedzi z osady %s! Zeszło na ląd osób: %s. I jeden wazon, cały." % [b, a]
		"discovery":
			return "Odkrycie! %s Na razie nazywa się: %s." % [ExplorePanel.FOUND[StringName(a)][0], b]
		"mail_left":
			return "„%s” mknie po nowy list. Wróci, zanim wystygnie zupa. No, prawie." % a
		"mail_back":
			return "„%s” wraca z pocztą! Dzwonek słychać aż na rynku." % a
		"guest_expected":
			return "Kapitan portu ma wieści: za parę dni zawita do nas %s, statkiem „%s”. Tablica już o tym wie." % [a, b]
		"first_welcome":
			return "Kapitan portu powitał „%s” przy trapie. Ukłon był tak głęboki, że kapelusz dotarł na pokład pierwszy." % a
		"guest_sighted":
			return "Obca bandera na horyzoncie! Płynie do nas %s, statkiem „%s”." % [a, b]
		"guest_moored":
			return "%s cumuje w porcie i ma dla nas ofertę." % a
		"guest_left":
			return "„%s” odpływa w dalszą drogę." % b
		"first_glass":
			return "Rodzina %s wstawiła pierwsze szklane szyby. Sąsiedzi przychodzą się w nich przeglądać." % a
		"first_town_house":
			return "Stoi pierwsza kamienica! Dwie rodziny już się kłócą, kto pierwszy będzie trzepał dywan."
		"ship_tarred":
			return "„%s” ma świeżo smołowany kadłub. Pływa teraz szybciej, a mewy siadają ostrożniej." % a
		"ship_fitted":
			return "„%s” ma żelazne okucia. Do ładowni wchodzi więcej, a załoga puka w burty i kiwa głowami." % a
		"ship_arms":
			return "„%s” płynie do stoczni po działa. Mewy pytają, po co, i nie czekają na odpowiedź." % a
		"ship_disarms":
			return "„%s” oddaje działa. Płynie do stoczni, żeby znowu być zwyczajnym statkiem." % a
		"ship_armed":
			return "„%s” jest okrętem wojennym! Dział: %s. Kanonierzy już ćwiczą zatykanie uszu." % [a, b]
		"first_bang":
			return "BUM! Kanonierka „%s” strzeliła i odjechała do tyłu. Załoga twierdzi, że tak właśnie miało być." % a
		"first_broadside":
			return "Pierwsza salwa burtowa! „%s” zniknął we własnym dymie, a potem wypłynął z niego bardzo z siebie zadowolony." % a
		"first_engine":
			return "Pierwsza machina na zamku: %s. Wszyscy pytają, do czego służy, a nikt nie chce stać z przodu." % a.to_lower()
		"first_engine_hit":
			return "%s, a przy niej gubernator: trafienie! Słomiany Kruk stracił garnek z głowy i całą pewność siebie." % a
		"flying_cheese":
			return "Trebusz wystrzelił ser. Nikt się nie przyznaje, a mewy proszą o powtórkę."
		"first_target":
			return "„%s” trafia w beczkę! Beczka była stara i niczego się nie spodziewała." % a
		"target_row":
			return "„%s” trafia cały rządek jedną salwą! Bosman liczy beczki trzy razy, bo sam nie wierzy." % a
		"first_raven":
			return "„%s” wygrywa z okrętem Bractwa Kruka! Korsarze odpłynęli szalupą i jeszcze długo wymachiwali łyżką." % a
		"raven_beaten":
			return "„%s” znów przegania Bractwo Kruka. Na ich maszcie powiewała podobno koszula kucharza." % a
		"prize_won":
			return "Król pozwala nam zatrzymać „%s”! Bractwo Kruka zostawiło okręt, łyżki i jedną skarpetę." % a
		"prize_comes":
			return "Zielone żagle w zatoce! Spokojnie, to nasz „%s”: bandera jest już granatowa, reszta jeszcze schnie." % a
		"prize_home":
			return "Zdobyczny „%s” stoi przy naszym nabrzeżu. Kruk na dziobie ma marynarską chustę i na nikogo nie patrzy." % a
		"king_thanks":
			return "List od króla: „%s” tak zmęczył Bractwo Kruka, że królewska flota złapała je przy podwieczorku. Dziękuję! Załoga cała, tylko mokra." % a
		"ship_dressed":
			return "„%s” w nowym stroju! Mewy obleciały okręt trzy razy i nie znalazły ani jednej krzywej kreski." % a
		"ship_mended":
			return "„%s” połatany! Na burcie widać nowe klepki i podpisy obu cieśli." % a
		"first_tools":
			return "%s: pierwsi w osadzie pracują narzędziami z własnej kuźni. Teraz wszyscy chcą je potrzymać." % a
		"first_shod":
			return "%s ma nowe podkowy, jako pierwszy koń w osadzie. Stuka nimi głośniej, niż trzeba." % a
		"hat_eaten":
			return "%s zjada w kuźni kapelusz kowala. Kapelusz był ze słomy, więc koń uważa sprawę za zamkniętą." % a
		"first_pots":
			return "Rodzina %s je z własnych garnków! Zupa podobno od razu gęstsza, a kłótni o łyżkę dwa razy mniej." % a
		"first_roof":
			return "Rodzina %s ma dach z glazurowanej dachówki. Sąsiedzi chodzą z głowami w górze i wpadają na siebie." % a
		"first_tree":
			return "Rodzina %s posadziła w ogródku drzewko z dalekich stron." % a
		"first_spices":
			return "Pierwsza kolacja z przyprawami! Kilka osób kichnęło, wszyscy poprosili o dokładkę."
		"trade_back":
			return "„%s” wraca z kontynentu! W skrzyni brzęczy złoto: %s." % [a, b]
		"first_harvest":
			return "Pierwsze żniwa za nami! Tego zboża nikt nam nie przywiózł, sami je wyhodowaliśmy."
		"first_vegetables":
			return "Pierwsze warzywa z własnego ogrodu! Jedna marchewka była tak mała, że dostała imię."
		"first_apples":
			return "Pierwsze jabłka z własnego sadu! Czekaliśmy na nie od zeszłego roku, a zniknęły do wieczora."
		"first_hops":
			return "Pierwszy chmiel zebrany! Chmielarze zeszli ze szczudeł i mówią, że świat jest teraz bardzo niski."
		"first_grapes":
			return "Pierwsze winobranie! W koszach miało być więcej, ale winiarze mają fioletowe uśmiechy i nic nie wiedzą."
		"first_olives":
			return "Pierwsze oliwki zebrane! Ktoś spróbował jednej prosto z drzewa. Nie powtórzy tego i nikomu nie poleca."
		"first_fresh_spices":
			return "Pierwsze przyprawy zebrane! Cała osada chodzi dziś z nosem w górze i wpada na siebie."
		"first_sachets":
			return "Rodzina %s powiesiła w skrzyni woreczek na mole. Mole obejrzały go i wyniosły się bez słowa." % a
		"first_woad":
			return "Pierwszy urzet zebrany! Liście są zielone. Farbiarze każą czekać i uśmiechają się pod nosem."
		"first_blue_doors":
			return "Rodzina %s pomalowała drzwi na niebiesko. Muchy myślą, że to niebo, i lecą gdzie indziej." % a
		"first_blue_coat_f", "first_blue_coat_m":
			return "%s ma pierwszy błękitny płaszcz w osadzie i od rana chodzi najdłuższą drogą." % a
		"blue_sails":
			return "„%s” ma błękitne żagle! Mewy przez chwilę nie wiedziały, gdzie kończy się niebo." % a
		"first_mulled":
			return "Pierwszy grzaniec w osadzie! Na dworze ziąb, a przy stołach nikt nie chce słyszeć o wychodzeniu."
		"first_oil":
			return "Rodzina %s smaży na własnej oliwie! Pod oknem przypadkiem spaceruje dziś pół osady." % a
		"first_watch":
			return "Mamy straż! Pierwszą wartę przy budce w paski pełni %s. Wróbel na hełmie ponoć nie należy do munduru." % a
		"first_night_watch":
			return "Pierwszy nocny obchód za nami. Spokojnie przespane domy: %s. Zatrzymano jednego jeża, za tupanie." % a
		"first_bath":
			return "Łaźnia przy gorącym źródle otwarta! Pierwsza osoba w wodzie: %s. Wyjść nie chce do tej pory." % a
		"first_soap":
			return "Rodzina %s ma mydło! Najmłodsi twierdzą, że to podstęp, ale bańki im się podobają." % a
		"first_lamplighter":
			return "%s ma od dziś tyczkę, kapelusz i cały port do zapalenia. Latarnie czekają wieczorem w kolejce." % a
		"first_market":
			return "Pierwszy koszyk z targu! Rodzina %s ma dziś świeżą rybę na kolację, a mewa ma dziś plany." % a
		"tavern_gold":
			return "Pierwsza złota moneta od marynarza! Karczmarz ugryzł ją dla pewności. Prawdziwa. Ząb też."
		"tavern_sailors":
			return "Załoga „%s” zeszła na taras karczmy. Papuga już liczy bułki." % a
		"grain_reserve":
			return "Od teraz żniwa są raz w roku. Do najbliższych mamy w składzie zapas zboża: %s." % a
		"first_rain":
			return "Pierwszy deszcz! Pola się cieszą, dzieci szukają kałuż, a dorośli sprawdzają, czy dach naprawdę jest dachem."
		"first_bear":
			return "Do pasieki przyszedł miś! Siedzi przy ulach i bardzo grzecznie wyjada jeden garnek miodu."
		"bear_guard":
			return "Miś szedł po miód, ale przy pasiece ktoś stał na warcie. Miś obejrzał włócznię, ukłonił się i przypomniał sobie o innych sprawach."
		"bear":
			return "Miś znowu odwiedził pasiekę. Wziął jeden garnek. Zna umiar."
		"feast_today":
			return "Całe zboże zebrane! Dziś wieczorem święto plonów."
		"feast":
			return "Święto plonów trwa! Grają, tańczą i nikt nie myśli o spaniu."
		"first_beds":
			return "Pierwsza taczka obornika trafiła do prochowni. Prochmistrz jest zachwycony. Nikt inny."
		"first_powder":
			return "Mamy pierwszą beczułkę czarnego prochu! Wszyscy chodzą wokół niej na palcach i mówią szeptem."
		"first_puff":
			return "W prochowni zrobiło się „puf”. Nikomu nic się nie stało, tylko teraz widać głównie oczy. Do mycia: %s." % a
		"first_blast":
			return "Pierwszy odstrzał w kamieniołomie! Lont podpala %s. Kamienia jest cała góra, a uszy dzwonią do teraz." % a
		"first_cannon":
			return "Huta odlała pierwsze działo! Lśni tak, że hutnicy poprawiają w nim fryzury."
		"first_recruit_f", "first_recruit_m":
			return "%s zgłasza się do zamku jako pierwszy ochotnik. Hełmów jeszcze nie ma, ale wiadro pasuje jak ulał." % a
		"first_soldier_f", "first_soldier_m":
			return "%s oddaje wiadro i zakłada prawdziwy hełm. Wiadro wraca do studni, z honorami." % a
		"first_sergeant_f", "first_sergeant_m":
			return "%s dowodzi teraz załogą zamku. Pierwszy rozkaz: dokładka zupy dla wszystkich." % a
		"garrison_grown":
			return "W zamku służy już dwunastka. Mury pilnowane, zupa znika, a mewy uważają, że to wszystko dla nich."
		"first_soup":
			return "%s dostaje pierwszą miskę gęstej zupy z zamkowej kuchni. Łyżka stoi w niej sama. Kucharz udaje, że tak miało być." % a
		"first_bell":
			return "Bim, bam! Dzwon w kaplicy zabił po raz pierwszy. Słychać go w całej osadzie, tylko mewa na dzwonnicy niczego nie zauważyła."
		"first_archer_f":
			return "%s trafia w sam środek tarczy tyle razy, że dostaje niebieski kaptur i kołczan. Mamy pierwszą łuczniczkę!" % a
		"first_archer_m":
			return "%s trafia w sam środek tarczy tyle razy, że dostaje niebieski kaptur i kołczan. Mamy pierwszego łucznika!" % a
		"first_gunner_f":
			return "%s zna już każdą śrubkę w naszych machinach. Mamy pierwszą kanonierkę, tę z fartuchem, nie z żaglem!" % a
		"first_gunner_m":
			return "%s zna już każdą śrubkę w naszych machinach. Mamy pierwszego kanoniera! Mówić do niego trzeba głośno." % a
		"veteran_landed_f", "veteran_landed_m":
			return "Ze statku króla %s %s z kufrem i długim płaszczem. Pierwsze pytanie: gdzie tu jest zupa?" % ["zeszła" if entry["k"] == "veteran_landed_f" else "zszedł", a]
		"veteran_home_f", "veteran_home_m":
			return "%s rozgląda się po donżonie i wybiera pokój. Ten z koroną nad łóżkiem. Kapcie pasują." % a
		"first_lesson":
			return "Pierwsza lekcja u weterana! Wszyscy ćwiczą dwa razy szybciej, głównie ze strachu przed opowieścią o kozie."
		"first_drill_f":
			return "Pierwsza musztra przed donżonem! Wszyscy skręcili w lewo. %s skręciła w prawo i twierdzi, że to reszta się pomyliła." % a
		"first_drill_m":
			return "Pierwsza musztra przed donżonem! Wszyscy skręcili w lewo. %s skręcił w prawo i twierdzi, że to reszta się pomyliła." % a
		"first_laundry":
			return "Między basztami zawisło pierwsze pranie. Z daleka wygląda jak flagi na święto. Z bliska są to gacie."
		"laundry_rain":
			return "Deszcz! Cały zamek krzyczał „pranie!”. Zdjęte w ostatniej chwili, brakuje tylko jednej skarpety."
		"first_mirror":
			return "W szopie zbrojowni ktoś wypolerował hełm tak, że zobaczył w nim siebie. Spodobało mu się i pokazuje wszystkim."
		"first_place":
			return "Na mapie w donżonie pojawił się pierwszy słupek z proporczykiem. Od dziś ktoś tam stoi i patrzy. Głównie na mewy."
		"first_torch":
			return "Na murach zapłonęła pierwsza pochodnia. Z morza wygląda to tak, jakby zamek otworzył oczy."
		"first_relief":
			return "Pierwsza uroczysta zmiana warty: bęben, latarnia z ręki do ręki i mewa w ostatnim szeregu. Nikt jej nie zapraszał."
		"first_battery_gun":
			return "Pierwsze działo stoi na nabrzeżu. Mewy już je obsiadły i twierdzą, że to dla nich."
		"battery_full":
			return "Bateria jest gotowa: trzy działa patrzą na zatokę. Teraz czekamy tylko na kogoś, kogo można głośno przywitać."
		"first_salute":
			return "Pierwsza salwa z nabrzeża! Statek powitany, mewy obrażone, a w całym porcie trzymają kapelusze."
		"fireworks":
			return "Fajerwerki nad świętem plonów! Osada patrzy w niebo, a koty i mewy mają osobne zdanie."
		"feast_barrel":
			return "Na święto wtoczyła się beczka: %s. Orkiestra od razu gra weselej!" % ("cydr" if a == "cider" else "miód pitny" if a == "mead" else "piwo")
		"first_forage":
			return "Zbieracze przynieśli pierwszy kosz z lasu. Pachnie cała chata!"
		"first_game":
			return "Myśliwi wrócili z pierwszą zdobyczą. Dziś w chacie pachnie pieczenią!"
		"first_shoes_f", "first_shoes_m":
			return "%s %s do domu w pierwszych butach naszej roboty. Skrzypią jak trzeba!" % [a, "wróciła" if entry["k"] == "first_shoes_f" else "wrócił"]
		"first_coat_f", "first_coat_m":
			return "%s ma pierwszy kożuch z naszej pracowni. Teraz to zima niech się boi!" % a
		"all_warm":
			return "Wszyscy dorośli mają kożuchy. Mróz odszedł obrażony."
		"first_winter":
			return "Pierwsza zima na nowej ziemi! Grzeją nas stare płaszcze z podróży, ale do następnej się rozlecą. Przydałby się krawiec."
		"cold_winter":
			return "Zima! Bez kożuchów: %s. Będą chodzić i pracować na dworze trochę wolniej i grzać się przy ognisku." % a
		"all_shod":
			return "Wszyscy dorośli chodzą w porządnych butach. Kamyki straciły zajęcie."
		"hens_landed":
			return "Ze statku „%s” zeszła skrzynka, która gdacze. To nasze pierwsze kury!" % a
		"first_hens":
			return "Kury zamieszkały w kurniku. Kogut od razu obwołał się burmistrzem."
		"first_eggs":
			return "Pierwsze jajka z własnego kurnika! Żadne się nie stłukło. No, jedno."
		"first_chicks":
			return "Wykluły się pierwsze kurczaki! Chodzą za kwoką gęsiego, choć to nie gęsi."
		"sheep_landed":
			return "Ze statku „%s” zeszły po trapie owce. Jedna najpierw obejrzała widok." % a
		"sheep_left":
			return "Wędrowny pasterz zostawił nam kilka owiec. Powiedział, że same nas wybrały."
		"first_sheep":
			return "Owce zamieszkały na pastwisku. Trawa zaczyna się niepokoić."
		"first_wool":
			return "Pierwsze strzyżenie! Owca wygląda o połowę młodziej i trochę się wstydzi."
		"first_lamb":
			return "Urodziło się pierwsze jagnię! Pół dnia stało, drugie pół skakało."
		"pigs_landed":
			return "Ze statku „%s” zeszły po trapie świnie. Kapitan pierwszy raz widział, żeby ktoś zszedł z godnością i chrumkaniem naraz." % a
		"pigs_left":
			return "Wędrowny handlarz zostawił nam trzy świnie. Twierdzi, że zjadły mu mapę."
		"first_pigs":
			return "Świnie zamieszkały w zagrodzie. Błotko sprawdzone, ocena: wyśmienite."
		"first_piglets":
			return "Urodziły się pierwsze prosięta! Są wszędzie. Głównie pod nogami."
		"first_truffles":
			return "%s wywąchała pod drzewem pierwszą truflę! Świniarz był szybszy. O włos." % a
		"truffle_eaten":
			return "%s znalazła truflę i od razu ją zjadła. Twierdzi, że żadnej trufli nie było." % a
		"storm":
			return "Od morza idzie sztorm! Mewy już siedzą na dachach. Mewy zawsze wiedzą pierwsze."
		"first_park":
			return "Mamy swój park! Na tych drzewach siekiery kończą robotę, a my zaczynamy odpoczynek."
		"first_deed":
			return "Kosz ryb prosto z rąk gubernatora! Rybacy twierdzą, że to szczęście początkującego."
		"first_deed_wood":
			return "Gubernator porąbał kloc, z którym dwóch drwali kłóciło się od wiosny! Kloc przegrał."
		"first_deed_tree":
			return "Gubernator własnoręcznie powalił drzewo! Wiewiórka z trzeciej gałęzi złożyła skargę na piśmie."
		"first_deed_forge":
			return "Gubernator stanął przy kowadle! Kowal mówi, że iskry słuchają go jak nikogo. Brwi odrosną."
		"masterpiece":
			return "Arcydzieło z rąk gubernatora: %s! Kowal powiesił je na ścianie i nikomu nie daje dotknąć." % ForgedPiece.TITLES[int(a)].to_lower()
		"first_deed_pot":
			return "Gubernator usiadł przy kole garncarskim! Glina była wszędzie, ale dzbanek też był."
		"master_pot":
			return "Naczynie godne króla wyszło spod ręki gubernatora: %s! Stoi na ławie przed garncarnią, a mewom zakazano tam siadać." % ["miska", "dzban", "wazon", "coś, czego nikt nie umie nazwać"][clampi(int(a), 0, 3)]
		"first_deed_bread":
			return "Gubernator zakasał rękawy i upiekł coś własnymi rękami! Mąka jest wszędzie, nawet na kocie."
		"master_bread":
			return "Wypiek godny królewskiego stołu z rąk gubernatora: %s! Leży na straganie przed piekarnią. Nie na sprzedaż, na zazdrość." % ["bochen", "chałka", "precel", "coś, co piekarz nazwał „odważnym”"][clampi(int(a), 0, 3)]
		"first_deed_crate":
			return "Gubernator osobiście przyniósł skrzynię ze statku! Tragarze pytają, czy to już na stałe."
		"first_catch":
			return "„%s” z gubernatorem za kołem wyłowiła skrzynię! Właściciela szukamy, ale po cichu." % a
		"first_planted":
			return "Pierwsze drzewo, które posadziliśmy sami, już wyrosło! Ptaki oglądają je z bliska i kłócą się o gałęzie."
		"amber_shore":
			return "Sztorm przeszedł, a morze zostawiło coś na plaży. Dzieci już szukają butów."
		"first_amber":
			return "%s: pierwszy bursztyn z naszej plaży! Świeci jak małe słońce i ma w środku komara." % a
		"ship_sun":
			return "Na dziobie statku „%s” świeci bursztynowe słońce. Kapitan poleruje je rękawem, gdy nikt nie patrzy." % a
		"cows_landed":
			return "Ze statku „%s” zeszły po trapie krowy. Powoli. Bardzo powoli. Kapitan zdążył zjeść obiad." % a
		"cows_left":
			return "Wędrowny handlarz zostawił nam krowy. Podobno to one zdecydowały, że dalej nie idą."
		"first_cows":
			return "Krowy zamieszkały na pastwisku. Rozejrzały się, pomyślały i zaczęły żuć."
		"first_milk":
			return "Pierwsze wiadro mleka! Krowa patrzyła, jakby to był jej pomysł."
		"first_calf":
			return "Urodziło się pierwsze cielę! Nogi ma na razie dłuższe niż plany."
		"horses_landed":
			return "Ze statku „%s” zeszły po trapie konie. Kapitan przez całą drogę opowiadał im o morzu. Udawały, że słuchają." % a
		"horses_left":
			return "Wędrowny handlarz zostawił nam konie. Źrebak zostawił mu w zamian pogryziony rękaw."
		"first_horses":
			return "Konie zamieszkały w stadninie. Obiegły całe pastwisko trzy razy i dopiero wtedy się przywitały."
		"first_foal":
			return "W stadninie urodził się pierwszy źrebak! Wstał, przewrócił się, wstał i już biegnie."
		"first_trained":
			return "%s umie już wszystko, co koń umieć powinien. Teraz szuka wozu do towarzystwa." % a
		"first_team":
			return "%s i %s ciągną odtąd jeden wóz. Pierwszego dnia szli w dwie różne strony." % [a, b]
		"first_dung":
			return "Pasterz zaniósł nawóz na pole. Pachnie wsią, a plony będą większe."
		"first_net":
			return "Załoga kutra „%s” wyciągnęła pierwszą sieć pełną ryb!" % a
		"built":
			return "Ukończono budowę: %s." % a
		"extended":
			return "Dobudówka gotowa: %s." % a
	return String(entry.get("k", ""))


## What explorers have come home with: [places found, gold, seedlings].
static func _brought(what: Array) -> String:
	var n := int(what[0])
	var out := "Tym razem bez odkryć, za to z apetytem." if n == 0 else "Na mapie przybyło jedno miejsce." if n == 1 else "Nowych miejsc na mapie: %d." % n
	if int(what[1]):
		out += " W bagażu brzęczy złoto: %s." % str(what[1])
	if int(what[2]):
		out += " I sadzonki spod starego dębu: %s." % str(what[2])
	return out


static func dated(entry: Dictionary, calendar: GameCalendar) -> String:
	var t := int(entry.get("t", 0))
	return "%s, dz. %d — %s" % [GameCalendar.SEASON_NAMES[calendar.season(t)], calendar.day_of_season(t) + 1, line(entry)]


## The symbol before a line.
static func symbol(kind: String) -> String:
	match kind:
		"born_girl", "born_boy":
			return "cradle"
		"couple":
			return "rings"
		"moved_in", "to_camp", "founded":
			return "house"
		"first_pots", "first_roof", "first_oil", "first_soap", "first_sachets", "first_blue_doors", "first_bath", "first_town_house":
			return "house"
		"first_watch", "first_night_watch":
			return "shield"
		"grew_up_f", "grew_up_m", "first_shoes_f", "first_shoes_m", "all_shod", "first_coat_f", "first_coat_m", "first_blue_coat_f", "first_blue_coat_m", "all_warm", "first_lamplighter":
			return "people"
		"hunger", "fed", "first_harvest", "first_vegetables", "first_apples", "first_hops", "first_grapes", "first_olives", "first_fresh_spices", "first_woad", "first_mulled", "grain_reserve", "first_forage", "first_game", "first_eggs", "hens_landed", "first_hens", "first_chicks", "first_dung":
			return "bread"
		"sheep_landed", "sheep_left", "first_sheep", "first_wool", "first_lamb":
			return "sheep"
		"pigs_landed", "pigs_left", "first_pigs", "first_piglets", "first_truffles", "truffle_eaten":
			return "pig"
		"cows_landed", "cows_left", "first_cows", "first_milk", "first_calf":
			return "cow"
		"horses_landed", "horses_left", "first_horses", "first_foal", "first_trained", "first_team":
			return "horse"
		"feast_today", "feast", "feast_barrel", "fireworks":
			return "bell"
		"letter_came", "letters_came", "letter_done", "privilege", "mail_back", "king_thanks":
			return "letter"
		"built", "extended", "first_tools", "first_shod", "hat_eaten", "first_beds", "first_powder", "first_puff", "first_blast", "first_cannon":
			return "hammer"
		"first_battery_gun", "battery_full", "first_engine", "first_engine_hit", "flying_cheese", "first_recruit_f", "first_recruit_m", "first_soldier_f", "first_soldier_m", "first_sergeant_f", "first_sergeant_m", "first_archer_f", "first_archer_m", "first_gunner_f", "first_gunner_m", "veteran_landed_f", "veteran_landed_m", "veteran_home_f", "veteran_home_m", "first_lesson", "first_mirror", "first_drill_f", "first_drill_m", "first_laundry", "laundry_rain", "first_place", "garrison_grown", "first_soup", "first_bell", "first_torch", "first_relief":
			return "shield"
		"ship_arms", "ship_disarms", "ship_dressed":
			return "anchor"
		"ship_armed", "first_broadside", "first_bang", "first_target", "target_row", "first_raven", "raven_beaten", "prize_won", "prize_comes", "prize_home", "ship_mended":
			return "shield"
		"first_salute":
			return "bell"
		"scouts_left", "scouts_back", "survey_left", "survey_back", "discovery", "colony_left", "colony":
			return "road"
	if kind == "trade_back":
		return "gold"
	return "anchor" if kind.begins_with("ship") or kind.begins_with("guest") or kind.begins_with("ferry") or kind.begins_with("movers") or kind in ["trade_left", "mail_left"] or kind in ["port_ready", "settlers_landed", "first_net"] else "book"
