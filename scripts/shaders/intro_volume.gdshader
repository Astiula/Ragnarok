// Original shared 64^3 noise field: three filtered texture samples per froxel.
// Keep density irregular and color mostly neutral; scene lighting gives the main hue.
shader_type fog;
uniform sampler3D noise_field : filter_linear, repeat_enable;
uniform bool frost = true;
uniform bool neutral = false;
uniform float phase = 0.0;
uniform float seed = 0.0;
uniform float density : hint_range(0.0,2.0) = 0.85;
uniform float opacity : hint_range(0.0,1.0) = 0.8;
uniform float flash = 0.0;
uniform float scroll_speed = 0.2;
uniform int kind = 0;
uniform bool cosmic_edge = false;
void fog(){
    vec3 p=(UVW-vec3(0.5))*2.0;
    float radial=length(p);
    float spin=frost?1.0:-1.0;
    float theta=spin*(1.9*length(p.xy)+phase*0.23+p.z*0.52);
    float c=cos(theta),s=sin(theta);
    vec3 q=vec3(mat2(vec2(c,s),vec2(-s,c))*p.xy,p.z);
    q=q*vec3(0.42,0.48,0.41)+vec3(seed*0.071,phase*scroll_speed*0.06,seed*0.039);
    if(kind==1){q.y-=phase*0.14;q.xz+=0.08*vec2(sin(q.y*13.0),cos(q.y*11.0));}
    float warp=texture(noise_field,q*0.81+vec3(0.12,0.34,0.26)).r;
    vec3 w=q+(warp-0.5)*vec3(0.46,0.32,-0.39);
    float n=texture(noise_field,w).r;
    float fine=texture(noise_field,w*2.7+vec3(0.19,0.31,0.47)).r;
    float cloud=0.76*n+0.24*fine;
    float envelope=1.0-smoothstep(0.33,1.0,radial+(warp-0.5)*0.36);
    // Compact support: density and emission both reach zero well before the volume edge.
    if(cosmic_edge){envelope*=1.0-smoothstep(0.57,0.88,radial);}
    float body=smoothstep(0.37,0.70,cloud);
    float wisps=smoothstep(0.48,0.80,fine)*body;
    DENSITY=max(0.0,density*opacity*envelope*body*(0.62+0.46*wisps));
    vec3 cold=mix(vec3(0.29,0.37,0.46),vec3(0.78,0.85,0.91),body);
    vec3 warm=mix(vec3(0.25,0.19,0.14),vec3(0.83,0.66,0.46),body);
    ALBEDO=neutral?vec3(0.77,0.80,0.83):(frost?cold:warm);
    float mask=envelope*body*opacity*clamp(density,0.0,1.0);
    EMISSION=(frost?vec3(0.21,0.39,0.64):vec3(0.76,0.32,0.08))*(0.015+0.04*wisps+flash*0.42)*mask;
    if(kind==1){
        float heat=smoothstep(0.48,0.80,cloud+0.10*(1.0-p.y));
        ALBEDO=mix(vec3(0.23,0.13,0.09),vec3(0.90,0.63,0.29),heat);
        EMISSION+=mix(vec3(0.21,0.045,0.006),vec3(1.0,0.68,0.22),heat*heat)*mask*heat*0.65;
    }
    if(kind==2){ALBEDO=mix(ALBEDO,vec3(0.93,0.83,0.65),0.5);}
}
