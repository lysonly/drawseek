//
//  GameMapView.swift
//  畫尋樂 DrawSeek
//
//  地圖畫面：底圖用 Canvas 一次畫完（效能好），上面疊互動元素。
//  支援三種互動：
//   - 點地圖移動自己的位置（展示模式）
//   - 用手指圈出範圍（出題者）
//   - 純顯示
//

import SwiftUI

// MARK: - 世界座標 ↔ 螢幕座標

struct MapTransform {
    var center: WPoint
    var metersPerPoint: Double
    var size: CGSize

    func pt(_ w: WPoint) -> CGPoint {
        CGPoint(x: size.width / 2 + CGFloat((w.x - center.x) / metersPerPoint),
                y: size.height / 2 + CGFloat((w.y - center.y) / metersPerPoint))
    }

    func wp(_ p: CGPoint) -> WPoint {
        WPoint(center.x + Double(p.x - size.width / 2) * metersPerPoint,
               center.y + Double(p.y - size.height / 2) * metersPerPoint)
    }

    func len(_ meters: Double) -> CGFloat { CGFloat(meters / metersPerPoint) }
}

// MARK: - 底圖

struct CampusCanvas: View {
    var t: MapTransform

    var body: some View {
        Canvas { ctx, _ in
            drawGround(&ctx)
            drawRoads(&ctx)
            drawFootpaths(&ctx)
            drawPlazaAndBuildings(&ctx)
            drawTrees(&ctx)
            drawLabels(&ctx)
        }
    }

    // 底色、街廓、校園、綠地、水池
    private func drawGround(_ ctx: inout GraphicsContext) {
        ctx.fill(Path(CGRect(origin: .zero, size: t.size)), with: .color(DS.mapGround))
        for r in CampusWorld.cityBlocks { fillRect(&ctx, r) }
        fillRect(&ctx, CampusWorld.campusGround, stroke: Color(hex: 0xD9D0B7), strokeWidth: 1.5)
        for r in CampusWorld.parks { fillRect(&ctx, r) }

        let c = t.pt(CampusWorld.pond.center)
        let rx = t.len(CampusWorld.pond.rx), ry = t.len(CampusWorld.pond.ry)
        let pond = Path(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2))
        ctx.fill(pond, with: .color(DS.mapWater))
    }

    private func drawRoads(_ ctx: inout GraphicsContext) {
        for road in CampusWorld.roads {
            let path = polyline(road.points)
            ctx.stroke(path, with: .color(DS.mapRoadCasing),
                       style: StrokeStyle(lineWidth: t.len(road.width + 4), lineCap: .round, lineJoin: .round))
            ctx.stroke(path, with: .color(DS.mapRoad),
                       style: StrokeStyle(lineWidth: t.len(road.width), lineCap: .round, lineJoin: .round))
        }
    }

    private func drawFootpaths(_ ctx: inout GraphicsContext) {
        for fp in CampusWorld.footpaths {
            ctx.stroke(polyline(fp), with: .color(DS.mapPath),
                       style: StrokeStyle(lineWidth: t.len(3), lineCap: .round, dash: [t.len(1), t.len(5)]))
        }
    }

    private func drawPlazaAndBuildings(_ ctx: inout GraphicsContext) {
        fillRect(&ctx, CampusWorld.plaza, stroke: Color(hex: 0xE6DEC6), strokeWidth: 1.5)
        for b in CampusWorld.buildings { fillBuilding(&ctx, b) }
        fillBuilding(&ctx, CampusWorld.memorialHall)
    }

    private func drawTrees(_ ctx: inout GraphicsContext) {
        for tree in CampusWorld.trees {
            let c = t.pt(tree.p)
            let r = t.len(tree.r)
            guard r > 0.6 else { continue }
            let shadow = Path(ellipseIn: CGRect(x: c.x - r + 1.5, y: c.y - r + 2, width: r * 2, height: r * 2))
            ctx.fill(shadow, with: .color(Color(hex: 0x3C5A28, alpha: 0.18)))
            let body = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.fill(body, with: .color(DS.treeColors[tree.colorIndex % DS.treeColors.count]))
        }
    }

    private func drawLabels(_ ctx: inout GraphicsContext) {
        for l in CampusWorld.labels {
            let p = t.pt(l.p)
            guard p.x > -80, p.x < t.size.width + 80, p.y > -40, p.y < t.size.height + 40 else { continue }
            let text = Text(l.text)
                .font(.ui(l.size, l.bold ? .bold : .medium))
                .foregroundColor(l.color)
            let w = CGFloat(l.text.count) * (l.size + 1) + 10
            let plate = Path(roundedRect: CGRect(x: p.x - w / 2, y: p.y - l.size * 0.85,
                                                 width: w, height: l.size * 1.7),
                             cornerRadius: l.size * 0.85)
            ctx.fill(plate, with: .color(.white.opacity(0.82)))
            ctx.draw(text, at: p, anchor: .center)
        }
    }

    // MARK: 小工具

    private func polyline(_ pts: [WPoint]) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: t.pt(first))
        for q in pts.dropFirst() { p.addLine(to: t.pt(q)) }
        return p
    }

    private func rectPath(_ r: RectSpec, dx: CGFloat = 0, dy: CGFloat = 0) -> Path {
        let a = t.pt(WPoint(r.x, r.y))
        let b = t.pt(WPoint(r.x + r.w, r.y + r.h))
        return Path(roundedRect: CGRect(x: a.x + dx, y: a.y + dy, width: b.x - a.x, height: b.y - a.y),
                    cornerRadius: t.len(r.radius))
    }

    private func fillRect(_ ctx: inout GraphicsContext, _ r: RectSpec,
                          stroke: Color? = nil, strokeWidth: CGFloat = 1) {
        let path = rectPath(r)
        ctx.fill(path, with: .color(r.fill))
        if let s = stroke { ctx.stroke(path, with: .color(s), lineWidth: strokeWidth) }
    }

    /// 建築物多畫一層陰影和內線，看起來有立體感
    private func fillBuilding(_ ctx: inout GraphicsContext, _ r: RectSpec) {
        ctx.fill(rectPath(r, dx: 3, dy: 4), with: .color(Color(hex: 0x3C3220, alpha: 0.14)))
        let path = rectPath(r)
        ctx.fill(path, with: .color(r.fill))
        ctx.stroke(path, with: .color(DS.mapBuildingEdge), lineWidth: 1)
    }
}

// MARK: - 地圖互動模式

enum MapMode: Equatable {
    case display              // 只看
    case tapToMove            // 點一下就走過去
    case lasso                // 手指圈範圍
}

// MARK: - 完整地圖

struct GameMapView: View {
    var center: WPoint
    var metersAcross: Double = 300
    var mode: MapMode = .display

    var polygon: [WPoint] = []
    var polygonDashed: Bool = true
    var me: WPoint? = nil
    var ripple: Bool = false
    var trail: [WPoint] = []
    var answerPin: WPoint? = nil
    var answerLabel: String? = nil

    var onTapWorld: ((WPoint) -> Void)? = nil
    var onLassoFinished: (([WPoint]) -> Void)? = nil

    @State private var lassoScreen: [CGPoint] = []
    @State private var dashPhase: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let t = MapTransform(center: center,
                                 metersPerPoint: metersAcross / Double(max(geo.size.width, 1)),
                                 size: geo.size)
            ZStack {
                CampusCanvas(t: t)
                trailLayer(t)
                polygonLayer(t)
                lassoLayer()
                answerLayer(t)
                meLayer(t)
            }
            .contentShape(Rectangle())
            .gesture(mapGesture(t))
        }
        .clipped()
        .onAppear {
            withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                dashPhase = -18
            }
        }
    }

    // MARK: 圖層

    @ViewBuilder
    private func trailLayer(_ t: MapTransform) -> some View {
        if trail.count >= 2 {
            path(trail, t)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                .overlay(
                    path(trail, t)
                        .stroke(DS.blu, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [1, 8]))
                )
        }
    }

    @ViewBuilder
    private func polygonLayer(_ t: MapTransform) -> some View {
        if polygon.count >= 3 {
            let p = closedPath(polygon, t)
            ZStack {
                p.fill(DS.acc.opacity(0.13))
                p.stroke(Color.white, style: StrokeStyle(lineWidth: 9, lineJoin: .round))
                if polygonDashed {
                    p.stroke(DS.acc, style: StrokeStyle(lineWidth: 3.5, lineCap: .round,
                                                        lineJoin: .round, dash: [11, 7],
                                                        dashPhase: dashPhase))
                } else {
                    p.stroke(DS.acc, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
                }
            }
        }
    }

    private var lassoPath: Path {
        var p = Path()
        guard let first = lassoScreen.first else { return p }
        p.move(to: first)
        for q in lassoScreen.dropFirst() { p.addLine(to: q) }
        return p
    }

    @ViewBuilder
    private func lassoLayer() -> some View {
        if lassoScreen.count >= 2 {
            ZStack {
                lassoPath.stroke(Color.white,
                                 style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                lassoPath.stroke(DS.acc,
                                 style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
        }
    }

    @ViewBuilder
    private func answerLayer(_ t: MapTransform) -> some View {
        if let a = answerPin {
            let p = t.pt(a)
            ZStack {
                Circle().fill(DS.acc.opacity(0.18)).frame(width: 58, height: 58)
                Circle().fill(Color.white).frame(width: 30, height: 30)
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(DS.acc)
                    .shadow(color: .black.opacity(0.22), radius: 4, y: 2)
            }
            .position(p)

            if let label = answerLabel {
                Chip(text: label, bg: .white, fg: DS.accD)
                    .position(x: p.x, y: p.y - 38)
            }
        }
    }

    @ViewBuilder
    private func meLayer(_ t: MapTransform) -> some View {
        if let m = me {
            let p = t.pt(m)
            ZStack {
                if ripple {
                    RippleView(color: DS.acc).frame(width: 40, height: 40)
                }
                Circle().fill(DS.blu.opacity(0.16)).frame(width: 56, height: 56)
                Circle().fill(Color.white).frame(width: 24, height: 24)
                Circle().fill(DS.blu).frame(width: 18, height: 18)
            }
            .position(p)
            .animation(.easeInOut(duration: 0.18), value: m)
        }
    }

    // MARK: 手勢

    private func mapGesture(_ t: MapTransform) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                guard mode == .lasso else { return }
                if lassoScreen.isEmpty { lassoScreen = [v.startLocation] }
                if let last = lassoScreen.last,
                   hypot(v.location.x - last.x, v.location.y - last.y) < 3 { return }
                lassoScreen.append(v.location)
            }
            .onEnded { v in
                switch mode {
                case .tapToMove:
                    onTapWorld?(t.wp(v.location))
                case .lasso:
                    let world = lassoScreen.map { t.wp($0) }
                    let simplified = GeoMath.close(GeoMath.simplify(world, minGap: 5))
                    lassoScreen = []
                    if simplified.count >= 4 { onLassoFinished?(simplified) }
                case .display:
                    break
                }
            }
    }

    // MARK: 路徑

    private func path(_ pts: [WPoint], _ t: MapTransform) -> Path {
        var p = Path()
        guard let f = pts.first else { return p }
        p.move(to: t.pt(f))
        for q in pts.dropFirst() { p.addLine(to: t.pt(q)) }
        return p
    }

    private func closedPath(_ pts: [WPoint], _ t: MapTransform) -> Path {
        var p = path(pts, t)
        p.closeSubpath()
        return p
    }
}
