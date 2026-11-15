// transition.frag: the wallpaper change, drawn by WallpaperFx.qml.
//
// The idea ("contagion") comes from pocket-dots' wallpaper transition
// (github.com/diegoMalagrida/pocket-dots); this shader is written for this
// repo and works without precomputed maps: everything is computed per pixel.
//
// How it looks: a few "colonies" land at random places, a moment apart, and
// the NEW wallpaper spreads out from them over the OLD one in small square
// cells with ragged edges. A cell that has just changed glows for a moment in
// the theme's accent colour, and a thin light follows the front.
//
// How it works: every cell gets an ARRIVAL time between 0 and 1 (when the new
// image reaches it). `t` runs from 0 to 1; a cell shows the new image once
// the clock has passed its arrival time. At t = 0 the whole screen is the
// old image, at t = 1 the whole screen is the new one, so the layer can fade
// in and out over hyprpaper without a visible jump.
//
// Compiled by `wallpaper shader` (qsb, package qt6-shadertools) into
// ~/.cache/wallpaper-fx/. After editing: `wallpaper shader`, then restart
// Quickshell.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Qt wants qt_Matrix and qt_Opacity first. The rest matches the properties
// of the ShaderEffect in WallpaperFx.qml, name by name.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;            // the clock: 0 = old wallpaper, 1 = new wallpaper
    float seed;         // a new random number per change: colonies land elsewhere each time
    float cell;         // size of one cell in pixels
    float glow;         // strength of the accent light (0 = none)
    vec2 screenSize;    // in pixels
    vec4 oldCrop;       // where the screen lies inside each image (x, y, width, height
    vec4 newCrop;       //   in 0..1): the same "cover" crop hyprpaper uses
    vec4 ember;         // the theme's accent colour
};
layout(binding = 1) uniform sampler2D oldImage;
layout(binding = 2) uniform sampler2D newImage;

const int COLONIES = 6;
const float BURN = 0.045;   // how long (in clock units) a changed cell keeps glowing

// A repeatable random number in 0..1 for a point.
float rnd(vec2 p) {
    return fract(sin(dot(p, vec2(41.3, 289.1)) + seed * 7.31) * 39617.37);
}

// Smooth noise: random values on a grid, blended in between.
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x),
               mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

// When the new image reaches the point `uv` (0..1 on screen): the earliest of
// all colonies, each one = its landing time + the distance to it. The noise
// makes some directions faster than others, which gives the ragged fronts.
float arrival(vec2 uv) {
    float aspect = screenSize.x / screenSize.y;
    vec2 p = vec2(uv.x * aspect, uv.y);
    float rough = 0.55 + 0.6 * noise(p * 5.0) + 0.3 * noise(p * 17.0);
    float first = 10.0;
    for (int i = 0; i < COLONIES; i++) {
        float n = float(i);
        vec2 home = vec2(rnd(vec2(n, 1.0)) * aspect, rnd(vec2(n, 2.0)));
        float landing = 0.28 * rnd(vec2(n, 3.0)) * step(0.5, n);   // colony 0 starts at once
        first = min(first, landing + distance(p, home) * rough * 0.62);
    }
    return min(first, 1.0);
}

vec3 oldAt(vec2 uv) { return texture(oldImage, oldCrop.xy + uv * oldCrop.zw).rgb; }
vec3 newAt(vec2 uv) { return texture(newImage, newCrop.xy + uv * newCrop.zw).rgb; }

void main() {
    vec2 uv = qt_TexCoord0;

    // The clock, eased (slow start, slow end) and stretched a little past 1
    // so the last cells finish glowing before the animation ends.
    float e = t * t * (3.0 - 2.0 * t);
    float clock = e * (1.0 + BURN + 0.02) - 0.01;

    // Every pixel of a cell decides with the cell's centre: crisp squares.
    vec2 cells = screenSize / cell;
    vec2 id = floor(uv * cells);
    float when = arrival((id + 0.5) / cells) + (rnd(id) - 0.5) * 0.012;
    float flicker = rnd(id + 91.0);

    // The light is strongest in the middle of the change, zero at both ends.
    float energy = sin(3.14159265 * t);
    vec3 hot = mix(ember.rgb, vec3(1.0), 0.2);

    vec3 colour;
    if (when > clock) {
        colour = oldAt(uv);
        // A spark: now and then a single cell just ahead of the front lights up.
        float ahead = when - clock;
        if (flicker > 0.985 && ahead < 0.025)
            colour = mix(colour, hot, (1.0 - ahead / 0.025) * 0.75 * glow * energy);
    } else {
        colour = newAt(uv);
        // Just changed: glow in the accent colour, fading out over BURN.
        float age = clamp((clock - when) / BURN, 0.0, 1.0);
        colour = mix(colour, hot, (1.0 - age) * (1.0 - age) * (0.5 + 0.5 * flicker) * 0.8 * glow);
    }

    // A thin smooth light riding the front (per pixel, not per cell).
    float front = abs(arrival(uv) - clock);
    colour += ember.rgb * 0.2 * glow * energy * exp(-front / 0.007);

    fragColor = vec4(clamp(colour, 0.0, 1.0), 1.0) * qt_Opacity;
}
