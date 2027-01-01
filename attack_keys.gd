extends RefCounted

# Normalized timeline. Hold the silhouette through the warning, strike at 0.5.
const TIMES := [0.0,.16,.31,.405,.455,.5,.61,.81,1.0]
# Guardian: sword yaw, pitch, upper arm elevation, lateral spread (radians).
const CLEAVE := [
	Vector4(.88,-.27,.19,-.266), Vector4(1.58,.42,1.16,-.74),
	Vector4(1.36,1.18,2.31,-.57), Vector4(1.3,1.22,2.36,-.55),
	Vector4(.68,.84,2.14,-.4), Vector4(-.08,-.26,1.39,-.11),
	Vector4(-.89,-.49,.91,.03), Vector4(-.22,-.41,.52,-.16), Vector4(.88,-.27,.19,-.266)]
const SWEEP := [
	Vector4(.88,-.27,.19,-.266), Vector4(1.67,.06,.86,-1.04),
	Vector4(2.13,.16,1.25,-1.28), Vector4(2.17,.18,1.26,-1.31),
	Vector4(1.38,.08,1.52,-.91), Vector4(-.08,-.16,1.44,-.09),
	Vector4(-1.75,-.22,1.26,.28), Vector4(-.47,-.46,.68,-.1), Vector4(.88,-.27,.19,-.266)]
# Staff points along +Y. Channels: torso lean, twist, arm pitch, arm roll.
const SENTINEL := [
	Vector4(-.07,0,.26,-.38), Vector4(.02,.28,.54,.36),
	Vector4(.12,.54,.76,.83), Vector4(.12,.56,.78,.86),
	Vector4(.01,.32,-.32,.57), Vector4(-.24,-.22,-1.37,.09),
	Vector4(-.31,-.56,-1.82,-.21), Vector4(-.17,-.21,-.73,-.17), Vector4(-.07,0,.26,-.38)]
const BELL := [
	Vector4(-.07,0,.26,-.38), Vector4(-.19,-.09,-.67,.96),
	Vector4(.08,.16,.03,.31), Vector4(.12,.17,.11,.27),
	Vector4(.05,.12,-.34,.26), Vector4(-.19,-.13,-1.16,.38),
	Vector4(-.23,-.16,-1.32,.51), Vector4(-.08,0,-.42,.85), Vector4(-.07,0,.26,-.38)]
# Beasts: compression, torso pitch, neck pitch, wing flare.
const POUNCE := [
	Vector4.ZERO,Vector4(-.09,.05,.12,.24),Vector4(-.19,.17,.48,.85),
	Vector4(-.2,.18,.51,.9),Vector4(-.12,.09,.28,.54),
	Vector4(.03,-.19,-.37,-.48),Vector4(-.04,-.22,-.44,-.57),
	Vector4(-.08,-.06,-.12,-.15),Vector4.ZERO]

static func sample(track:Array, time:float) -> Vector4:
	for i in range(1,TIMES.size()):
		if time<=TIMES[i]:
			var a:Vector4 = track[i-1]
			return a.lerp(track[i],smoothstep(TIMES[i-1],TIMES[i],time))
	return track.back()

static func phase_at(warning:float, duration:float, elapsed:float) -> float:
	if warning>0: return .5*(1-warning/duration)
	return .5+.5*clampf(elapsed/.4,0,1)
