shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D shore:filter_linear_mipmap,repeat_disable;
uniform sampler2D reflection:source_color,filter_linear,repeat_disable;
varying vec3 wp;
const vec3 sun=vec3(.5026,.43837,-.74517);
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec3 ray=wp-CAMERA_POSITION_WORLD;
    float dist=length(ray);
    vec3 v=normalize(ray);
    vec3 coast=texture(shore,.5+wp.xz/80.).rgb;
    float depth=max(0.,(.5-coast.r)*8.);
    vec2 p=wp.xz;
    float t=TIME*.39;
    vec3 r1=texture(grain,p*vec2(.091,.194)+vec2(.027*t,.04*t)).rgb-.5;
    vec3 r2=texture(grain,p*vec2(.28,.27)+vec2(-.038*t,.048*t)).rgb-.5;
    vec3 r3=texture(grain,p*vec2(.51,.52)+vec2(-.11*t,-.088*t)).rgb-.5;
    vec2 ripple=(r1.rb*.68+r2.rb*.47+r3.rb*.22);
    for(int i=0;i<3;i++){
        vec2 d=p-vec2(3.8*sin(float(i)*4.73+1.3),7.*cos(float(i)*2.11+1.2));
        float age=mod(TIME+float(i)*5.87,13.3);
        float f=length(d)-age*.41;
        ripple+=.143*exp(-21.*f*f)*sin(45.*f)*normalize(d+vec2(.0001))*smoothstep(0.,.55,age)*(1.-smoothstep(.7,4.4,age));
    }
    vec3 n=normalize(vec3(ripple.x*.14,1.,ripple.y*.19));
    float fres=clamp(.08+.87*pow(clamp(1.-dot(n,-v),0.,1.),3.55),0.,1.);
    vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+ripple*vec2(.036,.075)*(.66+smoothstep(1.,10.,dist)*.46);
    vec3 lake=texture(reflection,clamp(uv,vec2(.002),vec2(.998))).rgb;
    float a=1.-exp(-depth*1.03/max(.38,-v.y));
    float sheen=max(0.,dot(reflect(v,n),sun));
    float light=pow(sheen,1240.)+pow(sheen,170.)*.12;
    vec3 tint=mix(vec3(.113,.518,.484),vec3(.028,.235,.26),smoothstep(.1,2.7,depth+.2*r1.b))*(.7+.3*coast.b);
    ALPHA=clamp(a+fres+light,.12,1.);
    ALBEDO=mix(tint,lake*vec3(.878,.966,.986),min(1.,fres/ALPHA))+vec3(1.,.844,.61)*light*1.48;
}
