// Orthographic height along the sun direction, baked by tools/bake_bench.gd.
uniform sampler2D bench_sun : filter_linear_mipmap,repeat_disable;
float bench_light(vec3 p, float bias, float level) {
    vec2 uv=(p.xz-p.y*sun.xz/sun.y-vec2(-3.84,13.68))/4.48;
    if(any(lessThan(uv,vec2(0.))) || any(greaterThan(uv,vec2(1.)))) return 1.;
    float top=textureLod(bench_sun,uv,level).r*2.;
    return 1.-.94*smoothstep(bias,bias+.036,top-p.y);
}
