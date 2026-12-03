//
//  GeoMath.swift
//  畫尋樂 DrawSeek
//
//  地理運算：距離、點是否在多邊形內、面積。
//
//  座標說明：
//  App 內部一律用「公尺平面座標」WPoint(x, y) 計算，x 向東、y 向南。
//  真實 GPS 進來時，用 GeoMath.project(...) 轉成公尺座標再運算；
//  這樣換成真機定位時，遊戲邏輯一行都不用改。
//

import Foundation
import CoreLocation

/// 公尺平面座標上的一個點
struct WPoint: Equatable, Hashable {
    var x: Double
    var y: Double
    init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
}

enum GeoMath {

    /// 兩點距離（公尺）
    static func distance(_ a: WPoint, _ b: WPoint) -> Double {
        let dx = a.x - b.x
        let dy = a.y - b.y
        return (dx * dx + dy * dy).squareRoot()
    }

    /// 射線法判斷點是否在多邊形內
    static func contains(_ polygon: [WPoint], _ p: WPoint) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let a = polygon[i]
            let b = polygon[j]
            if (a.y > p.y) != (b.y > p.y) {
                let t = (p.y - a.y) / (b.y - a.y)
                if p.x < a.x + t * (b.x - a.x) { inside.toggle() }
            }
            j = i
        }
        return inside
    }

    /// 多邊形面積（平方公尺），用鞋帶公式
    static func area(_ polygon: [WPoint]) -> Double {
        guard polygon.count >= 3 else { return 0 }
        var sum = 0.0
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            sum += (polygon[j].x + polygon[i].x) * (polygon[j].y - polygon[i].y)
            j = i
        }
        return abs(sum) / 2.0
    }

    /// 多邊形重心（取頂點平均，夠用且穩定）
    static func centroid(_ polygon: [WPoint]) -> WPoint {
        guard !polygon.isEmpty else { return WPoint(0, 0) }
        let sx = polygon.reduce(0.0) { $0 + $1.x }
        let sy = polygon.reduce(0.0) { $0 + $1.y }
        return WPoint(sx / Double(polygon.count), sy / Double(polygon.count))
    }

    /// 多邊形的外接矩形
    static func bounds(_ polygon: [WPoint]) -> (min: WPoint, max: WPoint) {
        guard let first = polygon.first else { return (WPoint(0, 0), WPoint(0, 0)) }
        var lo = first, hi = first
        for p in polygon {
            lo.x = Swift.min(lo.x, p.x); lo.y = Swift.min(lo.y, p.y)
            hi.x = Swift.max(hi.x, p.x); hi.y = Swift.max(hi.y, p.y)
        }
        return (lo, hi)
    }

    /// 簡化路徑：相鄰太近的點就丟掉，手指圈出來的線才不會有幾百個點
    static func simplify(_ points: [WPoint], minGap: Double = 4) -> [WPoint] {
        var out: [WPoint] = []
        for p in points {
            if let last = out.last, distance(last, p) < minGap { continue }
            out.append(p)
        }
        return out
    }

    /// 把一圈點收尾成封閉多邊形
    static func close(_ points: [WPoint]) -> [WPoint] {
        guard points.count >= 3 else { return points }
        var out = points
        if let f = out.first, let l = out.last, distance(f, l) > 1 {
            out.append(f)
        }
        return out
    }

    // MARK: - 真實 GPS ↔ 公尺平面
    // 換成真機定位時用這兩個函式，其餘遊戲邏輯不變。

    /// 以 origin 為原點，把經緯度投影成公尺座標
    static func project(_ coord: CLLocationCoordinate2D, origin: CLLocationCoordinate2D) -> WPoint {
        let metersPerLat = 111_320.0
        let metersPerLon = 111_320.0 * cos(origin.latitude * .pi / 180)
        return WPoint((coord.longitude - origin.longitude) * metersPerLon,
                      (origin.latitude - coord.latitude) * metersPerLat)
    }

    /// 公尺座標轉回經緯度
    static func unproject(_ p: WPoint, origin: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        let metersPerLat = 111_320.0
        let metersPerLon = 111_320.0 * cos(origin.latitude * .pi / 180)
        return CLLocationCoordinate2D(latitude: origin.latitude - p.y / metersPerLat,
                                      longitude: origin.longitude + p.x / metersPerLon)
    }
}
