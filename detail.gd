extends RefCounted

const SITES := [32.0,52.0,78.0,110.0]
const BEASTS := [16.0,26.0,40.0,55.0]
const RING_STEPS := [18,15,12,8,6]

# Use the return threshold only for boundaries already crossed.
static func select(current:int, distance:float, limits:Array) -> int:
	for i in range(limits.size()-1,-1,-1):
		if distance >= limits[i]*(.86 if current>i else 1.0):
			return i+1
	return 0

static func sides(n:int, level:int) -> int:
	match level:
		0: return n
		1: return n-1 if n>=6 else n
		2: return maxi(3,ceili(n*.72))
		3: return maxi(3,ceili(n*.45))
		_: return 3
