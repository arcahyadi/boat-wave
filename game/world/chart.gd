class_name OceanChart
extends RefCounted

## Stateless sector generator. The same signed sector indices always give the
## same IDs. A hash for each stream decouples fishing and weather from visuals.
const CELL := 128
const BIOMES := ["Laut Tropis","Palung Biru","Laut Kutub","Sabuk Badai","Laut Kabut","Teluk Pendar","Perairan Asing"]
const ITEMS := {"crate":"Peti persediaan","log":"Kayu hanyut","drum":"Drum bahan bakar",
	"part":"Suku cadang","whale":"Paus bungkuk","island":"Pulau karang","ice":"Bongkah es",
	"merchant":"Kapal dagang","fisher":"Kapal nelayan","research":"Kapal riset",
	"tanker":"Kapal tanker","service":"Kapal bengkel","cargo":"Kapal kargo","yacht":"Kapal pesiar",
	"wreck":"Kapal terbengkalai","ghost":"Kapal tanpa awak"}
const TRADERS := ["merchant","fisher","research","tanker","service","cargo","yacht"]
const SUPPLIES := ["crate","drum","part","wreck"]
const OBSTACLES := ["log","ice","island"]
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
	return number(a,b,64)%BIOMES.size()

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
