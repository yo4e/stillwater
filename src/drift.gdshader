shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
#include "breeze.gdshaderinc"
varying float glow;

void vertex(){
    // Sparse airborne seeds in a wrapping cell. Fade before wrapping so none pop.
    float t=weather.z;
    vec3 p=MODEL_MATRIX[3].xyz;
    float phase=p.x*7.+p.z;
    float strength;
    vec3 eye=CAMERA_POSITION_WORLD;
    p.xz+=mod(flow*t*.209,vec2(14.))+vec2(.165*sin(t+phase),.135*cos(t*.94+phase));
    p=eye+mod(p-eye+7.,14.)-7.;
    strength=passing_wind(p.xz,17.);
    p.y+=sin(t*.8+phase)*.18+strength*.23;
    vec3 ray=p-eye;
    float dist=length(ray);
    vec3 dir=ray/max(.001,dist);
    float backlit=smoothstep(.42,.976,dot(dir,sun));
    float range=smoothstep(.5,2.,dist)*(1.-smoothstep(4.5,6.7,dist));
    float lit=textureLod(sunprint,.5+(p.xz-p.y*sun.xz/sun.y)/64.,1.).r;
    glow=backlit*range*lit*smoothstep(.1,.6,p.y)*(.65+.28*sin(phase+t*3.4));
    float radius=(.008+dist*.0028)*(.89+.21*cos(phase));
    POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.)+vec4(VERTEX.xy*radius,0.,0.));
}

void fragment(){
    vec2 d=UV*2.-1.;
    ALBEDO=vec3(1.,.888,.663);
    ALPHA=glow*exp(-4.3*dot(d,d));
}
