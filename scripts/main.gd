extends Node3D

var camera: Camera3D
var world: WorldEnvironment
var stage := "logo"
var selected_route := ""
var selected_train := ""
var coach_count := 5
var passengers_boarded := false
var doors_closed := false
var signal_green := false
var speed := 0.0
var message := ""
var message_timer := 0.0
var train_body: Node3D

func _ready():
    create_environment()
    show_stage()

func create_environment():
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.7, 0.8, 1.0)
    env.ambient_light_energy = 0.7
    world = WorldEnvironment.new()
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.2
    add_child(sun)

    camera = Camera3D.new()
    camera.position = Vector3(0, 5, 12)
    camera.current = true
    add_child(camera)
    camera.look_at(Vector3(0, 1, 0), Vector3.UP)

func clear_world():
    for child in get_children():
        if child != camera and child != world:
            child.queue_free()

func show_stage():
    clear_world()
    camera.position = Vector3(0, 5, 12)
    camera.look_at(Vector3(0, 1, 0), Vector3.UP)

    make_ground()
    make_rails()

    match stage:
        "logo":
            add_title("TRAIN SIMULATOR BD", Vector3(0, 4, 0), 1.1)
            add_title("বাংলাদেশ রেলওয়ের 3D ট্রেন সিমুলেটর", Vector3(0, 2.7, 0), 0.35)
            make_train(Vector3(0, 0, -1))
            add_button("গেম খেলুন", Vector3(0, 0.5, 3), "start", Color(0.1, 0.65, 0.35))
            add_title("ট্যাপ করে শুরু করুন", Vector3(0, 0.2, 5), 0.25)

        "route":
            add_title("রুট নির্বাচন করুন", Vector3(0, 4, 0), 0.8)
            add_title("একটি ডেমো রুট বেছে নিন", Vector3(0, 3, 0), 0.3)
            add_button("ডেমো রুট ১", Vector3(-3, 0.5, 1), "route1", Color(0.1, 0.5, 0.8))
            add_button("ডেমো রুট ২", Vector3(0, 0.5, 1), "route2", Color(0.1, 0.5, 0.8))
            add_button("ডেমো রুট ৩", Vector3(3, 0.5, 1), "route3", Color(0.1, 0.5, 0.8))

        "train":
            add_title("এই রুটের ট্রেন নির্বাচন", Vector3(0, 4, 0), 0.7)
            add_title("নির্বাচিত রুট: " + selected_route, Vector3(0, 3, 0), 0.3)
            make_train(Vector3(-3, 0, 0))
            make_train(Vector3(0, 0, 0))
            make_train(Vector3(3, 0, 0))
            add_button("ট্রেন ১", Vector3(-3, 0.5, 3), "train1", Color(0.1, 0.5, 0.8))
            add_button("ট্রেন ২", Vector3(0, 0.5, 3), "train2", Color(0.1, 0.5, 0.8))
            add_button("ট্রেন ৩", Vector3(3, 0.5, 3), "train3", Color(0.1, 0.5, 0.8))

        "coaches":
            add_title("ট্রেন সাজান", Vector3(0, 4, 0), 0.8)
            add_title("কোচ সংখ্যা: " + str(coach_count), Vector3(0, 3, 0), 0.35)
            make_train(Vector3(0, 0, -1))
            add_button("কোচ যোগ +", Vector3(-3, 0.5, 3), "add_coach", Color(0.1, 0.6, 0.3))
            add_button("কোচ বাদ −", Vector3(0, 0.5, 3), "remove_coach", Color(0.7, 0.3, 0.2))
            add_button("কোচ ঠিক আছে — চালিয়ে যান", Vector3(3, 0.5, 3), "continue", Color(0.1, 0.5, 0.8))

        "passengers":
            add_title("স্টেশন: যাত্রী ওঠানো হচ্ছে", Vector3(0, 4, 0), 0.7)
            make_station()
            make_train(Vector3(0, 0, -2))
            add_title("যাত্রীরা প্ল্যাটফর্মে অপেক্ষা করছেন", Vector3(0, 2.5, 3), 0.3)
            add_button("যাত্রী ওঠান", Vector3(-2, 0.5, 4), "board", Color(0.1, 0.6, 0.3))
            add_button("দরজা বন্ধ করুন", Vector3(2, 0.5, 4), "close_doors", Color(0.7, 0.4, 0.1))

        "signal":
            add_title("সিগন্যাল পরীক্ষা", Vector3(0, 4, 0), 0.8)
            add_signal()
            if signal_green:
                add_title("সবুজ সিগন্যাল — যাত্রা অনুমোদিত", Vector3(0, 2.5, 0), 0.35)
                add_button("কেবিনে প্রবেশ করুন", Vector3(0, 0.5, 3), "enter_cab", Color(0.1, 0.6, 0.3))
            else:
                add_title("লাল সিগন্যাল — অপেক্ষা করুন", Vector3(0, 2.5, 0), 0.35)
                add_button("সিগন্যাল সবুজ হলে", Vector3(0, 0.5, 3), "green_signal", Color(0.1, 0.5, 0.8))

        "cab":
            add_title("চালকের কেবিন", Vector3(0, 4, 0), 0.8)
            make_cab()
            add_title("ট্রেন প্রস্তুত — গতি " + str(int(speed)) + " km/h", Vector3(0, 2.7, 0), 0.35)
            add_button("যাত্রা শুরু", Vector3(0, 0.5, 3), "drive", Color(0.1, 0.6, 0.3))

        "drive":
            add_title("TRAIN SIMULATOR BD — যাত্রা চলছে", Vector3(0, 4, 0), 0.6)
            make_train(Vector3(0, 0, -2))
            add_title("গতি: " + str(int(speed)) + " km/h", Vector3(0, 2.7, 0), 0.45)
            add_title("রুট: " + selected_route + "   |   ট্রেন: " + selected_train, Vector3(0, 2.1, 0), 0.25)
            add_button("গতি বাড়ান", Vector3(-3, 0.5, 3), "throttle", Color(0.1, 0.6, 0.3))
            add_button("ব্রেক", Vector3(0, 0.5, 3), "brake", Color(0.8, 0.3, 0.2))
            add_button("হর্ন", Vector3(3, 0.5, 3), "horn", Color(0.1, 0.5, 0.8))
            add_button("ডেমো গন্তব্যে পৌঁছান", Vector3(0, 0.5, 5), "finish", Color(0.6, 0.5, 0.1))

        "complete":
            add_title("অভিনন্দন!", Vector3(0, 4, 0), 1.0)
            add_title("ডেমো যাত্রা সম্পন্ন হয়েছে", Vector3(0, 2.7, 0), 0.45)
            add_title("আপনার গতি: " + str(int(speed)) + " km/h", Vector3(0, 2, 0), 0.3)
            add_button("আবার খেলুন", Vector3(0, 0.5, 3), "restart", Color(0.1, 0.6, 0.3))

    if message != "":
        add_title(message, Vector3(0, 5.5, 0), 0.3)

func make_ground():
    var mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(40, 40)
    mesh.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.28, 0.17)
    mesh.material_override = mat
    mesh.position.y = -0.15
    add_child(mesh)

func make_rails():
    for x in [-0.7, 0.7]:
        add_box(Vector3(x, 0, -2), Vector3(0.12, 0.12, 25), Color(0.22, 0.22, 0.24), "")
    for z in range(-12, 13, 2):
        add_box(Vector3(0, -0.04, z), Vector3(2.1, 0.12, 0.25), Color(0.35, 0.22, 0.12), "")

func make_train(pos: Vector3):
    var body := add_box(pos + Vector3(0, 0.8, 0), Vector3(2.4, 1.5, 4.5), Color(0.75, 0.12, 0.08), "")
    add_box(pos + Vector3(0, 1.65, 0.2), Vector3(2.2, 0.3, 1.2), Color(0.15, 0.2, 0.25), "")
    for x in [-0.85, 0.85]:
        for z in [-1.4, 1.4]:
            add_box(pos + Vector3(x, 0.35, z), Vector3(0.35, 0.35, 0.35), Color(0.05, 0.05, 0.05), "")
    return body

func make_station():
    add_box(Vector3(0, 0.15, 4), Vector3(10, 0.3, 2), Color(0.55, 0.55, 0.55), "")
    add_box(Vector3(0, 2.3, 5), Vector3(9, 0.25, 0.3), Color(0.2, 0.3, 0.45), "")
    add_title("বাংলাদেশ রেলওয়ে — স্টেশন", Vector3(0, 2.8, 5), 0.3)

func add_signal():
    add_box(Vector3(3, 1.5, -1), Vector3(0.15, 3, 0.15), Color(0.2, 0.2, 0.2), "")
    add_box(Vector3(3, 3, -1), Vector3(0.7, 0.8, 0.5), Color(0.12, 0.12, 0.12), "")
    var lamp_color := Color.GREEN if signal_green else Color.RED
    add_box(Vector3(3, 3, -0.7), Vector3(0.3, 0.3, 0.15), lamp_color, "")

func make_cab():
    add_box(Vector3(0, 1, -1), Vector3(8, 0.2, 0.2), Color(0.12, 0.16, 0.2), "")
    add_box(Vector3(-2, 1.3, 0), Vector3(1, 0.6, 0.6), Color(0.08, 0.1, 0.12), "")
    add_box(Vector3(2, 1.3, 0), Vector3(1, 0.6, 0.6), Color(0.08, 0.1, 0.12), "")
    add_title("সামনে রেলপথ", Vector3(0, 2, -2), 0.3)

func add_box(pos: Vector3, size: Vector3, color: Color, action: String) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    if action != "":
        body.set_meta("action", action)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.15
    mesh.material_override = mat
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    return body

func add_title(value: String, pos: Vector3, size: float):
    var label := Label3D.new()
    label.text = value
    label.position = pos
    label.font_size = int(32 * size)
    label.pixel_size = 0.01
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = Color(1, 1, 1)
    add_child(label)

func add_button(value: String, pos: Vector3, action: String, color: Color):
    add_box(pos, Vector3(2.7, 0.8, 0.8), color, action)
    add_title(value, pos + Vector3(0, 0.65, 0), 0.28)

func _unhandled_input(event):
    var screen_pos := Vector2.ZERO
    var pressed := false

    if event is InputEventScreenTouch and event.pressed:
        screen_pos = event.position
        pressed = true
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        screen_pos = event.position
        pressed = true

    if pressed:
        var origin := camera.project_ray_origin(screen_pos)
        var direction := camera.project_ray_normal(screen_pos)
        var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 100)
        var hit := get_world_3d().direct_space_state.intersect_ray(query)
        if not hit.is_empty():
            var target = hit.collider
            if target.has_meta("action"):
                handle_action(str(target.get_meta("action")))

func handle_action(action: String):
    match action:
        "start":
            stage = "route"
        "route1", "route2", "route3":
            selected_route = "ডেমো রুট " + action.substr(5, 1)
            stage = "train"
        "train1", "train2", "train3":
            selected_train = "ডেমো ট্রেন " + action.substr(5, 1)
            stage = "coaches"
        "add_coach":
            coach_count = mini(coach_count + 1, 12)
        "remove_coach":
            coach_count = maxi(coach_count - 1, 1)
        "continue":
            passengers_boarded = false
            doors_closed = false
            stage = "passengers"
        "board":
            passengers_boarded = true
            message = "যাত্রীরা উঠেছেন — এবার দরজা বন্ধ করুন"
        "close_doors":
            if passengers_boarded:
                doors_closed = true
                message = "দরজা বন্ধ — সিগন্যাল পরীক্ষা করুন"
                stage = "signal"
            else:
                message = "আগে যাত্রী ওঠান"
        "green_signal":
            if doors_closed:
                signal_green = true
            else:
                message = "আগে যাত্রী ওঠানো ও দরজা বন্ধ করুন"
        "enter_cab":
            if signal_green:
                stage = "cab"
        "drive":
            stage = "drive"
            speed = 0
        "throttle":
            speed = minf(speed + 10, 100)
        "brake":
            speed = maxf(speed - 20, 0)
        "horn":
            message = "হর্ন বাজানো হলো!"
        "finish":
            if speed <= 10:
                stage = "complete"
            else:
                message = "গন্তব্যে থামার আগে ব্রেক করুন"
        "restart":
            stage = "route"
            speed = 0
            coach_count = 5
            signal_green = false
            passengers_boarded = false
            doors_closed = false
            message = ""
    show_stage()
