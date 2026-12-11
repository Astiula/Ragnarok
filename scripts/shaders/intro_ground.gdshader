// Original low-cost world-space material for cinematic rock and soil surfaces.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_tint : source_color = vec4(0.45,0.48,0.4,1.0);
uniform bool stone = false;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1.0,0.0)),f.x),mix(h(i+vec2(0.0,1.0)),h(i+vec2(1.0)),f.x),f.y);}
void fragment(){
    vec2 p=world_p.xz+world_p.y*vec2(0.47,0.63);
    float broad=n(p*0.62);
    float fine=n(p*8.0);
    float strata=0.5+0.5*sin(world_p.y*4.3+2.6*broad+world_p.x*0.22);
    float tone=stone?mix(0.64,1.18,broad*0.65+strata*0.35):mix(0.65,1.19,broad);
    ALBEDO=base_tint.rgb*tone*mix(0.87,1.09,fine);
    ROUGHNESS=0.84+0.13*fine;
    SPECULAR=0.24;
}
