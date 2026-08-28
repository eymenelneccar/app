#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution; // Widget Dimensions
uniform vec2 uTouch;      // Center/touch point
uniform float uTime;      // Dynamic wave time
uniform float uRadius;    // Corner radius
uniform float uRefract;   // Refraction power

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
    vec2 pos = FlutterFragCoord().xy;
    vec2 center = uResolution * 0.5;
    vec2 p = pos - center;
    float minDim = min(center.x, center.y);

    float boxR = min(uRadius, minDim);
    float dist = sdRoundedBox(p, center - vec2(3.0), boxR);

    // Outside the liquid drop: completely clear
    if (dist > 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    // 1. Water Dome Heightmap & Normal Vector Calculation
    float normDist = clamp(abs(dist) / minDim, 0.0, 1.0);
    // Convex dome curve (Hemisphere height)
    float heightZ = sqrt(max(0.0, 1.0 - pow(normDist, 2.0)));
    vec2 normal2D = normalize(p) * (1.0 - heightZ);
    vec3 normal = normalize(vec3(normal2D, heightZ * 1.8));

    // 2. Liquid Surface Micro-Ripples
    float ripple = sin(length(p) * 0.15 - uTime * 3.5) * 0.02 * (1.0 - normDist);

    // 3. Specular Glare (Top Light Reflection - Key iOS Glass Look)
    vec3 lightDir1 = normalize(vec3(-0.35, -0.75, 1.0)); // Main top-left studio light
    vec3 lightDir2 = normalize(vec3(0.4, 0.6, 0.5));    // Bottom bounce light
    
    vec3 viewDir = vec3(0.0, 0.0, 1.0);
    vec3 halfV1 = normalize(lightDir1 + viewDir);
    float spec1 = pow(max(0.0, dot(normal, halfV1)), 32.0); // Sharp intense glass glare
    float specRim = pow(1.0 - max(0.0, dot(normal, viewDir)), 3.5); // Fresnel rim

    // 4. Fresnel & Chromatic Refraction Fringe (قوس قزح الحواف)
    float fresnel = 0.04 + 0.96 * pow(1.0 - abs(dot(normal, viewDir)), 4.0);

    // 5. Crystal Glass Tint (High Clarity + Subtle Aqua/Cyan Caustic Tint)
    vec3 glassTint = vec3(0.05, 0.45, 0.85); // Pure Aqua Crystal Tint
    vec3 causticGlow = vec3(0.0, 0.94, 1.0) * pow(normDist, 3.0) * 0.45;

    // 6. Top Crescent Glare Overlay
    vec2 glarePos = p - vec2(-center.x * 0.25, -center.y * 0.35);
    float glareOval = smoothstep(minDim * 0.35, minDim * 0.05, length(glarePos * vec2(1.0, 1.8)));

    // Composite Final Liquid Color
    vec3 color = glassTint * 0.15 
               + causticGlow 
               + vec3(1.0) * (spec1 * 0.95 + glareOval * 0.75) 
               + vec3(0.2, 0.7, 1.0) * (specRim * 0.85)
               + vec3(fresnel * 0.3);

    // Alpha is ultra-clear in the center, and distinct at the reflective rim
    float alpha = clamp(0.12 + fresnel * 0.75 + spec1 * 0.8 + glareOval * 0.6, 0.0, 0.92);

    fragColor = vec4(color * alpha, alpha);
}
