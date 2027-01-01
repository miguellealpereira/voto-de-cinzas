extends "res://actor.gd"

@onready var tree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
@onready var rig: Skeleton3D = $Sockets
@onready var weapon: Node3D = $Sockets/RightHand/Weapon
@onready var hitbox: Area3D = $Sockets/RightHand/Weapon/Hitbox
@onready var hurtbox: Area3D = $Sockets/Chest/Hurtbox
var phase := 0.0
var striking := false
var state := ""
var stun := 0.0
var elapsed := 0.0
var sword: Node3D
var shield: Node3D

func _ready():
	setup(false)
	# Keep the IK target on the forearm. Move only the visible sword to the socket.
	for child in _blade.get_children():
		if child != blade_tip:
			child.reparent($Sockets/RightHand/Weapon/Default,false)
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true
	animate(0,0,0,false,0)

func equip_weapon(scene: PackedScene, length := 1.59):
	if sword: sword.queue_free()
	sword = scene.instantiate() as Node3D if scene else null
	$Sockets/RightHand/Weapon/Default.visible = sword == null
	if sword: weapon.add_child(sword)
	length = maxf(.3,length) if sword else 1.59
	blade_tip.position.y = length
	var collider: CollisionShape3D = hitbox.get_child(0)
	collider.position.y = (length+.2)*.5
	collider.shape.size.y = length-.2

func equip_shield(scene: PackedScene):
	if shield: shield.queue_free()
	shield = scene.instantiate() as Node3D if scene else null
	if shield: $Sockets/LeftHand.add_child(shield)

func stagger():
	stun = .23
	hurt = 1
	_window(false)

func _window(enabled: bool):
	if striking == enabled: return
	striking = enabled
	hitbox.monitoring = enabled
	hitbox.get_child(0).disabled = not enabled

func animate(speed: float, attack: float, roll: float, heavy: bool, dt: float, reset := false):
	if reset:
		stun = 0
		hurt = 0
	var next := "Idle" if speed < .08 else ("Walk" if speed < 4.8 else "Run")
	var time := -1.0
	if roll > 0:
		next = "DodgeRoll"
		time = .44-roll
	elif attack > 0:
		next = "HeavyAttack" if heavy else "LightAttack"
		time = (.86 if heavy else .5)-attack
	elif stun > 0:
		next = "HitStagger"
		time = .23-stun
	stun = maxf(0,stun-dt)
	# Use the combat clock even after a dropped frame or a dodge cancel.
	if state != next or (time >= 0 and time < elapsed):
		playback.start(next,true)
		tree.advance(0)
		state = next
		elapsed = 0
	tree.advance(dt if time < 0 else maxf(0,time-elapsed))
	elapsed = time
	var swing := state in ["LightAttack","HeavyAttack"]
	_window(swing and phase >= (.47 if heavy else .40) and phase < (.71 if heavy else .66))
	if state == "HitStagger": hurt = 1.0-phase
	pose(speed,phase if swing else -1.0,phase if state == "DodgeRoll" else -1.0,false)
	if state == "Idle":
		_body.position.y = .012*sin(TAU*phase)
	elif state in ["Walk","Run"]:
		_cloak.rotation.x -= (.035 if state=="Walk" else .075)*sin(TAU*phase)
	hurtbox.monitorable = state != "DodgeRoll"
	_sync_rig()

func effects(echo: bool, parrying: bool, heavy: bool):
	super.effects(echo,parrying,heavy)
	if _guard > 0: _sync_rig()

func _sync_rig():
	for i in 3:
		var anchor: Node3D = [_blade,_support,_body][i]
		rig.set_bone_pose(i,rig.global_transform.affine_inverse()*anchor.global_transform)

# The mobile lock-on can still assist a swing between physics samples.
static func add_target(target: Node3D, radius := .5, height := 2.0):
	var area := Area3D.new()
	area.name = "Hurtbox"
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	shape.shape = capsule
	area.add_child(shape)
	target.add_child(area)
	area.position.y = height*.5

func contact_targets() -> Array:
	var targets := []
	if striking:
		for area in hitbox.get_overlapping_areas():
			targets.append(area.get_parent())
	return targets
