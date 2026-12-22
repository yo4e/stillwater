shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D cutout : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D shore : filter_linear_mipmap,repeat_disable;
uniform int kind;
varying vec3 wp;
varying vec3 tint;
varying float fog;
varying float edge;
const vec3 sun=vec3(.5026,.43837,-.74517);
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 v=wp-CAMERA_POSITION_WORLD;
    float dist=length(v);
    float wind=.053*sin(wp.z*1.67+wp.x*.5+TIME*1.86)+.038*sin(wp.x*1.14+TIME*1.33);
    float swing=(1.-UV.y)*wind;
    VERTEX.x+=swing*(kind>=6?.3:.064)*max(.19,VERTEX.y);
    VERTEX.z+=swing*(kind>=6?.13:.029)*max(.19,VERTEX.y);
    float shade=textureLod(shore,wp.xz/80.+.5,1.).b;
    float randcol=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(43.746,96.37)))*562.73);
    edge=.29;
    vec3 base;
    if(kind==4){
        vec3 radial=normalize(vec3(wp.x-MODEL_MATRIX[3].x,1.,wp.z-MODEL_MATRIX[3].z));
        float diffuse=dot(radial,sun);
        float sunlit=smoothstep(-.48,.86,diffuse);
        base=mix(vec3(.225,.316,.395),vec3(.97,.977,.739),sunlit);
        base*=.57+.55*COLOR.g+.28*randcol;
        base*=.73+.37*(1.-UV.y);
        edge=mix(.37,.276,smoothstep(5.,32.,dist));
    }else if(kind==5){
        base=mix(vec3(.49,.632,.584),vec3(1.32,1.29,.91),COLOR.b*(.59+COLOR.g*.41));
        base*=.83+randcol*.433;
        edge=.38;
    }else{
        base=mix(vec3(.294,.43,.401),vec3(1.18,1.15,.86),shade);
        base*=mix(vec3(.819,1.,.793),vec3(1.,.92,.657),randcol);
        base*=.37+.79*(1.-UV.y);
        if(kind==7)base*=1.48;
        edge=.335;
    }
    float glow=pow(max(dot(normalize(v),sun),0.),14.);
    tint=base*COLOR.r*(1.+glow*vec3(.65,.53,.12));
    fog=1.-exp(-dist*.0055);
}
void fragment(){
    vec4 c=texture(cutout,UV,-.89);
    if(c.a<edge)discard;
    if(CAMERA_POSITION_WORLD.y<0. && wp.y<0.)discard;
    ALBEDO=mix(c.rgb*tint,vec3(.59,.744,.84),fog);
}
