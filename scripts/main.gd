extends Node3D

var cam: Camera3D
var world_root: Node3D
var hud: CanvasLayer
var info: Label
var controls: GridContainer
var instrument_panel: Control
var speed_gauge: ProgressBar
var throttle_gauge: ProgressBar
var brake_gauge: ProgressBar
var route_progress_gauge: ProgressBar
var gauge_speed_label: Label
var gauge_state_label: Label
var rear_view := false
var stage := "logo"
var route_name := "সিরাজগঞ্জ বাজার → ঢাকা"
var origin_station := "সিরাজগঞ্জ বাজার"
var destination_station := "ঢাকা"
var train_name := "সিরাজগঞ্জ এক্সপ্রেস ৭৭৫/৭৭৬"
var coach_count := 5
var speed := 0.0
var distance_m := 0.0
var boarded := false
var doors_closed := false
var green_signal := false
var paused_from_drive := false
var train_visual: Node3D
var cab_view := false
var moving_nodes: Array[Node3D] = []
var special_nodes: Array[Node3D] = []
var wheel_nodes: Array[MeshInstance3D] = []
var signal_red := false
var signal_passed := false
var game_message := ""
var last_hud_update := 0.0
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var night_mode := false
var fog_mode := false
var crossing_gates: Array[MeshInstance3D] = []
var throttle_notch := 0
var gear_notch := 1
var brake_level := 0.0
var emergency_brake := false
var junction_branch := 0
var junction_selected := false
var drive_signal_lamp: MeshInstance3D
var weather_mode := 0
var junction_node: Node3D
var junction_left_rail: MeshInstance3D
var junction_right_rail: MeshInstance3D
var engine_audio: AudioStreamPlayer
var engine_phase := 0.0
var horn_time := 0.0
var chime_time := 0.0
var storm_flash_timer := 0.0
var storm_flash_duration := 0.0
var storm_flash_light: OmniLight3D
var railway_services: Array = []
const SIGNAL_DISTANCE := 400.0
const SIGNAL_FAIL_DISTANCE := 500.0
const DESTINATION_DISTANCE := 1000.0
const SPEED_LIMIT := 80.0

func _process(delta: float) -> void:
    _process_audio(delta)
    if stage != "drive":
        return
    if weather_mode == 3 and is_instance_valid(storm_flash_light):
        if storm_flash_duration > 0.0:
            storm_flash_duration = maxf(0.0, storm_flash_duration - delta)
            if storm_flash_duration <= 0.0:
                storm_flash_light.light_energy = 0.0
        else:
            storm_flash_timer -= delta
            if storm_flash_timer <= 0.0:
                storm_flash_timer = 3.0 + randf() * 5.0
                storm_flash_duration = 0.12
                storm_flash_light.light_energy = 5.0
    var gear_cap := float(gear_notch) * 16.0
    var consist_mass := 1.0 + float(coach_count) * 0.12
    if train_name.find("মালবাহী") >= 0:
        consist_mass += 0.8
    var traction_force := float(throttle_notch) * 0.42 / consist_mass
    var brake_force := (2.4 if emergency_brake else brake_level * 1.4) / consist_mass
    var acceleration := traction_force - 0.05 - brake_force
    speed = clampf(speed + acceleration * delta * 3.6, 0.0, minf(_current_speed_limit(), gear_cap))
    if speed > 0.0:
        distance_m += speed * delta * 0.27778
        for wheel in wheel_nodes:
            if is_instance_valid(wheel):
                wheel.rotate_x(speed * delta * 0.12)
        for item in moving_nodes:
            if is_instance_valid(item):
                item.position.z += speed * delta * 0.06
                if item.position.z > 16.0:
                    item.position.z -= 78.0
        for item in special_nodes:
            if is_instance_valid(item) and item.visible:
                item.position.z += speed * delta * 0.06
                if item.position.z > 16.0:
                    item.visible = false
        var curve_offset := sin(distance_m / 180.0) * 0.7
        if distance_m >= 700.0 and junction_branch == 1:
            curve_offset += 1.8
        cam.position.x = curve_offset
        cam.rotation_degrees.y = (180.0 if rear_view else 0.0) + sin(distance_m / 180.0) * 3.0
    if distance_m >= 240.0:
        for gate in crossing_gates:
            if is_instance_valid(gate):
                gate.rotation_degrees.z = 0.0 if distance_m < 360.0 else (-72.0 if gate.position.x < 0.0 else 72.0)
    if distance_m >= SIGNAL_DISTANCE and not signal_passed:
        signal_red = true
    if distance_m > SIGNAL_FAIL_DISTANCE and signal_red and speed > 1.0:
        _end_run("লাল সিগন্যাল অমান্য করেছেন! যাত্রা ব্যর্থ।")
        return
    if distance_m >= 720.0 and (not junction_selected or junction_branch != 1):
        _end_run("জংশনে সঠিক লাইন নির্বাচন হয়নি। যাত্রা ব্যর্থ।")
        return
    _update_drive_signal()
    if distance_m >= DESTINATION_DISTANCE:
        if speed <= 6.0:
            speed = 0.0
            stage = "complete"
            _show_stage()
        else:
            _end_run("গন্তব্য স্টেশনে অতিরিক্ত গতিতে পৌঁছেছেন। নিরাপদে থামতে হবে।")
        return
    last_hud_update += delta
    if last_hud_update >= 0.25:
        last_hud_update = 0.0
        if is_instance_valid(info):
            var sig := "লাল" if signal_red and not signal_passed else "সবুজ"
            var warning := " • সিগন্যালের জন্য ব্রেক করুন" if distance_m >= 150.0 and not signal_passed else ""
            var destination_hint := " • গন্তব্য কাছে, গতি কমান" if distance_m >= 850.0 else ""
            var junction_hint := " • সঠিক লাইন নির্বাচিত" if junction_selected and junction_branch == 1 and distance_m >= 620.0 and distance_m < 720.0 else (" • জংশনে লাইন নির্বাচন করুন" if distance_m >= 620.0 and distance_m < 720.0 else "")
            info.text = "গতি %d/%d km/h • %d/1000 m • সিগন্যাল %s%s%s%s\nগিয়ার %d • থ্রটল %d • ব্রেক %d%%" % [int(speed), int(_current_speed_limit()), int(distance_m), sig, warning, destination_hint, junction_hint, gear_notch, throttle_notch, int(brake_level * 100.0)]
            _update_gauges()

func _update_gauges() -> void:
    if is_instance_valid(gauge_speed_label):
        gauge_speed_label.text = "গতি: %d / %d km/h" % [int(speed), int(_current_speed_limit())]
    if is_instance_valid(speed_gauge):
        speed_gauge.max_value = _current_speed_limit()
        speed_gauge.value = speed
    if is_instance_valid(throttle_gauge):
        throttle_gauge.value = float(throttle_notch)
    if is_instance_valid(brake_gauge):
        brake_gauge.value = 100.0 if emergency_brake else brake_level * 100.0
    if is_instance_valid(route_progress_gauge):
        route_progress_gauge.value = minf(distance_m, DESTINATION_DISTANCE)
    if is_instance_valid(gauge_state_label):
        gauge_state_label.text = "সিগন্যাল: %s • গিয়ার: %d" % ["লাল" if signal_red and not signal_passed else "সবুজ", gear_notch]

func _end_run(message: String) -> void:
    speed = 0.0
    game_message = message
    stage = "gameover"
    _show_stage()

func _ready() -> void:
    _load_railway_services()
    _build_environment()
    _build_audio()
    _build_hud()
    _show_stage()

func _load_railway_services() -> void:
    var file := FileAccess.open("res://data/bangladesh_railway_services.json", FileAccess.READ)
    if file == null:
        push_warning("Railway service data file could not be opened.")
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if parsed is Dictionary and parsed.has("services"):
        railway_services = parsed["services"]

func _service_record(train_number: String) -> Dictionary:
    for service in railway_services:
        if str(service.get("train_no", "")) == train_number:
            return service
    return {}

func _choose_route(train_number: String) -> void:
    var service := _service_record(train_number)
    if service.is_empty():
        info.text = "এই রুটের যাচাইকৃত তথ্য পাওয়া যায়নি"
        return
    origin_station = str(service.get("origin", ""))
    destination_station = str(service.get("destination", ""))
    route_name = origin_station + " → " + destination_station
    train_name = str(service.get("name_bn", "")) + " " + train_number
    stage = "train"

func _choose_train(train_number: String) -> void:
    var service := _service_record(train_number)
    if service.is_empty():
        info.text = "এই ট্রেনের যাচাইকৃত তথ্য পাওয়া যায়নি"
        return
    train_name = str(service.get("name_bn", "")) + " " + train_number
    stage = "coaches"

func _build_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    sky_material = ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.10, 0.28, 0.48)
    sky_material.sky_horizon_color = Color(0.72, 0.82, 0.88)
    sky_material.ground_bottom_color = Color(0.07, 0.14, 0.09)
    sky_material.ground_horizon_color = Color(0.35, 0.48, 0.34)
    sky.sky_material = sky_material
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.68, 0.78, 0.9)
    env.ambient_light_energy = 0.85
    world_environment = WorldEnvironment.new()
    world_environment.environment = env
    add_child(world_environment)
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-48, -28, 0)
    sun_light.light_energy = 1.25
    sun_light.shadow_enabled = true
    add_child(sun_light)
    _apply_environment_mode()
    cam = Camera3D.new()
    cam.current = true
    cam.fov = 75.0
    add_child(cam)
    world_root = Node3D.new()
    add_child(world_root)

func _apply_environment_mode() -> void:
    if not is_instance_valid(world_environment) or not is_instance_valid(sun_light):
        return
    if night_mode:
        sun_light.light_energy = 0.12
        world_environment.environment.ambient_light_color = Color(0.16, 0.2, 0.32)
        world_environment.environment.ambient_light_energy = 0.45
        sky_material.sky_top_color = Color(0.008, 0.015, 0.06)
        sky_material.sky_horizon_color = Color(0.04, 0.07, 0.14)
        sky_material.ground_horizon_color = Color(0.035, 0.06, 0.045)
    else:
        sun_light.light_energy = 1.25
        world_environment.environment.ambient_light_color = Color(0.68, 0.78, 0.9)
        world_environment.environment.ambient_light_energy = 0.85
        sky_material.sky_top_color = Color(0.10, 0.28, 0.48)
        sky_material.sky_horizon_color = Color(0.72, 0.82, 0.88)
        sky_material.ground_horizon_color = Color(0.35, 0.48, 0.34)
    world_environment.environment.fog_enabled = fog_mode
    world_environment.environment.fog_light_color = Color(0.68, 0.73, 0.78) if not night_mode else Color(0.12, 0.16, 0.23)
    world_environment.environment.fog_density = 0.025 if fog_mode else 0.0


func _build_audio() -> void:
    engine_audio = AudioStreamPlayer.new()
    var generator := AudioStreamGenerator.new()
    generator.mix_rate = 22050.0
    generator.buffer_length = 0.18
    engine_audio.stream = generator
    engine_audio.volume_db = -12.0
    add_child(engine_audio)

func _process_audio(delta: float) -> void:
    if not is_instance_valid(engine_audio):
        return
    var should_play := stage == "drive" or chime_time > 0.0
    if should_play and not engine_audio.playing:
        engine_audio.play()
    elif not should_play and engine_audio.playing:
        engine_audio.stop()
    if stage != "drive" and chime_time <= 0.0:
        return
    horn_time = maxf(0.0, horn_time - delta)
    var playback := engine_audio.get_stream_playback() as AudioStreamGeneratorPlayback
    if playback == null:
        return
    for i in range(playback.get_frames_available()):
        engine_phase += TAU * (38.0 + speed * 1.7) / 22050.0
        if engine_phase > TAU:
            engine_phase -= TAU
        var sample := sin(engine_phase) * 0.09
        sample += sin(engine_phase * 13.7) * minf(speed / 1800.0, 0.035)
        if horn_time > 0.0:
            sample += (sin(engine_phase * 7.2) + sin(engine_phase * 8.4)) * 0.13
        if chime_time > 0.0:
            sample += (sin(engine_phase * 15.0) + sin(engine_phase * 19.0)) * 0.07
        playback.push_frame(Vector2(sample, sample))
    chime_time = maxf(0.0, chime_time - delta)

func _current_speed_limit() -> float:
    if train_name.find("মালবাহী") >= 0:
        return 55.0
    if weather_mode == 1:
        return 62.0
    if weather_mode == 2:
        return 48.0
    if weather_mode == 3:
        return 38.0
    return 80.0


func _weather_visuals() -> void:
    if weather_mode == 0:
        return
    fog_mode = true
    _apply_environment_mode()
    if weather_mode >= 2:
        var rain := GPUParticles3D.new()
        rain.amount = 450
        rain.lifetime = 1.3
        rain.position = Vector3(0, 7, -12)
        rain.visibility_aabb = AABB(Vector3(-18, -8, -42), Vector3(36, 18, 70))
        var process := ParticleProcessMaterial.new()
        process.direction = Vector3(0.1, -1.0, 0.0)
        process.initial_velocity_min = 16.0
        process.initial_velocity_max = 22.0
        process.gravity = Vector3(0, -9.8, 0)
        process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
        process.emission_box_extents = Vector3(18, 5, 35)
        rain.process_material = process
        var streak := BoxMesh.new()
        streak.size = Vector3(0.025, 0.32, 0.025)
        rain.draw_pass_1 = streak
        cam.add_child(rain)
        rain.emitting = true
    if weather_mode == 3:
        storm_flash_light = OmniLight3D.new()
        storm_flash_light.position = Vector3(0, 10, -18)
        storm_flash_light.light_color = Color(0.75, 0.84, 1.0)
        storm_flash_light.light_energy = 0.0
        storm_flash_light.omni_range = 65.0
        world_root.add_child(storm_flash_light)

func _junction() -> void:
    junction_node = Node3D.new()
    junction_node.position = Vector3(0, 0, -155.5)
    world_root.add_child(junction_node)
    _box(junction_node, Vector3(0, -0.04, 0), Vector3(3.3, 0.12, 10), Color(0.28, 0.26, 0.22))
    _box(junction_node, Vector3(-1.3, 0.12, -2), Vector3(0.12, 0.16, 8), Color(0.65, 0.68, 0.7))
    _box(junction_node, Vector3(1.3, 0.12, -2), Vector3(0.12, 0.16, 8), Color(0.65, 0.68, 0.7))
    junction_left_rail = _box(junction_node, Vector3(-0.8, 0.14, -4.8), Vector3(0.13, 0.16, 5.5), Color(0.3, 0.85, 0.35), 0.75)
    junction_left_rail.rotation_degrees.y = -18.0
    junction_right_rail = _box(junction_node, Vector3(0.8, 0.14, -4.8), Vector3(0.13, 0.16, 5.5), Color(0.75, 0.75, 0.75), 0.75)
    junction_right_rail.rotation_degrees.y = 18.0
    _label3d("JUNCTION • SELECT ROUTE", Vector3(0, 2.7, -2), 22)
    special_nodes.append(junction_node)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)
    var viewport_size := get_viewport().get_visible_rect().size
    var top := PanelContainer.new()
    top.position = Vector2(12, 12)
    top.custom_minimum_size = Vector2(minf(650.0, viewport_size.x * 0.54), 108.0)
    root.add_child(top)
    var v := VBoxContainer.new()
    top.add_child(v)
    var heading := Label.new()
    heading.text = "TRAIN SIMULATOR BD  •  3D"
    heading.add_theme_font_size_override("font_size", 22)
    v.add_child(heading)
    info = Label.new()
    info.text = "বাংলাদেশ রেলওয়ে সিমুলেটর"
    info.add_theme_font_size_override("font_size", 19)
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    v.add_child(info)
    instrument_panel = PanelContainer.new()
    instrument_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    var instrument_width := minf(238.0, viewport_size.x * 0.28)
    instrument_panel.position = Vector2(-instrument_width - 12.0, 12)
    instrument_panel.custom_minimum_size = Vector2(instrument_width, 164)
    root.add_child(instrument_panel)
    var instruments := VBoxContainer.new()
    instrument_panel.add_child(instruments)
    gauge_speed_label = Label.new()
    gauge_speed_label.text = "গতি: ০ km/h"
    gauge_speed_label.add_theme_font_size_override("font_size", 17)
    instruments.add_child(gauge_speed_label)
    gauge_state_label = Label.new()
    gauge_state_label.text = "সিগন্যাল: সবুজ • গিয়ার: ১"
    instruments.add_child(gauge_state_label)
    speed_gauge = ProgressBar.new()
    speed_gauge.max_value = 80.0
    speed_gauge.show_percentage = false
    var gauge_width := maxf(120.0, instrument_width - 28.0)
    speed_gauge.custom_minimum_size = Vector2(gauge_width, 16)
    instruments.add_child(speed_gauge)
    var throttle_label := Label.new()
    throttle_label.text = "থ্রটল"
    instruments.add_child(throttle_label)
    throttle_gauge = ProgressBar.new()
    throttle_gauge.max_value = 5.0
    throttle_gauge.show_percentage = false
    throttle_gauge.custom_minimum_size = Vector2(gauge_width, 13)
    instruments.add_child(throttle_gauge)
    var brake_label := Label.new()
    brake_label.text = "ব্রেক"
    instruments.add_child(brake_label)
    brake_gauge = ProgressBar.new()
    brake_gauge.max_value = 100.0
    brake_gauge.show_percentage = false
    brake_gauge.custom_minimum_size = Vector2(gauge_width, 13)
    instruments.add_child(brake_gauge)
    var route_label := Label.new()
    route_label.text = "যাত্রার অগ্রগতি"
    instruments.add_child(route_label)
    route_progress_gauge = ProgressBar.new()
    route_progress_gauge.max_value = DESTINATION_DISTANCE
    route_progress_gauge.show_percentage = false
    route_progress_gauge.custom_minimum_size = Vector2(gauge_width, 13)
    instruments.add_child(route_progress_gauge)
    controls = GridContainer.new()
    controls.columns = 4
    controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    controls.offset_left = 12
    controls.offset_right = -12
    controls.offset_top = -220
    controls.offset_bottom = -12
    controls.add_theme_constant_override("h_separation", 8)
    controls.add_theme_constant_override("v_separation", 6)
    root.add_child(controls)

func _button(caption: String, action: String) -> void:
    var b := Button.new()
    b.text = caption
    b.custom_minimum_size = Vector2(0, 58)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.add_theme_font_size_override("font_size", 18)
    b.pressed.connect(_act.bind(action))
    controls.add_child(b)

func _show_stage() -> void:
    moving_nodes.clear()
    special_nodes.clear()
    wheel_nodes.clear()
    for n in world_root.get_children():
        n.queue_free()
    for b in controls.get_children():
        b.queue_free()
    if is_instance_valid(instrument_panel):
        instrument_panel.visible = stage == "cab" or stage == "drive" or stage == "paused"
    cab_view = false
    match stage:
        "logo":
            _landscape()
            _track()
            _locomotive(Vector3(0, 0, -2), true)
            cam.position = Vector3(10, 7, 13)
            cam.look_at(Vector3(0, 1.3, -1))
            info.text = "বাংলাদেশের রেলপথে স্বাগতম"
            _button("▶ গেম খেলুন", "start")
        "route":
            _landscape()
            _track()
            _station()
            for x in [-5.0, 0.0, 5.0]:
                _marker(x)
            cam.position = Vector3(12, 9, 14)
            cam.look_at(Vector3(0, 0, 0))
            info.text = "সরকারি সময়সূচি: ১০-০৩-২০২৫ • যাচাইকৃত পরিষেবা থেকে রুট নির্বাচন করুন"
            _button("সিরাজগঞ্জ বাজার–ঢাকা", "route1")
            _button("ঢাকা–পঞ্চগড়", "route2")
            _button("ঢাকা–রাজশাহী", "route3")
            _button("চট্টগ্রাম–ঢাকা", "route4")
            _button("ঢাকা–সিলেট", "route5")
            _button("ঢাকা–কক্সবাজার", "route6")
            _button("←", "home")
        "train":
            _landscape()
            _track()
            _locomotive(Vector3(-5, 0, 0), false)
            _passenger_coach(Vector3(0, 0, 0))
            _freight_wagon(Vector3(5, 0, 0))
            cam.position = Vector3(11, 7, 13)
            cam.look_at(Vector3(0, 1, 0))
            info.text = "রুট: %s — ট্রেন নির্বাচন করুন" % route_name
            if route_name == "সিরাজগঞ্জ বাজার → ঢাকা":
                _button("৭৭৫/৭৭৬ সিরাজগঞ্জ এক্সপ্রেস", "sirajganj")
            elif route_name == "ঢাকা → পঞ্চগড়":
                _button("৭০৫/৭০৬ একতা এক্সপ্রেস", "ekota")
            elif route_name == "ঢাকা → রাজশাহী":
                _button("৭৫৯/৭৬০ পদ্মা এক্সপ্রেস", "padma")
                _button("৭৬৯/৭৭০ ধূমকেতু এক্সপ্রেস", "dhumketu")
            elif route_name == "চট্টগ্রাম → ঢাকা":
                _button("৭০১ সুবর্ণ এক্সপ্রেস", "subarna")
            elif route_name == "ঢাকা → সিলেট":
                _button("৭০৯ পারাবত এক্সপ্রেস", "parabat")
            elif route_name == "ঢাকা → কক্সবাজার":
                _button("৮১৪ কক্সবাজার এক্সপ্রেস", "coxbazar")
            _button("ডেমো মালবাহী", "freight")
            _button("←", "back")
        "coaches":
            _landscape()
            _track()
            _build_coach_consist(-4.0)
            cam.position = Vector3(9, 6, 13)
            cam.look_at(Vector3(0, 1, 2))
            var consist_word := "ওয়াগন" if train_name.find("মালবাহী") >= 0 else "কোচ"
            info.text = "%s  •  %s: %d" % [train_name, consist_word, coach_count]
            _button(consist_word + " −", "remove")
            _button(consist_word + " +", "add")
            _button("এগিয়ে যান", "platform")
            _button("←", "back")
        "platform":
            _landscape()
            _track()
            _station()
            _build_coach_consist(-5.0)
            if not boarded:
                if train_name.find("মালবাহী") >= 0:
                    for i in range(5):
                        _box(world_root, Vector3(3.0 + float(i % 2) * 0.8, 0.65, -7.0 + float(i) * 2.2), Vector3(1.1, 1.3, 1.1), Color(0.52, 0.31, 0.14))
                else:
                    for i in range(7):
                        _person(Vector3(3.0 + float(i % 2) * 0.7, 0, -7.0 + float(i) * 2.0), i)
            else:
                _label3d("মালামাল লোড সম্পন্ন" if train_name.find("মালবাহী") >= 0 else "যাত্রীরা ট্রেনে উঠেছেন", Vector3(3.5, 2.1, -1), 24)
            cam.position = Vector3(10, 6, 12)
            cam.look_at(Vector3(0, 1, -1))
            if train_name.find("মালবাহী") >= 0:
                info.text = "মালামাল লোড হয়েছে — কার্গো লক করুন" if boarded else "কার্গো প্ল্যাটফর্ম — মালামাল লোড করুন"
                _button("লোডিং সম্পন্ন", "board")
                _button("কার্গো লক", "doors")
            else:
                info.text = "যাত্রী উঠেছেন — দরজা বন্ধ করুন" if boarded else "স্টেশন প্ল্যাটফর্ম — যাত্রী ওঠান"
                _button("যাত্রী ওঠান", "board")
                _button("দরজা বন্ধ", "doors")
            _button("←", "back")
        "signal":
            _landscape()
            _track()
            _locomotive(Vector3(0, 0, -5), true)
            _signal()
            cam.position = Vector3(8, 5, 10)
            cam.look_at(Vector3(0, 1, -2))
            info.text = "দরজা: %s  •  সিগন্যাল: %s" % ["বন্ধ" if doors_closed else "খোলা", "সবুজ" if green_signal else "লাল"]
            if green_signal:
                _button("কেবিনে প্রবেশ", "cab")
            else:
                _button("সিগন্যাল পরীক্ষা", "signal_green")
            _button("←", "back")
        "cab", "drive", "paused":
            _driving_scene()
            if distance_m > 0.0:
                _restore_drive_world()
            cam.position = Vector3(0, 3.1, 4.5)
            cam.rotation_degrees = Vector3(-4, 180.0 if rear_view else 0.0, 0)
            cab_view = true
            info.text = "গতি %d km/h  •  দূরত্ব %d m  •  %s" % [int(speed), int(distance_m), route_name]
            if stage == "cab":
                _button("যাত্রা শুরু", "drive")
            elif stage == "paused":
                _button("▶ চালু রাখুন", "resume")
                _button("দিন/রাত", "toggle_night")
                _button("আবহাওয়া", "weather")
                _button("কুয়াশা", "toggle_fog")
                _button("মূল মেনু", "home")
            else:
                _button("গিয়ার −", "gear_down")
                _button("গিয়ার +", "gear_up")
                _button("থ্রটল +", "throttle")
                _button("থ্রটল −", "throttle_down")
                _button("ব্রেক +", "brake")
                _button("ব্রেক ছাড়ুন", "release_brake")
                _button("জরুরি ব্রেক", "emergency")
                _button("লাইন বদল", "switch")
                _button("হর্ন", "horn")
                _button("সিগন্যাল", "signal_request")
                _button("ক্যামেরা", "camera")
                _button("Ⅱ বিরতি", "pause")
        "gameover":
            _landscape()
            _track()
            cam.position = Vector3(8, 6, 11)
            cam.look_at(Vector3(0, 1, 0))
            info.text = game_message
            _button("আবার চেষ্টা", "retry")
            _button("মূল মেনু", "home")
        "complete":
            chime_time = 1.4
            _landscape()
            _track()
            _station()
            _locomotive(Vector3(0, 0, -3), true)
            cam.position = Vector3(9, 6, 12)
            cam.look_at(Vector3(0, 1, 0))
            info.text = "অভিনন্দন! %s যাত্রা সম্পন্ন" % route_name
            _button("পরের লেভেল", "next")
            _button("আবার খেলুন", "restart")

func _landscape() -> void:
    _box(world_root, Vector3(0, -0.55, -8), Vector3(100, 1, 100), Color(0.16, 0.36, 0.19))
    for i in range(22):
        var x := float((i % 6) * 8 - 20)
        var z := float(-30 + int(i / 6) * 15)
        _tree(Vector3(x, 0, z))
    _house(Vector3(-13, 0, -9))
    _house(Vector3(15, 0, -19))
    _house(Vector3(-18, 0, 15))
    _house(Vector3(19, 0, 10))

func _track() -> void:
    _box(world_root, Vector3(0, -0.06, -8), Vector3(3.2, 0.15, 78), Color(0.27, 0.25, 0.22))
    for x in [-0.72, 0.72]:
        _box(world_root, Vector3(x, 0.09, -8), Vector3(0.14, 0.18, 78), Color(0.62, 0.66, 0.68), 0.75)
    for z in range(-46, 31, 2):
        var sleeper := _box(world_root, Vector3(0, 0, float(z)), Vector3(2.25, 0.15, 0.28), Color(0.43, 0.27, 0.15))
        if stage == "drive":
            moving_nodes.append(sleeper)

func _locomotive(pos: Vector3, detailed: bool) -> void:
    var n := Node3D.new()
    n.position = pos
    world_root.add_child(n)
    _box(n, Vector3(0, 1.35, 0), Vector3(2.9, 2.25, 5.4), Color(0.035, 0.42, 0.25), 0.35)
    _box(n, Vector3(0, 2.52, 0.35), Vector3(2.65, 0.25, 2.4), Color(0.08, 0.12, 0.15))
    _box(n, Vector3(0, 0.62, -2.78), Vector3(2.7, 0.65, 0.18), Color(0.78, 0.1, 0.08))
    _box(n, Vector3(0, 1.02, -2.9), Vector3(2.5, 0.12, 0.12), Color(1, 0.78, 0.2))
    for x in [-0.95, 0.95]:
        _box(n, Vector3(x, 1.9, -0.8), Vector3(0.07, 0.82, 1.15), Color(0.12, 0.23, 0.28))
        _box(n, Vector3(x, 1.9, 0.7), Vector3(0.07, 0.82, 1.15), Color(0.12, 0.23, 0.28))
        for z in [-1.9, 1.9]:
            _wheel(n, Vector3(x, 0.53, z))
    for x in [-0.7, 0.7]:
        _sphere(n, Vector3(x, 1.12, -2.98), 0.17, Color(1, 0.85, 0.35), true)
    if detailed:
        _box(n, Vector3(0, 2.7, -0.2), Vector3(0.2, 0.12, 0.9), Color(0.72, 0.76, 0.78))

func _passenger_coach(pos: Vector3) -> void:
    var n := Node3D.new()
    n.position = pos
    world_root.add_child(n)
    _box(n, Vector3(0, 1.3, 0), Vector3(2.65, 2.35, 4.0), Color(0.04, 0.36, 0.29), 0.2)
    _box(n, Vector3(0, 2.52, 0), Vector3(2.55, 0.12, 3.9), Color(0.78, 0.12, 0.1))
    for x in [-1.34, 1.34]:
        _box(n, Vector3(x, 1.35, 0), Vector3(0.07, 1.35, 0.58), Color(0.16, 0.2, 0.22) if doors_closed else Color(0.78, 0.58, 0.18))
        for z in [-1.1, 0, 1.1]:
            _box(n, Vector3(x, 1.72, z), Vector3(0.06, 0.64, 0.62), Color(0.48, 0.78, 0.86))
        _wheel(n, Vector3(x, 0.5, -1.15))
        _wheel(n, Vector3(x, 0.5, 1.15))

func _build_coach_consist(locomotive_z: float) -> void:
    _locomotive(Vector3(0, 0, locomotive_z), true)
    for i in range(coach_count):
        var coach_z := float(i) * 4.5 + 1.0
        if train_name.find("মালবাহী") >= 0:
            _freight_wagon(Vector3(0, 0, coach_z))
        else:
            _passenger_coach(Vector3(0, 0, coach_z))
        var gap_z: float
        if i == 0:
            gap_z = (locomotive_z + 2.7 + coach_z - 2.0) * 0.5
        else:
            var previous_rear := float(i - 1) * 4.5 + 3.0
            var next_front := coach_z - 2.0
            gap_z = (previous_rear + next_front) * 0.5
        _box(world_root, Vector3(0, 0.72, gap_z), Vector3(0.58, 0.24, 0.72), Color(0.12, 0.13, 0.14), 0.8)

func _freight_wagon(pos: Vector3) -> void:
    var n := Node3D.new()
    n.position = pos
    world_root.add_child(n)
    _box(n, Vector3(0, 0.9, 0), Vector3(2.7, 1.55, 4.1), Color(0.48, 0.28, 0.12))
    for x in [-1.2, 1.2]:
        _box(n, Vector3(x, 1.8, 0), Vector3(0.12, 1.0, 4.0), Color(0.3, 0.19, 0.1))
        _wheel(n, Vector3(x, 0.42, -1.2))
        _wheel(n, Vector3(x, 0.42, 1.2))

func _wheel(parent: Node3D, pos: Vector3) -> void:
    var m := MeshInstance3D.new()
    var c := CylinderMesh.new()
    c.top_radius = 0.4
    c.bottom_radius = 0.4
    c.height = 0.24
    m.mesh = c
    m.position = pos
    m.rotation_degrees.z = 90
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.08, 0.09, 0.1)
    mat.metallic = 0.65
    m.material_override = mat
    parent.add_child(m)
    if stage == "drive":
        wheel_nodes.append(m)

func _station() -> void:
    _box(world_root, Vector3(4.2, 0.2, -1), Vector3(4.2, 0.42, 22), Color(0.56, 0.58, 0.59))
    _box(world_root, Vector3(4.2, 3.15, -1), Vector3(4.5, 0.22, 18), Color(0.12, 0.2, 0.25))
    for x in [2.1, 6.3]:
        _box(world_root, Vector3(x, 1.7, -1), Vector3(0.18, 3, 0.18), Color(0.72, 0.74, 0.75))
    var station_sign := origin_station if stage == "platform" else destination_station
    _label3d("বাংলাদেশ রেলওয়ে  •  " + station_sign, Vector3(4.2, 3.65, -1), 34)

func _person(pos: Vector3, idx: int) -> void:
    _cylinder(world_root, pos + Vector3(0, 0.72, 0), 0.2, 1.15, Color(0.15 + float(idx) * 0.06, 0.28, 0.65))
    _sphere(world_root, pos + Vector3(0, 1.45, 0), 0.21, Color(0.72, 0.48, 0.32))

func _signal() -> void:
    _box(world_root, Vector3(3, 1.7, -1), Vector3(0.18, 3.4, 0.18), Color(0.16, 0.17, 0.18))
    _box(world_root, Vector3(3, 3.45, -1), Vector3(0.82, 1.3, 0.5), Color(0.04, 0.05, 0.06))
    _sphere(world_root, Vector3(3, 3.75, -0.7), 0.23, Color(0.12, 0.95, 0.24) if green_signal else Color(0.95, 0.08, 0.06), true)

func _driving_scene() -> void:
    _landscape()
    _curve_track()
    _parallel_track()
    _junction()
    _build_drive_signal()
    _other_train()
    _level_crossing()
    _weather_visuals()
    for i in range(12):
        _tree(Vector3(float((i % 2) * 17 - 8), 0, float(-12 - i * 6)))
    # Driver cab framing around the forward windshield view.
    _box(world_root, Vector3(0, 1.12, 5.0), Vector3(7.5, 0.35, 1.0), Color(0.07, 0.1, 0.12))
    _box(world_root, Vector3(-3.55, 2.6, 5.0), Vector3(0.3, 3.1, 1.0), Color(0.08, 0.12, 0.14))
    _box(world_root, Vector3(3.55, 2.6, 5.0), Vector3(0.3, 3.1, 1.0), Color(0.08, 0.12, 0.14))
    _box(world_root, Vector3(0, 4.1, 5.0), Vector3(7.4, 0.25, 1.0), Color(0.08, 0.12, 0.14))
    _box(world_root, Vector3(0, 1.45, 3.8), Vector3(6.8, 0.3, 0.8), Color(0.04, 0.07, 0.09))
    for x in [-2.3, -0.8, 0.8, 2.3]:
        _cylinder(world_root, Vector3(x, 1.85, 3.65), 0.22, 0.12, Color(0.1, 0.75, 0.65), true)
    var signal_text := "RED" if signal_red and not signal_passed else "GREEN"
    _label3d("SPEED  %03d km/h     SIGNAL  %s" % [int(speed), signal_text], Vector3(0, 2.35, 3.35), 28)

func _curve_track() -> void:
    for i in range(38):
        var z := -72.0 + float(i) * 2.0
        var bend := sin(float(i) * 0.075) * 2.2
        var yaw := cos(float(i) * 0.075) * 4.5
        var bed := _box(world_root, Vector3(bend, -0.06, z), Vector3(3.2, 0.15, 2.1), Color(0.27, 0.25, 0.22))
        bed.rotation_degrees.y = yaw
        for rail_side in [-0.72, 0.72]:
            var rail := _box(world_root, Vector3(bend + rail_side, 0.09, z), Vector3(0.14, 0.18, 2.1), Color(0.62, 0.66, 0.68), 0.75)
            rail.rotation_degrees.y = yaw
            moving_nodes.append(rail)
        var sleeper := _box(world_root, Vector3(bend, 0, z), Vector3(2.25, 0.15, 0.28), Color(0.43, 0.27, 0.15))
        sleeper.rotation_degrees.y = yaw
        moving_nodes.append(bed)
        moving_nodes.append(sleeper)

func _parallel_track() -> void:
    _box(world_root, Vector3(5.0, -0.06, -8), Vector3(3.2, 0.15, 78), Color(0.27, 0.25, 0.22))
    for x in [4.28, 5.72]:
        var rail := _box(world_root, Vector3(x, 0.09, -8), Vector3(0.14, 0.18, 78), Color(0.62, 0.66, 0.68), 0.75)
        moving_nodes.append(rail)
    for z in range(-46, 31, 2):
        var sleeper := _box(world_root, Vector3(5.0, 0, float(z)), Vector3(2.25, 0.15, 0.28), Color(0.43, 0.27, 0.15))
        moving_nodes.append(sleeper)

func _other_train() -> void:
    var passing_train := Node3D.new()
    passing_train.position = Vector3(5.0, 0, -58)
    world_root.add_child(passing_train)
    _box(passing_train, Vector3(0, 1.3, 0), Vector3(2.6, 2.3, 5.0), Color(0.72, 0.18, 0.08))
    _box(passing_train, Vector3(0, 2.5, 0), Vector3(2.5, 0.12, 4.8), Color(0.12, 0.14, 0.17))
    for z in [-1.5, 0.0, 1.5]:
        _box(passing_train, Vector3(-1.32, 1.7, z), Vector3(0.06, 0.65, 0.72), Color(0.48, 0.78, 0.86))
        _box(passing_train, Vector3(1.32, 1.7, z), Vector3(0.06, 0.65, 0.72), Color(0.48, 0.78, 0.86))
    for x in [-0.95, 0.95]:
        for z in [-1.8, 1.8]:
            _wheel(passing_train, Vector3(x, 0.5, z))
    moving_nodes.append(passing_train)

func _build_drive_signal() -> void:
    var signal_root := Node3D.new()
    signal_root.position = Vector3(0, 0, -97.2)
    world_root.add_child(signal_root)
    _box(signal_root, Vector3(3.0, 1.7, 0), Vector3(0.18, 3.4, 0.18), Color(0.16, 0.17, 0.18))
    _box(signal_root, Vector3(3.0, 3.45, 0), Vector3(0.82, 1.3, 0.5), Color(0.04, 0.05, 0.06))
    drive_signal_lamp = MeshInstance3D.new()
    var lamp_mesh := SphereMesh.new()
    lamp_mesh.radius = 0.23
    lamp_mesh.height = 0.46
    drive_signal_lamp.mesh = lamp_mesh
    drive_signal_lamp.position = Vector3(3.0, 3.75, 0.3)
    var lamp_material := StandardMaterial3D.new()
    lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    lamp_material.emission_enabled = true
    lamp_material.emission_energy_multiplier = 1.8
    drive_signal_lamp.material_override = lamp_material
    signal_root.add_child(drive_signal_lamp)
    special_nodes.append(signal_root)
    _update_drive_signal()

func _restore_drive_world() -> void:
    var progress_offset := distance_m * 0.216
    for item in moving_nodes:
        if is_instance_valid(item):
            item.position.z += progress_offset
            while item.position.z > 16.0:
                item.position.z -= 78.0
    for item in special_nodes:
        if is_instance_valid(item):
            item.position.z += progress_offset
            item.visible = item.position.z <= 16.0
    for gate in crossing_gates:
        if is_instance_valid(gate):
            gate.rotation_degrees.z = 0.0 if distance_m >= 240.0 and distance_m < 360.0 else (-72.0 if gate.position.x < 0.0 else 72.0)
    if is_instance_valid(junction_left_rail) and is_instance_valid(junction_right_rail):
        junction_left_rail.rotation_degrees.y = 0.0 if junction_branch == 1 else -18.0
        junction_right_rail.rotation_degrees.y = 18.0 if junction_branch == 1 else 0.0
    _update_drive_signal()

func _update_drive_signal() -> void:
    if not is_instance_valid(drive_signal_lamp):
        return
    var material := drive_signal_lamp.material_override as StandardMaterial3D
    if material == null:
        return
    var is_red := signal_red and not signal_passed
    var lamp_color := Color(1.0, 0.04, 0.02) if is_red else Color(0.08, 1.0, 0.18)
    material.albedo_color = lamp_color
    material.emission = lamp_color

func _level_crossing() -> void:
    crossing_gates.clear()
    var crossing := Node3D.new()
    crossing.position = Vector3(0, 0, -64.8)
    world_root.add_child(crossing)
    _box(crossing, Vector3(0, 0.08, 0), Vector3(16, 0.16, 4.2), Color(0.12, 0.13, 0.14))
    for x in [-2.6, 2.6]:
        _box(crossing, Vector3(x, 1.1, 0), Vector3(0.24, 2.2, 0.24), Color(0.8, 0.12, 0.08))
        var gate := _box(crossing, Vector3(x, 2.05, 0), Vector3(0.16, 0.14, 4.8), Color(0.92, 0.86, 0.72))
        gate.rotation_degrees.z = -72.0 if x < 0.0 else 72.0
        crossing_gates.append(gate)
        _sphere(crossing, Vector3(x, 2.45, -0.35), 0.2, Color(1.0, 0.04, 0.02), true)
        _sphere(crossing, Vector3(x, 2.45, 0.35), 0.2, Color(1.0, 0.04, 0.02), true)
    _box(crossing, Vector3(-6.0, 0.65, 2.6), Vector3(2.0, 1.1, 1.2), Color(0.15, 0.32, 0.78))
    _box(crossing, Vector3(6.0, 0.65, -2.6), Vector3(2.0, 1.1, 1.2), Color(0.72, 0.2, 0.08))
    _label3d("LEVEL CROSSING", Vector3(0, 3.0, -1.8), 22)
    special_nodes.append(crossing)

func _tree(pos: Vector3) -> void:
    var tree_root := Node3D.new()
    tree_root.position = pos
    world_root.add_child(tree_root)
    _cylinder(tree_root, Vector3(0, 1.4, 0), 0.25, 2.8, Color(0.3, 0.18, 0.1))
    _sphere(tree_root, Vector3(0, 3.1, 0), 1.25, Color(0.07, 0.32, 0.13))
    _sphere(tree_root, Vector3(0.65, 2.9, 0.2), 0.8, Color(0.1, 0.4, 0.16))
    if stage == "drive":
        moving_nodes.append(tree_root)

func _house(pos: Vector3) -> void:
    _box(world_root, pos + Vector3(0, 1, 0), Vector3(4, 2, 3), Color(0.68, 0.53, 0.34))
    _box(world_root, pos + Vector3(0, 2.2, 0), Vector3(4.6, 0.25, 3.5), Color(0.3, 0.16, 0.1))

func _marker(x: float) -> void:
    _cylinder(world_root, Vector3(x, 0.65, 0), 0.12, 1.3, Color(0.95, 0.75, 0.15))
    _label3d("রুট নির্বাচন", Vector3(x, 1.7, 0), 28)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, metal: float = 0.05) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = metal
    mat.roughness = 0.42
    mesh.material_override = mat
    mesh.position = pos
    parent.add_child(mesh)
    return mesh

func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color, glow: bool = false) -> void:
    var mesh := MeshInstance3D.new()
    var shape := SphereMesh.new()
    shape.radius = radius
    shape.height = radius * 2.0
    mesh.mesh = shape
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    if glow:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 1.4
    mesh.material_override = mat
    mesh.position = pos
    parent.add_child(mesh)

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, glow: bool = false) -> void:
    var mesh := MeshInstance3D.new()
    var shape := CylinderMesh.new()
    shape.top_radius = radius
    shape.bottom_radius = radius
    shape.height = height
    mesh.mesh = shape
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    if glow:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 1.4
    mesh.material_override = mat
    mesh.position = pos
    parent.add_child(mesh)

func _label3d(value: String, pos: Vector3, font_size: int) -> void:
    var label := Label3D.new()
    label.text = value
    label.position = pos
    label.font_size = font_size
    label.pixel_size = 0.012
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    world_root.add_child(label)

func _act(action: String) -> void:
    var refresh_stage := true
    match action:
        "start":
            stage = "route"
            speed = 0.0
            distance_m = 0.0
            boarded = false
            doors_closed = false
            green_signal = false
            signal_red = false
            signal_passed = false
            throttle_notch = 0
            gear_notch = 1
            brake_level = 0.0
            emergency_brake = false
            junction_branch = 0
            junction_selected = false
            coach_count = 5
        "route1":
            _choose_route("775")
        "route2":
            _choose_route("705")
        "route3":
            _choose_route("759")
        "route4":
            _choose_route("701")
        "route5":
            _choose_route("709")
        "route6":
            _choose_route("814")
        "sirajganj":
            _choose_train("775")
        "ekota":
            _choose_train("705")
        "padma":
            _choose_train("759")
        "dhumketu":
            _choose_train("769")
        "subarna":
            _choose_train("701")
        "parabat":
            _choose_train("709")
        "coxbazar":
            _choose_train("814")

        "freight":
            train_name = "ডেমো মালবাহী ট্রেন"
            stage = "coaches"
        "add": coach_count = mini(coach_count + 1, 12)
        "remove": coach_count = maxi(coach_count - 1, 1)
        "platform": stage = "platform"
        "board":
            boarded = true
            chime_time = 0.9
            info.text = "মালামাল লোড সম্পন্ন — কার্গো লক করুন" if train_name.find("মালবাহী") >= 0 else "সব যাত্রী উঠেছেন — দরজা বন্ধ করুন"
        "doors":
            if boarded:
                doors_closed = true
                stage = "signal"
            else:
                info.text = "আগে যাত্রী ওঠান"
        "signal_green":
            if doors_closed:
                green_signal = true
            else:
                info.text = "আগে দরজা বন্ধ করুন"
        "cab":
            if green_signal: stage = "cab"
        "throttle":
            if stage == "drive" and not (signal_red and not signal_passed):
                throttle_notch = mini(throttle_notch + 1, 5)
                brake_level = 0.0
                emergency_brake = false
            elif signal_red:
                info.text = "লাল সিগন্যাল! আগে থামুন।"
            refresh_stage = false
        "throttle_down":
            throttle_notch = maxi(throttle_notch - 1, 0)
            refresh_stage = false
        "brake":
            brake_level = minf(brake_level + 0.2, 1.0)
            emergency_brake = false
            throttle_notch = 0
            refresh_stage = false
        "release_brake":
            brake_level = 0.0
            emergency_brake = false
            refresh_stage = false
        "emergency":
            brake_level = 0.0
            emergency_brake = true
            throttle_notch = 0
            refresh_stage = false
        "camera":
            rear_view = not rear_view
            cam.rotation_degrees.y = (180.0 if rear_view else 0.0) + sin(distance_m / 180.0) * 3.0
            info.text = "পেছনের দৃশ্য" if rear_view else "সামনের দৃশ্য"
            refresh_stage = false
        "horn":
            horn_time = 0.8
            info.text = "হর্ন বাজানো হলো!"
            refresh_stage = false
        "gear_up":
            gear_notch = mini(gear_notch + 1, 5)
            refresh_stage = false
        "gear_down":
            gear_notch = maxi(gear_notch - 1, 1)
            throttle_notch = mini(throttle_notch, gear_notch)
            refresh_stage = false
        "switch":
            if distance_m >= 620.0 and distance_m < 720.0:
                junction_branch = 1 - junction_branch
                junction_selected = true
                info.text = "জংশন: " + ("সঠিক গন্তব্য লাইন" if junction_branch == 1 else "বিকল্প লাইন")
                if is_instance_valid(junction_left_rail) and is_instance_valid(junction_right_rail):
                    junction_left_rail.rotation_degrees.y = 0.0 if junction_branch == 1 else -18.0
                    junction_right_rail.rotation_degrees.y = 18.0 if junction_branch == 1 else 0.0
            else:
                info.text = "জংশনের কাছে এলে লাইন পরিবর্তন করুন (৬২০–৭২০ মিটার)"
            refresh_stage = false
        "signal_request":
            if stage == "drive" and signal_red and speed <= 1.0:
                signal_red = false
                signal_passed = true
                info.text = "সিগন্যাল সবুজ — নিরাপদে এগিয়ে যান"
            elif not signal_red:
                info.text = "সামনের সিগন্যাল এখনো সবুজ"
            else:
                info.text = "সিগন্যালের আগে ট্রেন সম্পূর্ণ থামান"
            refresh_stage = false
        "pause": stage = "paused"
        "resume": stage = "drive"
        "toggle_night":
            night_mode = not night_mode
            _apply_environment_mode()
            refresh_stage = false
        "toggle_fog":
            fog_mode = not fog_mode
            _apply_environment_mode()
            refresh_stage = false
        "weather":
            weather_mode = (weather_mode + 1) % 4
            fog_mode = weather_mode != 0
            _apply_environment_mode()
            info.text = ["পরিষ্কার আবহাওয়া", "কুয়াশা", "বৃষ্টি", "ঝড়"][weather_mode]
            refresh_stage = true
        "home": stage = "logo"
        "back":
            if stage == "train": stage = "route"
            elif stage == "coaches": stage = "train"
            elif stage == "platform": stage = "coaches"
            elif stage == "signal": stage = "platform"
        "retry":
            stage = "cab"
            speed = 0.0
            distance_m = 0.0
            throttle_notch = 0
            gear_notch = 1
            brake_level = 0.0
            emergency_brake = false
            junction_branch = 0
            junction_selected = false
            signal_red = false
            signal_passed = false
        "next", "restart":
            stage = "route"
            speed = 0
            distance_m = 0
            boarded = false
            doors_closed = false
            green_signal = false
            signal_red = false
            signal_passed = false
            coach_count = 5
            throttle_notch = 0
            gear_notch = 1
            brake_level = 0.0
            emergency_brake = false
            junction_branch = 0
            junction_selected = false
        "drive":
            if green_signal and doors_closed:
                stage = "drive"
                speed = 0.0
                distance_m = 0.0
                throttle_notch = 0
                gear_notch = 1
                brake_level = 0.0
                emergency_brake = false
                junction_branch = 0
                junction_selected = false
                signal_red = false
                signal_passed = false
    if refresh_stage:
        _show_stage()
