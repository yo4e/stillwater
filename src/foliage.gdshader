shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "breeze.gdshaderinc"
#include "bench_shadow.gdshaderinc"
uniform sampler2D cutout : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shore : filter_linear_mipmap, repeat_disable;
uniform int kind;
varying vec3 wp;
varying vec3 tint;
varying vec3 mist;
varying float fog;
varying float edge;

void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 v=wp-CAMERA_POSITION_WORLD;
    float dist=length(v);
    float gust=passing_wind(wp.xz,17.);
    float t=weather.z;
    float flutter=sin(wp.z*1.67+wp.x*.5+t*1.86)+.64*sin(wp.x*1.14+t*1.33);
    float tip=1.-UV.y;
    float scale=length(MODEL_MATRIX[1].xyz);
    float bend=tip*max(.19,VERTEX.y)*scale;
    // Project a common world direction onto each randomly rotated instance.
    vec2 right=normalize(MODEL_MATRIX[0].xz);
    vec2 axis=vec2(dot(flow,right),dot(flow,vec2(-right.y,right.x)));
    float sway=.28*flutter+gust*(1.+.43*flutter);
    float reach=bend*(kind>=6?.27:.021);
    VERTEX.xz+=axis*reach*sway/length(MODEL_MATRIX[0].xyz);
    VERTEX.y-=tip*gust*gust*(kind>=6?.047:.009);
    float shade=textureLod(shore,wp.xz/80.+.5,1.).b;
    float randcol=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(43.746,96.37)))*562.73);
    float glare=max(dot(normalize(v),sun),0.);
    float backlight=pow(glare,6.);
    edge=.29;
    vec3 base;
    if(kind==4){
        vec3 radial=normalize(vec3(wp.x-MODEL_MATRIX[3].x,.53,wp.z-MODEL_MATRIX[3].z));
        float sunlit=smoothstep(-.40,.94,dot(radial,sun));
        base=mix(vec3(.186,.279,.355),vec3(1.03,1.035,.814),sunlit);
        base*=.49+.56*COLOR.g+.33*randcol;
        base*=.68+.38*tip;
        edge=mix(.37,.276,smoothstep(5.,32.,dist));
    }else if(kind==5){
        base=mix(vec3(.36,.514,.552),vec3(1.44,1.32,.89),COLOR.b*(.41+COLOR.g*.59));
        base*=.74+randcol*.49;
        edge=.38;
    }else{
        // Keep the grass beneath the seat short and shade it with the slats.
        vec2 gap=abs(MODEL_MATRIX[3].xz-vec2(-.43,14.1));
        if(gap.x<1.01 && gap.y<.47) VERTEX.y*=.32;
        shade*=bench_light(wp,0.,1.1);
        base=mix(vec3(.262,.397,.419),vec3(1.11,1.105,.84),shade);
        base*=mix(vec3(.829,1.,.853),vec3(1.,.92,.673),randcol);
        base*=.34+.83*tip;
        if(kind==7)base*=1.43;
        edge=.335;
    }
    // Thin edges transmit more amber sunlight than the bases of branches.
    tint=base*COLOR.r*(1.+backlight*(.18+.71*tip)*vec3(.84,.60,.12));
    fog=1.-exp(-dist*.0046)+low_haze(dist,wp.y,backlight);
    mist=vec3(.582,.706,.803)+backlight*vec3(.385,.195,.041);
    float shafts=sun_air(CAMERA_POSITION_WORLD,wp);
    fog+=shafts*.19;
    mist+=vec3(.178,.082,.012)*shafts;
}
void fragment(){
    vec4 c=texture(cutout,UV,-.43);
    if(c.a<edge)discard;
    if(CAMERA_POSITION_WORLD.y<0. && wp.y<0.)discard;
    ALBEDO=mix(c.rgb*tint,mist,fog);
}
