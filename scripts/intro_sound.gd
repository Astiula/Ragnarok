extends RefCounted
## Original, lightweight procedural draft cues, not a finished soundtrack.
static var cache: Dictionary = {}
static func cue(kind: String) -> AudioStreamWAV:
    if cache.has(kind):
        return cache[kind] as AudioStreamWAV
    var rate := 16000
    var duration := 1.8 if kind in ["wind","rumble","fire"] else 0.9
    var count := int(duration*rate)
    var pcm := PackedByteArray()
    pcm.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 61206 + kind.length()*17
    var low := 0.0
    var amp := 0.0
    for i in range(count):
        var t := float(i)/rate
        var n := rng.randf_range(-1,1)
        low = lerpf(low,n,0.035)
        var env := minf(t*12,1.0)*clampf((duration-t)*2.2,0,1)
        match kind:
            "wind": amp = low*1.2 + n*0.045
            "fire": amp = low*0.6 + n*0.1 + (0.25*n if rng.randf()<0.012 else 0.0)
            "rumble": amp = low*0.5 + sin(TAU*49*t)*0.26
            "impact": amp = (sin(TAU*62*t)*0.55+low)*exp(-t*5.0)
            "chain": amp = (sin(TAU*830*t)+sin(TAU*1273*t)*0.55)*0.25*exp(-t*7.0)
            "horn": amp = (sin(TAU*110*t)+0.3*sin(TAU*220*t))*0.28
        pcm.encode_s16(i*2,int(clampf(amp*env,-1,1)*20000))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = rate
    wav.stereo = false
    wav.data = pcm
    cache[kind] = wav
    return wav
