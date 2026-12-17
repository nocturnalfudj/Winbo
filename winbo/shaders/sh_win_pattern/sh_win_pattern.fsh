varying vec2 v_pos;
varying float v_alpha;
uniform vec4 u_bounds;
uniform vec4 u_style;

void main() {
    vec2 p = v_pos - u_bounds.xy;
    vec2 halfSize = u_bounds.zw * 0.5;
    float radius = u_style.x;
    vec2 q = abs(p - halfSize) - halfSize + radius;
    float dist = length(max(q, vec2(0.0))) + min(max(q.x,q.y),0.0) - radius;
    float alpha = 1.0 - smoothstep(-0.75,0.75,dist);
    float variant = mod(u_style.y, 3.0);
    bool dark = u_style.y >= 3.0;
    vec3 a = dark ? vec3(35.,30.,67.) : vec3(255.,222.,121.);
    vec3 b = dark ? vec3(18.,15.,38.) : vec3(255.,182.,40.);
    vec3 c = dark ? vec3(27.,23.,53.) : vec3(255.,207.,59.);
    // The Figma tiles have three unequal bands. B reverses two colours.
    vec3 first = variant > 1.5 ? b : a;
    vec3 middle = variant < 0.5 ? b : c;
    vec3 last = variant < 0.5 ? c : (variant < 1.5 ? b : a);
    float u = mod((p.x+p.y-u_style.z)/0.650538,146.);
    vec3 rgb = mix(first,middle,smoothstep(39.,41.,u));
    rgb = mix(rgb,last,smoothstep(79.,81.,u));
    rgb = mix(rgb,first,smoothstep(144.,146.,u));
    gl_FragColor = vec4(rgb / 255.0, alpha*v_alpha);
}
