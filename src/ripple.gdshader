shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
#include "breeze.gdshaderinc"
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D shore:filter_linear_mipmap,repeat_disable;
uniform sampler2D reflection:source_color,filter_linear,repeat_disable;
uniform vec3 foot0=vec3(0.,0.,-10.);
uniform vec3 foot1=vec3(0.,0.,-10.);
uniform vec3 foot2=vec3(0.,0.,-10.);
varying vec3 wp;

void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Signed wave slope and crest brightness. Skip inactive slots and distant water.
vec3 wake(vec2 p,vec3 foot){
    float age=weather.z-foot.z;
    vec2 d=p-foot.xy;
    if(age<0. || age>2.65 || dot(d,d)>8.)return vec3(0.);
    float r=length(d*vec2(1.03,.97));
    float f=r-(.065+age*.93);
    float a=exp(-22.*f*f)*smoothstep(.0,.12,age)*(1.-smoothstep(.14,2.65,age));
    float wave=sin(47.*f+.7*sin(19.*f));
    return vec3((d/max(.001,r))*(a*wave),a*max(0.,wave));
}

void fragment(){
    vec3 ray=wp-CAMERA_POSITION_WORLD;
    float dist=length(ray);
    vec3 v=ray/dist;
    vec2 p=wp.xz;
    vec3 coast=texture(shore,.5+p/80.).rgb;
    float depth=max(0.,(.5-coast.r)*8.);
    float t=weather.z;
    vec3 r1=texture(grain,p*vec2(.091,.194)+vec2(.010,-.014)*t).rgb-.5;
    vec3 r2=texture(grain,p*vec2(.28,.27)+vec2(-.015,.019)*t).rgb-.5;
    vec3 r3=texture(grain,p*vec2(.51,.52)-flow*.096*t).rgb-.5;
    // Wind runs down the lake as a brush of fine, short waves. Keep a quiet
    // patch in the lee of the banks and let the wave field decay more slowly.
    float gust=passing_wind(p+3.1*r1.rb,31.)*smoothstep(.02,.83,depth);
    vec2 ripple=(r1.rb*.51+r2.rb*.36+r3.rb*.103);
    ripple+=gust*(r2.rb*.25+r3.rb*.64+flow*.074*sin(dot(flow,p)*16.+r1.r*9.-t*5.2));
    vec2 roughened=p+.046*r2.rb+.024*r3.rb;
    vec3 ring=wake(roughened,foot0)+wake(roughened,foot1)+wake(roughened,foot2);
    ring*=clamp(.91+.48*r1.r+.25*r3.b,.53,1.1);
    ripple+=ring.xy*.52;
    // An occasional pinprick on open water, away from a walker's wakes.
    float age=mod(t+6.,13.3);
    if(age<4.4){
        vec2 d=p-vec2(3.3,-2.6);
        float f=length(d)-age*.41;
        ripple+=.14*exp(-21.*f*f)*sin(45.*f)*normalize(d+vec2(.0001))*smoothstep(0.,.55,age)*(1.-smoothstep(.7,4.4,age));
    }
    float lip=1.-smoothstep(.0,.23,depth);
    float lap=sin(34.*depth+2.8*t+r1.b*4.);
    float shallows=depth+lip*.024*lap;
    vec3 n=normalize(vec3(ripple.x*.16,1.,ripple.y*.205+lip*.021*lap));
    float fres=.055+.925*pow(clamp(1.-dot(n,-v),0.,1.),3.65);
    vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+ripple*vec2(.038,.078)*(.48+smoothstep(1.,10.,dist)*.68);
    vec3 lake=texture(reflection,clamp(uv,vec2(.002),vec2(.998))).rgb;
    float a=1.-exp(-max(0.,shallows)*.94/max(.36,-v.y));
    float sheen=clamp(dot(reflect(v,n),sun),0.,1.);
    float light=pow(sheen,1420.)+pow(sheen,182.)*.125;
    vec3 tint=mix(vec3(.103,.512,.474),vec3(.025,.218,.242),smoothstep(.1,2.7,depth+.26*r1.b))*(.66+.34*coast.b);
    float sparkle=light*1.39+ring.z*.184+lip*max(0.,lap)*.038;
    float skywash=.074*gust*(.7+r3.r);
    // Include the slope in the optical depth so a wake is visible looking down.
    ALPHA=clamp(a+fres+sparkle+.12*length(ring.xy),.096,1.);
    ALBEDO=mix(tint,lake*vec3(.895,.972,.994),min(1.,fres/ALPHA))
        +vec3(1.,.888,.69)*sparkle+vec3(.57,.74,.93)*skywash;
}
