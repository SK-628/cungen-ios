import SwiftUI

/// 纵向票根形状：左右边缘中间带半圆撕口（用于概览页扇形票根卡片）
struct VerticalTicketShape: Shape {
    var cornerRadius: CGFloat = 24
    var notchRadius: CGFloat = 10
    var notchPositionRatio: CGFloat = 0.62

    func path(in rect: CGRect) -> Path {
        let cr = min(cornerRadius, min(rect.width, rect.height) / 4)
        let nr = notchRadius
        let ny = rect.minY + rect.height * notchPositionRatio

        var path = Path()
        path.move(to: CGPoint(x: rect.minX + cr, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - cr, y: rect.minY))
        path.addArc(
            center: CGPoint(x: rect.maxX - cr, y: rect.minY + cr),
            radius: cr, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false
        )

        // 右侧边缘 + 内凹半圆撕口
        path.addLine(to: CGPoint(x: rect.maxX, y: ny - nr))
        path.addArc(
            center: CGPoint(x: rect.maxX, y: ny),
            radius: nr, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cr))
        path.addArc(
            center: CGPoint(x: rect.maxX - cr, y: rect.maxY - cr),
            radius: cr, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false
        )

        // 底边
        path.addLine(to: CGPoint(x: rect.minX + cr, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + cr, y: rect.maxY - cr),
            radius: cr, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false
        )

        // 左侧边缘 + 内凹半圆撕口
        path.addLine(to: CGPoint(x: rect.minX, y: ny + nr))
        path.addArc(
            center: CGPoint(x: rect.minX, y: ny),
            radius: nr, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cr))
        path.addArc(
            center: CGPoint(x: rect.minX + cr, y: rect.minY + cr),
            radius: cr, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// 横向票根形状：上下边缘在分割处带半圆撕口（用于日历页与搜索页账单列表）
struct HorizontalTicketShape: Shape {
    var cornerRadius: CGFloat = 18
    var notchRadius: CGFloat = 7
    var notchPositionRatio: CGFloat = 0.70

    func path(in rect: CGRect) -> Path {
        let cr = min(cornerRadius, min(rect.width, rect.height) / 3)
        let nr = notchRadius
        let nx = rect.minX + rect.width * notchPositionRatio

        var path = Path()
        path.move(to: CGPoint(x: rect.minX + cr, y: rect.minY))

        // 顶边 + 上方内凹半圆撕口
        path.addLine(to: CGPoint(x: nx - nr, y: rect.minY))
        path.addArc(
            center: CGPoint(x: nx, y: rect.minY),
            radius: nr, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.maxX - cr, y: rect.minY))
        path.addArc(
            center: CGPoint(x: rect.maxX - cr, y: rect.minY + cr),
            radius: cr, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false
        )

        // 右边
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cr))
        path.addArc(
            center: CGPoint(x: rect.maxX - cr, y: rect.maxY - cr),
            radius: cr, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false
        )

        // 底边 + 下方内凹半圆撕口
        path.addLine(to: CGPoint(x: nx + nr, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: nx, y: rect.maxY),
            radius: nr, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.minX + cr, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.minX + cr, y: rect.maxY - cr),
            radius: cr, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false
        )

        // 左边
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cr))
        path.addArc(
            center: CGPoint(x: rect.minX + cr, y: rect.minY + cr),
            radius: cr, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// 斜向细条纹底纹（用于概览页「待扣」进度条区域）
struct DiagonalStripesView: View {
    var stripeColor: Color = Color.black.opacity(0.055)
    var spacing: CGFloat = 7
    var lineWidth: CGFloat = 2

    var body: some View {
        Canvas { context, size in
            let maxDim = size.width + size.height
            var x: CGFloat = -size.height
            while x < maxDim {
                var p = Path()
                p.move(to: CGPoint(x: x, y: size.height))
                p.addLine(to: CGPoint(x: x + size.height, y: 0))
                context.stroke(p, with: .color(stripeColor), lineWidth: lineWidth)
                x += spacing
            }
        }
    }
}

/// 金额拆分格式化（大字号整数 + 略小字号小数，还原参考图排版精致度）
struct FormattedAmountText: View {
    let symbol: String
    let amount: Double
    var integerFont: Font = .system(size: 32, weight: .bold, design: .rounded)
    var decimalFont: Font = .system(size: 18, weight: .bold, design: .rounded)
    var symbolFont: Font = .system(size: 20, weight: .semibold, design: .rounded)
    var color: Color = .primary

    private var isNegative: Bool { amount < 0 }

    private var formattedParts: (String, String) {
        let absVal = abs(amount)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        let str = formatter.string(from: NSNumber(value: absVal)) ?? String(format: "%.2f", absVal)
        let parts = str.split(separator: ".")
        let intPart = parts.first.map(String.init) ?? "0"
        let decPart = parts.count > 1 ? ".\(parts[1])" : ".00"
        return (intPart, decPart)
    }

    var body: some View {
        let parts = formattedParts
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            if isNegative {
                Text("-")
                    .font(symbolFont)
            }
            Text(symbol)
                .font(symbolFont)
            Text(parts.0)
                .font(integerFont)
            Text(parts.1)
                .font(decimalFont)
        }
        .foregroundStyle(color)
        .monospacedDigit()
    }
}
