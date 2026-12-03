//
//  Effects.swift
//  畫尋樂 DrawSeek
//
//  動態效果：震動回饋、數字跳動、彩帶、定位漣漪、流動虛線。
//

import SwiftUI
import UIKit

// MARK: - 震動回饋
// 模擬機上不會有感覺，但在真機上是「找到了」最重要的回饋之一。

enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

// MARK: - 數字跳動
// 分數、百分比從 0 數上去，讓結果頁有重量感。

struct CountingText: View, Animatable {
    var value: Double
    var suffix: String = ""
    var decimals: Int = 0
    var font: Font = .mono(40, .bold)
    var color: Color = DS.ink

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    private var label: String {
        if decimals == 0 {
            return "\(Int(value.rounded()))" + suffix
        }
        return String(format: "%.\(decimals)f", value) + suffix
    }

    var body: some View {
        Text(label).font(font).foregroundColor(color)
    }
}

// MARK: - 彩帶
// 猜對 / 出題拿滿分時灑一下，時間很短，不打擾閱讀。

private struct ConfettiPiece: Identifiable {
    let id = UUID()
    var x: CGFloat
    var delay: Double
    var color: Color
    var rotation: Double
    var size: CGFloat
}

struct ConfettiView: View {
    var active: Bool
    @State private var fall = false

    private let pieces: [ConfettiPiece] = (0..<22).map { i in
        let colors: [Color] = [DS.acc, DS.yel, DS.blu, DS.grn, Color(hex: 0xF2B48C)]
        var g = SeededRandom(seed: UInt64(i) &* 7919 &+ 13)
        return ConfettiPiece(
            x: CGFloat(g.next01()),
            delay: Double(i) * 0.025,
            color: colors[i % colors.count],
            rotation: g.next01() * 360,
            size: 6 + CGFloat(g.next01()) * 7
        )
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                ForEach(pieces) { p in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(p.color)
                        .frame(width: p.size, height: p.size * 1.6)
                        .rotationEffect(.degrees(fall ? p.rotation + 220 : p.rotation))
                        .position(x: p.x * geo.size.width,
                                  y: fall ? geo.size.height + 40 : -30)
                        .opacity(fall ? 0 : 1)
                        .animation(.easeIn(duration: 1.5).delay(p.delay), value: fall)
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: active) { on in
            if on { fall = false; DispatchQueue.main.async { fall = true } }
        }
        .onAppear {
            if active { DispatchQueue.main.async { fall = true } }
        }
    }
}

// MARK: - 定位漣漪
// 「已經在附近了」時，自己的位置點會一圈圈擴散。

struct RippleView: View {
    var color: Color = DS.acc
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(color, lineWidth: 2.5)
                    .scaleEffect(animate ? 2.6 : 0.6)
                    .opacity(animate ? 0 : 0.6)
                    .animation(
                        .easeOut(duration: 2.0).repeatForever(autoreverses: false)
                            .delay(Double(i) * 0.65),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
    }
}

// MARK: - 可重現的亂數
// 地圖上的樹木位置要每次都一樣，不能用系統亂數。

struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 2862933555777941757 &+ 3037000493 }

    mutating func nextUInt() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state >> 11
    }
    /// 0.0 ~ 1.0
    mutating func next01() -> Double {
        Double(nextUInt() % 1_000_000) / 1_000_000.0
    }
    mutating func next(_ lo: Double, _ hi: Double) -> Double {
        lo + next01() * (hi - lo)
    }
}

// MARK: - 畫面轉場

extension AnyTransition {
    /// 往前走：新畫面從右邊推進來
    static var pushForward: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .opacity.combined(with: .scale(scale: 0.97))
        )
    }
    /// 由下往上冒出來（結果類畫面）
    static var riseUp: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .bottom).combined(with: .opacity),
            removal: .opacity
        )
    }
}

// MARK: - 出場動畫
// 讓列表一列一列浮上來，不要整頁同時出現。

struct AppearUp: ViewModifier {
    var delay: Double
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 14)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.82).delay(delay)) {
                    shown = true
                }
            }
    }
}

extension View {
    func appearUp(_ delay: Double = 0) -> some View {
        modifier(AppearUp(delay: delay))
    }
}
