// Original native FogVolume surrounding a branched 3D discharge.
// The channel itself is geometry; the volume represents scattered/emitted light.
shader_type fog;
uniform float pulse : hint_range(0.0,1.0) = 0.0;
uniform float phase = 0.0;
void fog(){
    vec3 p=(UVW-vec3(0.5))*2.0;
    float y=p.y;
    vec2 shift=vec2(sin(y*12.0+phase*18.0),sin(y*8.0-phase*13.0))*0.16;
    float radial=length(p.xz-shift);
    float envelope=1.0-smoothstep(0.65,1.0,abs(y));
    float glow=exp(-radial*radial*6.0)*envelope*(1.0-smoothstep(0.72,1.0,length(p)));
    DENSITY=pulse*glow*0.14;
    ALBEDO=vec3(0.56,0.73,0.95);
    EMISSION=vec3(0.32,0.60,1.0)*pulse*glow*0.9;
}
