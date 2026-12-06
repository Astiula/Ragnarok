// Original three-dimensional density field for Godot Forward+ FogVolume.
shader_type fog;
uniform bool frost = true;
uniform bool neutral = false;
uniform float phase = 0.0;
uniform float seed = 0.0;
uniform float density : hint_range(0.0,2.0) = 0.85;
uniform float opacity : hint_range(0.0,1.0) = 0.8;
uniform float flash = 0.0;
uniform float scroll_speed = 0.2;
// 0: vapor, 1: heated turbulent gas, 2: golden atmospheric scattering.
uniform int kind = 0;
float hash3(vec3 p) {
    p=fract(p*0.1031);
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p) {
    vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),
                   mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
               mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),
                   mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
float billow(vec3 p) {
    float n=0.0; float a=0.52;
    for(int i=0;i<5;i++){
        n+=a*noise3(p);
        p=p*2.03+vec3(7.1,3.8,5.2);
        a*=0.5;
    }
    return n;
}
void fog(){
    vec3 p=(UVW-vec3(0.5))*2.0;
    float r=length(p);
    float sign_spin=frost?1.0:-1.0;
    float theta=sign_spin*(2.5*length(p.xy)+phase*0.37+p.z*0.7);
    float c=cos(theta); float s=sin(theta);
    vec3 q=vec3(mat2(vec2(c,s),vec2(-s,c))*p.xy,p.z);
    q=q*3.1+vec3(seed,phase*scroll_speed,seed*0.43);
    vec3 warp=vec3(noise3(q+vec3(1,7,3)),noise3(q+vec3(8,2,4)),noise3(q+vec3(5,3,9)));
    if(kind==1){q.y-=phase*0.63; q.xz+=0.42*vec2(sin(q.y*1.8),cos(q.y*1.6));}
    float n=billow(q+(warp-0.5)*2.6);
    float folds=billow(q*1.72+(warp-0.5)*3.1+vec3(2.7,4.2,0.8));
    float body=smoothstep(0.34,0.76,n*0.77+folds*0.23);
    float filament=pow(clamp(1.0-abs(2.0*folds-1.0),0.0,1.0),4.0);
    float edge=1.0-smoothstep(0.56,0.99,r);
    DENSITY=max(0.0,density*opacity*body*edge*(0.62+0.38*filament));
    vec3 cold=mix(vec3(0.25,0.43,0.62),vec3(0.79,0.92,1.0),body);
    vec3 warm=mix(vec3(0.30,0.09,0.035),vec3(1.0,0.55,0.21),body);
    ALBEDO=neutral?vec3(0.81,0.88,0.93):(frost?cold:warm);
    EMISSION=(neutral?vec3(0.45,0.57,0.67):(frost?vec3(0.20,0.40,0.65):vec3(0.85,0.24,0.035)))*(0.018+0.10*body+0.08*filament+flash*0.60)*edge*body*opacity*clamp(density,0.0,1.0);
    if(kind==1){
        float heat=clamp((1.0-p.y)*0.46+0.52*folds,0.0,1.0);
        DENSITY*=0.66+0.56*heat;
        ALBEDO=mix(vec3(0.15,0.055,0.028),vec3(0.96,0.49,0.17),heat);
        EMISSION+=mix(vec3(0.55,0.035,0.005),vec3(1.0,0.63,0.12),pow(heat,2.0))*body*edge*opacity*(0.35+0.8*filament);
    }
    if(kind==2){
        ALBEDO=mix(ALBEDO,vec3(0.96,0.83,0.56),0.65);
        EMISSION+=vec3(0.55,0.36,0.12)*body*edge*opacity*0.10;
    }
}
