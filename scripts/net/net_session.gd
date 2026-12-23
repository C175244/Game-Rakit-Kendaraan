class_name NetSession
extends Node

## Small authoritative TCP transport. Messages are newline-delimited JSON.
## The server owns peer ids; clients only send input. See NETWORK.md.

signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal server_ready(port: int)
signal connected_to_server
signal message_received(peer_id: int, message: Dictionary)

const PROTOCOL_VERSION := 1
const MAX_LINE := 4096
const MAX_CLIENTS := 8

var is_server := false
var is_client := false
var port := 0
var authority := NetAuthority.new()
var _server: TCPServer
var _client: StreamPeerTCP
var _clients: Dictionary = {}
var _buffers: Dictionary = {}
var _next_peer_id := 1


static func encode_message(message: Dictionary) -> PackedByteArray:
    return (JSON.stringify(message) + "\n").to_utf8_buffer()


static func decode_line(line: String) -> Dictionary:
    var parsed: Variant = JSON.parse_string(line)
    if not (parsed is Dictionary):
        return {}
    var message: Dictionary = parsed
    if int(message.get("version", 0)) != PROTOCOL_VERSION:
        return {}
    return message


func host(listen_port: int = 47831) -> bool:
    close()
    _server = TCPServer.new()
    var err := _server.listen(listen_port, "0.0.0.0")
    if err != OK:
        return false
    is_server = true
    port = _server.get_local_port() if _server.get_local_port() > 0 else listen_port
    authority = NetAuthority.new()
    server_ready.emit(port)
    return true


func join(address: String, connect_port: int) -> bool:
    close()
    _client = StreamPeerTCP.new()
    var err := _client.connect_to_host(address, connect_port)
    if err != OK:
        return false
    is_client = true
    port = connect_port
    return true


func close() -> void:
    if _client != null:
        _client.disconnect_from_host()
    if _server != null:
        _server.stop()
    for peer in _clients.values():
        var stream: StreamPeerTCP = peer
        stream.disconnect_from_host()
    _clients.clear()
    _buffers.clear()
    is_server = false
    is_client = false


func _process(_dt: float) -> void:
    if is_server:
        _poll_server()
    if is_client:
        _poll_client()


func _poll_server() -> void:
    while _server != null and _server.is_connection_available():
        var stream := _server.take_connection()
        if stream == null or _clients.size() >= MAX_CLIENTS:
            continue
        var id := _next_peer_id
        _next_peer_id += 1
        _clients[id] = stream
        _buffers[id] = ""
        send_to_peer(id, {"version": PROTOCOL_VERSION, "type": "welcome", "peer_id": id})
        peer_joined.emit(id)
    for id in _clients.keys():
        var stream: StreamPeerTCP = _clients[id]
        stream.poll()
        if stream.get_status() != StreamPeerTCP.STATUS_CONNECTED:
            _drop_peer(int(id))
            continue
        _read_stream(stream, int(id), true)


func _poll_client() -> void:
    if _client == null:
        return
    _client.poll()
    if _client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
        if _buffers.get("client", null) == null:
            _buffers["client"] = ""
            _client.put_data(encode_message({"version": PROTOCOL_VERSION, "type": "hello"}))
            connected_to_server.emit()
        _read_stream(_client, 0, false)


func _read_stream(stream: StreamPeerTCP, peer_id: int, server_side: bool) -> void:
    var available := stream.get_available_bytes()
    if available <= 0:
        return
    var chunk = stream.get_data(available)
    if not (chunk is Array) or int(chunk[0]) != OK:
        return
    var key := str(peer_id) if server_side else "client"
    var text: String = String(_buffers.get(key, "")) + (chunk[1] as PackedByteArray).get_string_from_utf8()
    while text.contains("\n"):
        var split := text.split("\n", true, 1)
        var line := split[0]
        text = split[1] if split.size() > 1 else ""
        if line.length() > MAX_LINE:
            continue
        var message := decode_line(line)
        if message.is_empty():
            continue
        if server_side and String(message.get("type", "")) == "input":
            if authority.submit(peer_id, Dictionary(message.get("input", {}))):
                message_received.emit(peer_id, message)
        elif not server_side:
            message_received.emit(0, message)
    _buffers[key] = text


func _drop_peer(peer_id: int) -> void:
    if _clients.has(peer_id):
        var stream: StreamPeerTCP = _clients[peer_id]
        stream.disconnect_from_host()
    _clients.erase(peer_id)
    _buffers.erase(str(peer_id))
    authority.forget(peer_id)
    peer_left.emit(peer_id)


func send_to_peer(peer_id: int, message: Dictionary) -> bool:
    if not _clients.has(peer_id):
        return false
    var stream: StreamPeerTCP = _clients[peer_id]
    var payload := encode_message(message)
    return stream.put_data(payload) == OK


func send_to_server(message: Dictionary) -> bool:
    if _client == null or _client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
        return false
    return _client.put_data(encode_message(message)) == OK


func broadcast(message: Dictionary, except_peer: int = 0) -> void:
    var payload := encode_message(message)
    for id in _clients.keys():
        if int(id) == except_peer:
            continue
        var stream: StreamPeerTCP = _clients[id]
        stream.put_data(payload)


func peer_count() -> int:
    return _clients.size()
