shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "breeze.gdshaderinc"
#include "bench_shadow.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 normal_ws;
varying vec3 local;

void vertex(){
    local=VERTEX;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    normal_ws=mat3(MODEL_MATRIX)*NORMAL;
}

// UV.x follows each board. Warp growth rings around a different knot for
// each cut, expose the end grain and mute the finest bands in the distance.
vec3 timber(vec2 p, float board, float end_grain, float wear) {
    vec2 offset=vec2(board*.337,board*.724);
    float axis=fract(13.735*board)*1.52-.76;
    vec2 knot=(p-vec2(axis,.034*sin(board*11.)))*vec2(.38,1.);
    float radius=length(knot);
    vec3 g=texture(grain,p*vec2(.64,3.3)+offset).rgb-.5;
    float cut=p.y+.004*sin(p.x*8.+board*3.)+.011*g.r;
    cut+=.014*exp(-radius*26.)*sin(41.*knot.y);
    float ring=length(vec2(cut,.032+.018*sin(3.*p.x+board)));
    if(end_grain>.5) ring=length(p-vec2(.009,.043))+.0012*g.b;
    float bands=ring*1090.;
    float fibre=sin(bands+g.r*2.)*(1.-smoothstep(.35,3.,fwidth(bands)));
    vec2 streaks=vec2(.92*p.x,cut*13.);
    vec3 fine=texture(grain,streaks+offset).rgb-.5;
    float knot_edge=cos(radius*470.)*exp(-radius*58.);
    float tone=.98+.14*cos(board*2.25)+.31*g.r+.25*fine.b+.11*fibre+.26*knot_edge;
    tone*=1.-.50*exp(-radius*128.);
    vec3 honey=vec3(.708,.436,.220);
    vec3 silver=vec3(.568,.471,.387);
    float patina=smoothstep(-.32,.53,g.b+.58*fine.r+.09*sin(board*4.));
    vec3 col=mix(honey,silver,patina*.72)*tone;
    return col*(1.-.19*end_grain)+wear*vec3(.073,.058,.039);
}

void fragment(){
    vec3 n=normalize(normal_ws);
    vec3 view=normalize(CAMERA_POSITION_WORLD-wp);
    float lam=max(.0,dot(n,sun));
    float rim=pow(1.-clamp(dot(n,view),0.,1.),3.);
    float glint=clamp(dot(reflect(-view,n),sun),0.,1.);
    float canopy=texture(sunprint,.5+(wp.xz-wp.y*sun.xz/sun.y)/64.,.8).r;
    float light=(.15+.85*canopy)*bench_light(wp,.018,0.);
    float up=.5+.5*n.y;
    float ao=.72+.28*smoothstep(.0,.34,local.y);
    vec3 col;
    float spec;
    if(COLOR.r<.25){
        col=timber(UV,round(COLOR.g*12.),COLOR.b,COLOR.a);
        // Slightly polished wood on armrests and seat, dark at iron fittings.
        float post=abs(abs(local.x)-.718);
        ao*=.73+.27*smoothstep(.0,.077,post);
        float polish=COLOR.g>.7?.34:.149;
        spec=polish*pow(glint,42.)+.033*rim;
    }else{
        float flake=texture(grain,(wp.xy+wp.z*.62)*3.7).r;
        vec3 iron=mix(vec3(.074,.085,.081),vec3(.226,.213,.18),flake*.77+.18*COLOR.a);
        col=COLOR.r>.74?vec3(.624,.442,.213):iron;
        spec=.72*pow(glint,71.)+.15*rim;
        col+=up*up*vec3(.064,.082,.097);
    }
    vec3 ambient=mix(vec3(.365,.337,.312),vec3(.65,.715,.797),up);
    col*=ao*(ambient+vec3(1.09,.936,.71)*light*lam);
    col+=vec3(1.,.922,.772)*spec*(.25+.75*light);
    ALBEDO=mix(col,vec3(.582,.706,.803),1.-exp(-distance(CAMERA_POSITION_WORLD,wp)*.0046));
}
