#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// 水波日历着色器：
/// 1. 环境微澜：日期、图标随水面轻微柔和晃动
/// 2. 触碰水波：点击或拖动时从触点向外荡开同心衰减波纹
[[ stitchable ]] float2 waterPoolDistortion(
    float2 position,
    float2 size,
    float time,
    float2 touchOrigin,
    float touchAge,
    float touchIntensity
) {
    float2 uv = position / max(size, float2(1.0));

    // 1) 轻柔的环境水面微澜（极小振幅，保证文字与图标清晰可读）
    float ambientX = sin(uv.y * 10.0 + time * 1.6) * 0.9 + cos(uv.x * 8.0 - time * 1.1) * 0.5;
    float ambientY = cos(uv.x * 11.0 + time * 1.4) * 0.9 + sin(uv.y * 7.0 + time * 1.3) * 0.5;
    float2 offset = float2(ambientX, ambientY);

    // 2) 触碰扩散水波纹
    if (touchIntensity > 0.001 && touchAge >= 0.0 && touchAge < 2.2) {
        float2 delta = position - touchOrigin;
        float dist = length(delta);
        float2 dir = dist > 0.001 ? delta / dist : float2(0.0);

        float waveSpeed = 240.0;
        float waveRadius = touchAge * waveSpeed;
        float bandWidth = 56.0;
        float diff = dist - waveRadius;

        // 高斯包络限制波纹只在波前附近荡开
        float envelope = exp(-(diff * diff) / (2.0 * bandWidth * bandWidth));
        float decay = exp(-touchAge * 1.85) * touchIntensity;
        float ripple = sin(diff * 0.14) * envelope * decay * 9.5;

        offset += dir * ripple;
    }

    return position + offset;
}

/// 保护膜柔和光斑高光效果（用于钱包卡片）
[[ stitchable ]] half4 cardSheenEffect(
    float2 position,
    SwiftUI::Layer layer,
    float2 size,
    float phase
) {
    half4 color = layer.sample(position);
    float2 uv = position / max(size, float2(1.0));

    // 对角线丝绸光泽带
    float diag = uv.x * 0.7 + uv.y * 0.5;
    float band = exp(-pow((diag - phase) * 5.2, 2.0));
    half sheen = half(band * 0.14) * color.a;

    color.rgb += half3(sheen);
    return color;
}
