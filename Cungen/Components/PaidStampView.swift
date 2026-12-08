import SwiftUI

/// 复古圆形红色「已扣」印章（还原参考图日历列表中的盖章质感）
struct PaidStampView: View {
    var dateText: String = "12.1"
    var size: CGFloat = 46

    private let inkColor = Color(hex: "#B54848")

    var body: some View {
        ZStack {
            Circle()
                .stroke(inkColor.opacity(0.65), lineWidth: 1.6)

            Circle()
                .stroke(inkColor.opacity(0.4), style: StrokeStyle(lineWidth: 0.9, dash: [2.5, 2]))
                .padding(3.5)

            VStack(spacing: 0) {
                Text("PAID \(dateText)")
                    .font(.system(size: size * 0.13, weight: .bold, design: .monospaced))
                    .foregroundStyle(inkColor.opacity(0.65))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Text("已扣")
                    .font(.system(size: size * 0.28, weight: .heavy, design: .rounded))
                    .foregroundStyle(inkColor.opacity(0.82))

                Text("★")
                    .font(.system(size: size * 0.12))
                    .foregroundStyle(inkColor.opacity(0.55))
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-14))
        .compositingGroup()
        .opacity(0.88)
    }
}
