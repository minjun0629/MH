extends RefCounted
## Stable wire IDs retain v2 base-time preferences. Never add a bonus to an
## illegal move or award an increment before checking for a fallen flag.
const IDS = [0, 60, 180, 182, 300, 303, 600, 900]
const LABELS = ["무제한", "1분", "3분", "3+2", "5분", "5+3", "10분", "15분"]
const INC = {182: 2, 303: 3}


static func increment(id: int) -> int:
	return INC.get(id, 0)


static func base(id: int) -> int:
	return id - increment(id)


static func label(id: int) -> String:
	return LABELS[IDS.find(id)] if id in IDS else "—"


static func describe(id: int) -> String:
	if id == 0:
		return "시간 무제한"
	if increment(id):
		return "%d분 + %d초" % [base(id) / 60, increment(id)]
	return label(id) + " 대국"
