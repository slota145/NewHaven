class_name SpeechLines
extends RefCounted
## What the people of the settlement say, by situation (Chatter picks the situation and the line).
## [man|woman] picks the form for the one who speaks. {osada}, {statek}, {kuter}, {maz_zona}, {dziecko}, {rodzina} are names.
## Friendly and a little funny, never a parody: every line fits what is really going on in the settlement.

const LINES: Dictionary[StringName, Array] = {
	# --- who they are ---
	&"woodcutter": [
		"To drzewo patrzyło na mnie krzywo. Już nie patrzy.",
		"Najpierw krzyczę „uwaga”, potem liczę ptaki.",
		"Siekiera lekka, tylko rano jakoś waży więcej.",
		"Zawsze przepraszam drzewo. Tak na wszelki wypadek.",
		"Słojów naliczył[em|am] osiemdziesiąt. Starsze niż mój teść!",
		"Pień pniowi nierówny. Wiem, bo na każdym siedział[em|am].",
		"Ładny las. Taki… drewniany.",
		"Sąg ułożony równiutko. Proszę obok niego nie kichać.",
	],
	&"sawmill": [
		"Prosta deska to szczęśliwa deska.",
		"Mam trociny w butach, we włosach i w zupie.",
		"Ja ciągnę, ty pchasz. Cała filozofia tartaku.",
		"Dwa razy mierz, raz tnij, a potem udawaj, że tak miało być.",
		"Z tej kłody będzie podłoga. A z tamtej… też podłoga.",
	],
	&"quarry": [
		"Kamień jest cierpliwy. Ja trochę mniej.",
		"Ten głaz znam już po imieniu. To Zenon.",
		"Kto wymyślił, że kamienie leżą akurat pod ziemią?",
		"Dźwig podnosi, a ja go duchowo wspieram.",
		"Robota twarda. Dosłownie.",
		"Stuk, stuk… a on dalej się nie otwiera.",
	],
	&"fisher_hut": [
		"Taka była ryba! No dobrze, taka. No… była.",
		"Cicho! Ryby słuchają.",
		"Łódka nie przecieka. Ona się tylko poci.",
		"Ryba wzięła, ryba oddała. Haczyka nie oddała.",
		"Najlepiej biorą, kiedy akurat ziewam.",
		"Mewa znowu patrzy na moje wiadro. Ja patrzę na mewę.",
		"Cierpliwość to też przynęta.",
		"Policzyłem ryby na suszarni. Mewa też policzyła.",
	],
	&"net_house": [
		"W sieci są same dziury, a jednak działa.",
		"Na lądzie kołysze bardziej niż na morzu, mówię wam!",
		"Morze dziś w dobrym humorze. My też.",
		"Jeszcze jeden węzeł i… nie, to był mój rękaw.",
		"Prawdziwy wilk morski! Choroba morska? Jaka choroba…",
	],
	&"boat_name": [
		"Jak ktoś pyta, gdzie pracuję, mówię po prostu: „{kuter}”.",
		"„{kuter}” to najładniejszy kuter na tym wybrzeżu. Inne się nie liczą.",
		"Wiecie, kto wymyślił nazwę „{kuter}”? Ktoś z fantazją!",
		"Kto umie wiązać węzły, tego „{kuter}” zawsze przygarnie.",
	],
	&"hunter_lodge": [
		"Szedł[em|am] cicho jak cień. Cień, który nadepnął na gałąź.",
		"Sarna mnie zauważyła i jeszcze się ukłoniła.",
		"Tropy świeże. Albo to moje.",
		"Las ma sto oczu. Dobrze, że nie wszystkie głodne.",
		"Zając wygrał. Szanuję.",
		"Biorę tylko tyle, ile trzeba. Las pamięta.",
	],
	&"gatherer_hut": [
		"Jedna do kosza, jedna do buzi. Taki podatek.",
		"Ten grzyb jest dobry. Tamten też, ale tylko raz.",
		"Jagody nic nie widziały i nic nie powiedzą.",
		"Kosz pełny, a kolana zielone. Udany dzień!",
		"Zioła na sen, zioła na katar. Na teściową jeszcze szukam.",
	],
	&"tannery": [
		"Zapach? Jaki zapach?",
		"Do mnie nikt nie wpada bez zapowiedzi. Ani z zapowiedzią.",
		"Skrobię, moczę, suszę. I wietrzę. Głównie wietrzę.",
		"Pół życia nad kadzią, a cera jak u młodzika.",
		"Ta skóra poleży, odpocznie i będzie z niej but.",
		"Mewy omijają mnie szerokim łukiem. Rozumiem je.",
	],
	&"shoemaker": [
		"Szewc bez butów chodzi, ale to się zmieni.",
		"Lewy, prawy, lewy… Zaraz, znowu dwa lewe?",
		"Skrzypi? To znaczy, że nowy.",
		"Gwoździk w but, nie w palec. Zasada numer jeden.",
		"Poznaję ludzi po butach. Twarze mi się mylą.",
		"Ten but jeszcze zatańczy na święcie plonów.",
	],
	&"tailor": [
		"Szyję po turecku. Nogi śpią, ręce nie.",
		"Igła w stogu siana? U mnie igła w kanapce.",
		"Dwa razy mierz, raz tnij, trzy razy przeszywaj.",
		"Ten kożuch jest ciepły jak pozdrowienia od babci.",
		"Proszę wciągnąć brzuch. Nie, to nie dla mnie, to dla guzików.",
		"Przed zimą wszyscy mnie nagle lubią.",
	],
	&"cold": [
		"Brrr! Nawet mój cień szczęka zębami.",
		"Chucham, chucham i nic. Chyba mam zimny oddech.",
		"Kożuch by się przydał. Albo dwa. Jeden na drugi.",
		"Tupię, bo zimno. Tańczę, bo jeszcze zimniej.",
		"Pracowa[łbym|łabym] szybciej, ale palce poszły do domu.",
		"Wąsy mi zamarzły! A, nie, to szalik.",
	],
	&"at_fire": [
		"Ogniu, przyjacielu, nigdzie się nie wybieraj.",
		"Przód już ciepły. Teraz obrót.",
		"Jeszcze minutkę. Mówił[em|am] tak godzinę temu, ale teraz naprawdę.",
		"Palce wróciły! Wszystkie dziesięć, liczone.",
	],
	&"to_coat": [
		"Idę po kożuch! Zimo, bój się.",
		"Do krawca, zanim zamarznę na pomnik.",
		"Podobno mierzą za darmo. Byle nie zimnymi rękami.",
	],
	&"new_coat": [
		"Ciepło jak w piecu, a wygląda lepiej.",
		"Teraz to mróz niech się ubiera.",
		"Mam kieszenie! Będę w nich trzymać ręce. I kanapki.",
		"Wyglądam jak niedźwiedź. Zadowolony niedźwiedź.",
	],
	&"no_shoes": [
		"Kamyk. W bucie. Znowu ten sam.",
		"Mój paluch wygląda na świat. Podoba mu się.",
		"Te buty przeszły pół świata. I to widać.",
		"Prawy but przepuszcza wodę. Lewy ją zatrzymuje.",
		"Podeszwa odeszła. Nawet się nie pożegnała.",
		"Przydałby się szewc. Moje buty już się śmieją.",
	],
	&"to_shoes": [
		"Idę po buty! Stare proszą o emeryturę.",
		"Do szewca! Jeszcze tylko tych parę kamyków.",
		"Nowe buty, now[y|a] ja. No, od kostek w dół.",
	],
	&"new_shoes": [
		"Jak ulał! I nic nie uwiera.",
		"Skrzypią! Słyszysz? Moje!",
		"Teraz nawet kałuże mają dla mnie szacunek.",
		"Nie patrz mi w oczy, patrz na buty.",
		"Aż szkoda w nich chodzić. Ale spróbuję.",
	],
	&"field": [
		"Zboże rośnie samo. Ale przy mnie rośnie grzeczniej.",
		"Wrony znają mnie już z daleka. I wcale się nie boją.",
		"Ziemia pod paznokciami to znak dobrego gospodarza.",
		"Posieję, poczekam, pogadam z chmurami.",
		"Kiedyś to wszystko będzie bułką. Wzruszające.",
	],
	&"garden": [
		"Rozmawiam z marchewką. Ona przynajmniej nie przerywa.",
		"Tę dynię podlewam sercem. No i konewką.",
		"Cebula mnie wzrusza. Za każdym razem.",
		"Im mniejsza marchewka, tym mocniej się trzyma.",
		"Wrona siedzi na strachu na wróble. Chyba się polubili.",
		"Rzepa rośnie, jak chce. Mamy ze sobą wiele wspólnego.",
	],
	&"orchard": [
		"Jedno jabłko do skrzynki, jedno do… też do skrzynki. No dobrze, nie zawsze.",
		"Drabina stoi prosto. To jabłoń jest krzywa.",
		"Posadził[em|am] patyk, a wyrosło drzewo. Magia!",
		"Najlepsze jabłka wiszą zawsze o jeden szczebel wyżej.",
		"Z robaczkiem? To znaczy, że smaczne.",
		"Wiosną tu tak ładnie, że zapominam, po co tu przysz[edłem|łam].",
	],
	&"hop_garden": [
		"Tu na górze jest zupełnie inna pogoda.",
		"Na szczudłach nikt mi nie mówi, że jestem nisk[i|a].",
		"Chmiel rośnie szybciej, niż ja go wiążę.",
		"Schodzenie jest łatwe. Tylko lądowanie trzeba poćwiczyć.",
		"Szyszka do kosza, szyszka do kosza, listek do… eee, kosza.",
		"Pięknie pachnie. Aż się chce zdrzemnąć.",
	],
	&"mill": [
		"Wszystko się kręci. I dobrze!",
		"Nie posiwiał[em|am]. To mąka.",
		"Mielę ziarno, a czasem też językiem.",
		"Śmigła się kręcą, a mnie kręci się od nich w głowie.",
	],
	&"bakery": [
		"Pierwszy bochenek zawsze znika. Nie wiem jak. Chrup.",
		"Kto wstaje najwcześniej? Piekarz. Kto pierwszy śpi? Też piekarz.",
		"Dobry chleb puka, kiedy się w niego puka.",
		"Ciasto dziś rośnie jak nasza {osada}!",
		"Zapach robi za mnie całą reklamę.",
	],
	&"storehouse": [
		"Wszystko policzone! Oprócz tego, czego nie policzył[em|am].",
		"Nie zgubione, tylko bardzo dobrze schowane.",
		"Mam tu porządek, tylko innym trudno go zauważyć.",
		"Noszę i noszę, a ręce coraz dłuższe.",
		"Tych desek nie ruszam. Kot na nich śpi.",
		"Kot też jest na stanie. Sztuk: jeden.",
	],
	&"granary": [
		"Kot jest tu kierownikiem. Ja tylko noszę worki.",
		"Mysz? Jaka mysz? Kocie, słyszał[eś|aś]?",
		"Przeliczył[em|am] ziarna. No, prawie wszystkie. No, jedną garść.",
		"Jedną ręką szufluję, drugą głaszczę. Fachowiec!",
		"Pełny spichlerz, spokojna zima, gruby kot.",
		"Zboże trzeba przewracać, żeby się nie nudziło.",
		"Kto spał w mące? Są ślady. Małe, okrągłe.",
	],
	&"coop": [
		"Proszę się nie pchać, ziarna starczy dla wszystkich!",
		"Ta biała mnie lubi. Ta ruda tylko udaje, że mnie nie zna.",
		"Kogut wstaje przede mną. I musi o tym opowiedzieć.",
		"Liczę kury do snu. Zasypiam pierwsz[y|a].",
		"Co było pierwsze, jajko czy kura? U nas skrzynka ze statku.",
		"Jajko jeszcze ciepłe. Dziękuję, droga pani.",
		"Do ogródków nie wchodzą. Prawie nigdy. Prawie.",
	],
	&"sheep_pasture": [
		"Raz, dwa, trzy… Nie, tę już liczył[em|am].",
		"Liczenie owiec to moja praca. Proszę mnie budzić na obiad.",
		"Baran uważa, że to on tu rządzi. Nie wyprowadzam go z błędu.",
		"Ostrzygł[em|am]! Wszystkie równo. Prawie wszystkie. Tylną stronę.",
		"Trawa zielona, owce białe, kij prosty. Dobry dzień.",
		"One naprawdę chodzą za mną? A może to ja chodzę przed nimi…",
		"Siano na zimę samo się nie ususzy. Sprawdzał[em|am].",
	],
	&"pig_pen": [
		"Uwaga pod nogi! Nie wy. Ja.",
		"Prosię przebiegło mi między nogami. Znowu. To chyba sport.",
		"Czyste nie będą. Szczęśliwe owszem.",
		"Knur ma dziś humor. Dostał podwójne drapanie.",
		"Obierki dla nich, marchewka dla mnie. No dobrze, pół marchewki.",
		"Mył[em|am] buty rano. Nie wiem po co.",
		"One leżą w błocie, a ja pracuję. Kto tu jest mądrzejszy?",
	],
	&"cow_pasture": [
		"No chodź. No proszę. No… to może ja poczekam.",
		"Ciągnął[em|am] ją godzinę. Potem pokazał[em|am] siano.",
		"Ona żuje, ja myślę. Razem dajemy radę.",
		"Dzień dobry, zimne ręce, przepraszam bardzo.",
		"Łaciata patrzy na mnie z wyrzutem. Spóźnił[em|am] się dwie minuty.",
		"Mleko prosto od krowy. Bliżej się nie da.",
		"Cielę zjadło mi wstążkę od fartucha. Smakowała.",
	],
	&"dairy": [
		"Mieszam w lewo. W prawo wychodzi kwaśny.",
		"Dziury w serze? U nas pełny ser. Dziury są w drodze.",
		"Ten krąg jest gotowy. Ten też. Ten jeszcze się zastanawia.",
		"Próbuję tylko dla jakości. Trzeci raz dla pewności.",
		"Ser lubi ciszę, chłód i komplementy.",
		"Z mleka robię ser. Z czasu robię dobry ser.",
		"Prasa skrzypi, ser milczy. Tak ma być.",
	],
	&"apiary": [
		"Spokojnie, dziewczyny. To tylko ja i mój dymek.",
		"Trzydzieści tysięcy pracownic i żadna nie prosi o urlop.",
		"Mówię do nich szeptem. Odpowiadają chórem.",
		"Ta mnie lubi. Ta też. Ta… auć. Ta się waha.",
		"Miód lipowy, miód leśny i miód „nie wiem, skąd to przyniosły”.",
		"Bzz? Bzz. No, i jesteśmy umówieni.",
		"W tej kłodzie mieszkały pierwsze. To one nas przyjęły, nie my je.",
		"Kto wyjada z garnka? Niedźwiedź nie. Niedźwiedź by zapytał.",
	],
	&"storm": [
		"Wieje tak, że kapelusz ma już własne plany.", "Trzymam się płotu. Płot trzyma się mnie.", "Mewy schowane. To ja też bym się schował.",
		"Morze dziś w złym humorze. Nie zaczepiam.", "Deszcz pada w bok! Kto to widział?", "Statki w porcie, a ja na dworze. Kto tu jest mądrzejszy?",
		"W taką pogodę nawet zupa faluje.", "Rano pójdę na plażę. Po sztormie zawsze coś leży."],
	&"amber_seek": [
		"Szukam bursztynu! Na razie mam piasek w bucie.", "To kamyk. To też kamyk. O! …kamyk.", "Jak znajdę z muchą, dam jej imię.",
		"Morze zgubiło, ja znalazłem!", "Świeci! Świeci! To MOJE!", "Mama mówi, że to żywica. A ja mówię, że skarb.",
		"Bucik mokry, ale bursztyn suchy!", "Ten wygląda jak pierniczek. Nie jest."],
	&"amber_home": [
		"Niosę kawałek słońca. Proszę się odsunąć!", "Trzy bursztyny! Czwarty był kamykiem, ale ładnym.", "Uwaga, idzie skarb!",
		"W środku siedzi komar. Śpi już bardzo długo."],
	&"truffle_walk": [
		"Kto tu kogo prowadzi na spacer? No właśnie.",
		"Szukaj, malutka, szukaj! No dobrze… szukaj, duża.",
		"Ona ma nos. Ja mam koszyk. Razem jesteśmy fachowcem.",
		"Powoli! Powoli! Ona nie zna słowa „powoli”.",
		"Coś czuje. Albo truflę, albo moją kanapkę.",
		"Sąsiad ma psa na smyczy. Ja mam klasę.",
	],
	&"truffle_eaten": [
		"Była trufla. Była. Trwało to krótko.",
		"Zjadła i patrzy, jakbym to był[|a] ja.",
		"Mlaska z wielkim znawstwem. Przynajmniej wiem, że dobra.",
		"Następna jest moja. Umówiliśmy się. Chyba.",
	],
	&"bear_keeper": [
		"Brakuje jednego garnka. A na trawie odcisk wielkiego siedzenia.",
		"Miś był. Zostawił porządek i kłaczek futra. Uznaję to za zapłatę.",
		"Miska by wystarczyła, ale on woli garnek. Na nosie.",
		"Jeden garnek dla misia, reszta dla nas. Uczciwa umowa.",
	],
	&"bear_talk": [
		"Podobno miś ma słodki ząb. Wszystkie pozostałe też.",
		"Miś szedł przez łąkę z garnkiem na nosie! I udawał, że go nie ma.",
		"Miś boi się nas bardziej niż my jego. A my… nie rozmawiajmy o tym.",
	],
	&"bees_sleep": [
		"Ciii. Śpią. Śni im się lipa.",
		"Zimą pszczoły tulą się w kulkę. Rozsądne stworzenia.",
		"Przykładam ucho do ula. Mruczy. Czyli wszystko dobrze.",
	],
	&"tavern": [
		"Kto nie płaci? Nasi. Kto płaci? Morze.",
		"Tacę niosę jak jajko. Bardzo mokre jajko.",
		"Papuga dostaje bułkę. To znaczy, sama ją sobie dostaje.",
		"Marynarz mówi, że ryba była TAKA. Wczoraj była o połowę mniejsza.",
		"Dolewam, wycieram, słucham. Głównie słucham.",
		"Zamykamy o jedenastej! Papuga nie, papuga śpi, kiedy chce.",
		"Piana na dwa palce. Na czyje palce, nie pytaj.",
	],
	&"lamplighter": [
		"Jedna, druga, trzecia… i proszę nie zagadywać, bo zacznę od nowa.",
		"Bez kapelusza też zapalę. Ale bez kapelusza to nie to samo.",
		"Każda latarnia ma imię. Ta tutaj to Mruga.",
		"Statki trafiają do domu, bo ja trafiam w knot.",
		"Tyczka długa, wieczór krótki, kolana już nie te. Idziemy!",
		"Dzień dobry, wieczór! Zaraz będzie jaśniej.",
		"Gwiazdy ktoś zapala za mnie. Bardzo miło z jego strony.",
	],
	&"mending": [
		"Dziura w sieci to też sieć, tylko bardziej gościnna.",
		"Oczko, supeł, oczko, supeł, ziewnięcie. To nadal supeł.",
		"Ryby ją przegryzły. Albo ja usiadłem. Śledztwo trwa.",
		"Cerowanie na słońcu to prawie odpoczynek. Nie mówcie nikomu.",
		"Tą igłą można zszyć wszystko. Nawet dwóch rybaków, sprawdzone.",
		"Morze poczeka. Sieć z dziurą też, ale nie powinna.",
	],
	&"rested": [
		"Wczoraj wieczór był taki, że dziś robota sama idzie!",
		"W nogach mam jeszcze jeden taniec. Przyda się do roboty.",
		"Człowiek posiedzi z ludźmi i od razu lżejszy.",
		"Nucę od rana. Nie pytajcie co, znam tylko refren.",
		"Wyspany nie jestem, ale za to w jakim humorze!",
	],
	&"fish_market": [
		"Świeża ryba! Jeszcze wczoraj miała plany!",
		"Ta ma szczere spojrzenie. Bierzcie tę.",
		"Mewa numer dwa znów udaje, że podziwia widoki.",
		"Ładnie poukładane, głowa do głowy. Ryby lubią porządek.",
		"Nie, ta duża na szyldzie nie jest na sprzedaż. Jest z drewna.",
		"Dzwon był? Był! To kupujemy, kochani, kupujemy!",
		"Dla sąsiadów za darmo. Dla mew też, ale to nie mój pomysł.",
	],
	&"harbour_office": [
		"Żagiel na horyzoncie! Nie, chwila. Mewa.",
		"Morze na miejscu. Wpisuję do dziennika.",
		"Przez lunetę widzę wszystko. Nawet, kto podjada w spichlerzu.",
		"Jeszcze raz [przetarłem|przetarłam] tablicę. Jest teraz bardzo czysta i bardzo pusta.",
		"Schodów mam dwadzieścia osiem. Liczę codziennie, na razie się zgadza.",
		"Spokojnie na wodzie. Podejrzanie spokojnie. Ładnie spokojnie.",
		"Kapelusz mam taki, żeby statki wiedziały, do kogo machać.",
	],
	&"welcome": [
		"Witamy w porcie! Proszę nie karmić mew, one już jadły.",
		"Nazwa statku? Ładna. A przez ile „ż”?",
		"Bandera zgadza się z książką. Miło powitać!",
		"Zapisane, przybite, witamy na lądzie!",
	],
	&"scout": [
		"Mapa jest pusta. To dobrze, mniej do noszenia.",
		"Koc jest, chleb jest, rozsądek został w domu.",
		"Idziemy tam, gdzie kończy się mapa. Czyli za tamten krzak.",
		"Jak zobaczę smoka, to go tylko narysuję.",
		"Trzy razy sprawdzałem sznurówki. Można ruszać.",
	],
	&"mover": [
		"Wzięłam wszystko oprócz dachu.",
		"Nowy brzeg, nowi sąsiedzi. Czyli ci sami.",
		"Kto zabrał czajnik? Kto NIE zabrał czajnika?",
		"Będzie pięknie. A jak nie, to zbudujemy.",
		"Mewa mówi, że zna drogę.",
	],
	&"scout_home": [
		"Wróciliśmy! Świat jest duży i ma pagórki.",
		"Nogi mam o pół głowy krótsze.",
		"Byliśmy tak daleko, że nawet mewy pytały o drogę.",
		"Mam szkic, trzy pęcherze i świetny humor.",
	],
	&"market_guest": [
		"Poproszę tę, co się uśmiecha.",
		"Miały być dwie. No dobrze, ta trzecia też ładna.",
		"Pilnuję koszyka. Z góry patrzy mewa i coś liczy.",
		"Ryba na kolację, a z ości zrobi się zupę. Plan idealny.",
		"Tylko nie tę, ona na mnie patrzy.",
	],
	&"market_child": [
		"Mama mówiła: rybę, nie mewę. [Zapamiętałem|Zapamiętałam]? Rybę!",
		"Mogę wziąć tę z dziwną miną?",
		"Mewa się na mnie gapi. Ja na nią też.",
		"Jestem na zakupach. [Sam|Sama]! To znaczy z koszykiem.",
	],
	&"market_home": [
		"Szybko do domu, zanim mewy zobaczą.",
		"Dziś u nas pachnie morzem. I cebulką.",
		"Najświeższa! Prawie sama szła obok.",
		"Kto złowił, ten zuch. Kto usmaży, ten bohater.",
	],
	&"tavern_guest": [
		"Karczma to jedyne miejsce, gdzie słucham skrzypiec z bliska.",
		"Ten marynarz był wszędzie! Tylko nie umie powiedzieć gdzie.",
		"Czy ktoś widział moją bułkę? I dlaczego papuga ma okruszki?",
		"Jeszcze jeden taniec i do domu. No, dwa.",
		"Za wiatr w żagle! Cudze żagle, ale zawsze.",
		"Siedzę, patrzę na wodę, nic nie muszę. Polecam.",
	],
	&"inn": [
		"Szarlotka stygnie. Wszyscy udają, że nie widzą.",
		"Kto wygrał w warcaby? Obaj. Od trzydziestu lat.",
		"Dziadek śpi w fotelu. Ciszej z tymi skrzypcami!",
		"Znowu brakuje kubków. Aha. Wieża.",
		"Za darmo, ale kubek proszę oddać.",
		"Piec w piekarni gorący, plotki też.",
	],
	&"inn_guest": [
		"Osiem kręgli! Ten dziewiąty mnie nie lubi.",
		"Nie śpię. Pilnuję fotela.",
		"Myślę nad ruchem. Od wczoraj.",
		"Pod lipą to i milczeć jest o czym.",
		"Jeszcze jeden taniec. Buty mówią, że nie, ale kto by słuchał butów.",
		"Najlepsze w pracy jest to, że po niej jest gospoda.",
		"Przyszedłem na chwilę. Trzecią chwilę.",
	],
	&"inn_child": [
		"Nie dmuchaj! To jest wieża!",
		"Sok z jabłek! Jak u dorosłych, tylko lepszy.",
		"Dziadek chrapie w rytm muzyki.",
		"Jeszcze nie jest późno. Jest dopiero trochę ciemno.",
		"Czy szarlotka to też obiad?",
	],
	&"brewery": [
		"Próbuję. To nie jest picie, to jest kontrola jakości.",
		"Hmm… hmm… hmm. Dobre. Ale muszę się upewnić.",
		"Beczka toczy się sama. Ja ją tylko przekonuję.",
		"Jabłka się śmieją, dopóki nie zobaczą prasy.",
		"Mieszam od rana. Kocioł też już jest zmęczony.",
		"Woda, ziarno, chmiel i święty spokój. Cały przepis.",
		"Chodzę w kółko i jeszcze mi za to dziękują!",
		"Każda beczka ma charakter. Ta tutaj jest uparta.",
	],
	&"cart_shed": [
		"Koło skrzypi, bo lubi śpiewać.",
		"Kto pcha, ten jedzie. No, prawie.",
		"Po drodze to jest bajka. Po dziurach to jest ballada.",
		"Z drogi! Wiozę coś ważnego. Chyba.",
	],
	&"shipyard": [
		"Statek to taki dom, tylko bardziej niecierpliwy.",
		"Jeśli będzie pływał, to znaczy, że dobrze przybił[em|am].",
		"Żadnej dziury! No, poza tymi zaplanowanymi.",
		"Smoła pachnie przygodą. I trochę moim płaszczem.",
		"Deska po desce i nagle: okręt! Za każdym razem mnie to dziwi.",
	],
	&"big_shipyard": [
		"Chodzę w kole od rana. Widoki się nie zmieniają.",
		"Ten okręt jest większy od mojego domu. I ma lepszy taras.",
		"Tnij prosto, mówili. Drzewo miało inne zdanie.",
		"Kowal mówi, że gwoździ starczy. Zawsze tak mówi.",
		"Jak to zwodujemy, morze się podniesie!",
	],
	&"harbour_store": [
		"Toczę, co się da. Resztę pcham.",
		"Beczka zawsze stacza się w stronę wody. Zawsze.",
		"Koga czeka, bryg czeka, a taczka skrzypi po swojemu.",
		"Ostrożnie z serem, jest starszy, niż wygląda!",
		"Wszystko policzył[em|am]. Dwa razy wyszło inaczej, więc wziął[em|ęłam] średnią.",
	],
	&"harbour_crane": [
		"Przeszed[łem|łam] dziś dwie mile i nadal jestem na nabrzeżu.",
		"W prawo! Nie, w twoje prawo!",
		"To koło jest jak życie: kręci się, byle nie stawać.",
		"Podniesiemy wszystko. Z odkładaniem bywa różnie.",
		"Mewa siada na haku i myśli, że to dla niej.",
	],
	&"no_trade": [
		"Mam dziś wolne ręce. I wolną głowę.",
		"Chętnie coś zrobię. Tylko niech ktoś powie co!",
		"Umiem prawie wszystko. Reszty nauczę się po drodze.",
		"Dziś odpoczywam na zapas.",
		"Szukam zajęcia. Najlepiej takiego blisko domu.",
		"Pomagam, gdzie trzeba. A teraz pomagam trawie się nie nudzić.",
	],
	&"elder": [
		"Za moich czasów pod górkę było w obie strony.",
		"Kolano mówi, że będzie deszcz. Kolano kłamie od lat.",
		"Tę historię już opowiadał[em|am]? To opowiem jeszcze raz!",
		"Tempo mam spokojne. Widoki też lepsze.",
		"Młodzi pędzą. A ja i tak będę na kolacji pierwsz[y|a].",
		"Pamiętam, jak tu była sama trawa.",
	],
	&"child": [
		"A dlaczego morze jest mokre?",
		"Jak urosnę, będę kapitanem! Albo mewą.",
		"Goń mnie! No goń!",
		"Znalazł[em|am] żuka! Ma na imię Kapitan.",
		"Ja się wcale nie pobrudził[em|am]. To cień.",
		"Umiem liczyć do stu! Raz, dwa, siedem, sto!",
		"Mama mówi, że jeszcze pięć minut. To ile to bajek?",
		"To nie kałuża, to ocean!",
	],
	&"baby": ["Gu-gu!", "Ba! Baba! Ryba!", "Aga-bu!", "Mewa! Mewa! Mewa!", "Nie."],
	# --- what is going on ---
	&"asleep": ["Zzz…", "Chrrr…", "Mmm… chlebek…", "Zzz… taaaka ryba…", "Jeszcze chwilkę…", "Zzz… nie moja kolej…"],
	&"hungry": [
		"Burczy mi w brzuchu. Myślał[em|am], że to grzmot.",
		"Zjadł[|a]bym konia. Ale szkoda konia.",
		"Trochę tu głodno. Przydałoby się więcej jedzenia.",
		"Śnił mi się bochenek. Zjadł[em|am] go przed przebudzeniem.",
	],
	&"food_low": [
		"W spiżarni słychać echo. Trochę mnie to martwi.",
		"Może by tak więcej rybaków? Tylko głośno myślę.",
		"Zapasy topnieją szybciej niż śnieg.",
		"Ktoś powinien pomyśleć o jedzeniu. Patrzę w górę i nic nie mówię.",
	],
	&"no_home": [
		"Namiot przewiewny. Zwłaszcza kiedy nie powinien.",
		"Spanie pod gwiazdami jest piękne. Ale dach też bywa piękny.",
		"Rodzina {rodzina} przyjmie dom. Może być mały!",
		"Najbardziej lubię deszcz, kiedy słucham go spod dachu.",
	],
	&"no_input": [
		"Ręce gotowe, tylko nie mam z czego robić.",
		"Czekam na surowce. Już je prawie słyszę.",
		"Gdyby stanie było towarem, mielibyśmy pełny magazyn.",
	],
	&"no_trees": [
		"Drzewa się skończyły. Przysięgam, wczoraj tu były!",
		"Drwal bez lasu to po prostu ktoś z siekierą.",
		"Trzeba poczekać, aż odrosną. Śpiewam im na zachętę.",
	],
	&"output_full": [
		"Pełno po sufit! Niech ktoś to wreszcie zabierze.",
		"Robię szybciej, niż oni noszą. Chwalę się i narzekam.",
		"Nie ma już gdzie kłaść. Próbował[em|am] nawet na głowie.",
	],
	&"no_game": [
		"Zwierzyna gdzieś poszła. Chyba na urlop.",
		"Cicho w lesie. Aż za cicho.",
		"Dajmy lasowi odpocząć. I moim nogom.",
	],
	&"closed": [
		"Zamknięte. Pilnuję, żeby nikt przypadkiem nie pracował.",
		"Kazali czekać, to czekam. Idzie mi znakomicie.",
		"Przerwa bez końca? Podejrzanie przyjemna.",
	],
	&"carry": [
		"Ciężkie! Ale nie narzekam. No, troszeczkę.",
		"Nie pytaj. Niosę.",
		"Jeszcze kawałek, jeszcze kawałek…",
		"Uwaga, idę i nic nie widzę!",
		"Kto to pakował? A, ja.",
	],
	&"bring_fish": [
		"Świeżutkie! Jeszcze trochę obrażone.",
		"Kolacja idzie! A właściwie ja z nią idę.",
		"Śliskie to i jeszcze mruga.",
	],
	&"bring_wood": ["Z lasu prosto na podwórko!", "Kiedyś to miało liście i spokój.", "Drzewo waży tyle samo na leżąco. Sprawdził[em|am]."],
	&"stroll": [
		"Idę bez celu i jestem prawie na miejscu.",
		"Ładnie tu. Dobrze, że przypłynęliśmy.",
		"Nogi same niosą. Ja tylko patrzę, gdzie.",
		"{osada} ma najlepsze powietrze. Pachnie rybą, ale najlepsze.",
		"Policzył[em|am] dziś mewy. Dwa razy wyszło inaczej.",
		"Ten kamyk leżał tu wczoraj. Znamy się.",
		"Zgubił[em|am] się. Na własnym podwórku.",
		"Lubię tak stać i wyglądać na zajęt[ego|ą].",
	],
	&"rain": [
		"Nie jestem z cukru. Ale i tak przyspieszę.",
		"Woda z góry, woda z dołu. Prawie jak na statku!",
		"Kaptur działa. Buty mają inne zdanie.",
		"Pada! Pola piją, a ja razem z nimi.",
		"Wczoraj podlewał[em|am]. Oczywiście, że wczoraj.",
		"Mówił[em|am], że będzie padać. Mówię tak codziennie.",
	],
	&"rain_home": [
		"Słyszysz, jak bębni? Najlepsza muzyka to ta zza okna.",
		"Pada, a ja pod dachem. Mały sukces, ale mój.",
		"Jedna kropla spadła mi na nos. Dach i ja musimy porozmawiać.",
		"Jak przestanie, to wyjdę. Nie ma pośpiechu!",
	],
	&"rain_child": [
		"Kałuża! Nie, WIELKA kałuża!",
		"Chlup! Jeszcze raz! Chlup!",
		"Mam mokro w bucie. W drugim też. Super!",
		"Mama mówiła, żeby nie skakać. Ja tylko głośno chodzę.",
		"To nie kałuża. To morze, a ja jestem statkiem!",
	],
	&"after_rain": [
		"Pachnie mokrą ziemią. Mógł[|a]bym to jeść. Prawie.",
		"Omijam kałuże. Kałuże omijają mnie rzadziej.",
		"Po deszczu wszystko jest nowe. Nawet błoto.",
		"Świnie dziś takie szczęśliwe, że aż zazdroszczę.",
	],
	&"home_garden": [
		"Płotek stoi. Teraz jeszcze przekonać ślimaki.",
		"To jest chwast. A to? To chyba… też już nie.",
		"Podlewam. Chmury, patrzcie i uczcie się.",
		"Sąsiad ma wyższe słoneczniki. Na razie.",
		"Mały ogródek, a kolana czują go jak pole.",
		"Zawsze zamykam furtkę. No, prawie zawsze.",
	],
	&"bench": [
		"Usiad[łem|łam] tylko na chwilę. To było przed południem.",
		"Własna ławka! Skrzypi, ale skrzypi po naszemu.",
		"Drugiej skarpety nie ma. I nigdy nie było.",
		"Pranie schnie samo. Najlepszy pracownik w całym domu.",
		"Pilnuję doniczek. Na razie nigdzie nie uciekają.",
		"Stąd widać wszystko. Zwłaszcza sąsiadów.",
	],
	&"break": [
		"To nie lenistwo, to przerwa. Jest różnica!",
		"Nabieram sił. Bardzo dokładnie.",
		"Pięć minut. Albo piętnaście. Kto by liczył.",
		"Plecy powiedziały „stop”, a ja ich słucham.",
	],
	&"harbour": [
		"Mógł[|a]bym tak patrzeć na morze do kolacji.",
		"Te mewy mają lepsze życie niż niejeden król.",
		"Kiedyś wsiądę na statek. Ale najpierw obiad.",
		"Tamta mewa ukradła mi kanapkę. Pamiętam ją.",
		"Morze szumi, a człowiek od razu mądrzejszy.",
	],
	&"ship_here": [
		"„{statek}” w porcie! Ciekawe, co przywieźli.",
		"Ale maszty! Jeden, dwa… wszystkie!",
		"Marynarze mówią, że u nas ładnie. Wiadomo.",
		"Podobno „{statek}” widział wieloryba. Statki tak mówią.",
	],
	&"ship_sighted": [
		"Żagle na horyzoncie! Statek!",
		"Płynie! Płynie! Idę zająć dobre miejsce.",
		"Widzisz? Tam! Nie, bardziej tam!",
	],
	&"trade_left": [
		"Popłynęła! Oby nie pomyliła kontynentów.",
		"Nasze towary jadą w świat. Ja był[em|am] najdalej za stodołą.",
		"Za to złoto kupimy… no, na pewno coś mądrego.",
	],
	&"ferry": [
		"Statek od naszych! Ciekawe, czy pamiętali o serze.",
		"Rozładunek! Kto udaje, że wiąże but, ten nosi pierwszy.",
		"U nich podobno pada. U nas też, ale ładniej.",
		"Kuzyn napisał list. Na desce. Bo i tak ją wieźli.",
	],
	&"movers_came": [
		"Nowi sąsiedzi! Upiekę coś. Albo pożyczę coś, co ktoś upiekł.",
		"Witamy! Namioty po lewej, widoki po prawej.",
		"Mówią, że przypłynęli dla klimatu. Zobaczymy zimą.",
	],
	&"trade_back": [
		"Wrócili! I nawet nie zjedli całego zysku!",
		"Słyszycie? Tak brzęczy dobry interes.",
		"Złoto przypłynęło. Nagle każdy ma czas pomóc przy rozładunku.",
	],
	&"mail_back": [
		"Poczta! Oby to nie był rachunek za ten kontynent.",
		"Ciekawe, kto pisze. Ja bym napisał[|a], ale nie mam do kogo.",
		"Dzwonią! Albo listy, albo obiad. Jedno i drugie dobre.",
	],
	&"guest": [
		"Obcy statek! Szybko, wszyscy udajemy, że tu zawsze jest tak ładnie.",
		"Ciekawe, jak się u nich mówi „dzień dobry”. Spróbuję głośniej.",
		"Widzieliście tę banderę? Nasza ładniejsza, ale nie mówcie im.",
		"Podobno za bochenek dają cuda. To ja upiekę dwa cuda.",
		"Kucharz z tego statku pytał o drogę. Do naszej kuchni.",
	],
	&"new_glass": [
		"Szyby! Teraz widać, że trzeba posprzątać.",
		"Pierwszy raz wyglądam przez okno i nie wieje mi w ucho.",
		"Szkło jest świetne. Tylko ptaki mają inne zdanie.",
	],
	&"launch": [
		"Tylko żeby mnie nie ochlapało. Nowe ubranie!",
		"Oby pływał! Bo jak nie, to mamy bardzo drogą ławkę.",
		"Trzymam kciuki, aż mi zbielały.",
	],
	&"feast": [
		"Nogi same tańczą! Proszę ich nie słuchać.",
		"Jeszcze jeden kawałek! Muzyki albo chleba.",
		"Takie święta mogłyby być codziennie!",
		"Kto nie tańczy, ten zmywa!",
		"To najlepszy wieczór w całym roku!",
	],
	&"feast_drinks": [
		"Zdrowie tych, co to zboże zżęli! I tych, co je zmełli!",
		"Tylko łyczek. No dobrze, łyk. No dobrze, kufel.",
		"Za sąsiadów! Za sąsiadki! Za beczkę!",
		"Piana na nosie to też strój odświętny.",
		"Dzieciom soczek, orkiestrze oklaski, mnie kufelek!",
	],
	&"feast_soon": ["Dziś święto plonów! Ćwiczył[em|am] taniec za stodołą.", "Byle do wieczora! Skrzypce już się stroją.", "Mam nadzieję, że starczy chleba. I nóg."],
	&"harvest": [
		"Żniwa! Kto ma ręce, ten na pole!",
		"Kosa śpiewa, plecy płaczą.",
		"Tyle złota i wszystko do zjedzenia!",
		"Zdążymy przed zimą. Zawsze zdążamy. Prawie zawsze.",
	],
	# --- the year and the day ---
	&"spring": ["Wiosna! Nawet stare buty mają ochotę na spacer.", "Wszystko kwitnie, a ja kicham. Pięknie!", "Pachnie ziemią. To dobry znak."],
	&"summer": ["Ciepło! Dziś myślę tylko o cieniu.", "Lato mogłoby trwać dwa razy dłużej.", "W cieniu każda praca jest lżejsza. Zwłaszcza cudza."],
	&"autumn": ["Liście lecą, a nikt ich nie układa. Skandal.", "Jesień pachnie dymem i grzybami. Lubię.", "Trzeba zbierać, zanim zima zapuka."],
	&"winter": [
		"Zzzimno! Para z ust robi mi za towarzystwo.",
		"Szalik to najlepszy wynalazek. Zaraz po zupie.",
		"Śnieg ładny. Zwłaszcza zza okna.",
		"Nos mi zamarzł. Proszę go nie dotykać.",
	],
	&"morning": ["Dzień dobry! Na pewno już dzień?", "Słońce wstało pierwsze. Jak zwykle się popisuje.", "Rano jestem jak chleb: muszę urosnąć."],
	&"evening": ["Na dziś wystarczy. Jutro też jest dzień.", "Ładny zachód. Dali dziś dużo różowego.", "Kolacja, ława i święty spokój. Plan idealny."],
	# --- the family and the settlement ---
	&"partner": [
		"{maz_zona} mówi, że się nie wyspał[em|am]. Po czym to widać?",
		"{maz_zona} śpiewa przy pracy. Udaję, że nie słucham, ale słucham.",
		"Muszę przynieść coś ładnego do domu. {maz_zona} się ucieszy.",
	],
	&"parent": [
		"{dziecko} rośnie szybciej niż zboże!",
		"{dziecko} pyta „dlaczego” od samego świtu.",
		"W domu znalazł[em|am] żuka w bucie. {dziecko} nic nie wie.",
		"Kiedy {dziecko} śpi, cała {osada} słyszy ciszę.",
	],
	&"small": ["Mało nas, ale głośno.", "Znamy się tu wszyscy. Plotki rozchodzą się same.", "Z tego będzie kiedyś miasto. Zobaczycie!"],
	&"big": ["Kiedyś znał[em|am] tu wszystkich. Teraz znam tylko prawie wszystkich.", "{osada} rośnie! Trzeba się wcześniej umawiać na ławkę.", "Tyle ludzi, a sól i tak zawsze u sąsiada."],
	&"built": ["Nowy budynek! Pachnie jeszcze deskami.", "Stoi! I nawet prosto.", "Kto to tak szybko postawił? Brawa!"],
	&"born": ["Słyszeliście? Mamy nowego mieszkańca! Bardzo małego.", "Nowe dziecko w osadzie! Będzie głośniej i weselej."],
	&"couple": ["Będzie wesele? No powiedzcie, że będzie wesele!", "Zawsze mówił[em|am], że do siebie pasują."],
	# --- to the player ---
	&"fourth": [
		"Czasem mam wrażenie, że ktoś przesuwa domy palcem.",
		"Ty tam, na górze. Ładnie nam tu wszystko stoi. Znaczy… dzień dobry!",
		"Czy tylko mnie czas biegnie raz szybciej, a raz wolniej?",
		"Świat na chwilę stanął. Też to czujecie? Nie? No dobrze.",
		"Ktoś nad nami dobrze to wszystko planuje. Tak przynajmniej wygląda.",
		"Wczoraj obrócił mi się cały świat. O dziewięćdziesiąt stopni.",
	],
	&"poked": [
		"No co tam? Pracuję przecież! Prawie.",
		"Hi, hi! To łaskocze!",
		"Ten wielki palec znowu tu jest…",
		"Tak, to nadal ja.",
		"Jeszcze raz i zacznę pobierać opłaty.",
		"Wszystko w porządku tam, na górze?",
	],
}

## Two people talking: [the first says, the second answers].
const TALKS: Dictionary[StringName, Array] = {
	&"any": [
		["Słyszał kto nowinę?", "Nie. Ale chętnie ją powtórzę!"],
		["Jak zdrowie?", "Dziękuję, chodzi samo. Ja za nim."],
		["Ładna dziś pogoda.", "Ładna. Wczoraj też o tym mówiliśmy."],
		["Pożyczył[em|am] ci kiedyś młotek.", "I kiedyś ci go oddam!"],
		["Co dziś na obiad?", "To, co wczoraj. Tylko z optymizmem."],
		["Wracam do pracy.", "Ja też. Zaraz. Za chwilę."],
		["Powiem ci coś w sekrecie.", "Świetnie! Komu mogę powtórzyć?"],
		["Widać po mnie zmęczenie?", "Skąd! Tylko z przodu."],
	],
	&"harbour": [
		["Ta mewa znowu tu jest.", "To inna. Tamta miała bardziej podejrzany wzrok."],
		["Popłyniesz kiedyś w świat?", "A po co? Świat sam do nas przypływa."],
		["Jaka dziś woda?", "Mokra. Ale spokojna."],
	],
	&"winter": [
		["Zimno dziś.", "Zimno. Wczoraj było zimno na próbę."],
		["Ładny szalik!", "Ciepły! A ładny przy okazji."],
	],
	&"rain": [["Pada.", "Myślał[em|am], że to tylko u mnie."], ["Dobrze, że pada, pola się napiją.", "Mój kołnierz już się napił."], ["Skąd tyle wody?", "Z góry. Nie narzekaj, jest za darmo."]],
	&"summer": [["Gorąco!", "Stań w moim cieniu. Policzę tylko połowę."], ["Do żniw daleko?", "Zboże jeszcze się nie zdecydowało."]],
	&"hungry": [["Jadł kto coś dzisiaj?", "Nadzieję. Bez soli."]],
	&"children": [
		["Bawimy się w statek?", "Ja jestem kapitanem! I kotwicą!"],
		["Mój tata jest silniejszy!", "A mój umie gwizdać!"],
		["Kto ostatni, ten śledź!", "Śledzie są szybkie!"],
		["Mam sekret.", "Ja też! Mój to żuk."],
	],
	&"elder": [["Pamiętasz tamtą zimę?", "Pamiętam. Od tamtej pory noszę dwie pary skarpet."], ["Młodzi dziś jacyś szybcy.", "Bo jeszcze nie wiedzą, że zdążą."]],
}

## What cats say to who taps them, and their names.
const CAT_LINES: Array[String] = ["Mrrrrrr…", "Mrrau?", "Mrrr. Mrrr. Mrr.", "Miau. (To znaczy: daj rybę.)", "Mrrr… tylko nie po brzuchu.", "Miau! Drugi raz za darmo nie ma.",
	"…udaję, że cię nie widzę.", "Prrr? Prrr.", "Miau. Pilnuję tu wszystkiego. Śpiąc."]
const PORT_CAT_LINES: Array[String] = ["Mrrr… czy to kuter? Mrrr!", "Tamta mewa jest gruba. Miau.", "Miau. Jedna ryba za wstęp do portu.", "Mrrr. Mewy krzyczą, a ja mam klasę.", "Mrrau? Rybak wraca? Rybak wraca!"]
const CAT_NAMES: Array[String] = ["Kapitan", "Śledzik", "Mąka", "Bosman", "Pani Prezes", "Kluska", "Rufus", "Kotwica", "Pączek", "Admirał", "Szprotka", "Okruszek", "Burczek"]

## Trades by the building: [man, woman].
const TRADES: Dictionary[StringName, Array] = {
	&"woodcutter": ["drwal", "drwalka"], &"sawmill": ["tracz", "traczka"], &"quarry": ["kamieniarz", "kamieniarka"],
	&"fisher_hut": ["rybak", "rybaczka"], &"net_house": ["rybak morski", "rybaczka morska"], &"hunter_lodge": ["myśliwy", "myśliwa"],
	&"gatherer_hut": ["zbieracz", "zbieraczka"], &"field": ["rolnik", "rolniczka"], &"garden": ["ogrodnik", "ogrodniczka"], &"orchard": ["sadownik", "sadowniczka"], &"hop_garden": ["chmielarz", "chmielarka"], &"mill": ["młynarz", "młynarka"],
	&"tannery": ["garbarz", "garbarka"], &"shoemaker": ["szewc", "szewcowa"], &"tailor": ["krawiec", "krawcowa"],
	&"bakery": ["piekarz", "piekarka"], &"storehouse": ["magazynier", "magazynierka"], &"granary": ["spichlerznik", "spichlerzniczka"], &"coop": ["kurnikarz", "kurnikarka"], &"sheep_pasture": ["pasterz", "pasterka"], &"pig_pen": ["świniarz", "świniarka"], &"cow_pasture": ["krowiarz", "krowiarka"], &"apiary": ["pszczelarz", "pszczelarka"], &"dairy": ["serowar", "serowarka"], &"brewery": ["piwowar", "piwowarka"], &"tavern": ["karczmarz", "karczmarka"], &"fish_market": ["sprzedawca ryb", "sprzedawczyni ryb"], &"harbour_office": ["kapitan portu", "kapitanka portu"], &"inn": ["gospodarz", "gospodyni"], &"cart_shed": ["woźnica", "woźniczka"],
	&"harbour_store": ["doker", "dokerka"], &"harbour_crane": ["dźwigowy", "dźwigowa"],
	&"shipyard": ["szkutnik", "szkutniczka"], &"big_shipyard": ["okrętmistrz", "okrętmistrzyni"],
}


static func cat_name(id: int) -> String:
	return CAT_NAMES[posmod(id * 5, CAT_NAMES.size())]


## at_port: numbers of PortCats' walkers lie far below those of cats that live in buildings.
static func cat(id: int, dice: int) -> String:
	var lines := CAT_LINES + PORT_CAT_LINES if id <= -1000000 else CAT_LINES
	return lines[posmod(dice, lines.size())]


## The line as this person says it: the forms for a man or a woman, and the names filled in.
static func spoken(line: String, female: bool, names: Dictionary[String, String] = {}) -> String:
	var out := line
	while true:
		var from := out.find("[")
		var to := out.find("]", from)
		if from < 0 or to < 0:
			break
		var forms := out.substr(from + 1, to - from - 1).split("|")
		var form := forms[1 if female else 0] if forms.size() > 1 else forms[0]
		out = out.substr(0, from) + form + out.substr(to + 1)
	for key: String in names:
		out = out.replace("{%s}" % key, names[key])
	return out


static func trade_of(def_id: StringName, female: bool) -> String:
	var forms: Array = TRADES.get(def_id, ["", ""])
	return forms[1 if female else 0]
