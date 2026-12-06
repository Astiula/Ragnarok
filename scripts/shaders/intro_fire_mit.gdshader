// Adapted from 3D fire shader by mujtaba-io (2024), MIT.
// https://godotshaders.com/shader/3d-fire-shader/
// Full notice: docs/licenses/intro-shaders-MIT.txt
// Changes: bounded alpha, two palettes, fixed octave ceiling, authored time,
// curl/seed, bottom and side feathering, no external textures.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform bool frost = false;
uniform float phase = 0.0;
uniform float seed = 0.0;
uniform float opacity : hint_range(0.0,1.0) = 0.85;
uniform int octaves : hint_range(1,6) = 4;
uniform float detail_strength = 3.0;
uniform float scroll_speed = 0.85;
uniform float fire_height = 1.0;
uniform float fire_shape = 1.5;
uniform float fire_thickness = 0.55;
uniform float fire_sharpness = 1.0;
uniform float intensity = 1.25;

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
void fragment(){
    vec2 u=UV;
    vec2 p=vec2(0.5-u.x,0.84-u.y);
    p.x+=sin(p.y*6.0+phase*1.9+seed)*0.10*(0.2+u.y);
    float n=fire_fbm(detail_strength*p+vec2(seed,-scroll_speed*detail_strength*phase));
    float shape=length(p*vec2(1.0/fire_thickness+p.y*fire_shape,1.0/fire_height));
    float raw=intensity-16.0*fire_sharpness*pow(max(0.0,shape-n*max(0.0,p.y+0.25)),1.2);
    float heat=clamp(n*raw*(1.5-pow(u.y,14.0)),0.0,1.0);
    vec3 warm=vec3(1.5*heat,1.5*pow(heat,3.0),pow(heat,6.0));
    vec3 cold=vec3(pow(heat,4.0),1.1*pow(heat,1.7),1.5*heat);
    vec3 tint=frost?cold:warm;
    float rim=smoothstep(0.0,0.075,u.x)*smoothstep(0.0,0.075,1.0-u.x);
    float base_fade=1.0-smoothstep(0.80,1.0,u.y);
    float top_fade=smoothstep(0.0,0.065,u.y);
    float alpha=clamp(raw,0.0,1.0)*rim*base_fade*top_fade*opacity;
    ALBEDO=clamp(tint,vec3(0.0),vec3(1.0));
    EMISSION=tint*0.28;
    ALPHA=alpha;
}
