extends RefCounted
static func sound(kind: String) -> AudioStream:
    var path := "res://assets/packs/default/audio/" + kind + ".ogg"
    if ResourceLoader.exists(path):
        var custom := load(path) as AudioStream
        if custom != null:
            return custom
    var rate := 22050
    var duration := 8.0 if kind == "music" else (0.32 if kind == "step" else 0.65)
    var bytes := PackedByteArray()
    bytes.resize(int(rate*duration)*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 83
    for i in range(bytes.size()/2):
        var t := float(i)/rate
        var v := 0.0
        if kind == "music":
            var env := pow(sin(PI*t/duration),2)
            v = env*(0.14*sin(TAU*73.42*t)+0.09*sin(TAU*110*t)+0.06*sin(TAU*146.84*t+0.5*sin(TAU*0.25*t))+0.035*sin(TAU*220*t))
        else:
            var decay := exp(-t*(12.0 if kind == "step" else 7.0))
            v = decay*(0.35*rng.randf_range(-1,1)+0.25*sin(TAU*(95.0 if kind == "step" else 480.0)*t))
        bytes.encode_s16(i*2,int(clampf(v,-1,1)*32767))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.data = bytes
    if kind == "music":
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_end = bytes.size()/2
    return stream
static func spatial(parent: Node3D, kind: String, pos: Vector3) -> void:
    var player := AudioStreamPlayer3D.new()
    parent.add_child(player)
    player.position = pos
    player.stream = sound(kind)
    player.finished.connect(player.queue_free)
    player.play()
