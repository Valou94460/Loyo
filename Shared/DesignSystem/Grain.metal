#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// Bruit pseudo-aléatoire stable par point : donne une texture « grain de papier »
/// lorsqu'il est superposé en mode `softLight` ou `overlay`.
[[ stitchable ]] half4 loyoGrain(float2 position, half4 color) {
    float noise = fract(sin(dot(floor(position), float2(12.9898, 78.233))) * 43758.5453);
    return half4(half3(noise), 1.0h) * color.a;
}
