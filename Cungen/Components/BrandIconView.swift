import SwiftUI

/// 原生高精矢量品牌图标（支持离线瞬时渲染，贴合参考图质感）
struct BrandIconView: View {
    let brand: BrandPreset
    var size: CGFloat = 44
    var showSquircleBackground: Bool = true

    var body: some View {
        ZStack {
            if showSquircleBackground {
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.08), radius: 5, y: 2)
            }

            iconGlyph
                .frame(width: size * 0.72, height: size * 0.72)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private var iconGlyph: some View {
        switch brand {
        case .claude:
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color(hex: "#D97757"))
                .overlay {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: size * 0.40, weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(15))
                }

        case .xTwitter:
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color(hex: "#141416"))
                .overlay {
                    Text("𝕏")
                        .font(.system(size: size * 0.44, weight: .bold))
                        .foregroundStyle(.white)
                }

        case .youtube:
            RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                .fill(Color(hex: "#FF0033"))
                .frame(width: size * 0.68, height: size * 0.48)
                .overlay {
                    Image(systemName: "play.fill")
                        .font(.system(size: size * 0.22, weight: .bold))
                        .foregroundStyle(.white)
                }

        case .gemini:
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.50, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "#4285F4"), Color(hex: "#9B72CB"), Color(hex: "#D96570")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

        case .github:
            Circle()
                .fill(Color(hex: "#24292F"))
                .overlay {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: size * 0.28, weight: .bold))
                        .foregroundStyle(.white)
                }

        case .spotify:
            Circle()
                .fill(Color(hex: "#1DB954"))
                .overlay {
                    Image(systemName: "dot.radiowaves.up.forward")
                        .font(.system(size: size * 0.34, weight: .heavy))
                        .foregroundStyle(.black.opacity(0.88))
                        .rotationEffect(.degrees(-45))
                }

        case .icloud:
            Image(systemName: "cloud.fill")
                .font(.system(size: size * 0.44))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "#5AC8FA"), Color(hex: "#007AFF")],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

        case .cloudflare:
            Image(systemName: "cloud.fill")
                .font(.system(size: size * 0.44))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "#F6821F"), Color(hex: "#FBAD41")],
                        startPoint: .bottomLeading,
                        endPoint: .topTrailing
                    )
                )

        case .telecom:
            Circle()
                .fill(Color(hex: "#1677FF").opacity(0.12))
                .overlay {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: size * 0.34, weight: .semibold))
                        .foregroundStyle(Color(hex: "#1677FF"))
                }

        case .unionpay:
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "#00877C"), Color(hex: "#1E90A8")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: size * 0.32, weight: .bold))
                        .foregroundStyle(.white)
                }

        case .chatgpt:
            Circle()
                .fill(Color(hex: "#10A37F"))
                .overlay {
                    Image(systemName: "atom")
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundStyle(.white)
                }

        case .netflix:
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color(hex: "#141414"))
                .overlay {
                    Text("N")
                        .font(.system(size: size * 0.46, weight: .black, design: .rounded))
                        .foregroundStyle(Color(hex: "#E50914"))
                }

        case .cursor:
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color(hex: "#191B26"))
                .overlay {
                    Image(systemName: "cube.transparent.fill")
                        .font(.system(size: size * 0.36, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(hex: "#67E8F9"), Color(hex: "#818CF8")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }

        case .appleOne:
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color(hex: "#FA2D48"))
                .overlay {
                    Image(systemName: "applelogo")
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundStyle(.white)
                }

        case .custom:
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color(hex: "#5856D6"))
                .overlay {
                    Image(systemName: "ticket.fill")
                        .font(.system(size: size * 0.32, weight: .bold))
                        .foregroundStyle(.white)
                }
        }
    }
}
