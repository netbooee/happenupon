import SwiftUI

struct AppIconView: View {
    var size: CGFloat = 1024

    var body: some View {
        ZStack {
            // Bright sky-to-horizon gradient
            LinearGradient(
                colors: [
                    Color(red: 0.40, green: 0.75, blue: 1.00),  // vivid sky blue
                    Color(red: 0.85, green: 0.95, blue: 1.00)   // near-white horizon
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Subtle map grid lines
            MapGrid(size: size)
                .stroke(Color.white.opacity(0.30), lineWidth: size * 0.005)

            // Dotted route arc connecting the pins
            RouteArc()
                .stroke(
                    Color(red: 0.98, green: 0.60, blue: 0.10),  // warm amber
                    style: StrokeStyle(lineWidth: size * 0.022, lineCap: .round,
                                       dash: [size * 0.035, size * 0.025])
                )
                .padding(size * 0.10)

            // Origin pin — bottom left (teal)
            PinView(color: Color(red: 0.05, green: 0.72, blue: 0.60), size: size)
                .offset(x: -size * 0.22, y: size * 0.18)

            // Midpoint pin — top centre (coral/red)
            PinView(color: Color(red: 0.98, green: 0.33, blue: 0.33), size: size, isMid: true)
                .offset(x: 0, y: -size * 0.16)

            // Destination pin — bottom right (indigo)
            PinView(color: Color(red: 0.35, green: 0.40, blue: 0.95), size: size)
                .offset(x: size * 0.22, y: size * 0.18)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
    }
}

// MARK: - Supporting shapes

private struct RouteArc: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let start = CGPoint(x: rect.minX + rect.width * 0.10, y: rect.maxY - rect.height * 0.10)
        let end   = CGPoint(x: rect.maxX - rect.width * 0.10, y: rect.maxY - rect.height * 0.10)
        let ctrl  = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.05)
        p.move(to: start)
        p.addQuadCurve(to: end, control: ctrl)
        return p
    }
}

private struct MapGrid: Shape {
    let size: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let step = size * 0.18
        var x = rect.minX
        while x <= rect.maxX { p.move(to: CGPoint(x: x, y: rect.minY)); p.addLine(to: CGPoint(x: x, y: rect.maxY)); x += step }
        var y = rect.minY
        while y <= rect.maxY { p.move(to: CGPoint(x: rect.minX, y: y)); p.addLine(to: CGPoint(x: rect.maxX, y: y)); y += step }
        return p
    }
}

private struct PinView: View {
    let color: Color
    let size: CGFloat
    var isMid: Bool = false

    var pinSize: CGFloat { isMid ? size * 0.20 : size * 0.16 }

    var body: some View {
        ZStack {
            // Drop shadow circle
            Circle()
                .fill(Color.black.opacity(0.15))
                .frame(width: pinSize * 0.55, height: pinSize * 0.18)
                .offset(y: pinSize * 0.60)
                .blur(radius: pinSize * 0.08)

            // Pin head
            Circle()
                .fill(color)
                .frame(width: pinSize * 0.65, height: pinSize * 0.65)
                .shadow(color: color.opacity(0.45), radius: pinSize * 0.12, y: pinSize * 0.05)
                .overlay(
                    Circle()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: pinSize * 0.25, height: pinSize * 0.25)
                        .offset(x: -pinSize * 0.10, y: -pinSize * 0.10)
                )

            // Pin tail
            Triangle()
                .fill(color)
                .frame(width: pinSize * 0.28, height: pinSize * 0.40)
                .offset(y: pinSize * 0.48)
        }
        .frame(width: pinSize, height: pinSize * 1.4)
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.closeSubpath()
        }
    }
}

#Preview("App Icon") {
    VStack(spacing: 32) {
        AppIconView(size: 200)
            .shadow(radius: 20)

        HStack(spacing: 20) {
            AppIconView(size: 80)
            AppIconView(size: 60)
            AppIconView(size: 40)
            AppIconView(size: 29)
        }
    }
    .padding(40)
    .background(Color(uiColor: .systemGroupedBackground))
}
