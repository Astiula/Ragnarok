// Original frost/ice surface. Rough crystalline patches over denser blue ice.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec2 world_xz;
void vertex(){world_xz=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){
    vec2 p=world_xz;
    float coarse=n(p*0.72);
    float snow=smoothstep(0.36,0.72,coarse+n(p*3.1)*0.21);
    float grit=n(p*42.0);
    ALBEDO=mix(vec3(0.17,0.37,0.49),vec3(0.77,0.86,0.90),snow)*mix(0.91,1.06,grit);
    ROUGHNESS=mix(0.22,0.87,snow);
    SPECULAR=mix(0.73,0.33,snow);
    float dx=n((p+vec2(0.012,0.0))*16.0)-n((p-vec2(0.012,0.0))*16.0);
    float dz=n((p+vec2(0.0,0.012))*16.0)-n((p-vec2(0.0,0.012))*16.0);
    NORMAL=normalize((VIEW_MATRIX*vec4(-dx*0.23,1.0,-dz*0.23,0.0)).xyz);
}
