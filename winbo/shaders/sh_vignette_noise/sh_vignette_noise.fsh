varying vec2 var_texcoord;
varying vec4 v_vColour;

uniform vec4 u_settings; // vignette inner circle size, vignette outer circle size, noise strength, noise enabled
uniform vec3 u_vignette_colour; // R, G, B
uniform float u_vignette_random_seed;
uniform float u_colour_mode;

float rand(vec2 co)
{
    return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void main()
{
    vec4 base = texture2D(gm_BaseTexture, var_texcoord);

    float vignette = distance(vec2(0.5, 0.5), var_texcoord);
    vignette = u_settings.x - vignette * u_settings.y;
    vec3 vignette_colour = (u_vignette_colour / 255.0) * vignette;

    // Calculate the blend factor based on vignette; ensure it's in [0, 1] range.
    float blendFactor = 1.0 - clamp(vignette, 0.0, 1.0);
    vec3 blendedColor = mix(base.rgb, base.rgb * u_vignette_colour / 255.0, blendFactor);

    // Noise calculation
    if (u_settings.w == 1.0)
    {
        float noise_strength = u_settings.z;
        float noise = noise_strength * (rand(var_texcoord * u_vignette_random_seed) - 0.5);
        blendedColor += noise;
    }

    // Shift differences in the least distinguishable channel into the other
    // two channels. Neutral colours stay neutral in all three modes.
    if (u_colour_mode > 0.5) {
        vec3 c = blendedColor;
        if (u_colour_mode < 1.5) {
            float delta = c.r - dot(c.gb, vec2(0.85, 0.15));
            blendedColor.gb += delta * vec2(0.32, -0.5);
        } else if (u_colour_mode < 2.5) {
            float delta = c.g - dot(c.rb, vec2(0.75, 0.25));
            blendedColor.rb += delta * vec2(-0.25, 0.55);
        } else {
            float delta = c.b - dot(c.rg, vec2(0.2, 0.8));
            blendedColor.rg += delta * vec2(0.52, -0.32);
        }
        blendedColor = clamp(blendedColor, 0.0, 1.0);
    }

    gl_FragColor = v_vColour * vec4(blendedColor, base.a);
}