class_name Catalog
extends RefCounted

const PRICES := [0,580,1420,2750,4700,7600]
const INKS := ["d9e7dd","80ddae","70bffa","ca9bff","ffbd64","ff7577"]
const _TIER_KEYS: Array[String] = [
	"sim.tier.0","sim.tier.1","sim.tier.2","sim.tier.3","sim.tier.4","sim.tier.5"
]
const _COLOR_KEYS: Array[String] = [
	"sim.color.0","sim.color.1","sim.color.2","sim.color.3","sim.color.4","sim.color.5"
]
const _UPGRADE_ORDER: Array[String] = [
	"engine","prop","rudder","hull","stabilizer","tank","hold",
	"rod","light","pump","water","heater","radar","pilot"
]
const _UPGRADE_META := {
	"engine":[160,3],
	"prop":[90,3],
	"rudder":[80,3],
	"hull":[140,3],
	"stabilizer":[105,3],
	"tank":[120,3],
	"hold":[80,3],
	"rod":[95,3],
	"light":[65,2],
	"pump":[150,3],
	"water":[210,1],
	"heater":[155,1],
	"radar":[240,1],
	"pilot":[320,1],
}
const _RARITY_KEYS: Array[String] = [
	"sim.rarity.0","sim.rarity.1","sim.rarity.2","sim.rarity.3","sim.rarity.4","sim.rarity.5"
]
# Rarity index, habitat (-1 everywhere), base value in USD, weight in kg
const _FISH_META := [
	[0,-1,12,1.6],[0,-1,8,.18],[0,-1,16,3.2],
	[1,-1,24,2.1],[1,-1,30,4.5],[2,-1,58,9.0],
	[2,-1,61,.55],[3,-1,124,57.],
	[4,-1,240,101.],[5,-1,610,251.],
	[1,0,27,4.6],[2,0,52,6.3],[4,0,267,89.],
	[1,1,34,.51],[3,1,130,3.8],[4,1,311,140.],
	[0,2,18,5.6],[2,2,65,6.8],[5,2,760,172.],
	[1,3,31,3.8],[3,3,149,59.],[4,3,325,81.],
	[1,4,39,7.8],[2,4,73,5.6],[3,4,137,193.],
	[0,5,16,.51],[2,5,66,1.2],[5,5,815,.19],
	[1,6,36,1.8],[3,6,138,6.3],[4,6,367,29.]]
const _RADIO_KEYS: Array[String] = [
	"sim.radio.0","sim.radio.1","sim.radio.2","sim.radio.3",
	"sim.radio.4","sim.radio.5","sim.radio.6"
]
const _JOB_KEYS: Array[String] = ["sim.job.0","sim.job.1","sim.job.2"]
const _BADGE_ORDER: Array[String] = ["first","traveler","storm","island","photo","legend","wave"]

static var _tier_cache: Dictionary = {}
static var _colors_cache: Dictionary = {}
static var _upgrades_cache: Dictionary = {}
static var _rarity_cache: Dictionary = {}
static var _fish_cache: Dictionary = {}
static var _radio_cache: Dictionary = {}
static var _jobs_cache: Dictionary = {}
static var _badges_cache: Dictionary = {}

static var TIER: Array[String]:
	get:
		return _cached_strings(_tier_cache,_TIER_KEYS)

static var COLORS: Array[String]:
	get:
		return _cached_strings(_colors_cache,_COLOR_KEYS)

static var UPGRADES: Dictionary:
	get:
		var loc: String = L10n.current
		if not _upgrades_cache.has(loc):
			var built: Dictionary = {}
			for key: String in _UPGRADE_ORDER:
				var meta: Array = _UPGRADE_META[key]
				var row: Array = [
					L10n.t("sim.upgrade.%s.title" % key),
					L10n.t("sim.upgrade.%s.desc" % key),
					int(meta[0]),
					int(meta[1])
				]
				row.make_read_only()
				built[key] = row
			built.make_read_only()
			_upgrades_cache[loc] = built
		var result: Dictionary = _upgrades_cache[loc]
		return result

static var RARITY: Array[String]:
	get:
		return _cached_strings(_rarity_cache,_RARITY_KEYS)

static var FISH: Array:
	get:
		var loc: String = L10n.current
		if not _fish_cache.has(loc):
			var built: Array = []
			for i: int in _FISH_META.size():
				var meta: Array = _FISH_META[i]
				var row: Array = [
					L10n.t("sim.fish.%d" % i),
					int(meta[0]),
					int(meta[1]),
					int(meta[2]),
					float(meta[3])
				]
				row.make_read_only()
				built.append(row)
			built.make_read_only()
			_fish_cache[loc] = built
		var result: Array = _fish_cache[loc]
		return result

static var RADIO: Array[String]:
	get:
		return _cached_strings(_radio_cache,_RADIO_KEYS)

static var JOBS: Array[String]:
	get:
		return _cached_strings(_jobs_cache,_JOB_KEYS)

static var BADGES: Dictionary[String, String]:
	get:
		var loc: String = L10n.current
		if not _badges_cache.has(loc):
			var built: Dictionary[String, String] = {}
			for id: String in _BADGE_ORDER:
				built[id] = L10n.t("sim.badge." + id)
			built.make_read_only()
			_badges_cache[loc] = built
		var result: Dictionary[String, String] = _badges_cache[loc]
		return result

static func _cached_strings(cache: Dictionary, keys: Array[String]) -> Array[String]:
	var loc: String = L10n.current
	if not cache.has(loc):
		var built: Array[String] = []
		for key: String in keys:
			built.append(L10n.t(key))
		built.make_read_only()
		cache[loc] = built
	var result: Array[String] = cache[loc]
	return result

static func _is_finite_number(val: Variant) -> bool:
	return (val is int or val is float) and is_finite(float(val))

static func _format_fallback(template: String, args: Array) -> String:
	var parts := PackedStringArray([template])
	for item: Variant in args:
		parts.append(str(item))
	return " ".join(parts)

static func safe_format(template: String, args: Array) -> String:
	var n: int = template.length()
	var i: int = 0
	var arg_idx: int = 0
	while i < n:
		if template.unicode_at(i) != 37:
			i += 1
			continue
		i += 1
		if i >= n:
			return _format_fallback(template,args)
		if template.unicode_at(i) == 37:
			i += 1
			continue
		while i < n and template.unicode_at(i) in [45,43,32,48]:
			i += 1
		while i < n and template.unicode_at(i) >= 48 and template.unicode_at(i) <= 57:
			i += 1
		if i < n and template.unicode_at(i) == 46:
			i += 1
			var prec_digits: int = 0
			while i < n and template.unicode_at(i) >= 48 and template.unicode_at(i) <= 57:
				prec_digits += 1
				i += 1
			if prec_digits == 0:
				return _format_fallback(template,args)
		if i >= n or arg_idx >= args.size():
			return _format_fallback(template,args)
		var spec: int = template.unicode_at(i)
		var val: Variant = args[arg_idx]
		if spec == 115:
			pass
		elif spec in [100,105,111,120,88,102]:
			if not _is_finite_number(val):
				return _format_fallback(template,args)
		else:
			return _format_fallback(template,args)
		arg_idx += 1
		i += 1
	if arg_idx != args.size():
		return _format_fallback(template,args)
	if args.is_empty():
		return template.replace("%%","%")
	return template % args

static func usd(cents: int) -> String:
	if cents%100==0:
		return "$%d" % (cents/100)
	return "$%.2f" % (cents*.01)

static func choose_fish(r: float, pick: int, zone: int, bonus: float) -> int:
	var chance := r / (1.+bonus)
	var rarity := 0
	for threshold: float in [.45,.20,.07,.02,.002]:
		if chance<threshold:
			rarity += 1
	var match_ids: Array[int] = []
	for i: int in _FISH_META.size():
		var meta: Array = _FISH_META[i]
		if int(meta[0])==rarity and int(meta[1]) in [-1,zone]:
			match_ids.append(i)
	return match_ids[pick%match_ids.size()]
