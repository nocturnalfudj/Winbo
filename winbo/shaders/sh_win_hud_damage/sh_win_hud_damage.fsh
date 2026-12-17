varying vec2 v_pos;
varying float v_alpha;

// Center in design coordinates, shape index and animation fraction.
uniform vec4 u_shape;

vec3 stripe(vec2 p, float scale, vec3 a, vec3 b, vec3 c) {
    float t = mod(dot(p, vec2(0.707107)) / scale, 146.0);
    return mix(mix(a, b, smoothstep(39.0, 41.0, t)), c, smoothstep(79.0, 81.0, t));
}

// Distance from the twelve facets of the coin, with vertices at the axes.
float orb(vec2 p) {
    vec2 q = abs(p);
    return max(0.707107 * (q.x + q.y),
        max(q.x, q.y) * 0.965926 + min(q.x, q.y) * 0.258819) - 23.1822;
}

void main() {
    vec2 p = v_pos - u_shape.xy;
    float mode = u_shape.z;
    float amount = u_shape.w;
    vec3 col;
    float opacity;
    if (mode < 0.5) {
        // Blurred 666 x 323 ellipse. Grain stays still when gameplay pauses.
        vec2 q = p / vec2(333.0, 161.5);
        float d = (length(q) - 1.0) * mix(161.5, 333.0, abs(q.x) / max(length(q), 0.001));
        float grain = fract(52.982 * fract(dot(floor(v_pos), vec2(0.06711, 0.005838))));
        col = mix(vec3(203.0, 34.0, 43.0), vec3(130.0, 0.0, 0.0), grain * 0.42) / 255.0;
        opacity = amount * (1.0 - smoothstep(-150.0, 150.0, d));
    } else if (mode < 1.5) {
        // Sidebar: only the two outer corners are round.
        vec2 q = vec2(p.x, max(abs(p.y) - 67.0, 0.0));
        float d = length(q) - 53.0;
        float shade = 0.15 * (1.0 - smoothstep(45.0, 87.0, length(q - vec2(6.0, 0.0))));
        vec3 gold = stripe(p + vec2(0.0, 120.0), 0.46, vec3(255.0,222.0,121.0),
            vec3(255.0,207.0,59.0), vec3(255.0,182.0,40.0)) / 255.0;
        float mask = 1.0 - smoothstep(5.5, 6.5, d);
        col = mix(gold, vec3(1.0), smoothstep(-0.5, 0.5, d)) * mask;
        opacity = mix(shade, 1.0, mask);
    } else {
        float d = orb(p);
        if (mode < 2.5) {
            // The empty slot uses the dark stripe tile at half the sidebar scale.
            vec3 tile = stripe(p + vec2(24.0), 0.23, vec3(35.0,30.0,67.0),
                vec3(18.0,15.0,38.0), vec3(27.0,23.0,53.0)) / 255.0;
            vec3 rim = vec3(103.0,97.0,139.0) / 255.0;
            col = mix(mix(tile, rim, smoothstep(-0.5, 0.5, d)), vec3(1.0), amount);
            opacity = 1.0 - smoothstep(5.5, 6.5, d);
        } else {
            // White orb ejection and soft bloom.
            col = mix(vec3(1.0), vec3(0.91), smoothstep(-0.5, 0.5, d));
            opacity = amount * (1.0 - smoothstep(5.5, 6.5, d) * mix(0.56, 1.0, smoothstep(5.5, 29.0, d)));
        }
    }
    gl_FragColor = vec4(col, opacity * v_alpha);
}
