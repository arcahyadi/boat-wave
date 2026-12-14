class_name OceanChart
extends RefCounted

## Stateless sector generator. The same signed sector indices always give the
## same IDs. A hash for each stream decouples fishing and weather from visuals.
const CELL := 128
const _BIOME_KEYS: Array[String] = [
	"sim.biome.0","sim.biome.1","sim.biome.2","sim.biome.3",
	"sim.biome.4","sim.biome.5","sim.biome.6"
]
const _ITEM_ORDER: Array[String] = [
	"crate","log","drum","part","whale","island","ice",
	"merchant","fisher","research","tanker","service","cargo","yacht",
	"wreck","ghost"
]
const TRADERS := ["merchant","fisher","research","tanker","service","cargo","yacht"]
const SUPPLIES := ["crate","drum","part","wreck"]
const OBSTACLES := ["log","ice","island"]

static var _biomes_cache: Dictionary = {}
static var _items_cache: Dictionary = {}

static var BIOMES: Array[String]:
	get:
		var loc: String = L10n.current
		if not _biomes_cache.has(loc):
			var built: Array[String] = []
			for key: String in _BIOME_KEYS:
				built.append(L10n.t(key))
			built.make_read_only()
			_biomes_cache[loc] = built
		var result: Array[String] = _biomes_cache[loc]
		return result

static var ITEMS: Dictionary[String, String]:
	get:
		var loc: String = L10n.current
		if not _items_cache.has(loc):
			var built: Dictionary[String, String] = {}
			for kind: String in _ITEM_ORDER:
				built[kind] = L10n.t("sim.item." + kind)
			built.make_read_only()
			_items_cache[loc] = built
		var result: Dictionary[String, String] = _items_cache[loc]
		return result
var world_seed := 1

func _init(world_key := 1) -> void:
	world_seed = world_key

static func mix_bits(x: int) -> int:
	x = ((x ^ (x >> 16))*0x45d9f3b) & 0xffffffff
	x = ((x ^ (x >> 16))*0x45d9f3b) & 0xffffffff
	return (x ^ (x >> 16)) & 0x7fffffff

func number(x: int, z: int, stream: int) -> int:
	return mix_bits((x*73856093 ^ z*19349663 ^ world_seed*83492791 ^ stream*40231) & 0xffffffff)

func draw(x: int, z: int, stream: int) -> float:
	return number(x,z,stream)/2147483648.

func region(x: float,z: float) -> int:
	var a := floori((x+1100.)/2200.)
	var b := floori((z+1100.)/2200.)
	if a==0 and b==0:
		return 0
	return number(a,b,64)%_BIOME_KEYS.size()

func sector(ix: int, iz: int) -> Array[Dictionary]:
	if ix==0 and iz==0:
		return [{"id":"start","kind":"crate","x":0.0,"z":-33.0}]
	if ix==0 and iz==-1:
		return [{"id":"start-log","kind":"log","x":10.0,"z":-97.0},
			{"id":"start-part","kind":"part","x":-6.0,"z":-155.0}]
	if ix==0 and iz==-2:
		return [{"id":"start-merchant","kind":"merchant","x":-31.0,"z":-264.0}]
	var x := (ix + (draw(ix,iz,0)-.5)*.72)*CELL
	var z := (iz + (draw(ix,iz,1)-.5)*.72)*CELL
	var p := draw(ix,iz,2)
	var kind := ""
	if p<.003:
		kind = "island"
	elif p<.023:
		kind = "whale"
	elif p<.056:
		kind = TRADERS[number(ix,iz,3)%TRADERS.size()]
	elif p<.071:
		kind = "wreck"
	elif p<.15:
		kind = "drum"
	elif p<.275:
		kind = "part"
	elif p<.48:
		kind = "crate"
	elif p<.78:
		kind = "ice" if region(x,z)==2 else "log"
	else:
		return []
	return [{"id":"%d:%d" % [ix,iz],"kind":kind,"x":x,"z":z}]
