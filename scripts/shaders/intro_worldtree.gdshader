// Original double-sided broadleaf shader with coherent wind and soft backlight.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 leaf_color;
varying float vein;
void vertex(){
    leaf_color=COLOR.rgb;
    float weight=clamp(VERTEX.y/25.0,0.0,1.0);
    VERTEX.x+=sin(TIME*0.8+VERTEX.y*0.31+VERTEX.z*0.45)*0.16*weight;
    VERTEX.z+=sin(TIME*1.5+VERTEX.x*0.8)*0.08*weight;
    vein=0.5+0.5*sin(VERTEX.x*21.0+VERTEX.z*17.0);
}
void fragment(){
    ALBEDO=leaf_color*mix(0.85,1.08,vein);
    ROUGHNESS=0.72;
    SPECULAR=0.36;
    BACKLIGHT=ALBEDO*0.32;
    RIM=0.12;
    RIM_TINT=0.85;
}
