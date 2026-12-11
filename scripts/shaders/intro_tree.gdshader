// Original intro foliage/bark shader; preserves imported PBR textures and cutout atlas.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 base_tint : source_color = vec4(1.0);
uniform bool foliage = false;
uniform bool has_normal = false;
uniform bool has_rough = false;
uniform int rough_channel = 0;
uniform float base_roughness = 0.84;
uniform float cutoff = 0.5;
uniform float normal_strength = 1.0;
uniform float wind_strength = 0.045;
uniform float tree_height = 3.6;
varying vec3 local_pos;
varying float variation;
void vertex(){
    local_pos=VERTEX;
    vec3 anchor=MODEL_MATRIX[3].xyz;
    variation=fract(sin(dot(anchor.xz,vec2(12.9898,78.233)))*43758.5453);
    if(foliage){
        float h=clamp(VERTEX.y/max(tree_height,0.1),0.0,1.0);
        float sway=sin(TIME*1.15+anchor.x*0.19+anchor.z*0.31+VERTEX.y*1.1);
        float ripple=sin(TIME*3.2+VERTEX.x*3.7+VERTEX.z*4.2);
        VERTEX.x+=(sway+ripple*0.21)*wind_strength*h;
        VERTEX.z+=cos(TIME*0.92+anchor.z*0.27+VERTEX.y)*wind_strength*0.4*h;
    }
}
void fragment(){
    vec4 tex=texture(base_map,UV)*base_tint;
    if(foliage && tex.a<cutoff){discard;}
    float detail=0.5+0.5*sin(local_pos.y*14.0+sin(local_pos.x*24.0+local_pos.z*17.0));
    vec3 tint=foliage?mix(vec3(0.85,0.93,0.83),vec3(1.04,1.02,0.89),variation):mix(vec3(0.92),vec3(1.03,0.98,0.90),variation);
    ALBEDO=tex.rgb*tint*mix(0.94,1.04,detail);
    if(has_normal){NORMAL_MAP=texture(normal_tex,UV).rgb; NORMAL_MAP_DEPTH=normal_strength;}
    float r=1.0;
    if(has_rough){
        vec4 rm=texture(rough_tex,UV);
        r=rough_channel==1?rm.g:(rough_channel==2?rm.b:(rough_channel==3?rm.a:(rough_channel==4?dot(rm.rgb,vec3(0.3333)):rm.r)));
    }
    ROUGHNESS=clamp(base_roughness*r,0.49,1.0);
    METALLIC=0.0;
    SPECULAR=foliage?0.40:0.26;
    if(foliage){ROUGHNESS=clamp(ROUGHNESS*(0.87+0.13*detail),0.48,1.0);}
    RIM=foliage?0.07:0.0;
    RIM_TINT=0.55;
    BACKLIGHT=foliage?ALBEDO*0.18:vec3(0.0);
}
