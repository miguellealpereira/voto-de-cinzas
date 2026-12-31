extends RefCounted

# Separate return thresholds prevent oscillation. Handle teleports in one update.
static func select(current:int, distance:float, near:float, far:float) -> int:
	if distance >= far: return 2
	if distance >= far*.86 and current==2: return 2
	if distance >= near: return 1
	if distance >= near*.86 and current>0: return 1
	return 0

static func sides(n:int, level:int) -> int:
	if level==0: return n
	return maxi(3,ceili(n*.72) if level==1 else ceili(n*.45))
