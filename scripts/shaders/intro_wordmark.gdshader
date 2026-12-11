shader_type canvas_item;
uniform float phase = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
    vec4 ink = texture(TEXTURE,UV);
    vec2 p = UV*vec2(39.0,12.0);
    float wave = sin(p.x*3.1 + sin(p.y*6.0 + phase*3.0)*1.6);
    float hot = smoothstep(0.77,0.98,wave)*smoothstep(0.3,0.92,UV.y)*smoothstep(0.2,1.2,phase);
    vec3 flame = mix(vec3(0.78,0.12,0.015),vec3(1.0,0.85,0.29),0.5+0.5*sin(p.y*9.0-phase*7.0));
    vec3 icy = ink.rgb*(0.92+0.08*sin(p.x*5.0+p.y*8.0-phase));
    COLOR = vec4(mix(icy,flame,hot),ink.a)*tint;
}
