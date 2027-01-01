class_name WatchPose
extends RefCounted
## What those do who stand around a duel (BoardingView, BattleCrew): they look on, shout advice, and cheer for their own.

## ours: whose side they are on; number: another one for everybody.
static func of(now: float, number: int, move: Boarding.Move, over: bool, ours: bool) -> float:
	var good := move == (Boarding.Move.BONK if ours else Boarding.Move.OUCH)
	var bad := move == (Boarding.Move.OUCH if ours else Boarding.Move.BONK)
	if over and ours or good:
		return BattleCrew.WAVES + fposmod(now / 0.7 + number * 0.37, 1.0) * 0.999
	if bad or over:
		return BatteryView.HAT + 0.3 + 0.2 * sin(now * 2.0 + number)
	match (number + floori((now + number * 1.3) / 2.6)) % 4:
		0:
			return BattleCrew.ORDERS + fposmod(now / 2.2 + number * 0.2, 1.0) * 0.999
		1:
			return BattleCrew.WAVES + fposmod(now / 0.8 + number * 0.37, 1.0) * 0.999
	return 0.0
