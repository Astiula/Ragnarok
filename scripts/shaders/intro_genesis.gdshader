shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform bool hot = false;
uniform float phase = 0.0;
uniform float density : hint_range(0.0, 1.0) = 0.65;
uniform float seed = 0.0;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash21(i), hash21(i+vec2(1.0,0.0)), f.x),
               mix(hash21(i+vec2(0.0,1.0)), hash21(i+vec2(1.0,1.0)), f.x), f.y);
}
float cloud(vec2 p) {
    return 0.57*noise2(p) + 0.28*noise2(p*2.03+vec2(2.3,1.7))
           + 0.15*noise2(p*4.11+vec2(7.1,3.8));
}
void fragment() {
    vec2 p = (UV-vec2(0.5))*2.0;
    float r = length(p*vec2(0.84,1.0));
    float angle = (hot ? -1.0 : 1.0)*(3.1*r + phase*4.4);
    float c = cos(angle);
    float s = sin(angle);
    vec2 q = mat2(vec2(c,s),vec2(-s,c))*p;
    q = q*3.8 + vec2(seed, -phase*(hot ? 1.8 : 0.55));
    float warp = cloud(q*0.71+vec2(9.0,2.0));
    float n = cloud(q+vec2(warp*2.1,warp*1.6));
    float filament = smoothstep(0.27,0.76,n);
    float spiral = 0.55+0.45*sin(atan(p.y,p.x+0.0001)*2.0-5.0*r+phase*(hot ? -4.0 : 4.0)+warp*3.0);
    float edge = 1.0-smoothstep(0.48,1.0,r);
    float body = clamp(filament*(0.66+0.50*spiral),0.0,1.0);
    vec3 cold = mix(vec3(0.10,0.25,0.43),vec3(0.79,0.93,1.0),smoothstep(0.25,0.92,n));
    vec3 fire = mix(vec3(0.49,0.055,0.015),vec3(1.0,0.30,0.025),smoothstep(0.27,0.66,n));
    fire = mix(fire,vec3(1.0,0.91,0.51),smoothstep(0.65,0.92,n));
    ALBEDO = hot ? fire : cold;
    ALPHA = clamp(edge*body*density,0.0,0.88);
}
