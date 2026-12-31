extends RefCounted

# Per-channel curves from black through midtones to the highlight shoulder.
static func apply(env: Environment, dawn: bool):
	var curve := Gradient.new()
	curve.offsets = PackedFloat32Array([0,.12,.32,.58,.82,1])
	if dawn:
		curve.colors = PackedColorArray([Color("090910"),Color("201e24"),Color("564f51"),Color("9e9288"),Color("dbcebb"),Color("fff6e6")])
	else:
		curve.colors = PackedColorArray([Color("050710"),Color("191b21"),Color("4b494f"),Color("9b9089"),Color("e0cdbd"),Color("fff3df")])
	var lut := GradientTexture1D.new()
	lut.width = 256
	lut.gradient = curve
	env.adjustment_enabled = true
	env.adjustment_saturation = .93 if dawn else .89
	env.adjustment_color_correction = lut
