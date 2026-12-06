// Adapted from Loop_Box, 3D Lightning shader (2026), CC0.
// https://godotshaders.com/shader/3d-lightning-shader/
// Based on FencerDevLog, Lightning (2023), CC0:
// https://godotshaders.com/shader/lightning/
// Changes: endpoint envelope, signed gradients, bounded inverse distance,
// time uniform for deterministic review, blue-white core, no texture dependency.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 effect_color : source_color = vec3(0.22,0.56,1.0);
uniform float phase = 0.0;
uniform float seed = 0.0;
uniform float pulse : hint_range(0.0,1.0) = 1.0;
uniform int octaves : hint_range(1,6) = 5;

vec2 grad(vec2 p){
    vec2 v=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));
    return 2.0*fract(sin(v)*43758.5453123)-1.0;
}
float perlin(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p);
    vec2 u=f*f*(3.0-2.0*f);
    float a=dot(grad(i),f);
    float b=dot(grad(i+vec2(1.0,0.0)),f-vec2(1.0,0.0));
    float c=dot(grad(i+vec2(0.0,1.0)),f-vec2(0.0,1.0));
    float d=dot(grad(i+vec2(1.0)),f-vec2(1.0));
    return mix(mix(a,b,u.x),mix(c,d,u.x),u.y);
}
float fractal(vec2 p){
    float value=0.0;
    float amplitude=0.5;
    for(int k=0;k<6;k++){
        if(k>=octaves){break;}
        value+=amplitude*perlin(p);
        p*=2.0;
        amplitude*=0.5;
    }
    return value;
}
void fragment(){
    float y=UV.y;
    float envelope=sin(y*PI);
    float step_time=floor(phase*15.0)/15.0;
    float shift=1.25*fractal(vec2(y*7.0+seed,step_time*3.0))*envelope;
    float dist=abs(2.0*UV.x-1.0-shift);
    float core=1.0-smoothstep(0.012,0.045,dist);
    float halo=clamp(0.045/max(dist,0.012),0.0,0.85);
    float edge=(1.0-smoothstep(0.60,1.0,abs(2.0*UV.x-1.0)));
    float end_fade=smoothstep(0.0,0.025,y)*smoothstep(0.0,0.025,1.0-y);
    vec3 rgb=mix(effect_color,vec3(0.90,0.98,1.0),core);
    ALBEDO=rgb;
    EMISSION=rgb*core*0.4;
    ALPHA=clamp((core+halo)*pulse*edge*end_fade,0.0,1.0);
}
