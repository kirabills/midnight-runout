class_name ChallengeSaveData
extends RefCounted

const VERSION := 3
const RECENT_SIGNATURE_LIMIT := 24
const RECORD_LIMIT := 40

static func defaults() -> Dictionary:
	return {
		"version":VERSION,
		"run":{},
		"meta":{
			"best_floor":0,
			"best_score":0,
			"best_sector":0,
			"total_challenges":0,
			"perfect_challenges":0,
			"total_stars":0,
			"checkpoint_sector":1,
			"run_counter":0,
			"recent_signatures":[],
			"records":[],
		},
	}

static func normalize(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var result: Dictionary = defaults()
	var source_meta: Dictionary = source.get("meta", {}) if source.get("meta", {}) is Dictionary else {}
	var meta: Dictionary = result.meta
	for key: String in ["best_floor", "best_score", "best_sector", "total_challenges", "perfect_challenges", "total_stars", "run_counter"]:
		meta[key] = maxi(0, int(source_meta.get(key, meta[key])))
	meta["checkpoint_sector"] = maxi(1, int(source_meta.get("checkpoint_sector", 1)))
	var signatures: Array = Array(source_meta.get("recent_signatures", [])).duplicate()
	if signatures.size() > RECENT_SIGNATURE_LIMIT:
		signatures = signatures.slice(signatures.size() - RECENT_SIGNATURE_LIMIT)
	meta["recent_signatures"] = signatures
	var records: Array = Array(source_meta.get("records", [])).duplicate(true)
	if records.size() > RECORD_LIMIT:
		records.resize(RECORD_LIMIT)
	meta["records"] = records
	result["meta"] = meta
	if int(source.get("version", 0)) >= 2 and source.get("run", null) is Dictionary:
		var run: Dictionary = Dictionary(source.run).duplicate(true)
		if bool(run.get("active", false)) and run.get("map", null) is Dictionary:
			if int(source.get("version", 0)) < VERSION:
				run["map"] = ChallengeMapGenerator.generate(int(run.get("seed", 1)), int(run.get("sector", 1)))
			result["run"] = run
	return result
