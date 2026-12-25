extends RefCounted
## Stage 90: the game calendar. One game day lasts 240 real seconds (GameManager.DAY_SECONDS), so a
## second is six game minutes. Slow things (recovery, repairs, deliveries) are shown in hours, days,
## weeks and months instead of seconds; urgent things (raids, waves) stay in seconds.

const DAY_SECONDS := 240.0
const MONTHS := [["January", 31], ["February", 28], ["March", 31], ["April", 30], ["May", 31], ["June", 30],
	["July", 31], ["August", 31], ["September", 30], ["October", 31], ["November", 30], ["December", 31]]
## The story begins on 3 March of Year 1 (day 62 of the year, counting from 0).
const START_DAY := 61


static func _plural(n: int, word: String) -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


## "5 days", "2 hours", "3 weeks": how long a span of real seconds is in the game world.
static func span(real_seconds: float) -> String:
	var days := maxf(0.0, real_seconds) / DAY_SECONDS
	var hours := days * 24.0
	if hours < 1.0:
		return _plural(maxi(1, roundi(hours * 60.0)), "minute")
	if hours < 36.0:
		return _plural(roundi(hours), "hour")
	if days < 14.0:
		return _plural(roundi(days), "day")
	if days < 60.0:
		return _plural(roundi(days / 7.0), "week")
	return _plural(maxi(2, roundi(days / 30.4)), "month")


## "3 March, Year 1" for a number of game days since the story began.
static func date_text(day_count: int) -> String:
	var total := START_DAY + maxi(0, day_count)
	var year := 1 + floori(float(total) / 365.0)
	var doy := total % 365
	for m in MONTHS:
		var length: int = m[1]
		if doy < length:
			return "%d %s, Year %d" % [doy + 1, m[0], year]
		doy -= length
	return "1 January, Year %d" % (year + 1)
