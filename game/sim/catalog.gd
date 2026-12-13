class_name Catalog
extends RefCounted

const TIER := ["Perahu motor","Kapal nelayan","Cabin cruiser","Kapal ekspedisi","Kapal lepas pantai","Yacht"]
const PRICES := [0,580,1420,2750,4700,7600]
const COLORS := ["Koral","Selat","Mutiara","Prem","Samudra","Surya"]
const UPGRADES := {
	"engine":["Mesin","Tenaga dan kecepatan",160,3],
	"prop":["Baling-baling","Konsumsi BBM lebih rendah",90,3],
	"rudder":["Kemudi","Respons belok lebih cepat",80,3],
	"hull":["Lambung","Meredam kerusakan",140,3],
	"stabilizer":["Penstabil","Meredam gerak samping",105,3],
	"tank":["Tangki","Kapasitas BBM bertambah",120,3],
	"hold":["Palka","Ruang simpan ikan bertambah",80,3],
	"rod":["Pancing","Peluang ikan langka meningkat",95,3],
	"light":["Lampu sorot","Jangkauan cahaya lebih jauh",65,2],
	"pump":["Pompa","Menguras air masuk otomatis",150,3],
	"water":["Penyuling","Air minum dari laut",210,1],
	"heater":["Pemanas","Menjaga suhu di laut dingin",155,1],
	"radar":["Radar","Objek sekitar terlihat di layar",240,1],
	"pilot":["Autopilot","Jaga haluan dan kecepatan",320,1],
}
const RARITY := ["Common","Uncommon","Rare","Epic","Legendary","Mythical"]
const INKS := ["d9e7dd","80ddae","70bffa","ca9bff","ffbd64","ff7577"]
# Name, rarity index, habitat (-1 everywhere), base value in USD, weight in kg
const FISH := [
	["Kembung",0,-1,12,1.6],["Teri perak",0,-1,8,.18],["Cakalang",0,-1,16,3.2],
	["Layur",1,-1,24,2.1],["Tongkol",1,-1,30,4.5],["Lemadang",2,-1,58,9.0],
	["Terbang biru",2,-1,61,.55],["Marlin hitam",3,-1,124,57.],
	["Tuna surya",4,-1,240,101.],["Raja arus",5,-1,610,251.],
	["Kerapu karang",1,0,27,4.6],["Kakap merah",2,0,52,6.3],["Pari mahkota",4,0,267,89.],
	["Lentera laut",1,1,34,.51],["Ikan pelikan",3,1,130,3.8],["Oarfish",4,1,311,140.],
	["Kod kutub",0,2,18,5.6],["Salmon es",2,2,65,6.8],["Beluga kaca",5,2,760,172.],
	["Selar badai",1,3,31,3.8],["Ikan pedang",3,3,149,59.],["Kerapu petir",4,3,325,81.],
	["Barakuda",1,4,39,7.8],["Gabus kabut",2,4,73,5.6],["Mola kelabu",3,4,137,193.],
	["Sarden neon",0,5,16,.51],["Buntal pendar",2,5,66,1.2],["Kuda laut bintang",5,5,815,.19],
	["Belut senja",1,6,36,1.8],["Ikan kelelawar",3,6,138,6.3],["Arwana hampa",4,6,367,29.]]
const RADIO := ["Radio mati","Ombak FM","Piano malam","Gitar pesisir","Arus sinematik","Cuaca maritim","Frekuensi asing"]
const JOBS := ["Tangkap 3 ikan","Tempuh 1 kilometer","Kumpulkan 2 peti"]
const BADGES := {"first":"Kail pertama","traveler":"Pelaut 10 km","storm":"Melewati badai","island":"Penemu pulau","photo":"Foto paus","legend":"Ikan legendaris","wave":"Menaklukkan ombak raksasa"}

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
	var match_ids := []
	for i in FISH.size():
		if FISH[i][1]==rarity and FISH[i][2] in [-1,zone]:
			match_ids.append(i)
	return match_ids[pick%match_ids.size()]
