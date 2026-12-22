shader_type spatial;
render_mode unshaded,cull_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D shore : filter_linear_mipmap,repeat_disable;
uniform int kind;
varying vec3 wp;
varying vec3 shape;
const vec3 sun=vec3(.5026,.43837,-.74517);
const vec3 haze=vec3(.64,.78,.89);
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    shape=normalize(mat3(MODEL_MATRIX)*(COLOR.rgb*2.-1.));
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y<0. && wp.y<-.016)discard;
    vec3 v=wp-CAMERA_POSITION_WORLD;
    float dist=length(v);
    vec3 w=normalize(v);
    vec3 n=normalize(cross(dFdx(wp),dFdy(wp)));
    if(dot(n,w)>0.)n=-n;
    float glare=max(0.,dot(w,sun));
    float fog=1.-exp(-dist*.004);
    vec3 sky=haze+pow(glare,7.)*vec3(.21,.13,.045);
    vec3 col;
    vec3 map=texture(shore,wp.xz/80.+.5).rgb;
    float shadow=map.b;
    if(kind==1){
        bool nearhill=COLOR.r>.5;
        vec2 q=wp.xz+wp.y*vec2(.27,.72);
        vec3 g=texture(grain,q*.013).rgb;
        vec3 h=texture(grain,q*.061).rgb;
        float peak=COLOR.b;
        float lit=clamp(dot(n,sun)*.69+.26,0.,1.);
        float detail=.68+.36*g.g+.28*(h.r-.5);
        if(nearhill){
            col=mix(vec3(.047,.152,.155),vec3(.21,.34,.236),lit*.76+g.r*.14)*detail;
            fog=.38+g.b*.06;
        }else{
            float snow=smoothstep(.269,.349,peak+(g.b-.5)*.18+.12*(h.r-.45)+.22*(n.y-.55));
            vec3 rock=vec3(.218,.253,.326)+vec3(.42,.338,.246)*lit;
            col=mix(rock*detail,vec3(.69,.795,.951)+lit*vec3(.466,.357,.224),snow);
            fog=.311+.14*COLOR.g;
        }
    }else if(kind==3){
        vec2 bark=vec2(UV.x,wp.y*.12);
        vec3 g=texture(grain,bark).rgb;
        float knots=texture(grain,vec2(UV.x*2.,wp.y*.44)).g;
        float barkgrain=g.g*.4+.27*texture(grain,bark*vec2(4.,3.)).g+g.b*.16+.16+smoothstep(.27,.69,knots)*.23-.11;
        col=vec3(.569,.424,.299)*barkgrain;
        if(COLOR.a>.6){
            float mark=texture(grain,vec2(wp.y*.39,UV.x*.93)).g;
            col=mix(vec3(.24,.21,.174),vec3(.84,.797,.67),smoothstep(.255,.316,mark))*(.69+.28*barkgrain+.16*texture(grain,vec2(wp.y*1.19,UV.x*3.)).g);
        }
        float lam=max(0.,dot(shape,sun));
        col*=vec3(.54,.59,.65)*(.73+.37*shadow)+lam*vec3(.91,.79,.61)*(.55+.45*shadow);
        col*=.69+.31*smoothstep(-.2,.18,wp.y);
    }else{
        vec2 tex=wp.xz+wp.y*vec2(.37,.71);
        vec3 g=texture(grain,tex*.41).rgb;
        vec3 h=texture(grain,tex*1.7).rgb;
        vec3 l=texture(grain,tex*.074).rgb;
        float speck=(g.r-.5)*.46+(h.b-.5)*.43+(l.r-.5)*.44;
        float dusk=0.;
        if(kind==0){
            n=shape;
            float grass=smoothstep(.07,.5,wp.y+.31*(g.b-.5))*(1.-map.g);
            vec3 soil=vec3(.567,.447,.32)+speck*vec3(.71,.65,.49);
            vec3 moss=mix(vec3(.208,.305,.128),vec3(.46,.52,.201),l.b)+speck*vec3(.88,.99,.48);
            col=mix(soil,moss,grass);
            col=mix(vec3(.421,.39,.309)+speck*.53,col,smoothstep(-.16,.12,wp.y));
            col*=.83+smoothstep(.5,.85,h.r)*.26+.18*g.b;
        }else{
            n=normalize(n*.49+shape*.51);
            col=mix(vec3(.269,.289,.278),vec3(.64,.602,.49),g.b)+speck*.42+.093*texture(grain,wp.xy*3.9+wp.z*.73).r;
            col*=.71+.54*texture(grain,wp.xy*6.5+wp.z*4.1).b;
            col*=.79+.21*smoothstep(.04,.24,wp.y+speck*.16);
            col=mix(col,vec3(.339,.399,.175),smoothstep(.59,.82,g.r+.18*l.g)*max(n.y,0.));
            shadow=.31+.69*shadow;
        }
        float lam=max(0.,dot(n,sun));
        col*=vec3(.396,.458,.57)*(.83+.18*n.y)+vec3(1.15,1.018,.83)*shadow*(.21+1.08*lam);
        if(wp.y<.0){
            float ca=abs(texture(grain,tex*.17+TIME*vec2(.019,.009)).b-texture(grain,tex*.213-TIME*.011).r);
            col=col*vec3(.72,1.,1.05)+(1.-smoothstep(.0,.08,ca))*vec3(.078,.113,.13);
        }
    }
    ALBEDO=mix(max(col,vec3(0.)),sky,fog);
}
