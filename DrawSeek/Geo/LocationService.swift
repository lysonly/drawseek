//
//  LocationService.swift
//  畫尋樂 DrawSeek
//
//  定位服務。分成兩種實作：
//
//  1. SimulatedLocationService（預設，展示模式用）
//     模擬機沒有真實 GPS，評審也不可能真的走到逢甲大學，
//     所以用「點地圖就走過去」的方式模擬移動，流程可以完整跑完。
//
//  2. RealLocationService（真機用）
//     包裝 CoreLocation，把經緯度投影成和遊戲一樣的公尺座標。
//
//  兩者都符合 LocationProviding，要切換只需改 AppConfig.useRealLocation。
//

import Foundation
import CoreLocation
import Combine

protocol LocationProviding: AnyObject {
    var current: WPoint { get }
    var publisher: AnyPublisher<WPoint, Never> { get }
    func start()
    func stop()
}

// MARK: - 模擬定位

final class SimulatedLocationService: NSObject, LocationProviding, @unchecked Sendable {

    private let subject: CurrentValueSubject<WPoint, Never>
    private var walkTask: Task<Void, Never>?

    init(start: WPoint) {
        subject = CurrentValueSubject(start)
    }

    var current: WPoint { subject.value }
    var publisher: AnyPublisher<WPoint, Never> { subject.eraseToAnyPublisher() }

    func start() {}
    func stop() { walkTask?.cancel() }

    /// 直接瞬移（展示模式的「傳送」按鈕）
    func teleport(to p: WPoint) {
        walkTask?.cancel()
        subject.send(p)
    }

    /// 用固定速度走過去，沿途連續回報位置，像真的在走路
    /// - Parameter speed: 公尺／秒，1.4 約等於正常步行
    func walk(to target: WPoint, speed: Double = 28) {
        walkTask?.cancel()
        let from = subject.value
        let total = GeoMath.distance(from, target)
        guard total > 0.5 else { subject.send(target); return }

        let duration = min(max(total / speed, 0.35), 2.2)
        let steps = max(Int(duration * 30), 6)

        walkTask = Task { @MainActor [weak self] in
            for i in 1...steps {
                if Task.isCancelled { return }
                let t = Double(i) / Double(steps)
                // 用 easeInOut 讓起步和停下比較自然
                let e = t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
                let p = WPoint(from.x + (target.x - from.x) * e,
                               from.y + (target.y - from.y) * e)
                self?.subject.send(p)
                try? await Task.sleep(nanoseconds: UInt64(duration / Double(steps) * 1_000_000_000))
            }
            self?.subject.send(target)
        }
    }
}

// MARK: - 真實定位

final class RealLocationService: NSObject, LocationProviding, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let subject: CurrentValueSubject<WPoint, Never>
    private let origin: CLLocationCoordinate2D

    /// - Parameter origin: 地圖原點的經緯度，遊戲座標 (0,0) 對應到這裡
    init(origin: CLLocationCoordinate2D, fallback: WPoint) {
        self.origin = origin
        self.subject = CurrentValueSubject(fallback)
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 2
    }

    var current: WPoint { subject.value }
    var publisher: AnyPublisher<WPoint, Never> { subject.eraseToAnyPublisher() }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        subject.send(GeoMath.project(loc.coordinate, origin: origin))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // 定位失敗時保留最後一次位置，畫面會顯示「定位中」
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        default:
            break
        }
    }
}
