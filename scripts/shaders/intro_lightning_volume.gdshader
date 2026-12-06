// Native Forward+ fog channel: finite support around the exact 19 lightning segments.
// Local coordinates are shared with the thin geometric core; no broad fake halo.
shader_type fog;
uniform float pulse : hint_range(0.0,1.0) = 0.0;
uniform float phase = 0.0;
uniform vec4 segment_starts[19];
uniform vec4 segment_ends[19];
void fog(){
    vec3 p=(UVW-vec3(0.5))*SIZE;
    float core=0.0;
    float halo=0.0;
    if(pulse>0.001){
        for(int i=0;i<19;i++){
            vec4 a=segment_starts[i];
            vec4 b=segment_ends[i];
            vec3 ab=b.xyz-a.xyz;
            float t=clamp(dot(p-a.xyz,ab)/max(dot(ab,ab),0.000001),0.0,1.0);
            vec3 delta=p-mix(a.xyz,b.xyz,t);
            float radius=max(a.w,0.001);
            float d2=dot(delta,delta)/(radius*radius);
            if(d2<6.25){
                float cutoff=1.0-smoothstep(3.0,6.25,d2);
                halo=max(halo,b.w*exp(-d2*1.7)*cutoff);
                core=max(core,b.w*exp(-d2*12.0)*cutoff);
            }
        }
    }
    float flicker=0.94+0.06*sin(phase*43.0+p.y*17.0);
    DENSITY=pulse*(halo*0.20+core*0.12);
    ALBEDO=vec3(0.50,0.70,0.92);
    EMISSION=pulse*flicker*(vec3(0.20,0.48,1.0)*halo*1.6+vec3(0.84,0.94,1.0)*core*3.0);
}
