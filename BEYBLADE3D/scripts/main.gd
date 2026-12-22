extends Node3D

var arena: MeshInstance3D
var player_top: Node3D
var cpu_top: Node3D
var player_hp := 100.0
var cpu_hp := 100.0
var elapsed := 0.0
var ended := false
var boost_timer := 0.0
var hud: CanvasLayer
var status_label: Label
var hp_label: Label
var launch_button: Button
var boost_button: Button
var reset_button: Button
var drag_active := false
var last_touch := Vector2.ZERO
var player_dir := Vector3(1, 0, 0)

func _ready() -> void:
    _make_world()
    player_top = _make_top(Vector3(-2.2, 0.5, 0), Color(0.1, 0.8, 1.0), "VORTEX")
    cpu_top = _make_top(Vector3(2.2, 0.5, 0), Color(1.0, 0.25, 0.15), "BLAZE")
    _make_hud()
    _update_hud()

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.65, 0.72, 0.85)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)

    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-55, -25, 0)
    light.light_energy = 1.4
    add_child(light)

    var floor_mesh := CylinderMesh.new()
    floor_mesh.top_radius = 5.2
    floor_mesh.bottom_radius = 5.2
    floor_mesh.height = 0.3
    var floor := MeshInstance3D.new()
    floor.mesh = floor_mesh
    floor.position.y = -0.15
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color(0.12, 0.16, 0.23)
    floor_mat.metallic = 0.45
    floor_mat.roughness = 0.3
    floor.material_override = floor_mat
    add_child(floor)

    var rim_mesh := TorusMesh.new()
    rim_mesh.inner_radius = 4.9
    rim_mesh.outer_radius = 5.15
    var rim := MeshInstance3D.new()
    rim.mesh = rim_mesh
    rim.position.y = 0.08
    var rim_mat := StandardMaterial3D.new()
    rim_mat.albedo_color = Color(0.15, 0.65, 1.0)
    rim_mat.emission_enabled = true
    rim_mat.emission = Color(0.05, 0.25, 0.7)
    rim.material_override = rim_mat
    add_child(rim)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 9.5, 12.5)
    camera.rotation_degrees = Vector3(-34, 0, 0)
    camera.current = true
    add_child(camera)

func _make_top(pos: Vector3, color: Color, label_text: String) -> Node3D:
    var top := Node3D.new()
    top.position = pos
    add_child(top)

    var body_mesh := CylinderMesh.new()
    body_mesh.top_radius = 0.72
    body_mesh.bottom_radius = 0.42
    body_mesh.height = 0.42
    var body := MeshInstance3D.new()
    body.mesh = body_mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.65
    mat.roughness = 0.22
    mat.emission_enabled = true
    mat.emission = color * 0.18
    body.material_override = mat
    top.add_child(body)

    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 0.43
    ring_mesh.outer_radius = 0.64
    var ring := MeshInstance3D.new()
    ring.mesh = ring_mesh
    ring.position.y = 0.2
    ring.rotation.x = PI / 2
    var ring_mat := StandardMaterial3D.new()
    ring_mat.albedo_color = Color(0.95, 0.95, 1.0)
    ring_mat.metallic = 0.8
    ring.material_override = ring_mat
    top.add_child(ring)

    var tip_mesh := CylinderMesh.new()
    tip_mesh.top_radius = 0.16
    tip_mesh.bottom_radius = 0.05
    tip_mesh.height = 0.35
    var tip := MeshInstance3D.new()
    tip.mesh = tip_mesh
    tip.position.y = -0.32
    var tip_mat := StandardMaterial3D.new()
    tip_mat.albedo_color = Color(0.18, 0.2, 0.24)
    tip.material_override = tip_mat
    top.add_child(tip)

    var marker := Label3D.new()
    marker.text = label_text
    marker.position.y = 1.0
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.font_size = 48
    marker.modulate = color
    top.add_child(marker)
    return top

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 16)
    panel.custom_minimum_size = Vector2(310, 100)
    hud.add_child(panel)
    var box := VBoxContainer.new()
    panel.add_child(box)
    status_label = Label.new()
    status_label.text = "BEYBLADE MOBILE 3D"
    status_label.add_theme_font_size_override("font_size", 22)
    box.add_child(status_label)
    hp_label = Label.new()
    hp_label.add_theme_font_size_override("font_size", 18)
    box.add_child(hp_label)

    var buttons := HBoxContainer.new()
    buttons.anchor_left = 0.0
    buttons.anchor_top = 1.0
    buttons.anchor_right = 1.0
    buttons.anchor_bottom = 1.0
    buttons.offset_left = 18
    buttons.offset_top = -82
    buttons.offset_right = -18
    buttons.offset_bottom = -18
    hud.add_child(buttons)

    launch_button = Button.new()
    launch_button.text = "LAUNCH"
    launch_button.custom_minimum_size = Vector2(150, 58)
    launch_button.pressed.connect(_launch)
    buttons.add_child(launch_button)

    boost_button = Button.new()
    boost_button.text = "BOOST"
    boost_button.custom_minimum_size = Vector2(150, 58)
    boost_button.pressed.connect(_boost)
    buttons.add_child(boost_button)

    reset_button = Button.new()
    reset_button.text = "REMATCH"
    reset_button.custom_minimum_size = Vector2(150, 58)
    reset_button.pressed.connect(_reset)
    buttons.add_child(reset_button)

func _launch() -> void:
    if ended:
        _reset()
    status_label.text = "BATTLE STARTED!"
    boost_timer = maxf(boost_timer, 1.0)

func _boost() -> void:
    if not ended:
        boost_timer = 2.2
        status_label.text = "SPECIAL BOOST!"

func _reset() -> void:
    player_hp = 100.0
    cpu_hp = 100.0
    elapsed = 0.0
    ended = false
    boost_timer = 1.0
    player_top.position = Vector3(-2.2, 0.5, 0)
    cpu_top.position = Vector3(2.2, 0.5, 0)
    status_label.text = "BATTLE STARTED!"
    _update_hud()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        drag_active = event.pressed
        last_touch = event.position
    elif event is InputEventScreenDrag and drag_active and not ended:
        var delta: Vector2 = event.position - last_touch
        last_touch = event.position
        player_dir = Vector3(delta.x, 0, delta.y).normalized()
        if player_dir.length() < 0.1:
            player_dir = Vector3(1, 0, 0)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        drag_active = event.pressed
        last_touch = event.position
    elif event is InputEventMouseMotion and drag_active and not ended:
        var delta: Vector2 = event.position - last_touch
        last_touch = event.position
        player_dir = Vector3(delta.x, 0, delta.y).normalized()

func _process(delta: float) -> void:
    if ended:
        return
    elapsed += delta
    boost_timer = maxf(0.0, boost_timer - delta)
    player_top.rotate_y(delta * (20.0 if boost_timer > 0 else 13.0))
    cpu_top.rotate_y(-delta * 15.0)

    var to_cpu := cpu_top.position - player_top.position
    to_cpu.y = 0
    if to_cpu.length() > 0.01:
        cpu_top.position += to_cpu.normalized() * delta * 0.65
    player_top.position += player_dir * delta * (2.1 if boost_timer > 0 else 1.1)

    player_top.position.x = clampf(player_top.position.x, -4.2, 4.2)
    player_top.position.z = clampf(player_top.position.z, -4.2, 4.2)
    cpu_top.position.x = clampf(cpu_top.position.x, -4.2, 4.2)
    cpu_top.position.z = clampf(cpu_top.position.z, -4.2, 4.2)

    var distance := Vector2(player_top.position.x, player_top.position.z).distance_to(Vector2(cpu_top.position.x, cpu_top.position.z))
    if distance < 1.35:
        var damage := delta * (12.0 if boost_timer > 0 else 7.0)
        cpu_hp -= damage
        player_hp -= delta * 4.0
        var push := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
        player_top.position += push * delta * 1.5
        cpu_top.position -= push * delta * 1.2

    if player_hp <= 0 or cpu_hp <= 0:
        ended = true
        status_label.text = "YOU WIN!" if cpu_hp <= 0 else "CPU WINS!"
    _update_hud()

func _update_hud() -> void:
    if is_instance_valid(hp_label):
        hp_label.text = "VORTEX: %d%%    BLAZE: %d%%" % [maxi(0, int(player_hp)), maxi(0, int(cpu_hp))]
