extends Node


## The same export can run without loading the 3D studio on a personal server.
func _ready():
	var args := OS.get_cmdline_user_args()
	if "--server" not in args:
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
		return
	var service = load("res://net/hub.gd").new()
	add_child(service)
	var port: int = service.PORT
	var address := "*"
	for i in args.size():
		if args[i] not in ["--port", "--bind"]:
			continue
		if i + 1 >= args.size():
			_failure("Missing value for " + args[i])
			return
		var value := args[i + 1]
		if args[i] == "--port":
			if not value.is_valid_int() or int(value) < 1 or int(value) > 65535:
				_failure("Invalid TCP port")
				return
			port = int(value)
		else:
			if not value.is_valid_ip_address():
				_failure("Invalid bind address")
				return
			address = value
	var err: int = service.start(port, address, "user://standings.json")
	if err != OK:
		_failure("Could not listen: " + error_string(err))
		return
	Engine.max_fps = 60
	print("Aurum server listening on %s:%d" % [address, port])


func _failure(message: String):
	printerr(message)
	get_tree().quit(2)
