class_name MarineWeather
extends RefCounted

const _LABEL_KEYS: Array[String] = [
	"sim.weather.0","sim.weather.1","sim.weather.2","sim.weather.3",
	"sim.weather.4","sim.weather.5","sim.weather.6","sim.weather.7"
]
const _MESSAGE_KEYS: Array[String] = [
	"sim.signal.0","sim.signal.1","sim.signal.2","sim.signal.3","sim.signal.4"
]
static var _labels_cache: Dictionary = {}
static var _messages_cache: Dictionary = {}

static var LABELS: Array[String]:
	get:
		return _cached_strings(_labels_cache,_LABEL_KEYS)

static var MESSAGES: Array[String]:
	get:
		return _cached_strings(_messages_cache,_MESSAGE_KEYS)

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
# sea amplitude, storm tint, fog, cloud cover
const CLIMATES := [Vector4(.64,.0,0.,.39),Vector4(.87,.18,.04,.67),
	Vector4(.95,.38,.16,.73),Vector4(1.15,.61,.23,.86),
	Vector4(.46,.24,.91,.68),Vector4(1.63,.84,.24,.91),
	Vector4(2.27,.97,.35,.98),Vector4(.08,.065,.53,.48)]
const DAY := 2400.0
var time := 0.0
var start_hour := 16.4
var region := 0
var hour := 16.4
var day := 1
var state := 0
var override_state := -1
var weather_id := 0
var climate: Vector4 = CLIMATES[0]
var rain := 0.0
var flash := 0.
var event := ""
var event_id := -1
var thunder := false
var upcoming := 0
var night := false
var pressure := 0.0
var calm := false
const INTERVAL := 155.
func broadcast(station: int) -> String:
	if station==0:
		return ""
	if event=="signal" or station==6:
		if fmod(time,34.)<7.5 or event=="signal":
			var msgs: Array[String] = MarineWeather.MESSAGES
			return msgs[floori(time/34.)%msgs.size()]
	elif station==5 and override_state<0:
		var seconds := ceili(INTERVAL-fmod(time,INTERVAL))
		var weather_labels: Array[String] = MarineWeather.LABELS
		return Catalog.safe_format(L10n.t("sim.weather.forecast"),[weather_labels[upcoming],seconds/60,seconds%60])
	return ""

func _roll(chart: OceanChart, period: int) -> int:
	if period==0:
		return 0
	var r := chart.draw(period,0,100)
	if region==3 and r<.61:
		return 6 if r<.11 else 5
	if region==4 and r<.58:
		return 4
	if r<.38:
		return 0
	if r<.63:
		return 1
	if r<.76:
		return 2
	if r<.84:
		return 3
	if r<.90:
		return 4
	if r<.969:
		return 5
	if r<.984:
		return 6
	return 7

func force_day(hour_now: float) -> void:
	start_hour = fposmod(hour_now-time*24./DAY,24.)

func step(dt: float, field: SeaField, chart: OceanChart, pos: Vector2) -> void:
	time += dt
	day = 1+floori((time+start_hour*DAY/24.)/DAY)
	hour = fposmod(start_hour+time*24./DAY,24.)
	night = hour<6.0 or hour>=18.0
	var last_region := region
	region = chart.region(field.offset_x+pos.x,field.offset_z+pos.y)
	var period := floori(time/INTERVAL)
	if period!=weather_id or time<.1 or last_region!=region or dt==0.:
		weather_id = period
		upcoming = _roll(chart,period+1)
	state = override_state if override_state>=0 else _roll(chart,period)
	var blend := 1.0-exp(-dt*(.44 if override_state>=0 else .081))
	climate = climate.lerp(CLIMATES[state],blend)
	rain = lerpf(rain,climate.y if state in [2,3,5,6] else .0,blend)
	var segment := floori(time/94.)
	if segment!=event_id:
		event_id = segment
		var roll := chart.draw(segment,0,122)
		event = ""
		if segment>0:
			if roll<.037 or (state==6 and roll<.58):
				field.trigger_rogue(pos,Vector2.DOWN.rotated(chart.draw(segment,0,125)*TAU))
			elif night and roll<(.68 if region==6 else .235):
				event = ["ghost","signal","shadow","beacon"][chart.number(segment,0,130)%4]
	elif fmod(time,94.)>28.:
		event = ""
	flash = maxf(0.,flash-dt*3.8)
	if state in [5,6] and floori(time/9.)!=floori((time-dt)/9.):
		flash = .74
		thunder = true
	if absf(field.strength-climate.x)>.001 or field.single:
		field.set_sea(climate.x)
	field.flow = Vector2(.069*sin(time*.01),.081*cos(time*.008))*climate.x
	field.tick(dt)

func draw_sky(ocean: OceanView) -> void:
	ocean.illuminate(hour,climate.y,climate.z,region,day,flash,climate.w)

func clock_text() -> String:
	var minutes := floori(hour*60.)
	return "%02d:%02d" % [minutes/60,minutes%60]
