extends RefCounted
## LAN discovery is optional. A host only replies while waiting for a guest.
## A player explicitly starts a short search. No usernames or files are sent.
const PORT := 24681
const WINDOW_MS := 2800
const MAX_ROOMS := 16
var socket: PacketPeerUDP
var rooms: Array[Dictionary] = []
var searching := false
var started := 0
var last_sent := -1000
var target := ""
var search_address := "255.255.255.255"
var code := ""
var requested := ""
var prefix := ""
var times: Array


func _init(protocol: int, options: Array):
	prefix = "AURUM/%d/" % protocol
	times = options


func stop():
	if socket:
		socket.close()
	socket = null
	searching = false


func _bind(port: int) -> bool:
	stop()
	socket = PacketPeerUDP.new()
	if socket.bind(port, "0.0.0.0") != OK:
		stop()
		return false
	last_sent = -1000
	return true


static func valid_code(value: String) -> bool:
	if value.length() != 6:
		return false
	for ch in value:
		if ch not in "0123456789":
			return false
	return true


func listen() -> bool:
	code = "%06d" % (Crypto.new().generate_random_bytes(4).decode_u32(0) % 1000000)
	return _bind(PORT)


static func local_ipv4(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return false
	return (
		ip.begins_with("10.")
		or ip.begins_with("192.168.")
		or ip.begins_with("169.254.")
		or ip.begins_with("127.")
		or (ip.begins_with("172.") and int(ip.get_slice(".", 1)) in range(16, 32))
	)


func answer(seconds: int):
	if not socket or searching:
		return
	var now := Time.get_ticks_msec()
	for i in mini(12, socket.get_available_packet_count()):
		var packet := socket.get_packet()
		if now - last_sent < 250 or packet != (prefix + "FIND").to_ascii_buffer():
			continue
		var ip := socket.get_packet_ip()
		if not local_ipv4(ip):
			continue
		var port := socket.get_packet_port()
		socket.set_dest_address(ip, port)
		socket.put_packet((prefix + "OPEN/%d/%s" % [seconds, code]).to_ascii_buffer())
		last_sent = now


func find(address := "", matching := "") -> bool:
	rooms.clear()
	requested = matching
	if not requested.is_empty() and not valid_code(requested):
		return false
	if not _bind(0):
		return false
	socket.set_broadcast_enabled(true)
	target = address if not address.is_empty() else search_address
	started = Time.get_ticks_msec()
	searching = true
	return true


func update() -> bool:
	if not searching or not socket:
		return false
	var now := Time.get_ticks_msec()
	var changed := false
	if now - started >= WINDOW_MS:
		stop()
		return true
	if now - last_sent >= 920:
		last_sent = now
		socket.set_dest_address(target, PORT)
		socket.put_packet((prefix + "FIND").to_ascii_buffer())
	for i in mini(12, socket.get_available_packet_count()):
		var packet := socket.get_packet()
		if packet.size() > 32 or socket.get_packet_port() != PORT:
			continue
		var ip := socket.get_packet_ip()
		if not local_ipv4(ip):
			continue
		var response := packet.get_string_from_ascii()
		if not response.begins_with(prefix + "OPEN/"):
			continue
		var control := response.get_slice("/", 3)
		var id := response.get_slice("/", 4)
		if not valid_code(id) or (requested != "" and requested != id):
			continue
		if not control.is_valid_int() or int(control) not in times:
			continue
		if rooms.any(func(room): return room.ip == ip):
			continue
		rooms.append({"ip": ip, "seconds": int(control), "code": id})
		changed = true
		if rooms.size() >= MAX_ROOMS:
			stop()
			break
	return changed
