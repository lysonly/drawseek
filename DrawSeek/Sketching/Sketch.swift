//
//  Sketch.swift
//  畫尋樂 DrawSeek
//
//  手繪資料與畫布。
//
//  座標都除以畫布寬度正規化（0~1），所以同一張畫在任何尺寸的框裡
//  都會等比例顯示，不會變形。
//

import SwiftUI

// MARK: - 資料

struct InkStroke: Identifiable, Equatable {
    let id = UUID()
    var colorIndex: Int
    var points: [CGPoint]      // 已正規化
    var width: CGFloat = 0.012 // 相對於畫布寬度
}

struct Sketch: Equatable {
    var strokes: [InkStroke] = []
    /// 畫布高/寬，決定顯示比例
    var aspect: CGFloat = 0.625

    var isEmpty: Bool { strokes.isEmpty }
}

// MARK: - 顯示一張畫（可做「一筆一筆畫出來」的動畫）

struct SketchView: View {
    var sketch: Sketch
    /// 0 不畫、1 全部畫完。做動畫時從 0 動到 1。
    var progress: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = w * sketch.aspect
            let top = max((geo.size.height - h) / 2, 0)
            ZStack(alignment: .topLeading) {
                ForEach(Array(sketch.strokes.enumerated()), id: \.element.id) { pair in
                    strokePath(pair.element, width: w)
                        .trim(from: 0, to: trimEnd(for: pair.offset))
                        .stroke(DS.penColors[pair.element.colorIndex % DS.penColors.count],
                                style: StrokeStyle(lineWidth: pair.element.width * w,
                                                   lineCap: .round, lineJoin: .round))
                }
            }
            .frame(width: w, height: h)
            .offset(y: top)
        }
    }

    /// 把整體進度分配給每一筆，形成依序畫出的效果
    private func trimEnd(for index: Int) -> CGFloat {
        let n = CGFloat(max(sketch.strokes.count, 1))
        let start = CGFloat(index) / n
        let span = 1 / n
        return min(max((progress - start) / span, 0), 1)
    }

    private func strokePath(_ s: InkStroke, width: CGFloat) -> Path {
        var p = Path()
        guard let f = s.points.first else { return p }
        p.move(to: CGPoint(x: f.x * width, y: f.y * width))
        if s.points.count == 1 {
            p.addLine(to: CGPoint(x: f.x * width + 0.1, y: f.y * width))
            return p
        }
        for q in s.points.dropFirst() {
            p.addLine(to: CGPoint(x: q.x * width, y: q.y * width))
        }
        return p
    }
}

// MARK: - 畫布（出題者畫圖用）

struct SketchCanvas: View {
    @Binding var sketch: Sketch
    @Binding var penIndex: Int
    @Binding var eraseMode: Bool

    @State private var currentPoints: [CGPoint] = []

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                // 點點格線，像一張方眼紙
                DotGrid()
                SketchView(sketch: sketch)
                currentStrokeView(w)
            }
            .contentShape(Rectangle())
            .gesture(drawGesture(width: w))
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 10, y: 4)
    }

    @ViewBuilder
    private func currentStrokeView(_ w: CGFloat) -> some View {
        if currentPoints.count >= 2 {
            Path { p in
                p.move(to: CGPoint(x: currentPoints[0].x * w, y: currentPoints[0].y * w))
                for q in currentPoints.dropFirst() {
                    p.addLine(to: CGPoint(x: q.x * w, y: q.y * w))
                }
            }
            .stroke(DS.penColors[penIndex % DS.penColors.count],
                    style: StrokeStyle(lineWidth: 0.012 * w, lineCap: .round, lineJoin: .round))
        }
    }

    private func drawGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                let p = CGPoint(x: v.location.x / width, y: v.location.y / width)
                if eraseMode {
                    eraseNear(p)
                    return
                }
                if currentPoints.isEmpty {
                    currentPoints = [p]
                } else if let last = currentPoints.last,
                          hypot(p.x - last.x, p.y - last.y) > 0.004 {
                    currentPoints.append(p)
                }
            }
            .onEnded { _ in
                guard !eraseMode, currentPoints.count >= 2 else {
                    currentPoints = []
                    return
                }
                sketch.strokes.append(InkStroke(colorIndex: penIndex, points: currentPoints))
                currentPoints = []
                Haptics.tap()
            }
    }

    /// 橡皮擦：碰到哪一筆就整筆刪掉，比逐點擦好操作
    private func eraseNear(_ p: CGPoint) {
        let threshold: CGFloat = 0.035
        if let idx = sketch.strokes.lastIndex(where: { stroke in
            stroke.points.contains { hypot($0.x - p.x, $0.y - p.y) < threshold }
        }) {
            sketch.strokes.remove(at: idx)
            Haptics.tap()
        }
    }
}

// MARK: - 點點格線

struct DotGrid: View {
    var spacing: CGFloat = 20
    var body: some View {
        Canvas { ctx, size in
            var y: CGFloat = spacing / 2
            while y < size.height {
                var x: CGFloat = spacing / 2
                while x < size.width {
                    let r = Path(ellipseIn: CGRect(x: x - 1.1, y: y - 1.1, width: 2.2, height: 2.2))
                    ctx.fill(r, with: .color(Color(hex: 0xDDD6C5)))
                    x += spacing
                }
                y += spacing
            }
        }
    }
}

// MARK: - 畫筆工具列

struct PenPalette: View {
    @Binding var penIndex: Int
    @Binding var eraseMode: Bool
    var onUndo: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<DS.penColors.count, id: \.self) { i in
                Button(action: {
                    Haptics.tap()
                    penIndex = i
                    eraseMode = false
                }) {
                    Circle()
                        .fill(DS.penColors[i])
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle().stroke(DS.ink, lineWidth: 2)
                                .padding(-4)
                                .opacity(penIndex == i && !eraseMode ? 1 : 0)
                        )
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(PressStyle())
            }

            Rectangle().fill(DS.hair).frame(width: 1, height: 24).padding(.horizontal, 4)

            Button(action: { Haptics.tap(); eraseMode.toggle() }) {
                Image(systemName: "eraser")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(eraseMode ? DS.acc : DS.ink)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle().fill(DS.accT).opacity(eraseMode ? 1 : 0)
                    )
            }
            .buttonStyle(PressStyle())

            Button(action: { Haptics.tap(); onUndo() }) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(DS.ink)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(PressStyle())
        }
        .padding(.horizontal, 10)
        .frame(height: 52)
        .background(Capsule().fill(Color.white.opacity(0.95)))
        .shadow(color: .black.opacity(0.16), radius: 12, y: 3)
    }
}

// MARK: - 內建範例：飛機
// 其他玩家（由程式模擬）出題時，用這張畫當題目。

extension Sketch {
    static let samplePlane: Sketch = {
        func poly(_ pts: [(Double, Double)]) -> [CGPoint] {
            // 原始座標以 160 為基準寬度
            pts.map { CGPoint(x: $0.0 / 160.0, y: $0.1 / 160.0) }
        }
        func closed(_ pts: [(Double, Double)]) -> [CGPoint] {
            var a = pts
            if let f = pts.first { a.append(f) }
            return poly(a)
        }
        func arcPoints(cx: Double, cy: Double, r: Double, steps: Int = 10) -> [(Double, Double)] {
            (0...steps).map { i in
                let a = Double(i) / Double(steps) * 2 * Double.pi
                return (cx + cos(a) * r, cy + sin(a) * r)
            }
        }

        var strokes: [InkStroke] = []

        // 機身
        strokes.append(InkStroke(colorIndex: 0, points: closed([
            (18, 53), (26, 46), (44, 43), (70, 43), (100, 44), (120, 45),
            (140, 46), (150, 49), (152, 53), (150, 57), (140, 60), (120, 61),
            (100, 62), (70, 63), (44, 63), (26, 60)
        ]), width: 0.018))

        // 上機翼
        strokes.append(InkStroke(colorIndex: 0, points: closed([
            (70, 46), (50, 12), (74, 12), (104, 46)
        ]), width: 0.018))

        // 下機翼
        strokes.append(InkStroke(colorIndex: 0, points: closed([
            (70, 60), (52, 92), (76, 92), (104, 60)
        ]), width: 0.018))

        // 機尾
        strokes.append(InkStroke(colorIndex: 0, points: closed([
            (28, 48), (14, 26), (34, 26), (46, 44)
        ]), width: 0.018))

        // 窗戶
        for cx in [90.0, 104.0, 118.0] {
            strokes.append(InkStroke(colorIndex: 0,
                                     points: poly(arcPoints(cx: cx, cy: 52, r: 3.2)),
                                     width: 0.014))
        }

        // 機鼻
        strokes.append(InkStroke(colorIndex: 0, points: poly([(150, 53), (158, 53)]), width: 0.018))

        return Sketch(strokes: strokes, aspect: 100.0 / 160.0)
    }()
}
