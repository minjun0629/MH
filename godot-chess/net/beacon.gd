extends RefCounted
## Code discovery on a private LAN. A private host only confirms an exact
## code, never sends a full lobby list or a player profile over broadcast.
const Rooms = preload("res://scripts/rooms.gd")
const PORT = 24683
const PREFIX = "AURUM3/"
var socket: PacketPeerUDP
var search_address := "255.255.255.255"
var searching := false
var deadline := 0
var last_sent := -1000
var query := ""
var request: Dictionary = {}


func stop():
	if socket:
		socket.close()
	socket = null
	searching = false


func _open(port: int) -> bool:
	stop()
	socket = PacketPeerUDP.new()
	if socket.bind(port, "0.0.0.0") != OK:
		stop()
		return false
	last_sent = -1000
	return true


func host() -> bool:
	return _open(PORT)


func find(intent: Dictionary) -> bool:
	if intent.op != "quick" and not Rooms.valid_code(intent.code):
		return false
	if not _open(0):
		return false
	socket.set_broadcast_enabled(true)
	request = intent
	searching = true
	var value = str(request.map) if request.op == "quick" else request.code
	query = PREFIX + request.kind + "/" + request.op + "/" + value
	deadline = Time.get_ticks_msec() + (randi_range(1200, 2400) if request.op == "quick" else 3500)
	return true


func answer(state: Dictionary):
	if not socket or searching or state.is_empty():
		return
	var now := Time.get_ticks_msec()
	var tag := PREFIX + String(state.kind) + "/"
	var expected: String = tag + ("join/" if state.phase == "wait" else "watch/") + state.code
	var automatic = tag + "quick/" + str(state.map) if state.quick and state.phase == "wait" else ""
	for k in mini(16, socket.get_available_packet_count()):
		var data := socket.get_packet()
		if data.size() > 40 or data.is_empty() or now - last_sent < 80:
			continue
		if data != expected.to_ascii_buffer() and (automatic == "" or data != automatic.to_ascii_buffer()):
			continue
		var ip := socket.get_packet_ip()
		if not Rooms.local_ipv4(ip):
			continue
		socket.set_dest_address(ip, socket.get_packet_port())
		socket.put_packet((tag + "ready/" + state.code).to_ascii_buffer())
		last_sent = now


func search() -> Dictionary:
	if not socket or not searching:
		return {}
	var now := Time.get_ticks_msec()
	if now - last_sent > 235:
		last_sent = now
		socket.set_dest_address(search_address, PORT)
		socket.put_packet(query.to_ascii_buffer())
	for k in mini(12, socket.get_available_packet_count()):
		var data := socket.get_packet()
		if data.size() > 40 or socket.get_packet_port() != PORT:
			continue
		var ip := socket.get_packet_ip()
		if not Rooms.local_ipv4(ip):
			continue
		var reply := data.get_string_from_ascii()
		var start := PREFIX + String(request.kind) + "/ready/"
		if not reply.begins_with(start):
			continue
		var code := reply.trim_prefix(start)
		if Rooms.valid_code(code) and (request.op == "quick" or request.code == code):
			stop()
			return {"ip": ip, "code": code}
	if now > deadline:
		stop()
	return {}
