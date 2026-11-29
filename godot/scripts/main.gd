extends Node3D

# First playable 3D prototype for SM GAMES 3D WORLD.
# Mobile-friendly GL Compatibility renderer; all scenery is procedural.

var rider: Node3D
var camera: Camera3D
var wake_particles: GPUParticles3D
var wake_process_material: ParticleProcessMaterial
var wake_mesh_material: StandardMaterial3D
var wake_foam_left: MeshInstance3D
var wake_foam_right: MeshInstance3D
var speed := 0.0
var steer := 0.0
var race_time := 0.0
var best_time := 0.0
var best_medal := 0
var best_score := 0
var best_gates := 0
var best_nitros := 0
var best_streak_record := 0
var started := false
var finished := false
var gates_passed := 0
var gates_missed := 0
var gate_nodes: Array[Node3D] = []
var obstacle_data: Array[Dictionary] = []
var buoy_nodes: Array[Node3D] = []
var buoy_beacons: Array[MeshInstance3D] = []
var gate_lights: Array[MeshInstance3D] = []
var coastal_plants: Array[MeshInstance3D] = []
var cloud_nodes: Array[Node3D] = []
var cloud_base_positions: Array[Vector3] = []
var nitro_data: Array[Dictionary] = []
var nitro_nodes: Array[Node3D] = []
var nitro_time := 0.0
var nitro_collected := 0
var collisions := 0
var clean_streak := 0
var best_streak := 0
var menu_open := true
var difficulty_index := 1
var menu_layer: Control
var difficulty_button: Button
var hud_label: Label
var time_label: Label
var best_time_label: Label
var nitro_status_label: Label
var message_label: Label
var left_down := false
var right_down := false
var throttle_down := false
var brake_down := false
var countdown := 0.0
var race_paused := false
var pause_button: Button
var progress_bar: ProgressBar
var progress_label: Label
var message_timer := 0.0
var camera_shake_time := 0.0
var camera_shake_strength := 0.0

const MAX_SPEED := 34.0
const ACCEL := 18.0
const DRAG := 5.0
const GATE_COUNT := 10
const GATE_SPACING := 38.0

func _ready() -> void:
	_load_best_time()
	_build_world()
	_build_player()
	_build_camera()
	_build_hud()
	_show_message("JET SKI RACING 3D\nChoisis ta course !")

func _process(delta: float) -> void:
	if finished or race_paused:
		return
	if message_timer > 0.0:
		message_timer = maxf(0.0, message_timer - delta)
		if message_timer <= 0.0 and is_instance_valid(message_label):
			message_label.visible = false
	if started and countdown > 0.0:
		countdown = maxf(0.0, countdown - delta)
		if countdown > 0.0:
			_show_message(str(ceili(countdown)))
		else:
			_show_message("GO !")
	elif started:
		race_time += delta
		_update_player(delta)
	if nitro_time > 0.0:
		nitro_time = maxf(0.0, nitro_time - delta)
	_update_buoys()
	_update_camera(delta)
	_update_hud()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.025, 0.12, 0.28)
	sky_mat.sky_horizon_color = Color(0.18, 0.55, 0.78)
	sky_mat.ground_bottom_color = Color(0.015, 0.08, 0.16)
	sky_mat.ground_horizon_color = Color(0.08, 0.25, 0.34)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.72, 0.9)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.66, 0.82)
	env.fog_density = 0.0018
	env.fog_sun_scatter = 0.12
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

	var ocean := MeshInstance3D.new()
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(520, 2200)
	# The vertex shader needs a dense grid to create real animated water waves.
	ocean_mesh.subdivide_width = 128
	ocean_mesh.subdivide_depth = 384
	ocean.mesh = ocean_mesh
	ocean.position = Vector3(0, -0.58, -900)
	var ocean_shader := load("res://materials/ocean.gdshader") as Shader
	var ocean_material := ShaderMaterial.new()
	ocean_material.shader = ocean_shader
	ocean.material_override = ocean_material
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	_add_box(self, Vector3(-31, -0.45, -900), Vector3(0.22, 0.12, 2200), Color(0.0, 0.58, 0.72))
	_add_box(self, Vector3(31, -0.45, -900), Vector3(0.22, 0.12, 2200), Color(0.0, 0.58, 0.72))

	for i in range(12):
		var z := -float(i) * 42.0
		_add_island(-39.0 - float(i % 3) * 4.0, z - 20.0, 1.0 + float(i % 2) * 0.4)
		_add_island(39.0 + float(i % 4) * 4.0, z - 4.0, 1.1)
	_add_distant_clouds()
	_add_race_gates()
	_add_obstacles()
	_add_nitro_pickups()


func _add_distant_clouds() -> void:
	# Soft, distant cloud clusters add scale to the tropical horizon.
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.78, 0.9, 0.96, 0.88)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.roughness = 1.0
	for i in range(14):
		var cloud := Node3D.new()
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -35.0 - float(i) * 145.0
		cloud.position = Vector3(side * (58.0 + float(i % 3) * 12.0), 34.0 + float(i % 4) * 4.0, z)
		add_child(cloud)
		cloud_nodes.append(cloud)
		cloud_base_positions.append(cloud.position)
		for puff in range(4):
			var puff_mesh := MeshInstance3D.new()
			var puff_shape := SphereMesh.new()
			puff_shape.radius = 1.0
			puff_shape.height = 1.0
			puff_mesh.mesh = puff_shape
			puff_mesh.scale = Vector3(5.5 + float(puff % 2) * 2.0, 2.0 + float(puff % 3) * 0.35, 3.0)
			puff_mesh.position = Vector3(float(puff - 2) * 3.2, sin(float(puff) * 1.4) * 0.8, 0.0)
			puff_mesh.material_override = cloud_mat
			cloud.add_child(puff_mesh)

func _add_island(x: float, z: float, scale: float) -> void:
	# Low sandy island base with a smaller green crown above the waterline.
	var sand := MeshInstance3D.new()
	var sand_mesh := SphereMesh.new()
	sand_mesh.radius = 13.0 * scale
	sand_mesh.height = 4.8 * scale
	sand.mesh = sand_mesh
	sand.scale = Vector3(1.0, 0.78, 0.82)
	sand.position = Vector3(x, -0.55, z)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.78, 0.65, 0.39)
	sand_mat.roughness = 1.0
	sand.material_override = sand_mat
	add_child(sand)

	var island := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 11.0 * scale
	mesh.height = 5.0 * scale
	island.mesh = mesh
	island.scale = Vector3(1.0, 0.8, 0.86)
	island.position = Vector3(x, 0.25, z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.39, 0.18)
	mat.roughness = 1.0
	island.material_override = mat
	add_child(island)

	# Scattered shoreline stones and low coastal plants break up the smooth island silhouette.
	for detail in range(7):
		var angle := TAU * float(detail) / 7.0 + float(int(absf(x) * 10.0) % 5) * 0.17
		var rock_x := x + cos(angle) * 10.8 * scale
		var rock_z := z + sin(angle) * 9.2 * scale
		var rock := _add_sphere(self, Vector3(rock_x, -0.05 * scale, rock_z), 0.72 * scale, Color(0.42, 0.39, 0.31))
		rock.scale = Vector3(1.35, 0.55, 0.9) * scale
	for plant in range(5):
		var plant_angle := TAU * (float(plant) + 0.35) / 5.0
		var plant_x := x + cos(plant_angle) * 7.8 * scale
		var plant_z := z + sin(plant_angle) * 6.5 * scale
		var coastal_plant := _add_sphere(self, Vector3(plant_x, 1.05 * scale, plant_z), 0.62 * scale, Color(0.12, 0.29, 0.10))
		coastal_plant.scale = Vector3(1.0, 0.72, 1.35) * scale
		coastal_plants.append(coastal_plant)

	# Three palm trees per island, with curved trunks and individual fronds.
	for p in range(3):
		var tree_x := x + float(p - 1) * 5.0 * scale
		var tree_z := z + float(p % 2) * 4.0 * scale
		var trunk := _add_cylinder(self, Vector3(tree_x, 3.0 * scale, tree_z), 0.22 * scale, 6.0 * scale, Color(0.38, 0.22, 0.10))
		trunk.rotation_degrees.z = -10.0 + float(p) * 7.0
		var crown := Vector3(tree_x - 0.7 * scale, 6.2 * scale, tree_z)
		_add_sphere(self, crown, 0.55 * scale, Color(0.16, 0.34, 0.12))
		for leaf in range(8):
			var angle := TAU * float(leaf) / 8.0
			var frond := MeshInstance3D.new()
			var frond_mesh := SphereMesh.new()
			frond_mesh.radius = 1.0
			frond_mesh.height = 1.0
			frond.mesh = frond_mesh
			frond.scale = Vector3(0.22 * scale, 0.13 * scale, 2.6 * scale)
			frond.position = crown + Vector3(cos(angle) * 1.15, -0.22 * scale, sin(angle) * 1.15)
			frond.rotation.y = -angle
			frond.rotation.x = -0.28
			var leaf_mat := StandardMaterial3D.new()
			leaf_mat.albedo_color = Color(0.08, 0.34 + float(leaf % 3) * 0.035, 0.15)
			leaf_mat.roughness = 0.9
			frond.material_override = leaf_mat
			add_child(frond)

func _add_race_gates() -> void:
	for i in range(GATE_COUNT):
		var gate := Node3D.new()
		var gate_x := sin(float(i) * 0.85) * 5.5
		gate.position = Vector3(gate_x, 0, -24.0 - float(i) * GATE_SPACING)
		add_child(gate)

		# Large vertical racing arch inspired by professional jet-ski courses.
		var arch := MeshInstance3D.new()
		var arch_mesh := TorusMesh.new()
		arch_mesh.inner_radius = 7.35
		arch_mesh.outer_radius = 8.05
		arch_mesh.rings = 64
		arch_mesh.ring_segments = 12
		arch.mesh = arch_mesh
		# TorusMesh is horizontal by default; rotate it upright to form a race arch.
		arch.rotation_degrees.x = 90.0
		arch.position = Vector3(0, 8.0, 0)
		var arch_material := StandardMaterial3D.new()
		arch_material.albedo_color = Color(0.92, 0.96, 1.0)
		arch_material.metallic = 0.18
		arch_material.roughness = 0.24
		arch_material.emission_enabled = true
		arch_material.emission = Color(0.12, 0.18, 0.22)
		arch_material.emission_energy_multiplier = 0.35
		arch.material_override = arch_material
		gate.add_child(arch)

		# Red racing panels spaced around the white arch.
		for panel in range(10):
			var angle := TAU * float(panel) / 10.0
			var panel_mesh := MeshInstance3D.new()
			var panel_shape := BoxMesh.new()
			panel_shape.size = Vector3(1.25, 1.35, 0.30)
			panel_mesh.mesh = panel_shape
			panel_mesh.position = Vector3(cos(angle) * 7.72, 8.0 + sin(angle) * 7.72, -0.04)
			panel_mesh.rotation.z = angle + PI * 0.5
			var panel_material := StandardMaterial3D.new()
			panel_material.albedo_color = Color(0.94, 0.055, 0.10) if panel % 2 == 0 else Color(0.98, 0.98, 1.0)
			panel_material.roughness = 0.3
			panel_mesh.material_override = panel_material
			gate.add_child(panel_mesh)

		# Floating bases and slim guide lights mark the entrance at water level.
		_add_cylinder(gate, Vector3(-7.6, 0.35, 0), 0.72, 0.34, Color(0.96, 0.20, 0.12))
		_add_cylinder(gate, Vector3(7.6, 0.35, 0), 0.72, 0.34, Color(0.96, 0.20, 0.12))
		for side in [-1.0, 1.0]:
			var guide := _add_box(gate, Vector3(side * 7.6, 1.15, 0), Vector3(0.12, 1.35, 0.16), Color(0.0, 0.82, 1.0))
			var guide_material := StandardMaterial3D.new()
			guide_material.albedo_color = Color(0.0, 0.82, 1.0)
			guide_material.emission_enabled = true
			guide_material.emission = Color(0.0, 0.62, 1.0)
			guide_material.emission_energy_multiplier = 1.15
			guide.material_override = guide_material

		for marker in range(9):
			var marker_x := -6.0 + float(marker) * 1.5
			var gate_light := _add_sphere(gate, Vector3(marker_x, 0.24, 0.0), 0.11, Color(0.15, 0.94, 1.0))
			var gate_light_material := StandardMaterial3D.new()
			gate_light_material.albedo_color = Color(0.15, 0.94, 1.0)
			gate_light_material.emission_enabled = true
			gate_light_material.emission = Color(0.02, 0.72, 1.0)
			gate_light_material.emission_energy_multiplier = 1.5
			gate_light.material_override = gate_light_material
			gate_lights.append(gate_light)
		gate_nodes.append(gate)

func _add_obstacles() -> void:
	# Floating buoys are placed between the race gates.
	for i in range(8):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * 16.0
		var z := -43.0 - float(i) * 43.0
		var buoy := Node3D.new()
		buoy.position = Vector3(x, 0.0, z)
		add_child(buoy)
		_add_sphere(buoy, Vector3(0, 0.45, 0), 1.15, Color(1.0, 0.34, 0.035))
		_add_cylinder(buoy, Vector3(0, 1.10, 0), 0.72, 0.28, Color(0.96, 0.94, 0.86))
		_add_cylinder(buoy, Vector3(0, 1.55, 0), 0.16, 1.5, Color(1.0, 0.82, 0.22))
		var beacon := _add_sphere(buoy, Vector3(0, 2.35, 0), 0.22, Color(1.0, 0.92, 0.48))
		var beacon_material := StandardMaterial3D.new()
		beacon_material.albedo_color = Color(1.0, 0.78, 0.30)
		beacon_material.emission_enabled = true
		beacon_material.emission = Color(1.0, 0.58, 0.12)
		beacon_material.emission_energy_multiplier = 1.8
		beacon.material_override = beacon_material
		_add_box(buoy, Vector3(0, 0.42, -0.98), Vector3(0.08, 0.06, 0.08), Color.WHITE)
		buoy_nodes.append(buoy)
		buoy_beacons.append(beacon)
		obstacle_data.append({"position": Vector3(x, 0.0, z), "cleared": false})

func _add_nitro_pickups() -> void:
	for i in range(3):
		var x: float = [-8.0, 9.0, -4.0][i]
		var z := -58.0 - float(i) * 105.0
		var pickup := Node3D.new()
		pickup.position = Vector3(x, 1.5, z)
		add_child(pickup)
		# Bright emissive shell makes the nitro collectible readable at racing speed.
		var pickup_shell := _add_sphere(pickup, Vector3.ZERO, 0.85, Color(0.0, 0.95, 1.0))
		var shell_material := StandardMaterial3D.new()
		shell_material.albedo_color = Color(0.0, 0.82, 1.0)
		shell_material.metallic = 0.28
		shell_material.roughness = 0.18
		shell_material.emission_enabled = true
		shell_material.emission = Color(0.0, 0.72, 1.0)
		shell_material.emission_energy_multiplier = 1.35
		pickup_shell.material_override = shell_material
		var pickup_core := _add_sphere(pickup, Vector3(0, 0, 0), 0.38, Color(0.92, 1.0, 1.0))
		var core_material := StandardMaterial3D.new()
		core_material.albedo_color = Color(0.92, 1.0, 1.0)
		core_material.emission_enabled = true
		core_material.emission = Color(0.48, 0.95, 1.0)
		core_material.emission_energy_multiplier = 0.8
		pickup_core.material_override = core_material
		# Thin rotating halo gives the collectible a clear silhouette against the ocean.
		var halo := MeshInstance3D.new()
		var halo_mesh := TorusMesh.new()
		halo_mesh.inner_radius = 0.94
		halo_mesh.outer_radius = 1.04
		halo_mesh.rings = 32
		halo_mesh.ring_segments = 8
		halo.mesh = halo_mesh
		var halo_material := StandardMaterial3D.new()
		halo_material.albedo_color = Color(0.12, 0.9, 1.0)
		halo_material.metallic = 0.35
		halo_material.roughness = 0.2
		halo_material.emission_enabled = true
		halo_material.emission = Color(0.0, 0.68, 1.0)
		halo_material.emission_energy_multiplier = 1.1
		halo.material_override = halo_material
		halo.rotation.x = deg_to_rad(18.0)
		pickup.add_child(halo)
		nitro_nodes.append(pickup)
		nitro_data.append({"position": pickup.position, "collected": false})

func _build_player() -> void:
	rider = Node3D.new()
	rider.position = Vector3(0, 0.3, 8)
	add_child(rider)

	# Hydrodynamic personal-watercraft hull: rounded bow, wider rear deck and dark underside.
	var hull := MeshInstance3D.new()
	var hull_mesh := SphereMesh.new()
	hull_mesh.radius = 1.0
	hull_mesh.height = 1.0
	hull.mesh = hull_mesh
	hull.scale = Vector3(0.72, 0.27, 2.65)
	hull.position = Vector3(0, 0.18, 0.0)
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.94, 0.035, 0.12)
	hull_mat.metallic = 0.32
	hull_mat.roughness = 0.22
	hull.material_override = hull_mat
	rider.add_child(hull)

	var bow := MeshInstance3D.new()
	var bow_mesh := SphereMesh.new()
	bow_mesh.radius = 0.72
	bow_mesh.height = 0.65
	bow.mesh = bow_mesh
	bow.scale = Vector3(0.56, 0.42, 1.42)
	bow.position = Vector3(0, 0.23, -1.55)
	bow.material_override = hull_mat
	rider.add_child(bow)

	# Black lower hull, molded footwells and metallic side trim.
	_add_box(rider, Vector3(0, 0.02, 0.12), Vector3(1.12, 0.16, 3.25), Color(0.018, 0.028, 0.045))
	_add_box(rider, Vector3(-0.43, 0.34, 0.72), Vector3(0.22, 0.08, 0.92), Color(0.10, 0.13, 0.17))
	_add_box(rider, Vector3(0.43, 0.34, 0.72), Vector3(0.22, 0.08, 0.92), Color(0.10, 0.13, 0.17))
	_add_box(rider, Vector3(-0.715, 0.18, 0.0), Vector3(0.045, 0.07, 2.45), Color(0.92, 0.78, 0.28))
	_add_box(rider, Vector3(0.715, 0.18, 0.0), Vector3(0.045, 0.07, 2.45), Color(0.92, 0.78, 0.28))
	# Sport graphics, side vents and rear hardware make the watercraft read as a production model.
	_add_box(rider, Vector3(0, 0.30, -1.82), Vector3(0.32, 0.035, 0.42), Color(1.0, 0.88, 0.68))
	_add_box(rider, Vector3(-0.34, 0.29, -1.30), Vector3(0.055, 0.045, 0.78), Color(0.98, 0.78, 0.18))
	_add_box(rider, Vector3(0.34, 0.29, -1.30), Vector3(0.055, 0.045, 0.78), Color(0.98, 0.78, 0.18))
	for vent in range(3):
		var vent_z := -0.15 + float(vent) * 0.22
		_add_box(rider, Vector3(-0.69, 0.22, vent_z), Vector3(0.035, 0.045, 0.12), Color(0.025, 0.04, 0.055))
		_add_box(rider, Vector3(0.69, 0.22, vent_z), Vector3(0.035, 0.045, 0.12), Color(0.025, 0.04, 0.055))
	_add_box(rider, Vector3(-0.38, 0.13, 1.45), Vector3(0.18, 0.12, 0.12), Color(0.85, 0.06, 0.035))
	_add_box(rider, Vector3(0.38, 0.13, 1.45), Vector3(0.18, 0.12, 0.12), Color(0.85, 0.06, 0.035))
	_add_cylinder(rider, Vector3(0, 0.11, 1.72), 0.18, 0.12, Color(0.16, 0.19, 0.23))
	_add_box(rider, Vector3(0, 0.48, 0.22), Vector3(0.92, 0.12, 1.45), Color(0.025, 0.035, 0.055))
	_add_box(rider, Vector3(0, 0.57, 0.18), Vector3(0.72, 0.10, 1.08), Color(0.16, 0.19, 0.24))
	_add_cylinder(rider, Vector3(0, 0.82, -0.72), 0.065, 0.82, Color(0.72, 0.78, 0.84))
	_add_box(rider, Vector3(0, 1.22, -0.72), Vector3(1.0, 0.09, 0.11), Color(0.08, 0.09, 0.12))
	_add_cylinder(rider, Vector3(-0.48, 1.22, -0.72), 0.075, 0.22, Color(0.08, 0.09, 0.12))
	_add_cylinder(rider, Vector3(0.48, 1.22, -0.72), 0.075, 0.22, Color(0.08, 0.09, 0.12))

	# Seated rider: shaped torso, high-visibility flotation vest and protective helmet.
	var torso := _add_capsule(rider, Vector3(0, 1.12, 0.0), 0.34, 0.92, Color(0.035, 0.13, 0.24))
	torso.rotation_degrees.x = -13.0
	var vest := _add_capsule(rider, Vector3(0, 1.12, -0.045), 0.355, 0.78, Color(0.96, 0.24, 0.045))
	vest.rotation_degrees.x = -13.0
	_add_box(rider, Vector3(0, 1.12, -0.39), Vector3(0.48, 0.12, 0.08), Color(1.0, 0.72, 0.12))
	_add_sphere(rider, Vector3(0, 1.61, -0.24), 0.29, Color(0.68, 0.39, 0.22))
	_add_sphere(rider, Vector3(0, 1.72, -0.27), 0.36, Color(0.018, 0.055, 0.11))
	var helmet_visor := _add_sphere(rider, Vector3(0, 1.69, -0.52), 0.19, Color(0.12, 0.68, 0.86))
	var visor_material := StandardMaterial3D.new()
	visor_material.albedo_color = Color(0.08, 0.62, 0.88)
	visor_material.metallic = 0.48
	visor_material.roughness = 0.16
	visor_material.emission_enabled = true
	visor_material.emission = Color(0.015, 0.18, 0.28)
	visor_material.emission_energy_multiplier = 0.55
	helmet_visor.material_override = visor_material
	_add_box(rider, Vector3(0, 1.46, -0.23), Vector3(0.34, 0.055, 0.08), Color(0.025, 0.035, 0.05))
	# Contrasting helmet crown stripe and side graphics add a clearer racing silhouette.
	_add_box(rider, Vector3(0, 2.035, -0.25), Vector3(0.095, 0.035, 0.42), Color(1.0, 0.72, 0.08))
	_add_box(rider, Vector3(-0.305, 1.72, -0.25), Vector3(0.035, 0.12, 0.24), Color(0.0, 0.78, 0.92))
	_add_box(rider, Vector3(0.305, 1.72, -0.25), Vector3(0.035, 0.12, 0.24), Color(0.0, 0.78, 0.92))
	# Bright shoulder panels and reflective safety piping on the rider vest.
	_add_box(rider, Vector3(-0.31, 1.29, -0.08), Vector3(0.10, 0.30, 0.30), Color(1.0, 0.72, 0.10))
	_add_box(rider, Vector3(0.31, 1.29, -0.08), Vector3(0.10, 0.30, 0.30), Color(1.0, 0.72, 0.10))
	_add_box(rider, Vector3(0, 0.99, -0.41), Vector3(0.46, 0.045, 0.055), Color(0.98, 0.86, 0.28))
	var left_arm := _add_capsule(rider, Vector3(-0.39, 1.22, -0.42), 0.105, 0.72, Color(0.96, 0.24, 0.045))
	left_arm.rotation_degrees = Vector3(0, 0, -48)
	var right_arm := _add_capsule(rider, Vector3(0.39, 1.22, -0.42), 0.105, 0.72, Color(0.96, 0.24, 0.045))
	right_arm.rotation_degrees = Vector3(0, 0, 48)
	var left_glove := _add_sphere(rider, Vector3(-0.66, 1.43, -0.69), 0.12, Color(0.035, 0.045, 0.06))
	var right_glove := _add_sphere(rider, Vector3(0.66, 1.43, -0.69), 0.12, Color(0.035, 0.045, 0.06))
	var left_leg := _add_capsule(rider, Vector3(-0.22, 0.75, 0.36), 0.13, 0.72, Color(0.025, 0.04, 0.07))
	left_leg.rotation_degrees.x = 75.0
	var right_leg := _add_capsule(rider, Vector3(0.22, 0.75, 0.36), 0.13, 0.72, Color(0.025, 0.04, 0.07))
	right_leg.rotation_degrees.x = 75.0

	var wake := GPUParticles3D.new()
	wake.name = "WaterWake"
	wake_particles = wake
	wake.position = Vector3(0, 0.05, 2.2)
	wake.amount = 48
	wake.lifetime = 0.65
	wake.explosiveness = 0.0
	wake.emitting = true
	var wake_process := ParticleProcessMaterial.new()
	wake_process_material = wake_process
	wake_process.direction = Vector3(0, 0.15, 1)
	wake_process.spread = 28.0
	wake_process.initial_velocity_min = 1.0
	wake_process.initial_velocity_max = 4.0
	wake_process.gravity = Vector3(0, -1.8, 0)
	wake_process.scale_min = 0.08
	wake_process.scale_max = 0.28
	wake_process.color = Color(0.55, 0.9, 1.0, 0.72)
	wake.process_material = wake_process
	var wake_mesh := SphereMesh.new()
	wake_mesh.radius = 0.12
	wake_mesh.height = 0.24
	var wake_mat := StandardMaterial3D.new()
	wake_mesh_material = wake_mat
	wake_mat.albedo_color = Color(0.5, 0.88, 1.0, 0.65)
	wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wake_mesh.material = wake_mat
	wake.draw_pass_1 = wake_mesh
	rider.add_child(wake)

	# Twin foam trails hug the water behind the hull and widen as speed builds.
	var foam_material := StandardMaterial3D.new()
	foam_material.albedo_color = Color(0.72, 0.94, 1.0, 0.42)
	foam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam_material.no_depth_test = false
	var foam_mesh := SphereMesh.new()
	foam_mesh.radius = 1.0
	foam_mesh.height = 1.0
	wake_foam_left = MeshInstance3D.new()
	wake_foam_left.name = "WakeFoamLeft"
	wake_foam_left.mesh = foam_mesh
	wake_foam_left.material_override = foam_material
	wake_foam_left.position = Vector3(-0.48, -0.20, 2.15)
	wake_foam_left.scale = Vector3(0.12, 0.025, 0.85)
	rider.add_child(wake_foam_left)
	wake_foam_right = MeshInstance3D.new()
	wake_foam_right.name = "WakeFoamRight"
	wake_foam_right.mesh = foam_mesh
	wake_foam_right.material_override = foam_material.duplicate()
	wake_foam_right.position = Vector3(0.48, -0.20, 2.15)
	wake_foam_right.scale = Vector3(0.12, 0.025, 0.85)
	rider.add_child(wake_foam_right)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 8, 17)
	camera.rotation_degrees = Vector3(-18, 0, 0)
	camera.current = true
	add_child(camera)

func _update_player(delta: float) -> void:
	if menu_open:
		return
	var input_steer := Input.get_axis("ui_left", "ui_right")
	if left_down and not right_down:
		input_steer = -1.0
	elif right_down and not left_down:
		input_steer = 1.0
	elif left_down and right_down:
		input_steer = 0.0
	input_steer = clampf(input_steer, -1.0, 1.0)
	steer = move_toward(steer, input_steer, delta * 3.2)

	var accelerating := Input.is_action_pressed("ui_up") or throttle_down
	var braking := Input.is_action_pressed("ui_down") or brake_down
	var difficulty_speed: float = [0.78, 1.0, 1.22][difficulty_index]
	if accelerating:
		var nitro_multiplier := 1.25 if nitro_time > 0.0 else 1.0
		speed = move_toward(speed, MAX_SPEED * difficulty_speed * nitro_multiplier, ACCEL * delta * difficulty_speed * nitro_multiplier)
	elif braking:
		speed = move_toward(speed, 0.0, ACCEL * 1.5 * delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)

	var previous_position := rider.position
	rider.position.x = clampf(rider.position.x + steer * speed * 0.075 * delta, -25.0, 25.0)
	rider.position.z -= speed * delta * 0.52
	rider.position.y = 0.3 + sin(race_time * 8.0) * 0.045 * clampf(speed / MAX_SPEED, 0.0, 1.0)
	rider.rotation.z = lerpf(rider.rotation.z, -steer * 0.22, delta * 4.0)
	rider.rotation.y = lerpf(rider.rotation.y, -steer * 0.12, delta * 3.0)

	for obstacle in obstacle_data:
		if not obstacle["cleared"]:
			var obstacle_pos: Vector3 = obstacle["position"]
			var crossed_obstacle := previous_position.z >= obstacle_pos.z and rider.position.z <= obstacle_pos.z
			if crossed_obstacle:
				var travel_z := previous_position.z - rider.position.z
				var cross_ratio := 0.0 if travel_z <= 0.001 else (previous_position.z - obstacle_pos.z) / travel_z
				var cross_x := lerpf(previous_position.x, rider.position.x, cross_ratio)
				obstacle["cleared"] = true
				if absf(cross_x - obstacle_pos.x) < 2.8:
					collisions += 1
					camera_shake_time = 0.32
					camera_shake_strength = 0.32
					clean_streak = 0
					speed *= 0.35
					_show_message("BOUÉE HEURTÉE !\\nVitesse réduite !")

	for pickup in nitro_data:
		if not pickup["collected"]:
			var pickup_pos: Vector3 = pickup["position"]
			var crossed_pickup := previous_position.z >= pickup_pos.z and rider.position.z <= pickup_pos.z
			if crossed_pickup:
				var pickup_travel_z := previous_position.z - rider.position.z
				var pickup_ratio := 0.0 if pickup_travel_z <= 0.001 else (previous_position.z - pickup_pos.z) / pickup_travel_z
				var pickup_x := lerpf(previous_position.x, rider.position.x, pickup_ratio)
				if absf(pickup_x - pickup_pos.x) <= 2.8:
					pickup["collected"] = true
					nitro_collected += 1
					nitro_time = 3.0
					_show_message("NITRO ! ACCÉLÉRATION x1,25", 1.5)
					var pickup_index := nitro_data.find(pickup)
					if pickup_index >= 0:
						nitro_nodes[pickup_index].visible = false

	for gate in gate_nodes:
		var crossed_gate := previous_position.z >= gate.position.z and rider.position.z <= gate.position.z
		if gate.visible and crossed_gate:
			gate.visible = false
			var gate_travel_z := previous_position.z - rider.position.z
			var gate_ratio := 0.0 if gate_travel_z <= 0.001 else (previous_position.z - gate.position.z) / gate_travel_z
			var gate_cross_x := lerpf(previous_position.x, rider.position.x, gate_ratio)
			if absf(gate_cross_x - gate.position.x) <= 10.5:
				gates_passed += 1
				clean_streak += 1
				best_streak = maxi(best_streak, clean_streak)
				if clean_streak >= 3:
					_show_message("SÉRIE PROPRE : x%d !" % clean_streak, 1.2)
			else:
				gates_missed += 1
				clean_streak = 0
				_show_message("PORTE MANQUÉE !\\nReviens au centre !")
			if gates_passed + gates_missed >= GATE_COUNT:
				finished = true
				speed = 0.0
				var new_record := best_time <= 0.0 or race_time < best_time
				if new_record:
					best_time = race_time
					_save_best_time()
				var record_text := "NOUVEAU RECORD !" if new_record else "Record : %.1f s" % best_time
				var base_score := maxi(0, gates_passed * 100 - gates_missed * 40 - collisions * 15)
				var difficulty_multiplier: float = [0.8, 1.0, 1.25][difficulty_index]
				var streak_bonus := best_streak * 25
				var nitro_bonus := nitro_collected * 30
				var score := int(round(float(base_score + streak_bonus + nitro_bonus) * difficulty_multiplier))
				var new_gates_record := gates_passed > best_gates
				var new_nitro_record := nitro_collected > best_nitros
				var new_streak_record := best_streak > best_streak_record
				if new_gates_record:
					best_gates = gates_passed
				if new_nitro_record:
					best_nitros = nitro_collected
				if new_streak_record:
					best_streak_record = best_streak
				if new_gates_record or new_nitro_record or new_streak_record:
					_save_best_stats()
				var new_score_record := score > best_score
				if new_score_record:
					best_score = score
					_save_best_score()
				var score_record_text := "NOUVEAU RECORD DE SCORE !" if new_score_record else "MEILLEUR SCORE : %d" % best_score
				var stats_record_text := "PORTES RECORD : %d   NITROS RECORD : %d   SÉRIE : %d" % [best_gates, best_nitros, best_streak_record]
				var difficulty_names := ["FACILE", "NORMAL", "DIFFICILE"]
				var medal_text := "★★★  OR !"
				var medal_rank := 3
				if gates_missed > 0 or collisions > 0:
					medal_rank = 2 if gates_missed <= 1 and collisions <= 1 else 1
					medal_text = "★★  ARGENT" if medal_rank == 2 else "★  BRONZE"
				if medal_rank > best_medal:
					best_medal = medal_rank
					_save_best_medal()
				_show_message("COURSE TERMINÉE !\\n%s\\n\\nDIFFICULTÉ : %s\\nTEMPS : %.1f s\\nPORTES : %d / %d\\nMANQUÉES : %d   COLLISIONS : %d\\nSCORE : %d POINTS\\nMEILLEURE SÉRIE : %d\\nBONUS SÉRIE : %d\\nNITROS : %d (+%d pts)\\n%s\\n%s\\n%s\\nAppuie sur RECOMMENCER." % [medal_text, difficulty_names[difficulty_index], race_time, gates_passed, GATE_COUNT, gates_missed, collisions, score, best_streak, streak_bonus, nitro_collected, nitro_bonus, record_text, score_record_text, stats_record_text], 99999.0)


func _update_buoys() -> void:
	var wave_time := float(Time.get_ticks_msec()) * 0.001
	for i in range(buoy_nodes.size()):
		var buoy := buoy_nodes[i]
		var phase := wave_time * 1.8 + float(i) * 0.9
		buoy.position.y = 0.12 + sin(phase) * 0.16
		buoy.rotation.y = sin(wave_time + float(i)) * 0.08
		if i < buoy_beacons.size():
			var beacon_pulse := 1.0 + (sin(wave_time * 4.2 + float(i) * 1.3) + 1.0) * 0.18
			buoy_beacons[i].scale = Vector3.ONE * beacon_pulse
	for i in range(gate_lights.size()):
		var gate_light := gate_lights[i]
		var gate_pulse := 0.88 + (sin(wave_time * 3.2 + float(i) * 0.55) + 1.0) * 0.16
		gate_light.scale = Vector3.ONE * gate_pulse
	for i in range(coastal_plants.size()):
		var plant := coastal_plants[i]
		var sway_phase := wave_time * 1.15 + float(i) * 0.73
		plant.rotation.z = sin(sway_phase) * 0.075
		plant.rotation.x = cos(sway_phase * 0.8) * 0.035
	for i in range(cloud_nodes.size()):
		var cloud := cloud_nodes[i]
		var drift_phase := wave_time * 0.08 + float(i) * 0.9
		var drift_side := -1.0 if i % 2 == 0 else 1.0
		cloud.position.x = cloud_base_positions[i].x + sin(drift_phase) * 2.5 * drift_side
	for i in range(nitro_nodes.size()):
		var pickup := nitro_nodes[i]
		var phase := wave_time * 2.4 + float(i) * 1.7
		pickup.position.y = 1.5 + sin(phase) * 0.28
		pickup.rotation.y = wave_time * 1.4 + float(i)
		var pulse := 1.0 + sin(phase * 1.5) * 0.1
		pickup.scale = Vector3.ONE * pulse

func _update_camera(delta: float) -> void:
	var speed_bob := sin(race_time * 2.4) * 0.10 * clampf(speed / MAX_SPEED, 0.0, 1.0)
	var target := rider.global_position + Vector3(0, 5.8 + speed_bob, 15.5)
	camera.global_position = camera.global_position.lerp(target, minf(delta * 3.5, 1.0))
	if camera_shake_time > 0.0:
		camera_shake_time = maxf(0.0, camera_shake_time - delta)
		var shake_fade := camera_shake_time / 0.32
		var shake_offset := Vector3(randf_range(-1.0, 1.0), randf_range(-0.65, 0.65), 0.0) * camera_shake_strength * shake_fade
		camera.global_position += shake_offset
	camera.look_at(rider.global_position + Vector3(0, 1.0, -12), Vector3.UP)
	camera.rotation.z = lerpf(camera.rotation.z, -steer * 0.028, minf(delta * 2.4, 1.0))
	var speed_ratio := clampf(speed / MAX_SPEED, 0.0, 1.0)
	camera.fov = lerpf(68.0, 84.0, speed_ratio)
	if is_instance_valid(wake_particles):
		var boosting := nitro_time > 0.0
		wake_particles.emitting = speed > 2.0
		wake_particles.amount = 100 if boosting else 48
		if is_instance_valid(wake_process_material):
			wake_process_material.initial_velocity_min = 2.0 if boosting else 1.0
			wake_process_material.initial_velocity_max = 7.0 if boosting else 4.0
			wake_process_material.scale_min = 0.12 if boosting else 0.08
			wake_process_material.scale_max = 0.38 if boosting else 0.28
			wake_process_material.color = Color(0.0, 0.95, 1.0, 0.9) if boosting else Color(0.55, 0.9, 1.0, 0.72)
		if is_instance_valid(wake_mesh_material):
			wake_mesh_material.albedo_color = Color(0.0, 0.95, 1.0, 0.85) if boosting else Color(0.5, 0.88, 1.0, 0.65)
	var wake_strength := clampf(speed / MAX_SPEED, 0.0, 1.0)
	var foam_width := lerpf(0.08, 0.30, wake_strength) * (1.18 if nitro_time > 0.0 else 1.0)
	var foam_length := lerpf(0.55, 1.65, wake_strength)
	var turn_spread := absf(steer) * 0.24
	var foam_lift := sin(race_time * 9.0) * 0.018 * wake_strength
	if is_instance_valid(wake_foam_left):
		wake_foam_left.visible = speed > 1.5
		wake_foam_left.position.x = -0.48 - (turn_spread if steer < 0.0 else turn_spread * 0.25)
		wake_foam_left.position.y = -0.20 + foam_lift
		wake_foam_left.scale = Vector3(foam_width, 0.025, foam_length)
	if is_instance_valid(wake_foam_right):
		wake_foam_right.visible = speed > 1.5
		wake_foam_right.position.x = 0.48 + (turn_spread if steer > 0.0 else turn_spread * 0.25)
		wake_foam_right.position.y = -0.20 - foam_lift
		wake_foam_right.scale = Vector3(foam_width, 0.025, foam_length)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.resized.connect(_layout_hud.bind(root))
	layer.add_child(root)

	var title := Label.new()
	title.name = "Title"
	title.text = "SM GAMES  |  JET SKI RACING 3D"
	title.position = Vector2(28, 18)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.3, 0.92, 1.0))
	root.add_child(title)

	hud_label = Label.new()
	hud_label.position = Vector2(30, 62)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(hud_label)

	time_label = Label.new()
	time_label.position = Vector2(30, 96)
	time_label.add_theme_font_size_override("font_size", 18)
	time_label.add_theme_color_override("font_color", Color(0.82, 0.9, 1.0))
	root.add_child(time_label)

	best_time_label = Label.new()
	best_time_label.position = Vector2(30, 122)
	best_time_label.add_theme_font_size_override("font_size", 16)
	best_time_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	root.add_child(best_time_label)

	nitro_status_label = Label.new()
	nitro_status_label.position = Vector2(270, 122)
	nitro_status_label.add_theme_font_size_override("font_size", 16)
	nitro_status_label.add_theme_color_override("font_color", Color(0.0, 0.92, 1.0))
	root.add_child(nitro_status_label)

	progress_label = Label.new()
	progress_label.position = Vector2(30, 150)
	progress_label.text = "PROGRESSION DE LA COURSE"
	progress_label.add_theme_font_size_override("font_size", 15)
	progress_label.add_theme_color_override("font_color", Color(0.3, 0.92, 1.0))
	root.add_child(progress_label)

	progress_bar = ProgressBar.new()
	progress_bar.position = Vector2(30, 175)
	progress_bar.size = Vector2(360, 18)
	progress_bar.min_value = 0.0
	progress_bar.max_value = GATE_COUNT
	progress_bar.value = 0.0
	progress_bar.show_percentage = true
	progress_bar.custom_minimum_size = Vector2(360, 18)
	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = Color(0.0, 0.82, 1.0, 1.0)
	progress_fill.set_corner_radius_all(9)
	var progress_track := StyleBoxFlat.new()
	progress_track.bg_color = Color(0.025, 0.09, 0.16, 0.88)
	progress_track.set_corner_radius_all(9)
	progress_bar.add_theme_stylebox_override("fill", progress_fill)
	progress_bar.add_theme_stylebox_override("background", progress_track)
	progress_bar.add_theme_color_override("font_color", Color.WHITE)
	progress_bar.add_theme_font_size_override("font_size", 11)
	root.add_child(progress_bar)

	message_label = Label.new()
	message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 34)
	message_label.add_theme_color_override("font_color", Color(0.3, 0.94, 1.0))
	root.add_child(message_label)

	_make_hold_button(root, "◀", Vector2(28, -118), "left")
	_make_hold_button(root, "▶", Vector2(138, -118), "right")
	_make_hold_button(root, "FREIN", Vector2(-250, -118), "brake")
	_make_hold_button(root, "ACCÉLÉRER", Vector2(-130, -118), "throttle")
	_build_start_menu(root)
	pause_button = Button.new()
	pause_button.text = "PAUSE"
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -270
	pause_button.offset_right = -154
	pause_button.offset_top = 20
	pause_button.offset_bottom = 66
	pause_button.add_theme_font_size_override("font_size", 15)
	_style_hud_button(pause_button, Color(0.0, 0.82, 1.0))
	pause_button.pressed.connect(_toggle_pause)
	root.add_child(pause_button)
	var restart_button := Button.new()
	restart_button.text = "RECOMMENCER"
	restart_button.anchor_left = 1.0
	restart_button.anchor_right = 1.0
	restart_button.offset_left = -142
	restart_button.offset_right = -28
	restart_button.offset_top = 20
	restart_button.offset_bottom = 66
	restart_button.add_theme_font_size_override("font_size", 15)
	_style_hud_button(restart_button, Color(1.0, 0.48, 0.22))
	restart_button.pressed.connect(_restart_race)
	root.add_child(restart_button)
	_layout_hud(root)

func _build_start_menu(root: Control) -> void:
	menu_layer = Control.new()
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu_layer)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.025, 0.07, 0.82)
	menu_layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-250, -190)
	panel.size = Vector2(500, 380)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.015, 0.07, 0.14, 0.98)
	panel_style.border_color = Color(0.0, 0.78, 1.0, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(24)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	panel_style.shadow_size = 18
	panel_style.content_margin_left = 26
	panel_style.content_margin_right = 26
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", panel_style)
	menu_layer.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "JET SKI RACING 3D"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	column.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "SM GAMES 3D WORLD"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	column.add_child(subtitle)
	difficulty_button = Button.new()
	difficulty_button.custom_minimum_size = Vector2(300, 54)
	difficulty_button.add_theme_font_size_override("font_size", 18)
	_style_hud_button(difficulty_button, Color(0.0, 0.82, 1.0))
	difficulty_button.pressed.connect(_cycle_difficulty)
	column.add_child(difficulty_button)
	_update_difficulty_label()
	var start_button := Button.new()
	start_button.text = "COMMENCER LA COURSE"
	start_button.custom_minimum_size = Vector2(300, 64)
	start_button.add_theme_font_size_override("font_size", 23)
	_style_hud_button(start_button, Color(0.12, 0.92, 0.72))
	start_button.pressed.connect(_start_race)
	column.add_child(start_button)
	var hint := Label.new()
	hint.text = "Passe entre les portes et évite les bouées"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	column.add_child(hint)

func _cycle_difficulty() -> void:
	difficulty_index = (difficulty_index + 1) % 3
	_load_best_time()
	_update_difficulty_label()
	_update_hud()

func _update_difficulty_label() -> void:
	if not is_instance_valid(difficulty_button):
		return
	var names := ["FACILE", "NORMAL", "DIFFICILE"]
	difficulty_button.text = "DIFFICULTÉ : " + names[difficulty_index]

func _start_race() -> void:
	menu_open = false
	started = true
	race_paused = false
	countdown = 3.0
	if is_instance_valid(pause_button):
		pause_button.text = "PAUSE"
	if is_instance_valid(menu_layer):
		menu_layer.visible = false
	_show_message("3")
	speed = 0.0

func _toggle_pause() -> void:
	if not started or finished or menu_open:
		return
	race_paused = not race_paused
	if race_paused:
		# Release touch controls when pausing so acceleration cannot remain stuck.
		left_down = false
		right_down = false
		throttle_down = false
		brake_down = false
	if is_instance_valid(pause_button):
		pause_button.text = "REPRENDRE" if race_paused else "PAUSE"
	_show_message("PAUSE" if race_paused else "REPRISE !")

func _style_hud_button(button: Button, accent: Color) -> void:
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(0.02, 0.08, 0.13))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.012, 0.055, 0.105, 0.94)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	normal.shadow_size = 5
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.025, 0.13, 0.21, 0.98)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)

func _make_hold_button(root: Control, caption: String, offset: Vector2, action: String) -> void:
	var button := Button.new()
	button.name = "Touch_" + action
	button.text = caption
	button.custom_minimum_size = Vector2(112, 82)
	button.anchor_left = 0.0 if offset.x >= 0 else 1.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_right = offset.x + 112
	button.offset_top = offset.y
	button.offset_bottom = offset.y + 82
	button.add_theme_font_size_override("font_size", 16 if action == "throttle" or action == "brake" else 25)
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(0.02, 0.08, 0.13))
	var accent := Color(0.0, 0.88, 1.0) if action == "throttle" or action == "right" else Color(1.0, 0.48, 0.22)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.055, 0.105, 0.94)
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	style.shadow_size = 7
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	var hover_style := style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.025, 0.13, 0.21, 0.98)
	hover_style.border_color = Color(0.45, 0.96, 1.0)
	var pressed_style := style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = accent
	pressed_style.border_color = Color.WHITE
	pressed_style.shadow_size = 2
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.button_down.connect(func(): _set_control(action, true))
	button.button_up.connect(func(): _set_control(action, false))
	root.add_child(button)

func _set_control(action: String, value: bool) -> void:
	match action:
		"left": left_down = value
		"right": right_down = value
		"throttle": throttle_down = value
		"brake": brake_down = value

func _layout_hud(root: Control) -> void:
	if not is_instance_valid(root):
		return
	var screen_width := root.size.x
	var compact := screen_width < 900.0
	var button_width := clampf((screen_width - 44.0) / 4.0, 56.0, 112.0) if compact else 112.0
	var button_height := 66.0 if compact else 82.0
	var gap := 6.0 if compact else 8.0
	var left_one := root.get_node_or_null("Touch_left") as Button
	var left_two := root.get_node_or_null("Touch_right") as Button
	var right_one := root.get_node_or_null("Touch_brake") as Button
	var right_two := root.get_node_or_null("Touch_throttle") as Button
	var controls := [left_one, left_two, right_one, right_two]
	for control in controls:
		if control != null:
			control.custom_minimum_size = Vector2(button_width, button_height)
			control.offset_top = -button_height - 18.0
			control.offset_bottom = -18.0
	if left_one != null:
		left_one.offset_left = 16.0
		left_one.offset_right = 16.0 + button_width
	if left_two != null:
		left_two.offset_left = 16.0 + button_width + gap
		left_two.offset_right = 16.0 + button_width * 2.0 + gap
	if right_one != null:
		right_one.offset_left = -button_width * 2.0 - gap - 16.0
		right_one.offset_right = -button_width - gap - 16.0
	if right_two != null:
		right_two.offset_left = -button_width - 16.0
		right_two.offset_right = -16.0
	if is_instance_valid(hud_label):
		hud_label.add_theme_font_size_override("font_size", 15 if compact else 22)
	var title_label := root.get_node_or_null("Title") as Label
	if title_label != null:
		title_label.text = "SM GAMES 3D" if compact else "SM GAMES  |  JET SKI RACING 3D"
		title_label.position = Vector2(16, 10) if compact else Vector2(28, 18)
		title_label.add_theme_font_size_override("font_size", 17 if compact else 24)
	if is_instance_valid(hud_label):
		hud_label.position = Vector2(16, 48) if compact else Vector2(30, 62)
	if is_instance_valid(time_label):
		time_label.position = Vector2(16, 76) if compact else Vector2(30, 96)
		time_label.add_theme_font_size_override("font_size", 15 if compact else 18)
	if is_instance_valid(best_time_label):
		best_time_label.position = Vector2(16, 100) if compact else Vector2(30, 122)
		best_time_label.add_theme_font_size_override("font_size", 13 if compact else 16)
	if is_instance_valid(nitro_status_label):
		nitro_status_label.position = Vector2(160, 100) if compact else Vector2(270, 122)
		nitro_status_label.add_theme_font_size_override("font_size", 13 if compact else 16)
	if is_instance_valid(progress_label):
		progress_label.position = Vector2(16, 124) if compact else Vector2(30, 150)
		progress_label.add_theme_font_size_override("font_size", 12 if compact else 15)
	if is_instance_valid(progress_bar):
		progress_bar.position = Vector2(16, 146) if compact else Vector2(30, 175)
	if is_instance_valid(progress_bar):
		progress_bar.size.x = minf(360.0, maxf(180.0, screen_width - 60.0))
	if is_instance_valid(pause_button):
		pause_button.offset_left = -250 if compact else -270
		pause_button.offset_right = -146 if compact else -154
		pause_button.offset_top = 16
		pause_button.offset_bottom = 56 if compact else 66
	if is_instance_valid(menu_layer):
		var panel := menu_layer.get_child(1) as PanelContainer if menu_layer.get_child_count() > 1 else null
		if panel != null and compact:
			panel.position = Vector2(-minf(220.0, screen_width * 0.46), -175)
			panel.size = Vector2(minf(440.0, screen_width * 0.92), 350)

func _update_hud() -> void:
	var compact_hud := get_viewport().get_visible_rect().size.x < 900.0
	if is_instance_valid(hud_label):
		if compact_hud:
			hud_label.text = "VIT. %03d  PORTES %02d/%02d  RATÉES %02d  CHOCS %02d" % [int(speed * 4.2), gates_passed, GATE_COUNT, gates_missed, collisions]
		else:
			hud_label.text = "VITESSE  %03d km/h     PORTES  %02d / %02d     RATÉES  %02d     CHOCS  %02d     SÉRIE  x%02d     NITRO  %d" % [int(speed * 4.2), gates_passed, GATE_COUNT, gates_missed, collisions, clean_streak, nitro_collected]
		var speed_color := Color(0.0, 0.95, 1.0) if nitro_time > 0.0 else Color(1.0, 0.72, 0.28) if speed >= MAX_SPEED * 0.9 else Color.WHITE
		hud_label.add_theme_color_override("font_color", speed_color)
	if is_instance_valid(time_label):
		time_label.text = "TEMPS  %05.1f s" % race_time
	if is_instance_valid(best_time_label):
		best_time_label.text = "RECORD  --" if best_time <= 0.0 else "RECORD  %05.1f s" % best_time
	if is_instance_valid(nitro_status_label):
		nitro_status_label.text = "NITRO  %.1f s" % nitro_time if nitro_time > 0.0 else "NITRO  PRÊT"
		nitro_status_label.add_theme_color_override("font_color", Color(0.2, 1.0, 1.0) if nitro_time > 0.0 else Color(0.72, 0.82, 0.9))
	if is_instance_valid(progress_bar):
		progress_bar.value = gates_passed + gates_missed
	if is_instance_valid(progress_label):
		var medal_names := ["AUCUNE", "BRONZE", "ARGENT", "OR"]
		var medal_name: String = medal_names[clampi(best_medal, 0, 3)]
		progress_label.text = "COURSE  %02d/%02d   SCORE  %d PTS   MÉDAILLE  %s" % [gates_passed + gates_missed, GATE_COUNT, best_score, medal_name]

func _load_best_time() -> void:
	best_time = 0.0
	best_medal = 0
	best_score = 0
	best_gates = 0
	best_nitros = 0
	best_streak_record = 0
	var config := ConfigFile.new()
	if config.load("user://jet_ski_records.cfg") == OK:
		var record_key: String = ["best_time_easy", "best_time_normal", "best_time_hard"][difficulty_index]
		best_time = float(config.get_value("records", record_key, config.get_value("records", "best_time", 0.0) if difficulty_index == 1 else 0.0))
		var medal_key: String = ["best_medal_easy", "best_medal_normal", "best_medal_hard"][difficulty_index]
		best_medal = int(config.get_value("records", medal_key, 0))
		var score_key: String = ["best_score_easy", "best_score_normal", "best_score_hard"][difficulty_index]
		best_score = int(config.get_value("records", score_key, 0))
		var gates_key: String = ["best_gates_easy", "best_gates_normal", "best_gates_hard"][difficulty_index]
		best_gates = int(config.get_value("records", gates_key, 0))
		var nitros_key: String = ["best_nitros_easy", "best_nitros_normal", "best_nitros_hard"][difficulty_index]
		best_nitros = int(config.get_value("records", nitros_key, 0))
		var streak_key: String = ["best_streak_easy", "best_streak_normal", "best_streak_hard"][difficulty_index]
		best_streak_record = int(config.get_value("records", streak_key, 0))

func _save_best_stats() -> void:
	var config := ConfigFile.new()
	config.load("user://jet_ski_records.cfg")
	var gates_key: String = ["best_gates_easy", "best_gates_normal", "best_gates_hard"][difficulty_index]
	var nitros_key: String = ["best_nitros_easy", "best_nitros_normal", "best_nitros_hard"][difficulty_index]
	var streak_key: String = ["best_streak_easy", "best_streak_normal", "best_streak_hard"][difficulty_index]
	config.set_value("records", gates_key, best_gates)
	config.set_value("records", nitros_key, best_nitros)
	config.set_value("records", streak_key, best_streak_record)
	var error := config.save("user://jet_ski_records.cfg")
	if error != OK:
		push_warning("Impossible d'enregistrer les meilleurs statistiques.")

func _save_best_score() -> void:
	var config := ConfigFile.new()
	config.load("user://jet_ski_records.cfg")
	var score_key: String = ["best_score_easy", "best_score_normal", "best_score_hard"][difficulty_index]
	config.set_value("records", score_key, best_score)
	var error := config.save("user://jet_ski_records.cfg")
	if error != OK:
		push_warning("Impossible d'enregistrer le meilleur score.")

func _save_best_medal() -> void:
	var config := ConfigFile.new()
	config.load("user://jet_ski_records.cfg")
	var medal_key: String = ["best_medal_easy", "best_medal_normal", "best_medal_hard"][difficulty_index]
	config.set_value("records", medal_key, best_medal)
	var error := config.save("user://jet_ski_records.cfg")
	if error != OK:
		push_warning("Impossible d'enregistrer la meilleure médaille.")

func _save_best_time() -> void:
	var config := ConfigFile.new()
	config.load("user://jet_ski_records.cfg")
	var record_key: String = ["best_time_easy", "best_time_normal", "best_time_hard"][difficulty_index]
	config.set_value("records", record_key, best_time)
	if difficulty_index == 1:
		config.set_value("records", "best_time", best_time)
	var error := config.save("user://jet_ski_records.cfg")
	if error != OK:
		push_warning("Impossible d'enregistrer le meilleur temps.")

func _restart_race() -> void:
	speed = 0.0
	steer = 0.0
	left_down = false
	right_down = false
	throttle_down = false
	brake_down = false
	race_time = 0.0
	countdown = 0.0
	race_paused = false
	if is_instance_valid(pause_button):
		pause_button.text = "PAUSE"
	started = false
	finished = false
	menu_open = true
	gates_passed = 0
	gates_missed = 0
	collisions = 0
	clean_streak = 0
	best_streak = 0
	nitro_time = 0.0
	nitro_collected = 0
	for pickup in nitro_data:
		pickup["collected"] = false
	for pickup_node in nitro_nodes:
		pickup_node.visible = true
	for obstacle in obstacle_data:
		obstacle["cleared"] = false
	rider.position = Vector3(0, 0.3, 8)
	rider.rotation = Vector3.ZERO
	for gate in gate_nodes:
		gate.visible = true
	camera.position = Vector3(0, 8, 17)
	camera_shake_time = 0.0
	camera_shake_strength = 0.0
	if is_instance_valid(menu_layer):
		menu_layer.visible = true
	_update_difficulty_label()
	_show_message("Choisis ta course !")
	_update_hud()

func _show_message(text_value: String, duration := 1.8) -> void:
	if is_instance_valid(message_label):
		message_label.text = text_value
		message_label.visible = true
		message_timer = duration

func _add_box(parent: Node, pos: Vector3, size: Vector3, color: Color, _static_body := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.18
	mat.roughness = 0.34
	instance.material_override = mat
	parent.add_child(instance)
	return instance

func _add_cylinder(parent: Node, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.12
	instance.material_override = mat
	parent.add_child(instance)
	return instance

func _add_capsule(parent: Node, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	mesh.radial_segments = 12
	mesh.rings = 6
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.42
	mat.metallic = 0.08
	instance.material_override = mat
	parent.add_child(instance)
	return instance

func _add_sphere(parent: Node, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.48
	instance.material_override = mat
	parent.add_child(instance)
	return instance
