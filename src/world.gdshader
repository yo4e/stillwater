shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "breeze.gdshaderinc"
#include "bench_shadow.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D detail : filter_linear_mipmap,repeat_enable;
uniform sampler2D shore : filter_linear_mipmap,repeat_disable;
uniform int kind;
varying vec3 wp;
varying vec3 shape;
varying float shafts;

void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    shafts=sun_air(CAMERA_POSITION_WORLD,wp);
    shape=normalize(mat3(MODEL_MATRIX)*(COLOR.rgb*2.-1.));
}

// Project the same stone field onto all three faces. Vertical faces used to
// stretch a single smudge of the terrain texture across an entire boulder.
float stone(vec3 p,vec3 n){
    vec3 weight=n*n;
    weight*=weight;
    weight/=dot(weight,vec3(1.));
    vec3 sample3=vec3(texture(detail,p.zy).g,texture(detail,p.xz).g,texture(detail,p.xy).g);
    return dot(weight,sample3)-.5;
}

void fragment(){
    if(CAMERA_POSITION_WORLD.y<0. && wp.y<-.016)discard;
    vec3 v=wp-CAMERA_POSITION_WORLD;
    float dist=length(v);
    vec3 w=normalize(v);
    vec3 n=normalize(cross(dFdx(wp),dFdy(wp)));
    if(dot(n,w)>0.)n=-n;
    float glare=pow(max(0.,dot(w,sun)),6.);
    float fog=1.-exp(-dist*.0046)+low_haze(dist,wp.y,glare);
    vec3 sky=vec3(.582,.706,.803)+glare*vec3(.385,.195,.041);
    vec3 col;
    float t=weather.z;
    if(kind==1){
        bool nearhill=COLOR.r>.5;
        vec2 q=wp.xz+wp.y*vec2(.27,.72);
        vec3 g=texture(grain,q*.013).rgb;
        vec3 h=texture(grain,q*.061).rgb;
        float peak=COLOR.b;
        float lit=clamp(dot(n,sun)*.82+.19,0.,1.);
        float relief=stone(wp*.0045,n);
        float contrast=.79+.33*g.g+.32*(h.r-.5)+1.12*relief;
        if(nearhill){
            col=mix(vec3(.047,.124,.144),vec3(.23,.337,.212),lit*.76+g.r*.14)*contrast;
            fog=.246+.17*(1.-smoothstep(.015,.18,peak))+.06*g.b;
        }else{
            float snow=smoothstep(.262,.333,peak+(g.b-.5)*.18+.12*(h.r-.45)+.21*(n.y-.55)+.16*relief);
            vec3 rock=vec3(.172,.201,.285)+vec3(.50,.397,.277)*lit;
            vec3 ice=vec3(.665,.776,.904)+lit*vec3(.501,.394,.25);
            col=mix(rock*contrast,ice*(.988+.17*relief),snow);
            fog=.282+.35*(1.-smoothstep(.036,.321,peak))+.063*COLOR.g;
        }
        sky+=vec3(.075,.068,.059);
    }else{
        vec2 uv=wp.xz/80.+.5;
        vec3 map=texture(shore,uv).rgb;
        float shadow=map.b;
        // Project each surface back along the sun vector, including the lake bed.
        vec2 projected=wp.xz-wp.y*sun.xz/sun.y;
        float gust=passing_wind(projected,17.);
        vec2 drift=vec2(sin(t*1.8+.54*wp.x),sin(t*1.29+.63*wp.z));
        vec2 offset=flow*gust*.19+drift*(.014+.065*gust);
        float in_map=1.-smoothstep(28.,31.9,max(abs(projected.x),abs(projected.y)));
        float canopy=texture(sunprint,.5+(projected+offset)/64.,.51).r;
        // Preserve the small-scale contact shade baked under boulders and trunks.
        float direct=mix(shadow,canopy,in_map);
        shadow=mix(shadow,direct*(.49+.51*shadow),.72);
        if(kind==3){
            // Vertical fissures on firs, fine horizontal lenticels on birches.
            vec2 bark=vec2(UV.x,wp.y*.29);
            vec3 g=texture(grain,bark).rgb;
            float cracks=texture(detail,bark*vec2(2.,.65)).g-.5;
            float ridges=texture(grain,bark*vec2(3.,.78)).g-.5;
            col=vec3(.461,.337,.244)*(.62+.70*g.g+.86*ridges+1.12*cracks);
            if(COLOR.a>.6){
                vec2 stripes=vec2(wp.y,UV.x+g.r*.064);
                float mark=texture(grain,stripes*vec2(.96,2.3)).g;
                float lines=texture(grain,stripes*vec2(2.31,3.)).g;
                float dark=mark+.31*lines+.26*cracks;
                col=mix(vec3(.184,.153,.13),vec3(.924,.871,.763),smoothstep(.348,.48,dark));
                col*=.76+.36*lines+.40*cracks+.15*ridges;
            }
            float lam=max(0.,dot(normalize(shape),sun));
            col*=vec3(.48,.554,.65)*(.70+.43*shadow)+lam*vec3(1.05,.89,.63)*(.48+.52*shadow);
            col*=.59+.41*smoothstep(0.,.5,wp.y-(map.r-.5)*8.);
        }else{
            vec2 tex=wp.xz+wp.y*vec2(.37,.71);
            vec3 g=texture(grain,tex*.41).rgb;
            vec3 h=texture(grain,tex*1.7).rgb;
            vec3 l=texture(grain,tex*.074).rgb;
            float speck=(g.r-.5)*.39+(h.b-.5)*.32+(l.r-.5)*.35;
            float spec=0.;

            if(kind==0){
                n=normalize(shape);
                float grass=smoothstep(.07,.5,wp.y+.31*(g.b-.5))*(1.-map.g);
                float grit=texture(detail,tex*.487+.008*g.rb).r-.5;
                float fine=texture(detail,tex.yx*1.31).r-.5;
                vec3 soil=vec3(.549,.422,.303)+speck*vec3(.55,.50,.43);
                vec3 moss=mix(vec3(.172,.239,.098),vec3(.459,.512,.239),l.b)+speck*vec3(.68,.73,.32);
                col=mix(soil,moss,grass);
                col=mix(vec3(.435,.408,.352)+speck*.45,col,smoothstep(-.16,.12,wp.y));
                col*=1.+mix(1.18,.55,grass)*grit+.52*fine;
                float penumbra=4.*shadow*(1.-shadow);
                shadow=clamp(shadow+.30*penumbra*(h.g-.5),0.,1.);
                float tide=.021*sin(t*2.8+1.3*wp.x+.71*wp.z);
                float edge=smoothstep(tide-.013,tide+.079,wp.y+.062*speck);
                col*=mix(vec3(.54,.68,.76),vec3(1.),edge);
                col=mix(col,vec3(.391,.397,.365)+.41*speck+.40*grit,smoothstep(.0,.036,-wp.y));
            }else{
                n=normalize(n*.35+shape*.65);
                float fracture=stone(wp*.34,n);
                float fleck=texture(detail,tex*1.62).g-.5;
                col=mix(vec3(.233,.255,.263),vec3(.61,.573,.492),g.b)+speck*.32;
                col*=1.+1.59*fracture+.54*fleck;
                float lichen=smoothstep(.541,.785,g.r+.18*l.g+.42*fracture)*max(n.y,0.);
                col=mix(col,vec3(.262,.342,.139)*(.96+.90*fleck+.65*fracture),lichen);
                float wet=1.-smoothstep(.008,.143,wp.y+.072*speck+.048*fracture);
                col*=1.-.37*wet;
                float glint=max(0.,dot(reflect(w,n),sun)+.11*fracture);
                spec=wet*(.083*pow(1.-clamp(dot(n,-w),0.,1.),3.)+.42*pow(min(1.,glint),42.));
                shadow=.18+.82*shadow;
            }
            shadow*=bench_light(wp,.0,1.12);
            float lam=max(0.,dot(n,sun));
            col*=vec3(.425,.492,.599)*(.83+.18*n.y)+vec3(1.18,1.02,.81)*shadow*(.21+1.08*lam);
            col+=vec3(1.,.94,.82)*spec*shadow;
            if(wp.y<.0){
                // Two independently refracted patterns focus sunlight on shallow stones.
                vec2 flow_uv=tex*.391+g.rb*.044;
                float a=texture(detail,flow_uv+vec2(.039,.013)*t).b;
                float b=texture(detail,-flow_uv.yx*.83+vec2(.016,-.027)*t).b;
                float ca=(a+b+3.*a*b)*(.16+.063*gust)*shadow*smoothstep(-2.0,-.05,wp.y);
                col=col*vec3(.72,1.,1.05)+vec3(.76,1.,.982)*ca;
            }
        }
    }
    col=mix(max(col,vec3(0.)),sky,fog);
    ALBEDO=mix(col,vec3(1.,.864,.643),shafts*.203);
}
