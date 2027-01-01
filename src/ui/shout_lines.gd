class_name ShoutLines
extends RefCounted
## What is shouted from ship to ship in a battle: [one of them, the answer of the other], "" = the other one is speechless.
## Everybody is very brave, nobody is rude, and it is mostly about the soup.

## The ravens begin.
const THEIRS: Dictionary[StringName, Array] = {
	&"near": [
		["Poddajcie się! Albo chociaż zupę!", "Zupy nie oddamy. Możemy odlać!"],
		["Ładny okręt! Czyj będzie jutro?", "Nasz. I pojutrze też!"],
		["Mamy większe łyżki!", "A my większe miski!"],
		["Nie widzieliście naszego kompasu?", "Pokazuje na dom. Płyńcie za nim!"],
		["Boicie się Bractwa Kruka?", "Boimy się tylko waszego kucharza!"],
		["To nasze morze! Podpisane!", "Podpis się rozmył!"],
		["Ostatnie ostrzeżenie! Znowu!", "Zapisujemy. To już siódme!"],
		["Nasza papuga zna brzydkie słowa!", "Nasza zna dobre maniery!"],
		["Stójcie spokojnie, to trafimy!", "Dziękujemy, postoimy w porcie!"],
		["Czy to u was pachnie chlebem?", "Świeży! Ale najpierw bandera w dół!"]],
	&"they_hit": [
		["Trafione! Wpiszcie nas do kroniki!", "Małym druczkiem!"],
		["Ha! Trafił nawet nasz kuzyn!", "Brawo dla kuzyna. Teraz my!"],
		["Przewietrzyliśmy wam kajutę!", "Bosman już wiesza firanki!"]],
	&"we_hit": [
		["To był nowy garnek!", "Odkupimy! W ratach!"],
		["Ej! Tam suszyło się pranie!", "Teraz szybciej wyschnie!"],
		["Nie liczy się, nie patrzyliśmy!", "To powtórzymy, patrzcie uważnie!"],
		["Ta dziura była tu wcześniej!", "To czemu kucharz przez nią macha?"]],
	&"fire": [
		["Pali się! Kto zostawił naleśniki?!", "Pomóc wam zjeść?"],
		["Wiadra! I ktoś niech ratuje ciasto!", "Przypalone też jest dobre!"]],
	&"fuse": [
		["Kto postawił świeczkę na prochu?!", "Radzimy się cofnąć!"],
		["Czy ta beczka powinna syczeć?", "Nie!"]],
	&"keg": [
		["To był… hm… fajerwerk!", "Bardzo ładny! Jeszcze jeden?"],
		["Woda jest mokra! Składamy skargę!", "Przyjmujemy w poniedziałki!"]],
	&"board": [
		["Hej, to nasze relingi!", "Tylko pożyczamy! Na chwilę!"],
		["Goście! Kto umył podłogę?!", "Wejdziemy w butach!"]],
	&"duel": [
		["Mam złotą chochlę i nie zawaham się jej użyć!", "A ja mam obiad o pierwszej!"],
		["Jestem na chochle niepokonany! I niesprawdzony!", "To będzie pierwszy raz!"]],
	&"boarded": [
		["Poddaję się… Które z was trzech wygrało?", "To w środku!"],
		["Mój garnek! On dzwoni jeszcze?", "Na fis. Bardzo czysto!"]],
	&"repelled": [
		["Ha! Zupa jest nasza!", "I tak była za słona!"],
		["Wracajcie, jak urosną wam chochle!", "Wrócimy z wazówką!"]],
	&"charge": [
		["Cała naprzód! Gdzie jest hamulec?!", "Nie ma! Pozdrawiamy!"],
		["Też umiemy taranować! Chyba!", "Zapraszamy na lekcję!"]],
	&"rammed_us": [
		["Ha! Trafiony! …Czyj to maszt?", "Wasz!"],
		["To było zaplanowane! Oprócz masztu!", "Notujemy. Ładnie spadł!"]],
	&"ram": [
		["Uważajcie, jak pływacie!", "Mieliśmy pierwszeństwo!"],
		["To nasza burta!", "Już ją oddajemy. W kawałkach!"]],
}
## Ours begin.
const OURS: Dictionary[StringName, Array] = {
	&"near": [
		["Dzień dobry! Dokąd to płyniecie?", "Po wasze pierogi!"],
		["Bandera do prania, panowie!", "Ona ma taki kolor!"],
		["Król pozdrawia i pyta o łyżkę!", "Jaką łyżkę? …Aha. Nie mamy!"],
		["Oddajcie przyprawy, a będzie zupa!", "Już zjedliśmy! Bez zupy!"]],
	&"fire": [
		["Wiadra na pokład! To tylko grzanki!", "My lubimy chrupiące!"],
		["Gasimy! Kto znowu piekł na armacie?", "Przyślijcie przepis!"]],
}


## Whether the one of ours begins, and both lines. The same one does not come back before the others.
static func pick(what: StringName, ours: bool, used: Dictionary[String, int], number: int) -> Array:
	var list: Array = (OURS if ours else THEIRS).get(what, [])
	var best: Array = []
	for i: int in list.size():
		var one: Array = list[(i + number) % list.size()]
		if best.is_empty() or used.get(one[0], 0) < used.get(best[0], 0):
			best = one
	if not best.is_empty():
		used[best[0]] = used.get(best[0], 0) + 1
	return best
