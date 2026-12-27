class_name CoastSites
extends RefCounted
## The long southern coast of the continent a world_seed gives. Every SITE_STEP metres along it there is a site: a good place
## for a settlement, with a bay, the mouth of a river and a character of its own (GameSetup.LANDS). A region is a window onto
## the coast around a site (CoastShape), so a bigger region shows more of the same place, and what lies beyond its edge is
## the same land everybody else would find there. The map of the continent will draw the same shapes.

## Metres between two sites; around each of them the coast keeps to one level for SITE_FLAT metres.
const SITE_STEP := 2000.0
const SITE_FLAT := 520.0
## How far north or south the coast lies at a site (m).
const LEVELS := 420.0


## Sites are numbered from 0. The character of a site, an index into GameSetup.LANDS: every five sites in a row have all five.
static func land_of(world_seed: int, site: int) -> int:
	var n := GameSetup.LANDS.size()
	var order: Array[int] = []
	for i: int in n:
		order.append(i)
	var five := floori(site / float(n))
	for i: int in range(n - 1, 0, -1):
		var j := floori(RegionGenerator.hash01(world_seed + 401, five, i) * (i + 1))
		var kept := order[i]
		order[i] = order[j]
		order[j] = kept
	return order[posmod(site, n)]


## The first site of this character (a plain one for an unknown name).
static func site_with(world_seed: int, land: StringName) -> int:
	var wanted := maxi(GameSetup.LANDS.find(land), 0)
	for site: int in GameSetup.LANDS.size():
		if land_of(world_seed, site) == wanted:
			return site
	return 0


## Where the coast runs at a site, north or south of the middle of the continent's coast (m).
static func level(world_seed: int, site: int) -> float:
	return roundf((RegionGenerator.hash01(world_seed + 402, site, 5) - 0.5) * 2.0 * LEVELS)


## The same u metres east of a site, as seen from it: 0 around the site, then on to the level of the next one.
static func bend(world_seed: int, site: int, u: float) -> float:
	var far := absf(u) - SITE_FLAT
	if far <= 0.0:
		return 0.0
	var next := level(world_seed, site + (1 if u > 0.0 else -1))
	return (next - level(world_seed, site)) * smoothstep(0.0, SITE_STEP - 2.0 * SITE_FLAT, far)
