// Original continuous river surface. Analytic multi-directional waves and PBR reflection.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float phase = 0.0;
varying vec2 river_pos;
void vertex(){
    river_pos=VERTEX.xz;
}
void fragment(){
    vec2 p=river_pos;
    float t=phase;
    vec2 a=normalize(vec2(0.42,1.0));
    vec2 b=normalize(vec2(-0.88,0.55));
    vec2 c=normalize(vec2(0.76,0.65));
    float u=dot(p,a)*3.4-t*2.7;
    float v=dot(p,b)*7.5-t*4.3;
    float w=dot(p,c)*15.0-t*6.1;
    vec2 slope=a*(0.075*cos(u))+b*(0.045*cos(v))+c*(0.022*cos(w));
    NORMAL=normalize((VIEW_MATRIX*vec4(-slope.x,1.0,-slope.y,0.0)).xyz);
    float riffle=0.5+0.5*sin(u+sin(v)*0.45);
    float bank=pow(abs(UV.x*2.0-1.0),5.0);
    ALBEDO=mix(vec3(0.027,0.092,0.105),vec3(0.092,0.18,0.17),bank*0.62+riffle*0.18);
    ROUGHNESS=0.16+0.18*bank+0.065*riffle;
    METALLIC=0.0;
    SPECULAR=0.78;
}
