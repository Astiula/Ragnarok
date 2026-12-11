// Adapted noise from 3D fire shader by mujtaba-io (MIT).
// https://godotshaders.com/shader/3d-fire-shader/
// License: docs/licenses/intro-shaders-MIT.txt
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform bool frost = true;
uniform float phase = 0.0;
uniform float seed = 0.0;
uniform float opacity : hint_range(0.0,1.0) = 0.75;
uniform int octaves : hint_range(1,6) = 4;
uniform float scroll_speed = 0.2;
uniform float density : hint_range(0.0,1.0) = 0.85;
uniform bool neutral = false;
float fire_hash(vec2 p) {
    p = fract(p*0.3183099+vec2(0.1))*17.0;
    return fract(p.x*p.y*(p.x+p.y));
}
float fire_noise(vec2 p) {
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(fire_hash(i),fire_hash(i+vec2(1.0,0.0)),f.x),
               mix(fire_hash(i+vec2(0.0,1.0)),fire_hash(i+vec2(1.0)),f.x),f.y);
}
float fire_fbm(vec2 p) {
    float sum=0.0;
    float amp=1.0;
    float freq=1.5;
    for(int k=0;k<6;k++){
        if(k>=octaves){break;}
        sum+=fire_noise(p*freq)*amp;
        freq*=3.0;
        amp*=0.5;
    }
    return sum*0.5;
}

float vapor(vec2 p) {
    return clamp(fire_fbm(p)*1.25,0.0,1.0);
}
void fragment() {
    vec2 p=(UV-vec2(0.5))*2.0;
    float r=length(p*vec2(0.84,1.06));
    float direction=frost?1.0:-1.0;
    float a=direction*(1.9*r+phase*0.42);
    float c=cos(a);
    float s=sin(a);
    vec2 q=mat2(vec2(c,s),vec2(-s,c))*p;
    q=q*2.35+vec2(seed+phase*scroll_speed*direction,-phase*scroll_speed*0.44);
    vec2 warp=vec2(vapor(q*0.70+vec2(3.1,8.7)),vapor(q*0.73+vec2(11.9,2.4)));
    vec2 w=q+2.7*(warp-0.5);
    float n=vapor(w);
    float fine=vapor(w*1.6+vec2(7.1,3.8));
    float body=smoothstep(0.22,0.68,0.76*n+0.24*fine);
    float envelope=1.0-smoothstep(0.50,0.98,r+0.15*(fine-0.5));
    float edges=smoothstep(0.0,0.12,UV.x)*smoothstep(0.0,0.12,1.0-UV.x)
              *smoothstep(0.0,0.12,UV.y)*smoothstep(0.0,0.12,1.0-UV.y);
    float alpha=(1.0-exp(-2.9*body*envelope*density))*opacity*edges;
    float lit=clamp(0.28+0.82*body+0.6*(n-vapor(w+vec2(-0.12,0.18))),0.0,1.0);
    vec3 cold=mix(vec3(0.10,0.18,0.26),vec3(0.72,0.85,0.93),lit);
    vec3 warm=mix(vec3(0.25,0.09,0.055),vec3(0.96,0.66,0.39),lit);
    vec3 steam=mix(vec3(0.23,0.29,0.34),vec3(0.86,0.90,0.92),lit);
    ALBEDO=neutral?steam:(frost?cold:warm);
    ALPHA=clamp(alpha,0.0,0.92);
}
