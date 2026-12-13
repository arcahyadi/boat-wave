extends SceneTree
func _initialize() -> void:
	var digest := ""
	var seen := {}
	var islands := 0
	var whales := 0
	var total := 0
	var bad := 0
	for key in range(1,321):
		var chart := OceanChart.new(key)
		var layout := ""
		for x in range(-8,9):
			for z in range(-8,9):
				var cell := chart.sector(x,z)
				if cell!=chart.sector(x,z):
					bad += 1
				for mark in cell:
					if Vector2(mark.x,mark.z).length()<30.:
						bad += 1
					if mark.kind=="island":
						islands += 1
					if mark.kind=="whale":
						whales += 1
					total += 1
					layout += mark.kind + str(roundi(mark.x),":",roundi(mark.z))
		var hash_id := layout.sha256_text()
		seen[hash_id] = true
		digest += hash_id
	print("320 seeds, ",seen.size()," charts, ",total," sites, ",islands," islands, ",whales," whales, ",bad," unsafe or unstable")
	print("digest: ",digest.sha256_text())
	var pinned := "e47856e134f1cf403b7cda8b2e247616e7625bbc683546815415d725e95859b5"
	quit(0 if seen.size()==320 and bad==0 and islands>0 and whales>islands and digest.sha256_text()==pinned else 1)
