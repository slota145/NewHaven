extends SceneTree
## Writes the data files whose typed dictionaries are awkward to type by hand
## (buildings and game setups). Run once after changing this file:
##   godot --headless --path . -s res://tools/make_data.gd
## The .tres files are the source of truth afterwards; edit them in the inspector or here.


func _initialize() -> void:
	_building(&"house_small", "Mały dom", &"housing", Vector2i(5, 6), {&"wood": 8, &"planks": 4}, 240,
		"Dom dla jednej rodziny (4 miejsca).", Color(0.94, 0.89, 0.78), Color(0.71, 0.26, 0.18), 2.6, true, {}, [4])
	_building(&"house_medium", "Średni dom", &"housing", Vector2i(9, 7), {&"wood": 12, &"planks": 10}, 360,
		"Dom dla rodziny (5 miejsc) z niskim skrzydłem na spiżarnię. Wolny kąt obok skrzydła jest Twój: zmieści się tam droga albo coś małego.", Color(0.92, 0.86, 0.72), Color(0.55, 0.3, 0.2), 2.9, true, {}, [5],
		{"body": Rect2i(3, 0, 6, 7), "gaps": [Rect2i(0, 4, 3, 3)], "door": Vector2i(6, 7),
		"annex": ["skrzydło", {&"wood": 4, &"planks": 4}, 180]})
	_building(&"house_large", "Duży dom", &"housing", Vector2i(9, 8), {&"wood": 16, &"planks": 18}, 480,
		"Duży dom dla licznej rodziny (6 miejsc) z wieżyczką, z której widać, czyj statek płynie.", Color(0.9, 0.9, 0.86), Color(0.3, 0.36, 0.45), 4.7, true, {}, [6],
		{"body": Rect2i(2, 0, 7, 8), "gaps": [Rect2i(0, 0, 2, 4), Rect2i(0, 7, 2, 1)], "door": Vector2i(5, 8),
		"annex": ["wieżyczkę", {&"planks": 6, &"stone": 4}, 240]})
	_building(&"town_house", "Kamienica", &"housing", Vector2i(7, 12), {&"wood": 12, &"planks": 20, &"stone": 12, &"bricks": 30}, 720,
		"Dwa mieszkania, każde dla rodziny do 6 osób, jedno nad drugim. Boczne ściany są gładkie, więc kamienice można stawiać jedna przy drugiej i zrobić z nich ulicę; każda wygląda trochę inaczej. Mury z cegły trzymają ciepło. Kąt podwórka za domem jest Twój. Cegły robi garncarnia na pojezierzu, a do innych osad dowiozą je statki.", Color(0.95, 0.89, 0.76), Color(0.71, 0.26, 0.18), 5.3, true, {}, [6, 6],
		{"gaps": [Rect2i(4, 0, 3, 4)], "door": Vector2i(5, 12), "bricks": true})
	_building(&"woodcutter", "Chata drwala", &"production", Vector2i(8, 5), {}, 180,
		"Drwale ścinają drzewa w okolicy, rąbią je przed chatą i układają pod boczną wiatą: tyle tam leży, ile naprawdę jest. Chata nic nie kosztuje. Ścięte drzewa odrastają po kilku dniach.",
		Color(0.61, 0.43, 0.27), Color(0.6, 0.45, 0.25), 2.6, true,
		{"workers": 2, "outputs": {&"wood": 1}, "time": 110, "harvest": &"tree", "radius": 18,
		"jobs": ["drwal", "drwalka"]}, [],
		{"yard": 1.6, "spots": [Vector3(-0.35, 1.3, 270), Vector3(1.3, 1.35, 180)], "poses": ["split", "bench"],
		"gaps": [Rect2i(5, 3, 3, 2)], "door": Vector2i(2, 5), "body": Rect2i(0, 0, 5, 5),
		"annex": ["wiatę na drewno", {&"wood": 6}, 120]})
	_building(&"sawmill", "Tartak", &"production", Vector2i(11, 10), {&"wood": 16}, 420,
		"Przerabia drewno na deski: z jednej kłody dwie deski. Dwoje traczy tnie kłody na podwórzu, trzeci kręci korbą piły ramowej i odnosi deski pod boczną wiatę.", Color(0.75, 0.56, 0.38), Color(0.66, 0.46, 0.12), 3.6, false,
		{"workers": 3, "inputs": {&"wood": 1}, "outputs": {&"planks": 2}, "time": 90,
		"jobs": ["tracz", "traczka"]}, [],
		{"yard": 4.0, "open": true, "poses": ["saw", "saw_other", "bench"],
		"spots": [Vector3(-1.85, 3.5, 180), Vector3(-1.85, 1.7, 0), Vector3(-2.1, -1.4, 180)],
		"gaps": [Rect2i(8, 6, 3, 4)], "door": Vector2i(4, 10), "body": Rect2i(0, 0, 8, 10),
		"annex": ["wiatę na deski", {&"wood": 6, &"planks": 4}, 180]})
	_building(&"quarry", "Kamieniołom", &"production", Vector2i(8, 8), {&"wood": 12, &"planks": 6}, 420,
		"Kamieniarze wycinają bloki z dużej skały. Postaw go obok niej, a sam się do niej przyklei; przy jednej skale zmieści się kilka. Kamień się nie kończy. Z beczką prochu raz dziennie robią odstrzał: wszyscy za osłonę, palce w uszy i bum, osiem kamieni naraz. Przyda się do nabrzeży.",
		Color(0.6, 0.58, 0.55), Color(0.5, 0.4, 0.3), 2.0, false,
		{"workers": 3, "outputs": {&"stone": 2}, "extra": {&"powder": 2}, "time": 100, "jobs": ["kamieniarz", "kamieniarka"]}, [],
		{"pit": true, "rock": 24, "cut": 14, "fill": 8,
		"spots": [Vector3(-1.9, -1.45, 180), Vector3(0.9, -1.45, 180), Vector3(-2.3, 2.0, 180)], "poses": ["mine", "mine", "bench"]})
	_building(&"fisher_hut", "Chata rybacka", &"food", Vector2i(9, 8), {&"wood": 10, &"planks": 4}, 240,
		"Jedni łowią z wędką na brzegu, drudzy wypływają łódkami. Złowione ryby oprawiają i wieszają na pomoście: tyle tam wisi, ile naprawdę jest. Na niskim brzegu sama ustawi się pomostem nad wodę, a łódki zacumują przy nim.",
		Color(0.42, 0.55, 0.62), Color(0.6, 0.45, 0.25), 2.6, true,
		{"workers": 4, "outputs": {&"fish": 1}, "time": 150, "harvest": &"fish", "radius": 16,
		"jobs": ["rybak", "rybaczka"]}, [],
		{"yard": 3.4, "spots": [Vector3(1.9, 1.85, 180), Vector3(-1.95, 1.1, 0), Vector3(-0.75, 1.1, 0), Vector3(2.35, 3.0, 90)],
		"poses": ["bench", "bench", "bench", "stand"],
		"gaps": [Rect2i(6, 0, 3, 4)], "door": Vector2i(3, 8), "body": Rect2i(0, 0, 6, 8),
		"landing": Rect2i(9, 4, 1, 4), "landing_way": [Vector2i(3, 7), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 7),
			Vector2i(7, 7), Vector2i(8, 7), Vector2i(9, 7), Vector2i(9, 6), Vector2i(9, 5)],
		"annex": ["pomost z suszarnią", {&"wood": 4, &"planks": 4}, 150]})
	_building(&"shipyard", "Stocznia", &"production", Vector2i(16, 14), {&"wood": 30, &"planks": 24}, 480,
		"Tu powstają nasze statki, kutry rybackie, kogi kupieckie i karawelki pocztowe. Postaw ją nad morzem, a sama ustawi się pochylnią do wody: na plaży albo tuż przy kamiennym nabrzeżu. Potem dotknij jej, wybierz statek i nadaj mu imię.",
		Color(0.72, 0.55, 0.38), Color(0.6, 0.45, 0.25), 3.4, true,
		{"workers": 4, "inputs": {&"wood": 4, &"planks": 6}, "time": 240, "jobs": ["szkutnik", "szkutniczka"]}, [],
		{"slip": true, "spots": [Vector3(-2.6, 0, 90), Vector3(2.6, -2, 270), Vector3(-2.6, -3, 90), Vector3(2.6, 2, 270)],
		"poses": ["ship", "ship", "ship", "ship"]})
	_building(&"big_shipyard", "Duża stocznia", &"production", Vector2i(28, 36), {&"wood": 90, &"planks": 90, &"stone": 120}, 1200,
		"Kamienna stocznia na wielkie okręty. Potrzebuje dużo miejsca: tyłem na lądzie, przodem w morzu, a dalej naprawdę głęboka woda. Traczom, kowalowi i cieślom pomaga dźwig z wielkim kołem, w którym ktoś cały dzień chodzi i nigdzie nie dochodzi.",
		Color(0.72, 0.55, 0.38), Color(0.6, 0.45, 0.25), 5.6, true,
		{"workers": 6, "inputs": {&"wood": 14, &"planks": 26}, "time": 480, "jobs": ["okrętmistrz", "okrętmistrzyni"]}, [],
		{"slip": true, "spots": [Vector3(-6.2, -3, 90), Vector3(6.3, -7.5, 0), Vector3(9.3, -11.0, 0), Vector3(8.6, 5, 0), Vector3(8.6, 7, 180), Vector3(-6.2, 3, 90)],
		"poses": ["ship", "ship", "ship", "ship", "ship", "ship"]})
	_building(&"net_house", "Sieciarnia", &"food", Vector2i(8, 10), {&"wood": 14, &"planks": 12}, 300,
		"Dom rybaków morskich. Załoga wypływa kutrem na głęboką wodę, zarzuca sieć, a potem nosi ryby w koszach na brzeg. Potrzebny jest kuter ze stoczni i pomost przy głębokiej wodzie, do którego da się dojść. Postaw ją blisko pomostu.",
		Color(0.62, 0.3, 0.22), Color(0.36, 0.41, 0.47), 2.8, true,
		{"workers": 4, "outputs": {&"fish": 1}, "time": 25, "harvest": &"sea_fish", "buffer": 60,
		"jobs": ["rybak morski", "rybaczka morska"]}, [],
		{"yard": 4.6, "spots": [Vector3(-2.3, 2.1, 180), Vector3(-0.9, 2.1, 180), Vector3(1.55, 3.3, 0), Vector3(2.75, 3.3, 0)],
		"poses": ["bench", "bench", "bench", "bench"]})
	_building(&"hunter_lodge", "Chata myśliwych", &"food", Vector2i(8, 9), {&"wood": 14, &"planks": 6}, 300,
		"Dwoje myśliwych tropi prawdziwą zwierzynę: podchodzą ją po cichu i przynoszą mięso oraz skóry. Młodych i ostatnich par nie ruszają, więc las się nie wyludni. Postaw ją z dala od gwaru, blisko lasu i polan.",
		Color(0.42, 0.3, 0.2), Color(0.45, 0.3, 0.2), 2.6, true,
		{"workers": 2, "outputs": {&"meat": 14, &"hide": 2}, "time": 300, "harvest": &"game", "radius": 70,
		"jobs": ["myśliwy", "myśliwa"]}, [],
		{"yard": 4.0, "spots": [Vector3(-2.75, 2.3, 180), Vector3(0.0, 3.0, 90)], "poses": ["bench", "bench"]})
	_building(&"gatherer_hut", "Chata zbieraczy", &"food", Vector2i(8, 9), {&"wood": 10}, 200,
		"Zbieracze chodzą z koszami do prawdziwych krzaków: wiosną po zioła, latem po jagody i maliny, jesienią po grzyby, orzechy i jabłka. Zimą prawie nic nie rośnie, wtedy pomagają nosić towary. Postaw ją blisko lasu i łąk.",
		Color(0.78, 0.66, 0.46), Color(0.85, 0.7, 0.35), 2.5, true,
		{"workers": 3, "outputs": {&"berries": 1, &"mushrooms": 1, &"herbs": 1, &"nuts": 1, &"apples": 1}, "time": 60, "harvest": &"forage", "radius": 45,
		"jobs": ["zbieracz", "zbieraczka"]}, [],
		{"yard": 4.0, "spots": [Vector3(-2.35, 2.5, 180), Vector3(1.9, 1.75, 180), Vector3(-0.95, 1.3, 180)], "poses": ["bench", "bench", "bench"]})
	_building(&"coop", "Kurnik", &"food", Vector2i(6, 6), {&"wood": 8, &"planks": 2}, 160,
		"Kury chodzą, gdzie chcą, a na noc same wracają do kurnika, więc zagroda nie jest potrzebna. Znoszą jajka i wysiadują kurczęta; z ziarnem niosą się dwa razy lepiej. Pierwsze kury przypłyną statkiem, a jeśli nie ma jeszcze portu, znajdą się w bagażach osadników. Na mięso idzie tylko nadwyżka stada.",
		Color(0.72, 0.52, 0.32), Color(0.55, 0.31, 0.2), 2.4, false,
		{"workers": 1, "inputs": {&"grain": 2}, "outputs": {&"eggs": 1, &"meat": 1}, "time": 60, "harvest": &"hens", "radius": 9,
		"jobs": ["kurnikarz", "kurnikarka"]}, [],
		{"yard": 3.0, "spots": [Vector3(-0.4, 2.1, 0)], "poses": ["stand"],
		"gaps": [Rect2i(3, 3, 3, 3)], "door": Vector2i(1, 6)})
	_building(&"sheep_pasture", "Pastwisko owiec", &"food", Vector2i(12, 10), {&"wood": 10, &"planks": 4}, 240,
		"Obrysuj kawałek łąki, a płot, brama, wiata i poidło powstaną same. Im większe pastwisko, tym większe stado. Pasterz strzyże owce wiosną i jesienią: wełna idzie na ciepłe płaszcze i na wymianę z kupcem. Latem robi siano na zimę, a nawóz nosi na pobliskie pola. Pierwsze owce przypłyną statkiem. Na mięso idzie tylko nadwyżka stada.",
		Color(0.5, 0.62, 0.3), Color(0.86, 0.72, 0.42), 2.2, false,
		{"workers": 1, "outputs": {&"wool": 2, &"meat": 1}, "time": 60, "harvest": &"sheep", "jobs": ["pasterz", "pasterka"]}, [],
		{"field": true, "pasture": true, "least": 60, "cut": 4, "fill": 4, "spots": [Vector3(0, 0, 0)], "poses": ["stand"]})
	_building(&"pig_pen", "Zagroda świń", &"food", Vector2i(12, 10), {&"wood": 10, &"stone": 8, &"planks": 4}, 260,
		"Obrysuj kawałek ziemi, a płot, kamienny chlew, koryto i błotko powstaną same. Świnie mnożą się najszybciej i dają najwięcej mięsa, a do tego trochę skór. Świniarz codziennie przynosi im wiadro z magazynu: nadwyżkę warzyw, a gdy jej nie ma, same obierki. Jesienią i zimą chodzi z najlepszym nosem w zagrodzie na smyczy do pobliskiego lasu, po trufle. Pierwsze świnie przypłyną statkiem. Na mięso idzie tylko nadwyżka stada.",
		Color(0.45, 0.33, 0.22), Color(0.4, 0.46, 0.28), 2.2, false,
		{"workers": 1, "outputs": {&"meat": 14, &"hide": 1, &"truffles": 1}, "time": 60, "harvest": &"pigs", "jobs": ["świniarz", "świniarka"]}, [],
		{"field": true, "pasture": true, "least": 60, "cut": 4, "fill": 4, "spots": [Vector3(0, 0, 0)], "poses": ["stand"]})
	_building(&"cow_pasture", "Pastwisko krów", &"food", Vector2i(14, 12), {&"wood": 16, &"stone": 4, &"planks": 10}, 320,
		"Obrysuj duży kawałek łąki, a płot, obora, paśnik i poidło powstaną same. Krowy potrzebują dużo miejsca i rosną powoli, ale dają mleko codziennie, także zimą, byle miały siano. Mleko można pić albo oddać do serowarni. Pierwsze krowy i byk przypłyną statkiem. Na mięso i skóry idzie tylko nadwyżka stada.",
		Color(0.47, 0.6, 0.3), Color(0.82, 0.66, 0.36), 2.4, false,
		{"workers": 1, "outputs": {&"milk": 2, &"meat": 1, &"hide": 1}, "time": 60, "harvest": &"cows", "jobs": ["krowiarz", "krowiarka"]}, [],
		{"field": true, "pasture": true, "least": 100, "cut": 4, "fill": 4, "spots": [Vector3(0, 0, 0)], "poses": ["stand"]})
	_building(&"stud", "Stadnina", &"food", Vector2i(18, 14), {&"wood": 24, &"stone": 24, &"planks": 20}, 460,
		"Skarb zwyczajnej krainy: konie. Obrysuj duży kawałek łąki, a stajnia z podwórkiem, płot i paśnik powstaną same. Źrebaki rosną powoli i uczą się chodzić na długiej linie. Wyszkolony koń staje jako drugi do zaprzęgu, a wóz bierze wtedy o połowę więcej. Można go też wysłać za morze: jest wart fortunę, a wcale o tym nie wie.",
		Color(0.45, 0.58, 0.3), Color(0.86, 0.7, 0.36), 2.6, false,
		{"workers": 1, "outputs": {&"horse": 1}, "time": 60, "harvest": &"horses", "land": &"plain", "jobs": ["stajenny", "stajenna"]}, [],
		{"field": true, "pasture": true, "least": 150, "cut": 4, "fill": 4, "spots": [Vector3(0, 0, 0)], "poses": ["stand"]})
	_building(&"dairy", "Serowarnia", &"food", Vector2i(9, 9), {&"wood": 10, &"stone": 10, &"planks": 10}, 380,
		"Serowar grzeje mleko w miedzianym kotle, wlewa je do form, wyciska prasą i układa żółte kręgi na półkach. Ser syci bardziej niż mleko, z którego powstał, nie boi się zimy, a kupiec chętnie za niego płaci. Ze szczyptą soli z tej samej ilości mleka wychodzi go więcej.",
		Color(0.94, 0.9, 0.82), Color(0.42, 0.33, 0.22), 2.6, true,
		{"workers": 1, "inputs": {&"milk": 4}, "outputs": {&"cheese": 5}, "second": [{&"milk": 4, &"salt": 1}, {&"cheese": 7}], "time": 60, "buffer": 6, "jobs": ["serowar", "serowarka"]}, [],
		{"spots": [Vector3(-2.6, 1.0, 0)], "poses": ["bench"], "gaps": [Rect2i(0, 7, 5, 2)], "door": Vector2i(2, 7)})
	_building(&"apiary", "Pasieka", &"food", Vector2i(10, 9), {&"wood": 14, &"planks": 6}, 260,
		"Skarb puszczy: leśne pszczoły. Pszczelarz uspokaja je dymkiem, wyjmuje plastry, wyciska miód i stawia go w garnkach na półce. Zimą pszczoły śpią. Z miodu piwowar robi miód pitny, piekarz pierniki, a kupcy z daleka chętnie wezmą resztę. Sady i ogrody w pobliżu dają o 20% więcej.",
		Color(0.73, 0.52, 0.28), Color(0.85, 0.7, 0.35), 2.5, false,
		{"workers": 1, "outputs": {&"honey": 2}, "time": 120, "radius": 40, "harvest": &"bees", "land": &"woods", "buffer": 6, "jobs": ["pszczelarz", "pszczelarka"]}, [],
		{"spots": [Vector3(1.9, 0.3, 0)], "poses": ["stand"], "gaps": [Rect2i(7, 6, 3, 3)], "door": Vector2i(6, 9)})
	_building(&"pottery", "Garncarnia", &"production", Vector2i(13, 11), {&"wood": 22, &"planks": 16, &"stone": 26}, 480,
		"Skarb pojezierza: glina. Garncarz sam ją wykopuje i ugniata stopami, a potem robi naczynia i cegły z dachówką. Rodziny zabierają naczynia do domów, bo w dobrym garnku jedzenie starcza na dłużej. Z dachówki możesz położyć na dowolnym domu nowy dach w wybranym kolorze. Jedno i drugie chętnie kupią też za morzem.",
		Color(0.91, 0.86, 0.76), Color(0.72, 0.29, 0.2), 2.6, true,
		{"workers": 2, "inputs": {}, "outputs": {&"clay": 6}, "second": [{&"clay": 3, &"wood": 1}, {&"pots": 4}], "third": [{&"clay": 3, &"wood": 1}, {&"bricks": 6}], "time": 90, "land": &"lakes", "buffer": 6, "jobs": ["garncarz", "garncarka"]}, [],
		{"spots": [Vector3(1.0, -1.8, 0), Vector3(4.15, 0.9, -90)], "poses": ["stand", "stand"], "gaps": [Rect2i(9, 8, 4, 3)], "door": Vector2i(7, 11), "fill": 8})
	_building(&"tar_yard", "Smolarnia", &"production", Vector2i(13, 11), {&"wood": 24, &"planks": 8, &"stone": 8}, 420,
		"W wielkim kopcu pod darnią powoli tli się żywiczne drewno, a rynną spływa z niego smoła. Marynarze sami przychodzą po beczki i smołują kadłuby naszych statków. Nasmołowany statek przez rok pływa szybciej, a kupiecki wraca z kontynentu o dzień wcześniej. Smołę kupią też inni żeglarze. Przy okazji zostaje węgiel drzewny, na którym huta robi więcej żelaza. Uwaga na buty!",
		Color(0.45, 0.33, 0.22), Color(0.42, 0.47, 0.28), 2.2, true,
		{"workers": 2, "inputs": {&"wood": 3}, "outputs": {&"tar": 2, &"coal": 1}, "time": 120, "buffer": 6, "jobs": ["smolarz", "smolarka"]}, [],
		{"spots": [Vector3(-0.35, -0.2, 122), Vector3(-1.9, 0.75, 0)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 3, 2), Rect2i(10, 8, 3, 3)], "door": Vector2i(6, 11), "fill": 8})
	_building(&"ore_mine", "Kopalnia rudy", &"production", Vector2i(13, 11), {&"wood": 26, &"planks": 10, &"stone": 10}, 420,
		"Skarb kamienistej krainy: ruda żelaza. Górnicy wchodzą w skałę z kilofem, a wracają z pełnym wózkiem na torach. Resztę wyciąga się wiadrem z szybu, przy okazji rozmawiając z echem. Ruda się nie kończy, echo też nie. Potrzebuje jej huta żelaza, a nadwyżkę można sprzedać.",
		Color(0.55, 0.54, 0.52), Color(0.54, 0.38, 0.22), 2.4, false,
		{"workers": 2, "inputs": {}, "outputs": {&"ore": 4}, "time": 100, "land": &"stony", "buffer": 6, "jobs": ["górnik", "górniczka"]}, [],
		{"open": true, "spots": [Vector3(1.15, -0.5, 180), Vector3(5.65, -0.6, -90)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 2, 2), Rect2i(10, 8, 3, 3)], "door": Vector2i(8, 11), "fill": 8})
	_building(&"iron_works", "Huta żelaza", &"production", Vector2i(14, 12), {&"wood": 24, &"planks": 16, &"stone": 40}, 600,
		"Wielki piec topi rudę na żelazo. Pali się w nim drewnem, a na węglu drzewnym ze smolarni żelaza wychodzi więcej. Jedno wtacza rudę po rampie, drugie maszeruje w kole, które porusza miechy, a potem świecące żelazo płynie do form. Przy takim piecu wychodzą też najlepsze grzanki w okolicy. Żelazo chętnie kupują za morzem. Gdy bateria na nabrzeżu czeka na działo, huta odleje je w glinianej formie.",
		Color(0.5, 0.34, 0.2), Color(0.38, 0.43, 0.48), 2.6, true,
		{"workers": 2, "inputs": {&"ore": 4, &"wood": 2}, "outputs": {&"iron": 3}, "second": [{&"ore": 4, &"coal": 1}, {&"iron": 4}], "third": [{&"iron": 12, &"wood": 6}, {&"cannon": 1}], "time": 160, "land": &"stony", "buffer": 6, "jobs": ["hutnik", "hutniczka"]}, [],
		{"spots": [Vector3(4.05, 1.65, 125), Vector3(-5.25, -1.2, 0)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 3, 3), Rect2i(11, 9, 3, 3)], "door": Vector2i(8, 12), "fill": 8})
	_building(&"forge", "Kuźnia", &"production", Vector2i(13, 11), {&"wood": 22, &"planks": 14, &"stone": 36}, 540,
		"Z żelaza wykuwa narzędzia i okucia, na zmianę. Z narzędziami drwale, tracze, kamieniarze, górnicy, garncarze, smolarze i szkutnicy pracują o 1/5 szybciej, a okuty statek kupiecki zabiera o 1/4 więcej towarów. Woźnice prowadzą tu konie z wozowni do podkucia: podkuty koń ciągnie wóz o 1/4 szybciej. Kapelusze proszę wieszać wysoko. Żelazo daje huta w kamienistej krainie.",
		Color(0.6, 0.56, 0.48), Color(0.27, 0.3, 0.34), 2.5, true,
		{"workers": 2, "inputs": {&"iron": 2, &"wood": 1}, "outputs": {&"tools": 2}, "second": [{&"iron": 2, &"wood": 1}, {&"fittings": 2}], "third": [{&"iron": 1, &"wood": 1}, {&"arms": 1}], "time": 150, "buffer": 6, "jobs": ["kowal", "kowalka"]}, [],
		{"spots": [Vector3(-1.62, 1.33, 0), Vector3(1.7, -3.1, 0)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 8, 3, 3), Rect2i(11, 0, 2, 4)], "door": Vector2i(7, 11), "fill": 8})
	_building(&"salt_works", "Warzelnia soli", &"food", Vector2i(14, 12), {&"wood": 20, &"planks": 14, &"stone": 24}, 480,
		"Skarb wysp: sól z morza. Wiatrak i koło pompują wodę do płytkich stawków, słońce ją zagęszcza, a resztę załatwia ogień pod wielką patelnią. Gdy są ryby albo kapusta, warzelnicy solą je w beczkach i garnkach: wychodzi więcej jedzenia, na zapas. Sól przyda się też serowarom, także za morzem. Musi stać tuż przy morzu.",
		Color(0.55, 0.38, 0.25), Color(0.42, 0.29, 0.18), 2.6, true,
		{"workers": 2, "inputs": {&"wood": 1}, "outputs": {&"salt": 4}, "second": [{&"fish": 6, &"salt": 1}, {&"salted_fish": 9}], "third": [{&"cabbages": 6, &"salt": 1}, {&"sauerkraut": 9}], "time": 90, "radius": 7, "harvest": &"salt", "land": &"islands", "buffer": 6, "jobs": ["warzelnik", "warzelniczka"]}, [],
		{"spots": [Vector3(1.55, 4.3, -90), Vector3(5.35, 2.25, 180)], "poses": ["stand", "stand"], "gaps": [Rect2i(10, 9, 4, 3)], "door": Vector2i(8, 12), "fill": 8})
	_building(&"brewery", "Wytwórnia trunków", &"food", Vector2i(13, 11), {&"wood": 22, &"planks": 22, &"stone": 40}, 560,
		"Na jednym dziedzińcu powstaje cydr z jabłek, piwo ze zboża i chmielu, a z miodu miód pitny, na zmianę, zależnie od tego, co jest pod ręką. Piwowarzy biorą tylko nadwyżki, więc chleba nikomu nie zabraknie. Beczki idą na sprzedaż i na święto plonów. Każdą partię ktoś musi spróbować. Bardzo poważnie.",
		Color(0.62, 0.6, 0.56), Color(0.65, 0.26, 0.17), 2.9, true,
		{"workers": 2, "inputs": {&"apples": 4}, "outputs": {&"cider": 2}, "second": [{&"grain": 2, &"hops": 2}, {&"beer": 2}], "third": [{&"honey": 3}, {&"mead": 2}], "time": 120, "buffer": 6, "jobs": ["piwowar", "piwowarka"]}, [],
		{"luxury": true, "spots": [Vector3(-0.4, -0.12, 180), Vector3(3.3, 2.0, 0)], "poses": ["bench", "bench"], "gaps": [Rect2i(10, 8, 3, 3)], "door": Vector2i(8, 11)})
	_building(&"field", "Pole zboża", &"food", Vector2i(10, 8), {&"wood": 4}, 180,
		"Obrysuj kawałek ziemi: im większe pole, tym więcej zboża. Sieje się latem i jesienią, a żniwa są raz w roku, na początku lata: wtedy pomaga każdy, kto ma wolne ręce. Jeden zbiór starcza na długo, więc do pierwszych żniw osadę muszą wyżywić rybacy, myśliwi i zbieracze.", Color(0.43, 0.29, 0.17), Color(0.88, 0.71, 0.31), 1.0, false,
		{"workers": 2, "outputs": {&"grain": 576}, "time": 1680, "jobs": ["rolnik", "rolniczka"]}, [],
		{"field": true, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"garden", "Ogród warzywny", &"food", Vector2i(8, 6), {&"wood": 4}, 180,
		"Obrysuj grządki i wybierz, co ma na nich rosnąć. Dwa zbiory w roku: latem i jesienią, a warzywa je się od razu, bez młyna i pieca. Gdy zmienisz uprawę na inną, ziemia odwdzięczy się trochę większym plonem.", Color(0.36, 0.25, 0.16), Color(0.36, 0.55, 0.24), 1.0, false,
		{"workers": 2, "outputs": {&"carrots": 1, &"onions": 1, &"beans": 1, &"pumpkins": 1, &"cabbages": 1, &"turnips": 1}, "time": 900, "jobs": ["ogrodnik", "ogrodniczka"]}, [],
		{"field": true, "garden": true, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"orchard", "Sad jabłoni", &"food", Vector2i(12, 8), {&"wood": 8}, 200,
		"Obrysuj kawałek łąki, a jabłonki staną na nim w rzędach. Sadzi się je tylko raz. Pierwsze jabłka będą jesienią przyszłego roku, a potem co jesień. Do tego czasu jabłka przynoszą zbieracze z dzikich jabłoni.", Color(0.36, 0.5, 0.24), Color(0.8, 0.26, 0.18), 1.0, false,
		{"workers": 2, "outputs": {&"apples": 240}, "time": 1200, "jobs": ["sadownik", "sadowniczka"]}, [],
		{"field": true, "orchard": true, "least": 40, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"hop_garden", "Chmielnik", &"food", Vector2i(12, 8), {&"wood": 16, &"stone": 8}, 260,
		"Chmiel wspina się po linach na wysokie tyczki, więc chmielarze pracują na szczudłach. Sadzi się go raz, a szyszki zbiera co roku pod koniec lata. Bierze je wytwórnia trunków na piwo, a chętnie kupują je też statki.", Color(0.4, 0.3, 0.18), Color(0.66, 0.74, 0.3), 1.0, false,
		{"workers": 2, "outputs": {&"hops": 120}, "time": 1200, "jobs": ["chmielarz", "chmielarka"]}, [],
		{"field": true, "hops": true, "least": 40, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"vineyard", "Winnica", &"food", Vector2i(12, 8), {&"wood": 12, &"stone": 8}, 240,
		"Tylko tam, gdzie udają się winogrona. Obrysuj kawałek ziemi, najlepiej na zboczu: na stromym stoku słońce grzeje mocniej i gron jest więcej, a między tarasami staną kamienne murki. Sadzi się ją raz, a winobranie jest co roku na początku jesieni. Część zbioru trafia do koszy. Reszta do buzi.", Color(0.42, 0.3, 0.2), Color(0.42, 0.22, 0.42), 1.0, false,
		{"workers": 2, "outputs": {&"grapes": 160}, "time": 1200, "fertile": &"grapes", "jobs": ["winiarz", "winiarka"]}, [],
		{"field": true, "vines": true, "least": 40, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"winery", "Tłocznia wina", &"food", Vector2i(13, 11), {&"wood": 20, &"planks": 20, &"stone": 34}, 540,
		"Winogrona depcze się tu tak, jak należy: we dwoje, boso i w dobrym humorze. Potem prasa, beczka i chwila skupienia przy próbowaniu. Wino trafia do karczmy, gospody, na święto plonów i za morze. Z części gron robi się rodzynki, czyli zapas na zimę. Winiarze biorą tylko nadwyżki.",
		Color(0.87, 0.74, 0.54), Color(0.71, 0.3, 0.2), 2.7, true,
		{"workers": 2, "inputs": {&"grapes": 4}, "outputs": {&"wine": 2}, "second": [{&"grapes": 4}, {&"raisins": 6}], "time": 120, "fertile": &"grapes", "buffer": 6, "jobs": ["winiarz", "winiarka"]}, [],
		{"luxury": true, "spots": [Vector3(-0.85, 4.0, -90), Vector3(-4.72, 1.0, -90)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 3, 3), Rect2i(9, 8, 4, 3)], "door": Vector2i(7, 11), "fill": 8})
	_building(&"olive_grove", "Gaj oliwny", &"food", Vector2i(15, 12), {&"wood": 10, &"stone": 24}, 400,
		"Tylko tam, gdzie udają się oliwki. Obrysuj kawałek suchej łąki, a staną na niej drzewka i kamienne murki. Zbiór jest co roku pod koniec jesieni: oliwki czesze się grabiami prosto na płachty. Drzewa oliwne lubią się starzeć, więc po każdym zbiorze dają trochę więcej.", Color(0.5, 0.42, 0.28), Color(0.5, 0.58, 0.42), 1.0, false,
		{"workers": 2, "outputs": {&"olives": 270}, "time": 2160, "fertile": &"olives", "jobs": ["oliwiarz", "oliwiarka"]}, [],
		{"field": true, "olive_trees": true, "least": 120, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"oil_mill", "Olejarnia", &"food", Vector2i(12, 10), {&"wood": 18, &"planks": 18, &"stone": 40}, 540,
		"Kamienne koło miażdży oliwki, prasa wyciska z nich oliwę, a potem ktoś przelewa ją cieniutką strużką i wtedy lepiej do niego nie mówić. Oliwa trafia do domowych kuchni i lampek, a z części oliwek gotuje się tu mydło. Oliwiarze biorą tylko nadwyżkę oliwek.",
		Color(0.9, 0.84, 0.68), Color(0.76, 0.32, 0.22), 2.6, true,
		{"workers": 2, "inputs": {&"olives": 4}, "outputs": {&"oil": 2}, "second": [{&"olives": 3, &"wood": 1}, {&"soap": 4}], "time": 120, "fertile": &"olives", "buffer": 6, "jobs": ["oliwiarz", "oliwiarka"]}, [],
		{"luxury": true, "spots": [Vector3(1.1, 3.0, 0), Vector3(-2.92, 1.98, 209)], "poses": ["stand", "stand"], "gaps": [Rect2i(5, 0, 7, 2), Rect2i(0, 8, 5, 2)], "door": Vector2i(6, 10), "fill": 8})
	_building(&"spice_garden", "Ogród przypraw", &"food", Vector2i(12, 12), {&"wood": 20, &"stone": 12}, 420,
		"Tylko tam, gdzie udają się przyprawy. Obrysuj kawałek łąki, a wokół okrągłego stawku wyrosną krokusy na szafran, pieprz na tyczkach, imbir, koper, maki i cynamonowe drzewka. Zbiory są dwa razy w roku: pod koniec wiosny i pod koniec lata. Pachnie aż do portu.", Color(0.5, 0.36, 0.24), Color(0.62, 0.45, 0.7), 1.0, false,
		{"workers": 2, "outputs": {&"fresh_spices": 80}, "time": 900, "fertile": &"spices", "jobs": ["ogrodnik od przypraw", "ogrodniczka od przypraw"]}, [],
		{"field": true, "spice_beds": true, "least": 64, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"spice_house", "Suszarnia przypraw", &"food", Vector2i(13, 11), {&"wood": 26, &"planks": 26, &"stone": 18}, 540,
		"W przewiewnej wieży schną pęki przypraw, a na dole ktoś ucieka przed pieprzem i zwykle nie zdąża. A psik! Suszone przyprawy idą do kuchni, do pierników, do grzańca w karczmach i za morze. Z reszty i odrobiny wełny powstają woreczki na mole, a z takim woreczkiem w skrzyni zimowe płaszcze noszą się o połowę dłużej.",
		Color(0.87, 0.66, 0.34), Color(0.25, 0.47, 0.44), 2.6, false,
		{"workers": 2, "inputs": {&"fresh_spices": 4}, "outputs": {&"spices": 2}, "second": [{&"fresh_spices": 3, &"wool": 1}, {&"sachets": 4}], "time": 120, "fertile": &"spices", "buffer": 6, "jobs": ["mistrz przypraw", "mistrzyni przypraw"]}, [],
		{"luxury": true, "spots": [Vector3(-3.4, 1.0, 0), Vector3(1.0, 3.2, 0)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 5, 2), Rect2i(9, 8, 4, 3)], "door": Vector2i(6, 11), "fill": 8})
	_building(&"woad_field", "Pole urzetu", &"food", Vector2i(12, 10), {&"wood": 14}, 360,
		"Urzet wygląda jak sałata, która ma plany. Liście są zielone, a siedzi w nich najpiękniejszy błękit. Udaje się w każdej krainie. Sieje się go raz, a liście zrywa dwa razy w roku: w połowie lata i w połowie jesieni. Jeden kąt zostaje do kwitnienia i wtedy cały jest żółty. Na liście czeka farbiarnia, a nadwyżki kupią statki.", Color(0.5, 0.36, 0.24), Color(0.36, 0.55, 0.5), 1.0, false,
		{"workers": 2, "outputs": {&"woad": 70}, "time": 800, "jobs": ["plantator urzetu", "plantatorka urzetu"]}, [],
		{"field": true, "woad_rows": true, "least": 48, "cut": 4, "fill": 4, "spots": [Vector3(-2, 0, 0), Vector3(2, 1, 180)], "poses": ["hoe", "hoe"]})
	_building(&"dye_house", "Farbiarnia", &"production", Vector2i(13, 11), {&"wood": 26, &"planks": 24, &"stone": 30}, 540,
		"W trzech kadziach zielone liście urzetu zamieniają się w błękit. Sukno wychodzi z kadzi zielone i niebieszczeje dopiero na wietrze, i nikt jeszcze nie znudził się patrzeniem. Z sukna krawiec szyje błękitne płaszcze, a statki dostają błękitne żagle ze złotym brzegiem. Barwnikiem rodziny malują drzwi i okiennice, bo muchy podobno nie znoszą niebieskiego. Wełnę bierze tylko wtedy, gdy wszyscy mają już w czym chodzić zimą.",
		Color(0.92, 0.89, 0.82), Color(0.45, 0.36, 0.32), 2.8, false,
		{"workers": 2, "inputs": {&"woad": 4, &"wood": 1}, "outputs": {&"blue_dye": 2}, "second": [{&"woad": 3, &"wool": 2}, {&"blue_cloth": 2}], "time": 120, "buffer": 6, "jobs": ["farbiarz", "farbiarka"]}, [],
		{"luxury": true, "spots": [Vector3(-3.9, 3.08, 180), Vector3(3.45, 2.85, 180)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 2, 2), Rect2i(0, 8, 2, 3), Rect2i(9, 9, 4, 2)], "door": Vector2i(5, 11), "fill": 8})
	_building(&"bathhouse", "Łaźnia", &"storage", Vector2i(16, 13), {&"wood": 24, &"planks": 30, &"stone": 60}, 720,
		"Stoi nad gorącym źródłem, więc wodę grzeje jej sama ziemia. Po południu wygrzewają się tu starsi, a wieczorem zagląda kilkoro sąsiadów, za każdym razem inni. Kto się wymoczył, jest nazajutrz wypoczęty, a kto dostał mydło, nawet dwa dni.",
		Color(0.9, 0.84, 0.68), Color(0.76, 0.32, 0.22), 3.0, true,
		{"workers": 2, "inputs": {&"soap": 1}, "outputs": {}, "time": 60, "bath": true, "pool": Rect2i(1, 6, 7, 7), "jobs": ["łaziebny", "łaziebna"]}, [],
		{"spots": [Vector3(4.02, 3.35, -90), Vector3(5.3, 4.2, 180)], "poses": ["stand", "stand"], "gaps": [Rect2i(0, 0, 3, 2), Rect2i(14, 8, 2, 5)], "door": Vector2i(13, 13), "fill": 8})
	_building(&"mill", "Młyn", &"food", Vector2i(6, 6), {&"wood": 14, &"planks": 14}, 480,
		"Wiatrak miele zboże na mąkę. Jeden młyn starcza na sześć pól.", Color(0.6, 0.42, 0.27), Color(0.36, 0.41, 0.47), 5.4, false,
		{"workers": 1, "inputs": {&"grain": 6}, "outputs": {&"flour": 6}, "time": 35, "buffer": 6, "jobs": ["młynarz", "młynarka"]}, [],
		{"sails": true, "spots": [Vector3(0, 1.1, 180)], "poses": ["bench"]})
	_building(&"bakery", "Piekarnia", &"food", Vector2i(8, 8), {&"wood": 10, &"planks": 12}, 420,
		"Piecze chleb z mąki. Jedna piekarnia przerabia wszystko, co zmiele młyn. Dorosły zjada bochenek dziennie, dziecko pół. Gdy są jajka, na zmianę smaży też placki: z tej samej mąki wychodzi ich więcej. Z miodem albo z przyprawami piecze pierniki.", Color(0.94, 0.86, 0.68), Color(0.69, 0.33, 0.2), 3.2, true,
		{"workers": 2, "inputs": {&"flour": 6}, "outputs": {&"bread": 6}, "second": [{&"flour": 4, &"eggs": 3}, {&"pancakes": 9}], "third": [{&"flour": 4, &"honey": 2}, {&"gingerbread": 9}], "fourth": [{&"flour": 4, &"spices": 1}, {&"gingerbread": 10}], "time": 35, "buffer": 6, "jobs": ["piekarz", "piekarka"]}, [],
		{"yard": 2.6, "spots": [Vector3(1.5, 2.1, 0), Vector3(-1.0, -0.7, 180)], "poses": ["bench", "bench"],
		"body": Rect2i(0, 0, 6, 8), "gaps": [Rect2i(6, 0, 2, 1), Rect2i(6, 4, 2, 4)], "door": Vector2i(3, 8),
		"annex": ["domek pieca", {&"wood": 2, &"stone": 6}, 180]})
	_building(&"tannery", "Garbarnia", &"production", Vector2i(8, 8), {&"wood": 14, &"planks": 8}, 360,
		"Garbarze skrobią skóry od myśliwych, moczą je w kadziach i suszą na ramie. Z jednej skóry wychodzą dwa kawałki wyprawionej. Pachnie… wyraziście, więc sąsiedzi będą to komentować.",
		Color(0.85, 0.66, 0.36), Color(0.42, 0.5, 0.25), 2.55, true,
		{"workers": 2, "inputs": {&"hide": 1}, "outputs": {&"leather": 2}, "time": 120, "buffer": 5, "jobs": ["garbarz", "garbarka"]}, [],
		{"yard": 3.7, "spots": [Vector3(1.2, 2.05, 0), Vector3(-2.85, 1.9, 0)], "poses": ["bench", "bench"]})
	_building(&"shoemaker", "Warsztat szewca", &"production", Vector2i(8, 7), {&"wood": 10, &"planks": 14}, 360,
		"Szewc szyje buty z wyprawionej skóry. Dorośli sami przychodzą po nową parę, gdy stara się zedrze, a w dobrych butach chodzą trochę szybciej. Nadwyżka trafia do magazynu i na handel.",
		Color(0.42, 0.62, 0.63), Color(0.58, 0.32, 0.2), 2.6, true,
		{"workers": 2, "inputs": {&"leather": 1}, "outputs": {&"shoes": 1}, "time": 90, "buffer": 8, "jobs": ["szewc", "szewcowa"]}, [],
		{"yard": 2.1, "side": 1.75, "spots": [Vector3(2.72, -0.95, 0), Vector3(-1.75, -1.0, 180)], "poses": ["bench", "bench"]})
	_building(&"tailor", "Zakład krawca", &"production", Vector2i(8, 7), {&"wood": 12, &"planks": 14}, 360,
		"Krawcy szyją kożuchy: jeden z surowej skóry i kawałka wyprawionej, albo na zmianę ciepły płaszcz z samej wełny, bez polowania. Z błękitnego sukna z farbiarni szyją płaszcze, które nosi się trzy zimy i pokazuje sąsiadom już jesienią. Dorośli sami przychodzą po swój, a zwykły starcza na dwie zimy. Bez kożucha zimą chodzi się i pracuje na dworze trochę wolniej, a najlepiej wtedy przy ognisku.",
		Color(0.79, 0.5, 0.5), Color(0.29, 0.38, 0.5), 2.6, true,
		{"workers": 2, "inputs": {&"hide": 1, &"leather": 1}, "outputs": {&"coat": 1}, "second": [{&"wool": 3}, {&"coat": 1}], "third": [{&"blue_cloth": 2}, {&"blue_coat": 1}], "fourth": [{&"wool": 2}, {&"gambeson": 1}], "time": 120, "buffer": 6, "jobs": ["krawiec", "krawcowa"]}, [],
		{"yard": 2.1, "side": 1.75, "spots": [Vector3(2.75, -0.8, 0), Vector3(-2.4, 1.72, 0)], "poses": ["bench", "bench"]})
	_building(&"storehouse", "Magazyn", &"storage", Vector2i(13, 12), {&"wood": 10, &"planks": 8}, 360,
		"Skład towarów osady. Tragarze noszą towary między nim a budynkami: im bliżej, tym szybciej. Pod wiatami leży to, co naprawdę mamy, a przez podwórze można poprowadzić drogę.",
		Color(0.86, 0.79, 0.64), Color(0.36, 0.41, 0.47), 3.8, false,
		{"workers": 4, "time": 0, "store": true, "jobs": ["tragarz", "tragarka"]}, [],
		{"spots": [Vector3(-0.7, 2.2, 0), Vector3(0.7, 2.2, 0), Vector3(-0.7, 0.6, 0), Vector3(0.7, 0.6, 0)],
		"poses": ["stand", "stand", "stand", "stand"],
		"gaps": [Rect2i(0, 0, 3, 4), Rect2i(10, 0, 3, 4), Rect2i(3, 9, 7, 3)], "door": Vector2i(6, 9), "body": Rect2i(3, 0, 7, 9),
		"annex": ["dwie wiaty", {&"wood": 6, &"planks": 4}, 240]})
	_building(&"granary", "Spichlerz", &"storage", Vector2i(10, 10), {&"wood": 14, &"planks": 14, &"stone": 6}, 420,
		"Osobny skład na jedzenie, zboże i mąkę. Postaw go między polami, młynem i piekarnią, a wszyscy będą mieli bliżej. Spichlerznicy noszą tylko jedzenie, a w wolnych chwilach pilnują zboża i głaszczą kota. Jedzenie się tu nie psuje: kot nie pozwala.",
		Color(0.88, 0.71, 0.36), Color(0.66, 0.28, 0.18), 3.5, false,
		{"workers": 3, "time": 0, "store": true, "food_only": true, "jobs": ["spichlerznik", "spichlerzniczka"]}, [],
		{"spots": [Vector3(1.8, 0.66, 90), Vector3(-0.62, 3.12, 180), Vector3(3.68, 0.42, 90)], "poses": ["stand", "stand", "stand"],
		"gaps": [Rect2i(5, 6, 5, 4)], "door": Vector2i(7, 6)})
	_building(&"harbour_store", "Magazyn portowy", &"storage", Vector2i(18, 10), {&"wood": 26, &"planks": 34, &"stone": 40}, 720,
		"Skład przy samym nabrzeżu, na lądzie albo na kamiennych płytach. Dokerzy najpierw obsługują statki, a na taczkę biorą dla nich dwa razy więcej niż zwykły tragarz. Na rampie czeka to, co masz na sprzedaż.",
		Color(0.72, 0.71, 0.68), Color(0.3, 0.33, 0.38), 5.9, false,
		{"workers": 4, "time": 0, "store": true, "docks": true, "on_quay": true, "jobs": ["doker", "dokerka"]}, [],
		{"spots": [Vector3(5.7, -1.0, 180), Vector3(6.9, -0.1, 180), Vector3(-3.6, 4.5, 0), Vector3(6.3, 3.6, 0)], "poses": ["stand", "stand", "stand", "stand"],
		"gaps": [Rect2i(0, 9, 14, 1), Rect2i(14, 0, 4, 2)], "door": Vector2i(3, 9)})
	_building(&"tavern", "Karczma portowa", &"storage", Vector2i(15, 13), {&"wood": 26, &"planks": 40, &"stone": 36}, 720,
		"Stoi przy nabrzeżu albo na nim. Marynarze ze statków schodzą tu na taras i płacą złotem za każdy kufel, a wieczorem zagląda kilkoro osadników: ktoś gra, ktoś tańczy, a im nikt nie liczy. Podaje się piwo, cydr i wino, a gdy ich brak, rybę i ser, zawsze tylko z nadwyżek. Za jajecznicę z truflami płacą najlepiej. Jesienią, zimą i w deszczu ze szczyptą przypraw robi się grzaniec, a za niego goście płacą o połowę więcej. Papuga jest gratis. Chleba lepiej pilnować.",
		Color(0.93, 0.87, 0.74), Color(0.66, 0.27, 0.18), 5.6, true,
		{"workers": 2, "inputs": {&"beer": 1, &"cider": 1, &"mead": 1, &"wine": 1, &"cheese": 1, &"fish": 1, &"truffles": 1, &"spices": 1}, "outputs": {&"gold": 1}, "time": 60, "tavern": true, "on_quay": true, "jobs": ["karczmarz", "karczmarka"]}, [],
		{"luxury": true, "spots": [Vector3(2.15, 1.6, 180), Vector3(-1.0, 1.0, 0)], "poses": ["bench", "stand"],
		"gaps": [Rect2i(11, 8, 4, 5)], "door": Vector2i(6, 13)})
	_building(&"fish_market", "Targ rybny", &"storage", Vector2i(14, 11), {&"wood": 24, &"planks": 28, &"stone": 26}, 540,
		"Hala pod wieżyczką z dzwonem i kramy w paski, na nabrzeżu albo tuż przy nim. Rano na ladach leży połów, a z każdego domu ktoś przychodzi z koszykiem po rybę na kolację. Świeża ryba syci mocniej niż ta z magazynu, więc w składach zostaje więcej jedzenia. Osadnicy nie płacą, płaci tylko kucharz z obcego statku. Mewy też nie płacą, ale one nigdy nie pytają.",
		Color(0.9, 0.88, 0.8), Color(0.2, 0.45, 0.5), 5.0, false,
		{"workers": 2, "inputs": {&"fish": 1}, "outputs": {&"gold": 1}, "time": 60, "market": true, "on_quay": true, "jobs": ["sprzedawca ryb", "sprzedawczyni ryb"]}, [],
		{"open": true, "spots": [Vector3(-2.4, 0.9, 0), Vector3(3.9, -0.9, 0)], "poses": ["stand", "stand"],
		"gaps": [Rect2i(10, 8, 4, 3), Rect2i(0, 0, 3, 2), Rect2i(12, 0, 2, 2)], "door": Vector2i(6, 11)})
	_building(&"harbour_office", "Kapitanat", &"storage", Vector2i(11, 10), {&"wood": 18, &"planks": 30, &"stone": 44}, 640,
		"Wieża z balkonem, z którego kapitan portu wypatruje statków przez lunetę. Przed wejściem stoi tablica: kto płynie, kto stoi w porcie i kiedy odpływa. Kapitan wita każdy duży statek na pomoście, a wieści od mijanych szyprów zdradzają mu kilka dni wcześniej, który kupiec przypłynie. Może stać na nabrzeżu.",
		Color(0.9, 0.86, 0.76), Color(0.24, 0.32, 0.46), 6.5, false,
		{"workers": 1, "time": 60, "office": true, "on_quay": true, "jobs": ["kapitan portu", "kapitanka portu"]}, [],
		{"open": true, "spots": [Vector3(-2.2, 0.6, 0)], "poses": ["stand"],
		"gaps": [Rect2i(8, 6, 3, 4), Rect2i(0, 8, 3, 2)], "door": Vector2i(4, 10)})
	_building(&"watch_house", "Strażnica", &"guard", Vector2i(14, 12), {&"wood": 26, &"planks": 36, &"stone": 48}, 660,
		"Dom straży z wieżyczką, dzwonem i placem do ćwiczeń. Jeden strażnik stoi przy budce w paski i co trzy godziny ktoś go zmienia, a w południe przychodzą popatrzeć dzieci. Reszta ćwiczy na słomianych kukłach, strzela z łuku i poleruje tarcze. Nocą strażnik z latarnią obchodzi domy: kto słyszał kroki pod oknem, śpi spokojnie i rano wstaje wypoczęty. Bez straży nic złego się nie dzieje. Złodziei tu nie ma, bywają jeże.",
		Color(0.92, 0.86, 0.72), Color(0.27, 0.34, 0.45), 5.4, false,
		{"workers": 4, "time": 60, "watch": true, "jobs": ["strażnik", "strażniczka"]}, [],
		{"open": true, "spots": [Vector3(2.9, 5.2, 0), Vector3(-4.6, 3.5, 180), Vector3(-1.9, 3.5, 180), Vector3(1.4, 3.5, 90)], "poses": ["stand", "stand", "stand", "stand"],
		"gaps": [Rect2i(0, 0, 3, 2), Rect2i(11, 10, 3, 2)], "door": Vector2i(7, 12)})
	_building(&"castle_keep", "Donżon", &"castle", Vector2i(13, 12), {&"wood": 40, &"planks": 70, &"stone": 180}, 1300,
		"Serce zamku: wysoki dom z grubymi murami, salą i tarasem z blankami. Tu ogłaszasz nabór, a ochotnicy przychodzą sami: kto nie ma pracy, ten pierwszy. Żołnierz to zwykły osadnik, śpi u siebie i w każdej chwili może wrócić do dawnego zawodu. Na piętrze czeka pokój dla króla, z balkonem. Król prosił o widok na morze i brak przeciągów.",
		Color(0.6, 0.6, 0.58), Color(0.25, 0.33, 0.47), 6.4, false, {}, [],
		{"open": true, "privilege": &"castle", "gaps": [Rect2i(0, 9, 3, 3)], "door": Vector2i(5, 12), "fill": 8})
	_building(&"training_yard", "Plac ćwiczeń", &"castle", Vector2i(10, 8), {&"wood": 14, &"planks": 8}, 150,
		"Dwie słomiane kukły, dwie tarcze, kamień do ostrzenia i dużo piasku. Rekruci ćwiczą tu drewnianymi mieczami, a dopóki nie dostaną hełmów, z wiadrami na głowach. Wiadra są bardzo wygodne, tylko trochę dzwonią.",
		Color(0.8, 0.7, 0.5), Color(0.6, 0.4, 0.25), 2.0, false, {}, [], {"open": true, "privilege": &"castle"})
	_building(&"castle_well", "Studnia", &"castle", Vector2i(3, 3), {&"wood": 4, &"stone": 8}, 90,
		"Kamienna studnia z daszkiem i korbą. Żołnierze ciągną z niej wodę na zupę. Stanie też w środku osady, bo czemu nie. Kto pochyli się i zawoła, temu studnia zawsze przyzna rację.",
		Color(0.6, 0.6, 0.6), Color(0.3, 0.36, 0.5), 2.4, false, {}, [], {"open": true})
	_building(&"long_table", "Długi stół", &"castle", Vector2i(7, 4), {&"wood": 4, &"planks": 6}, 60,
		"Stół, dwie ławy i kocioł nad ogniem. W południe ustawia się tu kolejka po zupę, a po południu przychodzi pora na karty. Zupa jest za darmo i nie ubywa od niej jedzenia osady: każdy wrzuca do kotła coś z domu. Lepiej nie pytać co.",
		Color(0.7, 0.5, 0.3), Color(0.6, 0.4, 0.25), 1.0, false, {}, [], {"open": true})
	_building(&"campfire", "Ognisko", &"castle", Vector2i(5, 5), {&"wood": 6, &"stone": 4}, 40,
		"Kamienny krąg i kłody do siedzenia. Wieczorem siadają tu żołnierze i sąsiedzi, ktoś przynosi lutnię, a ktoś inny historię, która z każdym wieczorem robi się dłuższa. Może stać na dziedzińcu albo między domami.",
		Color(0.6, 0.6, 0.6), Color(0.6, 0.4, 0.25), 0.6, false, {}, [], {"open": true})
	_building(&"castle_barracks", "Koszary", &"castle", Vector2i(12, 10), {&"wood": 24, &"planks": 50, &"stone": 70}, 620,
		"Osiem prycz, ciepły piec i sznur na skarpety. Śpi tu, kto nie ma jeszcze domu, kto mieszka sam, albo kto wraca z nocnej warty i nie chce budzić dzieci. Reszta śpi u siebie. Prycze nie ograniczają liczby żołnierzy. Na drzwiach wisi lista chrapiących, alfabetycznie.",
		Color(0.6, 0.6, 0.58), Color(0.25, 0.33, 0.47), 5.0, false, {}, [],
		{"open": true, "privilege": &"castle", "gaps": [Rect2i(7, 6, 5, 4)], "door": Vector2i(3, 10)})
	_building(&"castle_kitchen", "Kuchnia zamkowa", &"castle", Vector2i(11, 9), {&"wood": 20, &"planks": 34, &"stone": 80}, 560,
		"Wielki komin, ceglany piec i okienko, przez które podaje się miski. Kucharz bierze z magazynu ryby, groch, kapustę albo grzyby i gotuje z nich gęstą zupę: z czterech porcji robi sześć. Żołnierz po takiej zupie ćwiczy o połowę szybciej. Gdy wojsko już zjadło, na zupę wpadają sąsiedzi. Kto zjadł tutaj, ten nie jada wieczorem w domu. Grochówka jest w czwartki. Kucharz uważa, że często jest czwartek.",
		Color(0.6, 0.6, 0.58), Color(0.25, 0.33, 0.47), 4.6, false,
		{"workers": 1, "inputs": {&"fish": 4}, "outputs": {&"soup": 6}, "second": [{&"beans": 4}, {&"soup": 6}], "third": [{&"cabbages": 4}, {&"soup": 6}], "fourth": [{&"mushrooms": 4}, {&"soup": 6}], "time": 45, "buffer": 4,
		"inner": ["soup"], "privilege": &"castle", "jobs": ["kucharz", "kucharka"]}, [],
		{"open": true, "spots": [Vector3(1.6, -2.35, 180)], "poses": ["stand"],
		"gaps": [Rect2i(0, 0, 2, 2)], "door": Vector2i(8, 9)})
	_building(&"castle_chapel", "Kaplica", &"castle", Vector2i(7, 12), {&"wood": 18, &"planks": 30, &"stone": 110}, 760,
		"Ciche miejsce z kolorowymi oknami i złotym słońcem nad ławkami. W południe i wieczorem ktoś z osady bije w dzwon, a dzwoni się też, gdy nasz statek wraca z daleka. Za każdy statek w drodze pali się tu świeczka. Kto posiedzi tu wieczorem, nazajutrz jest wypoczęty. Mewa na dzwonnicy jest głucha, więc nie narzeka.",
		Color(0.6, 0.6, 0.58), Color(0.25, 0.33, 0.47), 5.2, false, {}, [],
		{"open": true, "gaps": [Rect2i(0, 9, 2, 3), Rect2i(5, 9, 2, 3)], "door": Vector2i(3, 12)})
	_building(&"castle_armoury", "Szopa zbrojowni", &"castle", Vector2i(12, 9), {&"wood": 26, &"planks": 30, &"stone": 36}, 420,
		"Dach na słupach, a pod nim wszystko, co się błyszczy albo powinno. Toczydło z pedałem, kowadło do wyklepywania hełmów, ława do polerowania, drzewce na włócznie i kule liczone codziennie, bo mewy. Kto zadbał tu o swoje rzeczy, do końca następnego dnia ćwiczy o ćwierć szybciej. W stojaku stoją włócznie tych, którzy mają wolne. Gdy jest szopa, zamek trzyma w zapasie dwa razy więcej broni i przeszywanic.",
		Color(0.6, 0.6, 0.58), Color(0.5, 0.33, 0.2), 4.5, true, {}, [],
		{"open": true, "privilege": &"castle", "gaps": [Rect2i(9, 6, 3, 3)], "door": Vector2i(8, 9)})
	_building(&"powder_mill", "Prochownia", &"guard", Vector2i(16, 13), {&"wood": 30, &"planks": 30, &"stone": 70}, 720,
		"Trzy osobne domki za ziemnymi wałami, daleko od domów i ognia. Pasterze przywożą tu obornik, z którego na grządkach rośnie biała saletra. Potem trzeba ją zmielić z węglem drzewnym ze smolarni, przesiać i odnieść beczkę na palcach do piwniczki. Chodzi się tu w filcowych kapciach. Proch przyda się w kamieniołomie i na fajerwerki w święto plonów. Czasem coś zrobi „puff” i prochmistrz wraca do domu czarny jak kominiarz.",
		Color(0.6, 0.6, 0.6), Color(0.76, 0.56, 0.33), 3.6, false,
		{"workers": 2, "inputs": {&"saltpetre": 3, &"coal": 1}, "outputs": {&"powder": 2}, "second": [{&"dung": 1}, {&"saltpetre": 3}], "time": 150, "buffer": 3,
		"inner": ["saltpetre", "dung"], "privilege": &"black_powder", "jobs": ["prochmistrz", "prochmistrzyni"]}, [],
		{"open": true, "spots": [Vector3(0.2, 3.0, 0), Vector3(1.6, 2.4, 0)], "poses": ["stand", "stand"],
		"gaps": [Rect2i(6, 11, 4, 2)], "door": Vector2i(8, 13)})
	_building(&"battery", "Bateria", &"guard", Vector2i(13, 7), {&"wood": 16, &"planks": 24, &"stone": 90}, 640,
		"Kamienna bateria na skraju nabrzeża, na trzy działa. Działa odlewa huta żelaza, a gdzie huty nie ma, przywozi je za złoto królewski statek. Toczy się je tu po jednym, powoli i z sapaniem. Potem załoga wita salutem każdy duży statek: ładuje sam proch, zatyka uszy i bum, bum, bum. Goście czują się docenieni i dają o 1/10 więcej za wszystko, a czasem odpowiadają z własnych dział. Mewy są przeciwne.",
		Color(0.86, 0.81, 0.7), Color(0.32, 0.36, 0.43), 1.9, false,
		{"workers": 3, "time": 60, "battery": true, "extra": {&"cannon": 3, &"powder": 4}, "privilege": &"black_powder", "jobs": ["kanonier", "kanonierka"]}, [],
		{"open": true, "spots": [Vector3(0, -0.6, 0), Vector3(-3.0, -0.6, 0), Vector3(3.0, -0.6, 0)], "poses": ["stand", "stand", "stand"]})
	_building(&"inn", "Gospoda", &"housing", Vector2i(15, 14), {&"wood": 30, &"planks": 44, &"stone": 40}, 760,
		"Duży pokój całej osady, z lipą na podwórku. Wieczorem jest potańcówka albo kręgle, starsi grają w warcaby, a dziadek zasypia w fotelu. Zagląda kilkoro sąsiadów, codziennie kto inny, i nikt nie płaci. Dorośli piją piwo, cydr i wino, dzieci sok z jabłek, a do tego jest ser i szarlotka, a od święta jajecznica z truflami. Gdy zimno, ze szczyptą przypraw robi się grzaniec, po którym jeszcze rano jest ciepło. Wszystko tylko z nadwyżek. Czasem trafi tu marynarz i ten akurat płaci.",
		Color(0.93, 0.83, 0.6), Color(0.42, 0.29, 0.17), 5.4, true,
		{"workers": 2, "inputs": {&"beer": 1, &"cider": 1, &"mead": 1, &"wine": 1, &"cheese": 1, &"apples": 1, &"truffles": 1, &"spices": 1}, "outputs": {&"gold": 1}, "time": 60, "tavern": true, "inn": true, "jobs": ["gospodarz", "gospodyni"]}, [],
		{"luxury": true, "spots": [Vector3(0.0, 3.2, 180), Vector3(5.3, 0.78, 180)], "poses": ["stand", "bench"],
		"gaps": [Rect2i(0, 0, 3, 2), Rect2i(13, 11, 2, 3)], "door": Vector2i(7, 14)})
	_building(&"harbour_crane", "Dźwig portowy", &"storage", Vector2i(5, 5), {&"wood": 24, &"planks": 20, &"stone": 24}, 480,
		"Stawia się go na skraju kamiennego nabrzeża, przodem do wody. Dwie osoby chodzą w kołach i ładunek jedzie w górę. Przy statku pod dźwigiem każdy przynosi podwójnie, bo nikt nie dźwiga po trapie, a królewski statek rozładowuje się dwa razy szybciej. Nasze statki handlowe chętnie cumują właśnie pod nim, a królewski trzyma się swojego miejsca.",
		Color(0.7, 0.7, 0.7), Color(0.54, 0.31, 0.19), 5.0, false,
		{"workers": 2, "time": 0, "crane": true, "jobs": ["dźwigowy", "dźwigowa"]}, [],
		{"spots": [Vector3(-1.0, 1.5, 0), Vector3(1.1, 1.4, 20)], "poses": ["stand", "stand"]})
	_building(&"cart_shed", "Wozownia", &"storage", Vector2i(8, 10), {&"wood": 14, &"planks": 12}, 420,
		"Woźnice z końmi i wozami. Wóz bierze 4 razy więcej niż człowiek i jedzie szybciej, ale tylko drogą. Doprowadź drogę do wozowni, magazynu i warsztatów.",
		Color(0.72, 0.55, 0.38), Color(0.5, 0.32, 0.2), 3.4, false,
		{"workers": 2, "time": 0, "carts": true, "jobs": ["woźnica", "woźniczka"]}, [],
		{"yard": 3.2, "open": true, "spots": [Vector3(0, 0.6, 90), Vector3(0, 2.6, 270)], "poses": ["stand", "stand"]})
	# --- the king's board
	_commission(&"shirts", 1, "Koszule królewskie",
		"Bractwo Kruka zdjęło mi pranie prosto ze sznura! Pływają teraz w moich koszulach i mówią, że to żagle. Proszę o interwencję.",
		["Mokra Skarpeta"], "Koszule wróciły. Jedna jest za ciasna, więc Krukom też nie było łatwo. Dziękuję!",
		"Kruki tak się Wami przejęły, że zapomniały zdjąć pranie z masztu. Moja flota zdjęła je sama. Bez Was by się nie udało!")
	_commission(&"lost_way", 1, "Zgubili drogę",
		"Okręt Bractwa od trzech dni pyta moich rybaków o drogę do domu, a przy okazji zjada im śniadania. Wskażcie kierunek. Może być salwą.",
		["Krzywy Kompas"], "Popłynęli do domu, i to od razu w dobrą stronę! Rybacy jedzą wreszcie sami. Dziękuję!",
		"Po spotkaniu z Wami Kruki same poprosiły o eskortę. Rybacy zjedli śniadanie przed południem. Pięknie dziękuję!")
	_commission(&"soup", 1, "Kto zjadł zupę",
		"Z królewskiej łodzi zniknął garnek zupy. Został liścik: „Dobre, ale mało soli”. Podpisu brak, jest za to rysunek kruka.",
		["Pechowa Łyżka"], "Garnek się odnalazł, umyty! Kucharz płakał ze wzruszenia i dosolił. Dziękuję!",
		"Kiedy Kruki zajmowały się Wami, mój kucharz odebrał garnek. Bohaterska robota, choć mokra. Dziękuję!")
	_commission(&"gingerbread", 2, "Piernikowy szlak",
		"Od soboty nie przepłynął żaden statek z piernikami. Dwór chudnie, a nadworny piekarz wzdycha tak, że gasną świece.",
		["Trzynasta Mewa"], "Pierniki dopłynęły! Połowę zjadłem, zanim skończyłem ten list. Dziękuję w imieniu dworu!",
		"Kruki tak długo Was goniły, że sześć statków z piernikami przemknęło bokiem. Taki był plan, prawda? Dziękuję!")
	_commission(&"treasure", 2, "Skarb, którego nie ma",
		"Bractwo szuka na moich wodach skarbu. Ogłaszam, że żadnego skarbu tam nie ma. Proszę też, żeby się Państwo pospieszyli.",
		["Prawie Zdobycz"], "Skarbu nadal nie ma, i to w tym samym miejscu, co zawsze. Bardzo dziękuję!",
		"Zanim Kruki załatały dziury po Waszych kulach, skarb, którego nie było, zdążył się przeprowadzić. Dziękuję!")
	_commission(&"singing", 2, "Nocne śpiewy",
		"Co noc Kruki śpiewają latarnikowi pod oknem. Fałszują. Latarnik prosi o ciszę, a ja o latarnika, bo zaczął im wtórować.",
		["Fałszywa Nuta"], "Cisza! Latarnik śpi trzecią dobę, a statki omijają go na palcach. Dziękuję!",
		"Kruki zachrypły od wołania „ognia!” i nie śpiewają. O to właśnie chodziło. Latarnik całuje Was w czoło!")
	_commission(&"two_ravens", 3, "Dwa kruki na grzędzie",
		"Jeden Kruk się zgubił, drugi popłynął go szukać i teraz mam dwa. Tylko dla załóg o mocnych nerwach i suchych skarpetach.",
		["Czarny Naleśnik", "Zapasowy Naleśnik"], "Dwa naraz! Kazałem bić w dzwony, aż dzwonnik poprosił o przerwę. Dziękuję z całego serca!",
		"Dwóch na jednego, a i tak Kruki wróciły zmęczone. Moja flota złapała je przy podwieczorku. To Wasza zasługa!")
	_commission(&"jubilee", 3, "Jubileusz Bractwa",
		"Bractwo świętuje dziesięć lat od swojej pierwszej porażki. Przypłynęły dwa okręty, żeby miał kto klaskać. Dołóżcie fajerwerki.",
		["Wielka Fanfara", "Mała Fanfara"], "Mają teraz co świętować za rok! Dwie bandery jednego dnia, brawo i dziękuję!",
		"Tort im zamókł, a fanfary zardzewiały. Resztę załatwiła moja flota, z kawałkiem tortu w ręku. Dziękuję!")
	_commission(&"tea", 3, "Porwana herbata",
		"Dwa okręty porwały królewską herbatę. Bez herbaty nie podpisuję dekretów, a bez dekretów nie ma deserów. Sytuacja jest poważna.",
		["Letnia Herbata", "Drugi Imbryk"], "Herbata uratowana, podpisałem wszystko naraz! Podobno także cudzy przepis na sernik. Dziękuję!",
		"Kruki tak się spieszyły na bitwę z Wami, że zostawiły herbatę na brzegu. Piję Wasze zdrowie. Dziękuję!")
	# --- letters (numbers for 50 people; gold makes up what the other gifts are not worth)
	_privilege(&"deep_harbour", &"port", Vector2i(0, 1), "Port na głębokiej wodzie",
		"Król przysyła mistrza od długich pali i jeszcze dłuższych opowieści. Nabrzeża i pomosty staną nawet tam, gdzie dna nie widać.",
		"icons/road_quay_high", "deep_harbour", [], {&"planks": 80, &"stone": 120, &"fish": 30, &"gold": 25}, {&"harbour_depth": 12.0})
	_privilege(&"ship_plan", &"port", Vector2i(1, 0), "Plan galeonu",
		"Rysunki największego statku świata, z podpisem króla i śladem po kubku. Duża stocznia zbuduje według nich galeon.",
		"icons/build_galleon", "ship_plan", [&"deep_harbour"], {&"planks": 150, &"leather": 20, &"wool": 30, &"gold": 45})
	_privilege(&"crane", &"port", Vector2i(1, 2), "Mocniejsze dźwigi",
		"Królewski mistrz od lin i bloczków poprawi każdy dźwig w porcie. Udźwignie trzy razy tyle, co człowiek, a skrzypieć będzie na jedną nutę.",
		"icons/build_harbour_crane", "deep_harbour", [&"deep_harbour"], {&"planks": 100, &"wood": 60, &"leather": 15, &"gold": 30}, {&"crane_loads": 3.0})
	_privilege(&"big_fields", &"fields", Vector2i(0, 1), "Większe pola",
		"Pola i ogrody dwa razy większe: do 800 m². Król pytał, czy widać je z pałacu. Jeszcze nie, ale to dobry początek.",
		"icons/build_field", "big_fields", [], {&"planks": 60, &"stone": 40, &"bread": 40, &"gold": 15}, {&"field_cells": 800.0})
	_privilege(&"black_powder", &"crafts", Vector2i(0, 2), "Czarny proch",
		"Król przysyła przepis z nadpalonym rogiem. Wolno Wam zbudować prochownię i baterię na nabrzeżu. Na dole dopisek: „Nie próbować w kuchni.”",
		"icons/build_powder_mill", "black_powder", [], {&"planks": 80, &"stone": 60, &"leather": 15, &"gold": 40})
	_privilege(&"castle", &"town", Vector2i(0, 2), "Zamek",
		"Król zgadza się na mury, wieże i wszystko, co zamek mieć powinien. Prosi tylko o jeden pokój z widokiem na morze i bez przeciągów.",
		"icons/wall_high", "castle", [], {&"planks": 60, &"stone": 120, &"bread": 40, &"gold": 50})
	for page: Array in [[&"lighthouse", &"port", Vector2i(2, 1), "Latarnia morska", [&"ship_plan", &"crane"]],
			[&"big_herds", &"fields", Vector2i(1, 0), "Większe stada", [&"big_fields"]], [&"new_crops", &"fields", Vector2i(1, 2), "Nowe uprawy", [&"big_fields"]],
			[&"extensions", &"crafts", Vector2i(0, 1), "Rozbudowy warsztatów", []], [&"new_crafts", &"crafts", Vector2i(1, 1), "Nowe warsztaty", [&"extensions"]],
			[&"town_houses", &"town", Vector2i(0, 1), "Domy miejskie", []], [&"town_hall", &"town", Vector2i(1, 1), "Ratusz", [&"town_houses"]], [&"great_works", &"town", Vector2i(2, 1), "Wielkie budowle", [&"town_hall"]],
			[&"parks", &"beauty", Vector2i(0, 1), "Parki", []], [&"fountains", &"beauty", Vector2i(1, 0), "Fontanny", [&"parks"]], [&"statues", &"beauty", Vector2i(1, 2), "Posągi", [&"parks"]]]:
		_privilege(page[0], page[1], page[2], page[3], "", "", "", page[4])
	_ship(&"cutter", "Kuter rybacki", "Zamów kuter", "Pływa z załogą sieciarni na głęboką wodę po ryby.", {&"wood": 4, &"planks": 6}, 48, 2.1, &"fish", FleetSystem.NAMES, 1.0, false, {"cloth": 4})
	_ship(&"cog", "Koga kupiecka", "Zamów kogę", "Mała, pękata i dzielna. Zabiera do 60 sztuk towarów na Stary Kontynent i wraca ze złotem.", {&"wood": 5, &"planks": 9}, 60, 2.4, &"goods",
		["Łupinka", "Pękata Berta", "Złota Rybka", "Grosik", "Dukat", "Orzeszek", "Dobry Interes", "Baryłka", "Pani Kasztelanowa", "Bułeczka", "Zielony Groszek", "Kaczuszka", "Reszta Się Należy", "Trzy Dukaty"], 1.0, false, {"tar": 4, "fittings": 4, "cloth": 6})
	_ship(&"caravel", "Karawelka pocztowa", "Zamów karawelkę", "Szybka jak plotka. Co dwa dni przywozi list, zwykle o to, czego mamy pod dostatkiem, i wieści, co będzie szukane w następnej porze roku.",
		{&"wood": 4, &"planks": 8}, 0, 2.2, &"mail",
		["Jaskółka", "Poczta Pantoflowa", "Znaczek", "Polecona", "Zwrot do Nadawcy", "Pieczątka", "Szybki Liścik", "Gołąbek", "Bardzo Pilne", "Plotkara", "Dobra Nowina", "Ptasia Poczta"], 1.5, false, {"lookout": 260.0, "tar": 3, "cloth": 6})
	_ship(&"schooner", "Szkuner", "Zamów szkuner", "Smukły, tani i szybki jak plotka o cieście. Zabiera do 36 sztuk towarów, ale na Stary Kontynent i z powrotem śmiga, zanim koga zdąży zdjąć czapkę.",
		{&"wood": 3, &"planks": 6}, 36, 2.05, &"goods",
		["Delfin", "Chyża Hela", "Wiatr w Kieszeni", "Już Lecę", "Smukła Zuzia", "Śmigły Śledź", "Dwa Maszty Temu", "Bryza", "Spóźnialska", "Ostatni Dzwonek", "Lekka Ręka", "Gonitwa"], 1.45, false,
		{"lookout": 270.0, "tar": 3, "fittings": 3, "cloth": 8, "guns": 4, "powder": 2, "arms_cost": {&"planks": 3, &"cannon": 1} as Dictionary[StringName, int]})
	_ship(&"gunboat", "Kanonierka", "Zamów kanonierkę", "Mała łódź z wielkim działem na dziobie. Po każdym strzale odjeżdża do tyłu, więc celuje i cofa się jednocześnie. Towarów nie wozi, za to w bitwie jedna jej kula robi dziurę jak drzwi.",
		{&"wood": 3, &"planks": 5}, 0, 2.1, &"",
		["Wróbelek", "Mała Złośnica", "Duże Bum", "Kichnięcie", "Pchła", "Groźna Kasia", "Korek od Wina", "Rakieta Babci", "Niedoceniana", "Cofnij Się", "Huk i Spółka", "Cicha Woda"], 0.95, false,
		{"half_long": 5, "privilege": &"black_powder", "tar": 3, "cloth": 4, "guns": 1, "powder": 3, "bow_gun": true, "last_cost": {&"cannon": 3} as Dictionary[StringName, int]})
	_ship(&"brig", "Bryg handlowy", "Zamów bryg", "Dwa maszty i ładownia jak stodoła: 240 sztuk towarów w jednym rejsie na Stary Kontynent. Cumuje przy wysokim nabrzeżu na głębokiej wodzie.",
		{&"wood": 14, &"planks": 26}, 240, 3.4, &"goods",
		["Duma Portu", "Gruba Wanda", "Złoty Interes", "Wielki Śledź", "Królewna Fala", "Dębowa Panna", "Morska Stodoła", "Niezatapialna", "Pani Ładownia", "Cztery Wiatry", "Srebrna Mewa", "Hrabina Bryza"], 1.1, true, {"lookout": 290.0, "cloth": 16, "tar": 6, "fittings": 6, "guns": 8, "powder": 3, "arms_cost": {&"planks": 8, &"cannon": 2} as Dictionary[StringName, int]})
	_ship(&"yacht", "Jacht gubernatora", "Zamów jacht", "Prywatna zabawka na zatokę: fotel przy kole, czajniczek na mapie i mewa w Waszym kapeluszu na dziobie. Towarów nie wozi. Za to bosak sięga po skrzynie dużo dalej niż na innych statkach, a z pokładu łowi się ryby.",
		{&"wood": 3, &"planks": 5, &"gold": 2}, 0, 1.85, &"",
		["Mewa Gubernatora", "Druga Herbata", "Nic Nie Muszę", "Ważne Sprawy", "Pilna Narada", "Słodkie Lenistwo", "Byle Nie Papiery", "Wolna Sobota", "Urlop na Żądanie", "Podwieczorek", "Zaraz Wracam", "Biuro na Falach"], 1.4, false,
		{"half_long": 5, "nimble": 1.5, "tar": 2, "cloth": 4, "hook": 5.0, "rod": true})
	_ship(&"fluyt", "Fluita", "Zamów fluitę", "Gruba, powolna i tania: pływająca spiżarnia z serem na żaglu i dymiącym kominkiem. Zabiera aż 340 sztuk towarów, ale na Stary Kontynent się nie spieszy, bo zupa wystygnie. Cumuje przy wysokim nabrzeżu na głębokiej wodzie.",
		{&"wood": 13, &"planks": 24}, 340, 3.8, &"goods",
		["Gruby Śledź", "Okrągła Zosia", "Złota Gouda", "Pełna Micha", "Gruszka", "Dokładka", "Powoli Ale Dużo", "Zupa Jeszcze Ciepła", "Pulchna Jagna", "Spiżarnia Babci", "Nie Popędzaj", "Ostatni Kęs"], 0.8, true,
		{"half_long": 12, "seaward": 4.5, "nimble": 0.85, "lookout": 280.0, "cloth": 18, "tar": 7, "fittings": 7, "guns": 8, "powder": 3, "arms_cost": {&"planks": 8, &"cannon": 2} as Dictionary[StringName, int]})
	_ship(&"carrack", "Karaka", "Zamów karakę", "Stary pływający zamek z blankami, domkiem kapitana i śpiącym niedźwiedziem. Zabiera do 380 sztuk towarów i jako jedyna pływa także w sztormie. Jako okręt wojenny znosi najwięcej trafień, tylko błagam, nie każcie jej skręcać.",
		{&"wood": 24, &"planks": 42, &"gold": 3}, 380, 4.3, &"goods",
		["Stary Zamek", "Śpiący Niedźwiedź", "Babcia Agata", "Twierdza Marta", "Nie Budzić", "Wielka Skrzynia", "Trzy Piętra", "Solidna Firma", "Zamek na Spacerze", "Gruba Baszta", "Sztorm? Jaki Sztorm", "Ciężka Jadwiga"], 0.85, true,
		{"half_long": 15, "seaward": 7.2, "nimble": 0.75, "steady": true, "lookout": 330.0, "cloth": 24, "tar": 8, "fittings": 9, "guns": 12, "powder": 4, "arms_cost": {&"planks": 12, &"cannon": 3} as Dictionary[StringName, int]})
	_ship(&"liner", "Liniowiec", "Zamów liniowiec", "Duma admirała: największy okręt ze wszystkich, z dwoma rzędami furt, trzema latarniami i lwem, który rządzi chochlą. Zabiera do 300 sztuk towarów, a kupcy na jego widok płacą o 1/5 więcej. Jako wojenny ma po 16 dział na burcie, a gdy walczy, reszta floty ładuje szybciej. Cumuje przy wysokim nabrzeżu z 39 m głębokiej wody.",
		{&"wood": 32, &"planks": 58, &"wool": 6, &"gold": 10}, 300, 4.8, &"goods",
		["Lew z Chochlą", "Admirał Zupa", "Dwa Pokłady", "Jego Ogromność", "Złoty Lew", "Królewska Dokładka", "Nie Mieści Się", "Pani Admirałowa", "Góra Żagli", "Król na Falach", "Skromny Początek", "Druga Dokładka"], 0.9, true,
		{"half_long": 18, "seaward": 10.5, "nimble": 0.8, "renown": 1.2, "lookout": 370.0, "cloth": 34, "tar": 10, "fittings": 12, "guns": 32, "powder": 5, "arms_cost": {&"planks": 16, &"cannon": 8} as Dictionary[StringName, int]})
	_ship(&"raven", "Zdobyczny Kruk", "", "Okręt Bractwa Kruka, teraz nasz: w dwóch trzecich pomalowany, z praniem między masztami i obrażonym krukiem w chuście. Nie da się go zamówić, tylko wygrać w trudnym zleceniu króla. Dopóki nie strzeli, inne Kruki biorą go za swojego.",
		{}, 160, 3.4, &"goods",
		["Obrażony Kruk", "Była Łyżka", "Dwie Trzecie", "Pranie Pana Kruka", "Nasz Ci On", "Znaleziony Kompas", "Druga Szansa", "Schnie Farba"], 1.15, true,
		{"prize": true, "lookout": 300.0, "tar": 6, "fittings": 5, "guns": 8, "powder": 3})
	_ship(&"corvette", "Korweta", "Zamów korwetę", "Lekka, niska i zwrotna jak kot na śliskiej podłodze: żaden okręt nie zawraca szybciej. W pokoju zabiera do 90 sztuk towarów, w bitwie wchodzi wrogowi za rufę, zanim ten znajdzie lunetę.",
		{&"wood": 11, &"planks": 20}, 90, 3.3, &"goods",
		["Jaskółka Morska", "Zwinna Ola", "Hop na Bok", "Piruet", "Łobuziara", "Zygzak", "Gdzie Ona Jest", "Iskierka", "Tu Mnie Nie Ma", "Psotnica", "Szybki Zakręt", "Mokra Koronka"], 1.2, true,
		{"seaward": 3.4, "nimble": 1.7, "lookout": 310.0, "cloth": 14, "tar": 5, "fittings": 5, "guns": 8, "powder": 3, "arms_cost": {&"planks": 7, &"cannon": 2} as Dictionary[StringName, int]})
	_ship(&"frigate", "Fregata", "Zamów fregatę", "Długa, niska i szybka: królowa pościgów. Zabiera do 150 sztuk towarów, z jej masztu widać najdalej, a jako okręt wojenny ma osiem dział na każdej burcie. Cumuje przy wysokim nabrzeżu z 33 m głębokiej wody.",
		{&"wood": 20, &"planks": 36, &"gold": 3}, 150, 3.8, &"goods",
		["Złoty Chart", "Łowczyni Fal", "Długa Marta", "Wiatr w Uszach", "Nie Dogonisz", "Pani Komandorowa", "Raz-Dwa", "Dzielna Jadwiga", "Pościg za Kolacją", "Srebrna Ostroga", "Chyża Królowa", "Dziewięć Furt"], 1.25, true,
		{"half_long": 15, "seaward": 7.2, "nimble": 1.1, "lookout": 380.0, "cloth": 22, "tar": 7, "fittings": 8, "guns": 16, "powder": 4, "arms_cost": {&"planks": 12, &"cannon": 4} as Dictionary[StringName, int]})
	_ship(&"galleon", "Galeon królewski", "Zamów galeon", "Duma floty: 420 sztuk towarów, a kupcy na jego widok płacą o 1/5 więcej. Cumuje przy wysokim nabrzeżu z 33 m głębokiej wody.",
		{&"wood": 24, &"planks": 44, &"wool": 5, &"gold": 7}, 420, 4.2, &"goods",
		["Złoty Konik", "Królowa Mórz", "Jego Wielkość", "Słońce Osady", "Nie Ma Mocnych", "Pani Admirałowa", "Wielka Ciotka", "Szczyt Skromności", "Trzy Maszty Radości", "Złota Korona", "Duma Króla", "Morski Pałac"], 1.0, true,
		{"half_long": 15, "seaward": 7.2, "privilege": &"ship_plan", "renown": 1.2, "lookout": 360.0, "cloth": 24, "tar": 8, "fittings": 10, "guns": 12, "powder": 4, "arms_cost": {&"planks": 12, &"cannon": 3} as Dictionary[StringName, int]})
	_letter(&"king_first", &"king", "Moi drodzy osadnicy! Cieszę się, że nie zatonęliście. Przyślijcie trochę drewna z nowej ziemi, bo ministrowie twierdzą, że cały ten kontynent sobie wymyśliłem.",
		"Drewno leży w sali tronowej. Ministrowie pukają w nie i milczą. Dziękuję!", {&"wood": 30}, {&"planks": 10}, 0, true)
	_letter(&"king_feast", &"king", "Wyprawiam ucztę dla dwustu gości. Zaprosiłem trzystu. Potrzebuję chleba i sera, zanim ktoś zacznie liczyć krzesła.",
		"Uczta się udała! Krzeseł zabrakło, ale nikt nie chciał siadać, tak smakowało.", {&"bread": 40, &"cheese": 12})
	_letter(&"king_throne", &"king", "Mój tron skrzypi na każdej naradzie i wszyscy udają, że nie słyszą. Przyślijcie desek na nowy. Mocnych. Nie pytajcie dlaczego.",
		"Nowy tron nie skrzypi. Teraz skrzypi podłoga, ale to już sprawa ministra podłóg.", {&"planks": 40})
	_letter(&"king_families", &"king", "Dwie rodziny codziennie pytają mnie o drogę do Was. Przyślijcie kamień na nowe nabrzeże, a wsadzę je na statek razem z kuframi i babcią.",
		"Nabrzeże stoi, rodziny już się pakują. Babcia wzięła tylko trzy kufry.", {&"stone": 50}, {}, 2)
	_letter(&"cook_eggs", &"cook", "Ratunku! Obiecałem królowi omlet na sto jaj, a królewska kura poszła na urlop. Uratujcie moją czapkę i mój honor!",
		"Omlet zajął cały stół! Kura wróciła, spojrzała i znowu poszła na urlop.", {&"eggs": 30}, {&"flour": 15})
	_letter(&"cook_fish", &"cook", "Podobno u Was ryby same wskakują do łódek. Przyślijcie kilka koszy, zrobię z nich zupę, o której będą śpiewać. Oby ładnie.",
		"Śpiewają! Trochę fałszywie, ale z pełnymi ustami inaczej się nie da.", {&"fish": 40}, {&"bread": 10})
	_letter(&"cook_vegetables", &"cook", "Król zjadł marchewkę i powiedział „jeszcze”. To się nigdy dotąd nie zdarzyło. Przyślijcie warzyw, póki pamięta!",
		"Zjadł wszystko, nawet cebulę. Lekarz króla płakał ze szczęścia. Albo od cebuli.", {&"carrots": 25, &"onions": 15})
	_letter(&"cook_forest", &"cook", "Szukam smaku lasu. Próbowałem ugotować szyszkę i nie polecam. Macie może grzyby i zioła?",
		"To jest to! Szyszkę oddałem wiewiórce, też nie chciała.", {&"mushrooms": 25, &"herbs": 15}, {&"cheese": 6})
	_letter(&"aunt_wool", &"aunt", "Kochani, dziergam skarpety dla całej rodziny, a rodzina ciągle rośnie. Przyślijcie wełny. I piszcie częściej, bo się martwię!",
		"Skarpety gotowe! Dla Was też coś zrobiłam, bo na pewno chodzicie za lekko ubrani.", {&"wool": 15}, {&"coat": 3})
	_letter(&"aunt_apples", &"aunt", "Śniły mi się jabłka z Waszego lasu. Sąsiadka mówi, że to znak. Ja mówię, że to ochota na szarlotkę.",
		"Szarlotka wyszła tak dobra, że sąsiadka przyznała mi rację. Pierwszy raz od lat!", {&"apples": 25}, {&"pancakes": 12})
	_letter(&"aunt_nephew", &"aunt", "Mój siostrzeniec z żoną marzą o wyjeździe do Was. Przyślijcie im coś na drogę, bo on bez kanapki nie wsiądzie na żaden statek.",
		"Zjedli połowę jeszcze przed portem. Są już w drodze, zaopiekujcie się nimi!", {&"bread": 25, &"berries": 15}, {}, 1)
	_letter(&"captain_planks", &"captain", "Mój statek ma nową dziurę. Ładna, okrągła, ale jednak dziura. Załatam ją Waszymi deskami, a odwdzięczę się kamieniem z ładowni.",
		"Pływamy! Dziura została w porcie, na pamiątkę.", {&"planks": 30}, {&"stone": 25})
	_letter(&"captain_supplies", &"captain", "Załoga od miesiąca je suchary i zaczyna mówić do nich po imieniu. Macie mięso i orzechy? To pilne, jeden suchar dostał już koję.",
		"Załoga najedzona, suchary zwolnione ze służby z honorami.", {&"meat": 15, &"nuts": 20})
	_letter(&"merchant_shoes", &"merchant", "Damy w stolicy chcą nosić „prawdziwe buty z dzikiego kontynentu”. Nie mówię im, że szyje je bardzo spokojny szewc. Biorę każdą parę!",
		"Sprzedane w jeden poranek! Jedna dama kupiła trzy lewe i jest zachwycona.", {&"shoes": 10})
	_letter(&"merchant_leather", &"merchant", "Potrzebuję skóry na sakiewki. Sakiewki są mi potrzebne na złoto, a złoto dam Wam. Interes się kręci!",
		"Sakiewki rozeszły się od ręki. Mam teraz za dużo złota i za mało sakiewek.", {&"leather": 20})
	_letter(&"merchant_pumpkins", &"merchant", "Zapanowała moda na dynie. Nikt nie wie po co, ale każdy musi mieć jedną. Przyślijcie, zanim im przejdzie!",
		"Moda właśnie minęła, ale zdążyłam. Teraz modna jest rzepa, proszę się nie śmiać.", {&"pumpkins": 25})
	_letter(&"builder_stone", &"builder", "Buduję wieżę. Narysowałem ją trochę krzywo, więc potrzebuję kamienia, żeby podeprzeć rysunek. To znaczy wieżę.",
		"Wieża stoi prosto! To rysunek był krzywy.", {&"stone": 50}, {&"planks": 20})
	_letter(&"builder_wood", &"builder", "Mój najlepszy cieśla chce się do Was przeprowadzić z całą rodziną. Puszczę go, ale za porządną furę drewna. Pusto tu będzie bez jego gwizdania.",
		"Cieśla już płynie. W warsztacie cisza, aż miło. No dobrze, trochę tęsknię.", {&"wood": 60}, {}, 1)
	_letter(&"scholar_herbs", &"scholar", "Piszę księgę o roślinach nowego świata. Na razie ma tytuł i plamę z atramentu. Poproszę o zioła i jagody do badań.",
		"Zioła opisane, jagody… też opisane. Z pamięci, bo zjadłem próbki.", {&"herbs": 20, &"berries": 15})
	_letter(&"scholar_samples", &"scholar", "Czy kamień z nowego świata jest twardszy od naszego? A drewno bardziej drewniane? Nauka musi to wiedzieć! Proszę o próbki.",
		"Wyniki: kamień twardy, drewno drewniane. Dostałem za to medal!", {&"stone": 20, &"wood": 20, &"planks": 10})
	_letter(&"admiral_coats", &"admiral", "Na okręcie wieje. Marynarze się nie skarżą, ale słyszę, jak szczękają zębami w rytm werbla. Proszę o ciepłe kożuchy.",
		"Zęby umilkły, werbel gra solo. Flota dziękuje.", {&"coat": 6})
	_letter(&"admiral_milk", &"admiral", "Mój kot odmawia wejścia na pokład bez mleka i świeżej ryby. Bez kota nie wypływam ja, a beze mnie flota. Sprawa jest więc państwowa.",
		"Kot na pokładzie, flota na morzu. Rozkazy wydaje teraz głównie on.", {&"milk": 20, &"fish": 15})
	_letter(&"cook_spices", &"cook", "Podobno zawijają do Was statki z Wysp Korzennych! U nas pieprz liczy się na ziarnka i król dostaje dwa. Podzielicie się?",
		"Król kichnął dwanaście razy i poprosił o dokładkę. Dziękuję!", {&"spices": 6})
	_letter(&"cook_truffles", &"cook", "Hrabia Pulpet zapowiedział wizytę i będzie kręcił nosem. Chcę, żeby kręcił nim z zachwytu. Macie trufle? Ja mam tylko masło i nadzieję.",
		"Hrabia zjadł, zamilkł i zapłakał. Potem poprosił o adres świni.", {&"truffles": 6})
	_letter(&"scholar_amber", &"scholar", "Podobno po sztormie morze wyrzuca u Was bursztyn. Szukam takiego z muchą w środku. Mam do niej kilka pytań.",
		"Mucha milczy od tysięcy lat, ale robi świetne wrażenie. Dziękuję!", {&"amber": 6})
	_letter(&"cook_salt", &"cook", "Pomyliłem sól z cukrem. Król dostał słone ciasto, a potem słodką zupę, dla równowagi. Teraz nie mam już ani jednego, ani drugiego. Przyślecie soli?",
		"Sól stoi po lewej, cukier po prawej. Albo odwrotnie. Zaraz spróbuję.", {&"salt": 20})
	_letter(&"captain_salted", &"captain", "Płyniemy daleko, a świeża ryba na trzeci dzień zaczyna mieć własne zdanie. Beczka solonych milczy przez cały rok. Macie takie?",
		"Beczki milczą, załoga je. Tylko pić się wszystkim chce.", {&"salted_fish": 25})
	_letter(&"builder_bricks", &"builder", "Wieża stoi już prosto! To znaczy: krzywo, ale tym razem w drugą stronę, więc średnio jest prosta. Na podporę potrzebuję cegieł. Dużo cegieł.",
		"Podpora stoi. Wieża się na niej opiera, a ja na wieży. Nikt się nie rusza.", {&"bricks": 30})
	_letter(&"aunt_pots", &"aunt", "Sąsiadka przyszła na herbatę i od śmiechu spadł nam ze stołu cały serwis. Żart był dobry, ale pić nie ma z czego. Przyślecie naczynia?",
		"Naczynia przepiękne! Jeden dzbanek jest krzywy i to on jest teraz moim ulubionym.", {&"pots": 16})
	_letter(&"captain_tar", &"captain", "Mój okręt przecieka w tylu miejscach, że załoga nadała im imiona. Zośka jest największa. Przyślijcie smołę, zanim Zośka dorośnie!",
		"Zośka zaklejona, dno suche, a mój lewy but został na pokładzie na zawsze.", {&"tar": 14}, {&"stone": 20})
	_letter(&"cook_coal", &"cook", "Piec w pałacu zgasł i nikt nie chce się przyznać, że to przez moją zupę. Potrzebuję węgla drzewnego, zanim król zapyta o obiad!",
		"Piec znowu huczy! Zupa też huczy, ale to podobno tak ma być.", {&"coal": 16})
	_letter(&"king_iron", &"king", "Drzwi do skarbca tak skrzypią, że budzą całe królestwo, gdy w nocy idę policzyć złoto. To znaczy: gdy idę po ciastko. Kowal chce zrobić nowe, tylko nie ma z czego. Przyślecie żelazo?",
		"Nowe drzwi zamykają się bezszelestnie. Niestety ciastka dalej chrupią.", {&"iron": 20})
	_letter(&"builder_tools", &"builder", "Moi robotnicy mają jeden młotek na dziewięciu. Codziennie rano losujemy, kto dziś pracuje, a reszta mu doradza. Przyślijcie narzędzi, bo od rad wieża się chwieje!",
		"Teraz pracuje dziewięciu, a nie doradza nikt. Ta cisza jest trochę niepokojąca.", {&"tools": 14}, {&"stone": 30})
	_letter(&"admiral_fittings", &"admiral", "Mój nowy okręt trzyma się na gwoździach, linach i dobrym słowie. Dobre słowo właśnie nam się skończyło. Macie okucia?",
		"Okręt trzyma się znakomicie. Dobre słowo zachowam na następny sztorm.", {&"fittings": 14}, {&"planks": 20})
	_letter(&"king_horse", &"king", "Mój koń ma dwadzieścia sześć lat i zasypia w pochodach. Ostatnio zasnąłem razem z nim i procesja poszła dalej bez nas. Znajdzie się u Was młodszy?",
		"Nowy koń jest wspaniały. Stary jeździ teraz z tyłu, w powozie, i patrzy z góry.", {&"horse": 1})
	_letter(&"admiral_horse", &"admiral", "Potrzebuję konia. Wiem, że jestem admirałem. Do portu mam jednak dwie godziny pod górę, a okręt tam nie wjeżdża, sprawdzałem.",
		"Koń zapoznał się z okrętem i uważa, że za bardzo się buja. Doszliśmy do porozumienia.", {&"horse": 1}, {&"planks": 20})
	_letter(&"scholar_ore", &"scholar", "Twierdzę, że ruda żelaza pamięta, gdzie leżała, i zawsze próbuje wrócić do domu. Potrzebuję próbek. Tylko proszę je dobrze zawiązać!",
		"Ruda leży na biurku i od tygodnia nigdzie nie uciekła. Podejrzewam, że udaje.", {&"ore": 25})
	_letter(&"king_wine", &"king", "Poseł z sąsiedniego królestwa przywiózł swoje wino i patrzył, czy się skrzywię. Nie skrzywiłem się, ale oko mi drgnęło. Przyślijcie coś, żeby teraz drgnęło jemu!",
		"Poseł spróbował, usiadł i podpisał wszystko, co leżało na stole. Także jadłospis.", {&"wine": 12})
	_letter(&"aunt_raisins", &"aunt", "Piekę babkę z rodzynkami. Rodzynki kupiłam wczoraj, a dziś została po nich tylko niewinna mina wuja. Przyślecie nowe? Schowam je w pudełku z napisem „Rachunki”.",
		"Babka wyrosła na pół kuchni! Wuj do dziś nie zajrzał do rachunków.", {&"raisins": 20})
	_letter(&"cook_oil", &"cook", "Smażyłem dziś naleśniki na wodzie. Nie pytajcie. Król zjadł jeden, z uprzejmości, i poprosił o koc. Przyślecie prawdziwą oliwę?",
		"Naleśniki wróciły do formy, a król do stołu. Koc zatrzymał.", {&"oil": 12})
	_letter(&"aunt_moths", &"aunt", "Mole zjadły wujowi płaszcz. Zostały guziki, i to nie wszystkie. Podobno macie na nie jakieś pachnące woreczki?",
		"Mole wyprowadziły się do sąsiadki. Wysłałam jej jeden woreczek, niech wie, że nie mam żalu.", {&"sachets": 12})
	_letter(&"cook_mulled", &"cook", "Na zamku tak wieje, że zupa stygnie w drodze na łyżkę. Król prosi o dużo przypraw i nie chce zdradzić, na co. Ale widziałem u niego garnek i wino.",
		"Wiemy już, na co. Cały dwór śpiewał do rana, a król najgłośniej. Dziękujemy!", {&"spices": 14})
	_letter(&"king_blue", &"king", "Zamówiłem nowy płaszcz w kolorze nieba. Krawiec zapytał, którego, i wyszliśmy na dwór, a tam padało. Mam więc piękny szary płaszcz. Przyślecie prawdziwy błękit?",
		"Taki właśnie miał być! Wyszedłem na dziedziniec i gołębie próbowały się ze mną ścigać.", {&"blue_cloth": 10})
	_letter(&"aunt_blue", &"aunt", "Muchy zjadają u nas obiad szybciej niż wuj. Podobno nie znoszą niebieskiego. Przyślijcie barwnika, pomaluję drzwi, okiennice, a jak się nie ruszy, to i wuja.",
		"Muchy zniknęły. Wuj się ruszył w ostatniej chwili, ale jedno ucho mamy niebieskie.", {&"blue_dye": 10})
	_letter(&"aunt_soap", &"aunt", "Wuj twierdzi, że brud sam odpada, gdy jest go dość dużo. Czekamy już od wiosny. Przyślijcie mydło, proszę!",
		"Pod spodem był całkiem przystojny! Kot go nie poznał i syczał do wieczora.", {&"soap": 16})
	_letter(&"builder_glass", &"builder", "Moja wieża ma już czterdzieści okien i ani jednej szyby. Wiatr gra na niej jak na flecie. Pilnie potrzebuję szkła!",
		"Szyby wstawione, wieża zamilkła. Sąsiedzi pytają, kiedy następny koncert.", {&"glass": 8}, {&"stone": 15})
	_letter(&"scholar_seedlings", &"scholar", "Chcę wyhodować drzewo, na którym rosną gotowe konfitury. Na początek wystarczą mi sadzonki z dalekich stron.",
		"Konfitur jeszcze nie ma. Są za to liście i duże nadzieje.", {&"seedlings": 8})
	_letter(&"admiral_hops", &"admiral", "Marynarze odmawiają picia wody, bo „w niej się pływa”. Kto ma chmiel, ten ma spokój na pokładzie. Przyślijcie parę koszy!",
		"Załoga śpiewa, okręt płynie prosto. No, prawie prosto.", {&"hops": 20}, {&"planks": 10})
	_letter(&"king_cider", &"king", "Nadworny medyk zalecił mi jabłka. Nie sprecyzował, w jakiej postaci, więc proszę o cydr. Zdrowie króla to poważna sprawa!",
		"Medyk zapytał, skąd ten dobry humor. Powiedziałem, że z jabłek. Zapisał to w księgach.", {&"cider": 14})
	_letter(&"admiral_beer", &"admiral", "Moja załoga policzyła, że do Waszego portu jest dokładnie osiem beczek drogi. Mapa podaje mile, ale marynarze mapie nie ufają.",
		"Pomyłka w rachunkach: było dziewięć beczek drogi. Załoga prosi, żeby policzyć jeszcze raz.", {&"beer": 12}, {&"planks": 15})
	_guests()
	_setup("normal", "Normalna", "Kilka rodzin, trochę drewna i desek na pierwsze budynki.",
		{&"wood": 60, &"planks": 30, &"bread": 40}, 1.0, false, 3, 2)
	_setup("peaceful", "Spokojna", "Więcej zapasów i szybsza budowa — na spokojny start.",
		{&"wood": 150, &"planks": 80, &"bread": 100}, 0.5, false, 4, 3)
	_setup("sandbox", "Piaskownica", "Budowanie bez kosztów i bardzo szybko — do swobodnego tworzenia.",
		{&"wood": 999, &"planks": 999, &"bread": 999}, 0.1, true, 6, 4)
	quit()


## Merchants from far away, their goods and their ships.
func _guests() -> void:
	_good(&"hops", "Chmiel", &"raw", Color(0.68, 0.77, 0.32))
	_good(&"cider", "Cydr", &"goods", Color(0.87, 0.6, 0.24))
	_good(&"beer", "Piwo", &"goods", Color(0.8, 0.53, 0.2))
	_good(&"grapes", "Winogrona", &"food", Color(0.45, 0.2, 0.45))
	_good(&"wine", "Wino", &"goods", Color(0.5, 0.14, 0.24))
	_good(&"raisins", "Rodzynki", &"food", Color(0.36, 0.2, 0.26))
	_good(&"olives", "Oliwki", &"food", Color(0.45, 0.52, 0.2))
	_good(&"oil", "Oliwa", &"goods", Color(0.82, 0.7, 0.2))
	_good(&"soap", "Mydło", &"goods", Color(0.72, 0.83, 0.62))
	_good(&"honey", "Miód", &"goods", Color(0.92, 0.6, 0.18))
	_good(&"mead", "Miód pitny", &"goods", Color(0.85, 0.62, 0.2))
	_good(&"gingerbread", "Pierniki", &"food", Color(0.56, 0.31, 0.15))
	_good(&"truffles", "Trufle", &"goods", Color(0.27, 0.19, 0.14))
	_good(&"amber", "Bursztyn", &"goods", Color(0.95, 0.6, 0.12))
	_good(&"salt", "Sól", &"goods", Color(0.93, 0.95, 0.96))
	_good(&"clay", "Glina", &"raw", Color(0.66, 0.36, 0.24))
	_good(&"pots", "Naczynia", &"goods", Color(0.76, 0.42, 0.27))
	_good(&"bricks", "Cegły i dachówka", &"goods", Color(0.72, 0.29, 0.2))
	_good(&"ore", "Ruda żelaza", &"raw", Color(0.62, 0.33, 0.2))
	_good(&"iron", "Żelazo", &"goods", Color(0.5, 0.54, 0.58))
	_good(&"tools", "Narzędzia", &"goods", Color(0.66, 0.55, 0.38))
	_good(&"fittings", "Okucia", &"goods", Color(0.42, 0.45, 0.5))
	_good(&"horse", "Koń", &"goods", Color(0.5, 0.31, 0.18))
	_good(&"coal", "Węgiel drzewny", &"raw", Color(0.2, 0.19, 0.2))
	_good(&"powder", "Proch", &"raw", Color(0.3, 0.29, 0.31))
	_good(&"cannon", "Działo", &"raw", Color(0.74, 0.5, 0.2))
	_good(&"saltpetre", "Saletra", &"raw", Color(0.93, 0.94, 0.95))
	_good(&"dung", "Obornik", &"raw", Color(0.43, 0.3, 0.17))
	_good(&"tar", "Smoła", &"goods", Color(0.16, 0.13, 0.12))
	_good(&"salted_fish", "Solone ryby", &"food", Color(0.6, 0.67, 0.72))
	_good(&"sauerkraut", "Kiszona kapusta", &"food", Color(0.72, 0.42, 0.28))
	_good(&"woad", "Liście urzetu", &"goods", Color(0.33, 0.55, 0.47))
	_good(&"blue_dye", "Błękitny barwnik", &"goods", Color(0.16, 0.33, 0.7))
	_good(&"blue_cloth", "Błękitne sukno", &"goods", Color(0.25, 0.45, 0.8))
	_good(&"soup", "Gęsta zupa", &"food", Color(0.79, 0.55, 0.23))
	_good(&"gambeson", "Przeszywanice", &"goods", Color(0.84, 0.76, 0.58))
	_good(&"arms", "Hełmy i włócznie", &"goods", Color(0.6, 0.66, 0.72))
	_good(&"blue_coat", "Błękitne płaszcze", &"goods", Color(0.2, 0.38, 0.72))
	_good(&"fresh_spices", "Świeże przyprawy", &"goods", Color(0.6, 0.38, 0.72))
	_good(&"sachets", "Woreczki na mole", &"goods", Color(0.75, 0.62, 0.8))
	_good(&"spices", "Przyprawy", &"goods", Color(0.85, 0.45, 0.15))
	_good(&"glass", "Szkło", &"goods", Color(0.5, 0.8, 0.82))
	_good(&"seedlings", "Sadzonki", &"goods", Color(0.45, 0.68, 0.3))
	_merchant(&"spice", "Kapitan Szafran", "z Wysp Korzennych", "Wonny Wiatr", &"spices", [&"bread", &"cheese", &"pancakes", &"eggs", &"apples", &"cider", &"wine", &"oil", &"soap", &"honey", &"gingerbread", &"truffles", &"amber", &"salted_fish", &"pots", &"tar", &"iron", &"fittings", &"sachets", &"blue_dye", &"blue_cloth"], 0.8,
		"Wiozę przyprawy tak mocne, że mój kok kicha od trzech tygodni. Załoga marzy o zwykłym chlebie!",
		"Dziękujemy! Gdy usłyszycie na morzu kichanie, to my.")
	_merchant(&"glass", "Mistrzyni Brzdęka", "z Lśniącej Zatoki", "Nie Dotykać", &"glass", [&"fish", &"meat", &"nuts", &"mushrooms", &"truffles", &"bread", &"raisins", &"olives", &"soap", &"salt", &"bricks", &"spices", &"sachets", &"blue_dye"], 0.8,
		"Wieziemy szkło, więc płyniemy bardzo ostrożnie. Od wiosny. Macie coś do jedzenia, co nie brzęczy?",
		"Odpływamy na palcach. Dziękujemy!")
	_merchant(&"garden", "Pani Konwalia", "z Zielonych Wysp", "Pływający Ogródek", &"seedlings", [&"carrots", &"cabbages", &"onions", &"beans", &"turnips", &"pumpkins", &"milk", &"apples", &"cheese", &"oil", &"salt", &"pots", &"tools", &"spices"], 0.8,
		"Moje sadzonki jedzą lepiej niż załoga i zaczęły to okazywać. Znajdą się u Was warzywa albo coś z mleka?",
		"Sadzonki machają na pożegnanie. No dobrze, to wiatr.")
	_merchant(&"north", "Kapitan Gruda", "z Mroźnych Fiordów", "Zimny Nos", &"gold", [&"gambeson", &"arms", &"meat", &"bread", &"fish", &"wool", &"coat", &"shoes", &"cheese", &"hops", &"beer", &"cider", &"mead", &"wine", &"raisins", &"olives", &"oil", &"soap", &"amber", &"salt", &"sauerkraut", &"bricks", &"tar", &"coal", &"powder", &"ore", &"iron", &"tools", &"fittings", &"spices", &"sachets", &"gingerbread", &"woad", &"blue_cloth", &"blue_coat"], 0.72,
		"U nas nawet złoto marznie, więc chętnie oddam je za coś ciepłego. Albo tłustego. Najlepiej za jedno i drugie.",
		"Ładownia pełna, brody rozmrożone. Bywajcie!")


func _good(id: StringName, name: String, category: StringName, color: Color) -> void:
	var def := GoodDef.new()
	def.id = id
	def.display_name = name
	def.category = category
	def.color = color
	ResourceSaver.save(def, "res://data/goods/%s.tres" % id)


func _merchant(id: StringName, name: String, home: String, ship_name: String, gives: StringName, wants: Array, rate: float, greeting: String, farewell: String) -> void:
	var ship := ShipDef.new()
	ship.id = StringName("guest_" + id)
	ship.display_name = "Statek " + home
	ship.half_width = 2.4
	ship.foreign = true
	ship.names.assign([ship_name])
	ResourceSaver.save(ship, "res://data/ships/%s.tres" % ship.id)
	var def := MerchantDef.new()
	def.id = id
	def.display_name = name
	def.home = home
	def.ship = ship.id
	def.ship_name = ship_name
	def.greeting = greeting
	def.farewell = farewell
	def.wants.assign(wants)
	def.gives = gives
	def.rate = rate
	DirAccess.make_dir_recursive_absolute("res://data/merchants")
	ResourceSaver.save(def, "res://data/merchants/%s.tres" % id)


## What the king wants on the open sea; the ships of one level are equally good.
func _commission(id: StringName, level: int, title: String, text: String, ships: Array[String], thanks: String, comfort: String) -> void:
	var def := CommissionDef.new()
	def.id = id
	def.level = level
	def.title = title
	def.text = text
	def.ships = ships
	def.thanks = thanks
	def.comfort = comfort
	def.gold = [10, 20, 36][level - 1]
	def.strength = [65, 95, 84][level - 1]
	def.errs = [9.0, 6.0, 7.6][level - 1]
	def.loads = [50, 40, 46][level - 1]
	def.hurry = [0.68, 0.78, 0.72][level - 1]
	# who lost their way sits in the fog, who sings at night begins at sunset
	def.sky = ({&"lost_way": SeaSky.Kind.FOG, &"singing": SeaSky.Kind.SUNSET, &"two_ravens": SeaSky.Kind.STORM, &"jubilee": SeaSky.Kind.SUNSET,
		&"tea": SeaSky.Kind.FOG} as Dictionary[StringName, int]).get(id, SeaSky.Kind.DAY)
	def.rocks = id in [&"gingerbread", &"treasure", &"tea"]
	DirAccess.make_dir_recursive_absolute("res://data/commissions")
	ResourceSaver.save(def, "res://data/commissions/%s.tres" % id)


## A ship our yards can build.
func _ship(id: StringName, name: String, ordered: String, text: String, stage_cost: Dictionary, hold: int, half_width: float, trade: StringName, names: Array, speed := 1.0, big := false, more: Dictionary = {}) -> void:
	var def := ShipDef.new()
	def.id = id
	def.display_name = name
	def.ordered = ordered
	def.description = text
	def.stage_cost.assign(stage_cost)
	def.hold = hold
	def.half_width = half_width
	def.trades = trade == &"goods"
	def.mails = trade == &"mail"
	def.fishes = trade == &"fish"
	def.speed = speed
	if big:
		def.big = true
		def.half_long = 11
		def.depth = 3.0
	for what: String in more:
		def.set(what, more[what])
	def.names.assign(names)
	DirAccess.make_dir_recursive_absolute("res://data/ships")
	ResourceSaver.save(def, "res://data/ships/%s.tres" % id)


## A page of the Book of Privileges; without a price it is only a promise.
func _privilege(id: StringName, tab: StringName, place: Vector2i, title: String, text: String, icon: String, picture: String,
		needs: Array, cost: Dictionary = {}, effects: Dictionary = {}) -> void:
	var def := PrivilegeDef.new()
	def.id = id
	def.tab = tab
	def.place = place
	def.title = title
	def.text = text
	def.icon = icon
	def.picture = picture
	def.needs.assign(needs)
	def.cost.assign(cost)
	def.effects.assign(effects)
	def.planned = cost.is_empty()
	DirAccess.make_dir_recursive_absolute("res://data/privileges")
	ResourceSaver.save(def, "res://data/privileges/%s.tres" % id)


## What the other gifts are not worth comes in gold; a letter pays a third more than the merchant would.
func _letter(id: StringName, writer: StringName, text: String, thanks: String, wants: Dictionary, reward: Dictionary = {},
		families := 0, first := false) -> void:
	var def := LetterDef.new()
	def.id = id
	def.writer = writer
	def.text = text
	def.thanks = thanks
	def.wants.assign(wants)
	def.families = families
	def.first = first
	var values: Dictionary[StringName, int] = BalanceConfig.new().trade_values
	var worth := 0.0
	for good: StringName in def.wants:
		worth += def.wants[good] * values[good] * 1.35
	for good: StringName in reward:
		worth -= int(reward[good]) * values[good]
	def.reward[&"gold"] = maxi(10 if first else 3, roundi((worth - families * 120) / values[&"gold"]))
	for good: StringName in reward:
		def.reward[good] = reward[good]
	DirAccess.make_dir_recursive_absolute("res://data/letters")
	ResourceSaver.save(def, "res://data/letters/%s.tres" % id)


func _building(id: StringName, name: String, category: StringName, footprint: Vector2i, cost: Dictionary,
		time: int, description: String, wall: Color, roof: Color, height: float, chimney: bool,
		production: Dictionary = {}, dwellings: Array = [], look: Dictionary = {}) -> void:
	var def := BuildingDef.new()
	def.id = id
	def.display_name = name
	def.description = description
	def.category = category
	def.footprint = footprint
	var typed: Dictionary[StringName, int] = {}
	typed.assign(cost)
	def.build_cost = typed
	def.build_time = time
	def.wall_color = wall
	def.roof_color = roof
	def.wall_height = height
	def.chimney = chimney
	def.dwellings.assign(dwellings)
	def.yard = look.get("yard", 0.0)
	def.side = look.get("side", 0.0)
	def.open_walls = look.get("open", false)
	def.bricks = look.get("bricks", false)
	def.gaps.assign(look.get("gaps", []))
	def.body = look.get("body", Rect2i())
	var annex: Array = look.get("annex", ["", {}, 0])
	def.annex = annex[0]
	def.annex_cost.assign(annex[1])
	def.annex_time = annex[2]
	def.landing = look.get("landing", Rect2i())
	def.landing_way.assign(look.get("landing_way", []))
	def.door = look.get("door", Vector2i(-1, -1))
	def.privilege = look.get("privilege", &"")
	def.field = look.get("field", false)
	def.garden = look.get("garden", false)
	def.orchard = look.get("orchard", false)
	def.hops = look.get("hops", false)
	def.vines = look.get("vines", false)
	def.olive_trees = look.get("olive_trees", false)
	def.spice_beds = look.get("spice_beds", false)
	def.woad_rows = look.get("woad_rows", false)
	def.pasture = look.get("pasture", false)
	def.least_cells = look.get("least", def.least_cells)
	def.pit = look.get("pit", false)
	def.slip = look.get("slip", false)
	def.rock_cells = look.get("rock", 0)
	def.luxury = look.get("luxury", false)
	def.sails = look.get("sails", false)
	def.max_cut = look.get("cut", def.max_cut)
	def.max_fill = look.get("fill", def.max_fill)
	def.work_spots.assign(look.get("spots", []))
	def.work_poses.assign(look.get("poses", []))
	if not production.is_empty():
		def.workers = production["workers"]
		def.job_male = production["jobs"][0]
		def.job_female = production["jobs"][1]
		var inputs: Dictionary[StringName, int] = {}
		inputs.assign(production.get("inputs", {}))
		def.recipe_inputs = inputs
		var outputs: Dictionary[StringName, int] = {}
		outputs.assign(production.get("outputs", {}))
		def.recipe_outputs = outputs
		def.recipe_time = production["time"]
		var second: Array = production.get("second", [{}, {}])
		def.second_inputs.assign(second[0])
		def.second_outputs.assign(second[1])
		var third: Array = production.get("third", [{}, {}])
		def.third_inputs.assign(third[0])
		def.third_outputs.assign(third[1])
		var fourth: Array = production.get("fourth", [{}, {}])
		def.fourth_inputs.assign(fourth[0])
		def.fourth_outputs.assign(fourth[1])
		def.land = production.get("land", &"")
		def.fertile = production.get("fertile", &"")
		def.harvest = production.get("harvest", &"")
		def.buffer_cycles = production.get("buffer", def.buffer_cycles)
		def.store = production.get("store", false)
		def.food_only = production.get("food_only", false)
		def.carts = production.get("carts", false)
		def.docks = production.get("docks", false)
		def.crane = production.get("crane", false)
		def.on_quay = production.get("on_quay", false)
		def.tavern = production.get("tavern", false)
		def.market = production.get("market", false)
		def.bath = production.get("bath", false)
		def.pool = production.get("pool", Rect2i())
		def.office = production.get("office", false)
		def.watch = production.get("watch", false)
		def.battery = production.get("battery", false)
		def.inn = production.get("inn", false)
		def.privilege = production.get("privilege", &"")
		def.extra_inputs.assign(production.get("extra", {}))
		def.inner_goods.assign(production.get("inner", []))
		def.work_radius = production.get("radius", 0)
	_save(def, "res://data/buildings/%s.tres" % id)


func _setup(id: String, name: String, description: String, goods: Dictionary, build_mult: float, free: bool,
		families: int, children: int) -> void:
	var s := GameSetup.new()
	s.display_name = name
	s.description = description
	var typed: Dictionary[StringName, int] = {}
	typed.assign(goods)
	s.starting_goods = typed
	s.build_time_multiplier = build_mult
	s.free_building = free
	s.starting_families = families
	s.starting_children = children
	_save(s, "res://data/setup/%s.tres" % id)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	print("%s %s" % ["saved" if err == OK else "FAILED", path])
