//
//  CampusWorld.swift
//  畫尋樂 DrawSeek
//
//  地圖資料。這是一張用向量畫出來的校園地圖，不需要網路也不需要 API 金鑰，
//  在模擬機上一定畫得出來（Apple 地圖在沒有網路時會是一片空白）。
//
//  座標單位是公尺，整張校園約 360 公尺寬、640 公尺高，和真實校園尺度接近。
//  想換成 Apple 地圖時，看 README 的「換成真實地圖」。
//

import SwiftUI

struct RoadSpec {
    var points: [WPoint]
    var width: Double
}

struct RectSpec {
    var x: Double, y: Double, w: Double, h: Double
    var radius: Double = 3
    var fill: Color = DS.mapBuilding
}

struct TreeSpec {
    var p: WPoint
    var r: Double
    var colorIndex: Int
}

struct LabelSpec {
    var text: String
    var p: WPoint
    var color: Color
    var size: CGFloat
    var bold: Bool
}

enum CampusWorld {

    /// 答案所在地：丘逢甲紀念館前的飛機
    static let answerSpot = WPoint(250, 262)
    /// 玩家一開始的位置（校園西南側）
    static let playerStart = WPoint(95, 540)
    /// 預設範圍（出題者沒有自己圈時用這個）
    static let defaultRange: [WPoint] = ellipsePolygon(center: WPoint(243, 238),
                                                       rx: 78, ry: 72, points: 16, wobble: 9)

    // MARK: 道路

    static let roads: [RoadSpec] = {
        var out: [RoadSpec] = []
        // 橫向主幹道
        out.append(RoadSpec(points: quad(WPoint(-30, 352), WPoint(120, 336), WPoint(250, 346))
                            + quad(WPoint(250, 346), WPoint(380, 356), WPoint(430, 332)),
                            width: 24))
        // 縱向主幹道
        out.append(RoadSpec(points: quad(WPoint(130, -30), WPoint(136, 200), WPoint(128, 350))
                            + quad(WPoint(128, 350), WPoint(120, 520), WPoint(142, 740)),
                            width: 22))
        // 斜向道路
        out.append(RoadSpec(points: [WPoint(128, 352), WPoint(430, 478)], width: 14))
        // 東北向道路
        out.append(RoadSpec(points: quad(WPoint(250, 346), WPoint(300, 300), WPoint(332, 232))
                            + quad(WPoint(332, 232), WPoint(364, 164), WPoint(430, 152)),
                            width: 12))
        // 北側校內道
        out.append(RoadSpec(points: [WPoint(60, 82), WPoint(340, 82)], width: 10))
        // 南側校內道
        out.append(RoadSpec(points: quad(WPoint(40, 640), WPoint(130, 660), WPoint(250, 650))
                            + quad(WPoint(250, 650), WPoint(370, 640), WPoint(410, 640)),
                            width: 12))
        return out
    }()

    /// 虛線步道
    static let footpaths: [[WPoint]] = [
        quad(WPoint(134, 220), WPoint(200, 204), WPoint(300, 178)),
        quad(WPoint(60, 410), WPoint(108, 394), WPoint(128, 372)),
        quad(WPoint(138, 560), WPoint(200, 500), WPoint(262, 480)),
        quad(WPoint(176, 296), WPoint(150, 330), WPoint(140, 360)),
        quad(WPoint(330, 240), WPoint(350, 300), WPoint(352, 340)),
        quad(WPoint(146, 640), WPoint(180, 600), WPoint(190, 560))
    ]

    // MARK: 街廓與建築

    /// 校園外的街廓
    static let cityBlocks: [RectSpec] = [
        RectSpec(x: -70, y: 0, w: 80, h: 120, radius: 6, fill: DS.mapBlock),
        RectSpec(x: -70, y: 140, w: 70, h: 160, radius: 6, fill: DS.mapBlock),
        RectSpec(x: -70, y: 330, w: 76, h: 150, radius: 6, fill: DS.mapBlock),
        RectSpec(x: -70, y: 500, w: 80, h: 200, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 385, y: 0, w: 80, h: 100, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 390, y: 120, w: 74, h: 130, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 385, y: 270, w: 80, h: 90, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 385, y: 380, w: 80, h: 120, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 388, y: 520, w: 76, h: 180, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 20, y: -90, w: 120, h: 80, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 160, y: -90, w: 110, h: 80, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 290, y: -90, w: 120, h: 80, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 20, y: 700, w: 150, h: 90, radius: 6, fill: DS.mapBlock),
        RectSpec(x: 200, y: 700, w: 190, h: 90, radius: 6, fill: DS.mapBlock)
    ]

    /// 校園範圍
    static let campusGround = RectSpec(x: 14, y: 60, w: 362, h: 640, radius: 26, fill: DS.mapCampus)

    /// 綠地
    static let parks: [RectSpec] = [
        RectSpec(x: 30, y: 420, w: 92, h: 200, radius: 22, fill: DS.mapPark),
        RectSpec(x: 268, y: 70, w: 96, h: 92, radius: 26, fill: DS.mapPark),
        RectSpec(x: 170, y: 520, w: 160, h: 110, radius: 24, fill: DS.mapPark),
        RectSpec(x: 300, y: 600, w: 60, h: 70, radius: 18, fill: DS.mapPark)
    ]

    /// 紀念館前的廣場（答案就在這裡）
    static let plaza = RectSpec(x: 186, y: 234, w: 120, h: 66, radius: 12, fill: DS.mapPlaza)

    /// 一般建築
    static let buildings: [RectSpec] = [
        RectSpec(x: 36, y: 100, w: 86, h: 56), RectSpec(x: 36, y: 176, w: 70, h: 70),
        RectSpec(x: 150, y: 94, w: 74, h: 52), RectSpec(x: 238, y: 92, w: 60, h: 44),
        RectSpec(x: 150, y: 160, w: 40, h: 30), RectSpec(x: 30, y: 270, w: 80, h: 66),
        RectSpec(x: 300, y: 372, w: 64, h: 52), RectSpec(x: 300, y: 452, w: 60, h: 70),
        RectSpec(x: 180, y: 376, w: 74, h: 56), RectSpec(x: 178, y: 436, w: 64, h: 50),
        RectSpec(x: 344, y: 160, w: 28, h: 60)
    ]

    /// 丘逢甲紀念館
    static let memorialHall = RectSpec(x: 205, y: 192, w: 68, h: 40, fill: DS.mapHall)

    /// 水池
    static let pond = (center: WPoint(76, 520), rx: 34.0, ry: 22.0)

    // MARK: 樹

    static let trees: [TreeSpec] = {
        var g = SeededRandom(seed: 21)
        var out: [TreeSpec] = []
        func scatter(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ n: Int) {
            for _ in 0..<n {
                out.append(TreeSpec(p: WPoint(g.next(x, x + w), g.next(y, y + h)),
                                    r: g.next(4, 8),
                                    colorIndex: Int(g.next(0, 3)) % 3))
            }
        }
        scatter(36, 426, 80, 188, 26)
        scatter(274, 76, 84, 80, 12)
        scatter(176, 526, 148, 98, 22)
        scatter(306, 606, 48, 58, 8)
        scatter(140, 372, 160, 14, 8)
        scatter(190, 300, 120, 10, 5)
        scatter(30, 166, 80, 8, 4)
        return out
    }()

    // MARK: 文字標籤

    static let labels: [LabelSpec] = [
        LabelSpec(text: "丘逢甲紀念館", p: WPoint(239, 182), color: DS.ink, size: 12, bold: true),
        LabelSpec(text: "水池", p: WPoint(76, 560), color: Color(hex: 0x4F7F9A), size: 11, bold: false),
        LabelSpec(text: "草地", p: WPoint(76, 602), color: Color(hex: 0x5B7F3E), size: 11, bold: false),
        LabelSpec(text: "綠地", p: WPoint(250, 582), color: Color(hex: 0x5B7F3E), size: 11, bold: false)
    ]

    // MARK: 工具

    /// 取樣二次貝茲曲線，把彎曲的路變成折線
    static func quad(_ p0: WPoint, _ c: WPoint, _ p1: WPoint, steps: Int = 14) -> [WPoint] {
        (0...steps).map { i -> WPoint in
            let t = Double(i) / Double(steps)
            let mt = 1 - t
            return WPoint(mt * mt * p0.x + 2 * mt * t * c.x + t * t * p1.x,
                          mt * mt * p0.y + 2 * mt * t * c.y + t * t * p1.y)
        }
    }

    /// 產生一個有點不規則的橢圓形多邊形，當作預設範圍
    static func ellipsePolygon(center: WPoint, rx: Double, ry: Double,
                               points: Int, wobble: Double) -> [WPoint] {
        var g = SeededRandom(seed: 7)
        var out: [WPoint] = []
        for i in 0..<points {
            let a = Double(i) / Double(points) * 2 * Double.pi
            let w = g.next(-wobble, wobble)
            out.append(WPoint(center.x + cos(a) * (rx + w),
                              center.y + sin(a) * (ry + w)))
        }
        return out
    }
}
