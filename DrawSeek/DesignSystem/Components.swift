//
//  Components.swift
//  畫尋樂 DrawSeek
//
//  共用元件：按鈕、標籤、卡片、列、頭像、導覽列、底部面板。
//  依照 iOS HIG：可點擊區域至少 44pt、內距 16~20pt、字級層次分明。
//

import SwiftUI

// MARK: - 按壓回饋

/// 所有按鈕共用的按壓動畫（縮小一點點，手感明確）
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - 主要按鈕

enum BtnKind {
    case primary, secondary, disabled, plain
}

struct BigButton: View {
    var title: String
    var kind: BtnKind = .primary
    var symbol: String? = nil
    var height: CGFloat = 54
    var action: () -> Void

    private var fg: Color {
        switch kind {
        case .primary: return .white
        case .secondary: return DS.ink
        case .disabled: return Color(hex: 0x5E594E)
        case .plain: return DS.acc
        }
    }

    private var bg: Color {
        switch kind {
        case .primary: return DS.acc
        case .secondary: return Color(hex: 0xECE6D8)
        case .disabled: return Color(hex: 0xE7E1D3)
        case .plain: return .clear
        }
    }

    var body: some View {
        Button(action: {
            guard kind != .disabled else { return }
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if let symbol = symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                }
                Text(title).font(.ui(17, .bold))
            }
            .foregroundColor(fg)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(RoundedRectangle(cornerRadius: DS.rButton).fill(bg))
        }
        .buttonStyle(PressStyle())
        .disabled(kind == .disabled)
    }
}

// MARK: - 小標籤

struct Chip: View {
    var text: String
    var bg: Color = DS.group
    var fg: Color = DS.ink
    var symbol: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let symbol = symbol {
                Image(systemName: symbol).font(.system(size: 11, weight: .bold))
            }
            Text(text).font(.ui(12, .semibold))
        }
        .foregroundColor(fg)
        .padding(.horizontal, 9)
        .frame(height: 23)
        .background(RoundedRectangle(cornerRadius: 8).fill(bg))
    }
}

// MARK: - 白色卡片群組

struct CardGroup<Content: View>: View {
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        VStack(spacing: 0) { content }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: DS.rCard, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
    }
}

struct HairLine: View {
    var inset: CGFloat = 16
    var body: some View {
        Rectangle().fill(DS.hair).frame(height: 1).padding(.leading, inset)
    }
}

// MARK: - 圓形圖示

struct IconCircle: View {
    var symbol: String
    var bg: Color
    var fg: Color = DS.ink
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(bg)
            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundColor(fg)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 列

/// 一般資訊列：左圖示、標題、副標、右邊文字
struct IconRow: View {
    var symbol: String
    var bg: Color
    var fg: Color = DS.ink
    var title: String
    var subtitle: String? = nil
    var trailing: String? = nil
    var trailingColor: Color = DS.sec
    var minHeight: CGFloat = 60

    var body: some View {
        HStack(spacing: 14) {
            IconCircle(symbol: symbol, bg: bg, fg: fg)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.ui(16, .semibold)).foregroundColor(DS.ink)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.ui(14))
                        .foregroundColor(DS.sec)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if let trailing = trailing {
                Text(trailing).font(.ui(14, .semibold)).foregroundColor(trailingColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: minHeight)
    }
}

/// 打勾列（確認清單用）
struct CheckRow: View {
    var title: String
    var subtitle: String? = nil
    var body: some View {
        IconRow(symbol: "checkmark", bg: DS.grnT, fg: DS.grnD,
                title: title, subtitle: subtitle, minHeight: 54)
    }
}

// MARK: - 頭像

struct AvatarView: View {
    var name: String
    var colorIndex: Int
    var size: CGFloat = 40
    var ring: Bool = false

    private var initial: String {
        String(name.prefix(1))
    }

    var body: some View {
        ZStack {
            Circle().fill(DS.avatarColors[colorIndex % DS.avatarColors.count])
            Text(initial)
                .font(.ui(size * 0.42, .bold))
                .foregroundColor(DS.ink)
        }
        .frame(width: size, height: size)
        .overlay(
            Circle().stroke(Color.white, lineWidth: ring ? 3 : 0)
        )
        .overlay(
            Circle().stroke(DS.acc, lineWidth: ring ? 2.5 : 0).padding(-3)
        )
    }
}

// MARK: - 導覽列

struct NavBar: View {
    var title: String
    var trailingText: String? = nil
    var trailingSymbol: String? = nil
    var backSymbol: String = "chevron.left"
    var onBack: (() -> Void)? = nil
    var onTrailing: (() -> Void)? = nil

    var body: some View {
        HStack {
            Group {
                if let onBack = onBack {
                    Button(action: { Haptics.tap(); onBack() }) {
                        roundIcon(backSymbol)
                    }
                    .buttonStyle(PressStyle())
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .frame(width: 78, alignment: .leading)

            Spacer(minLength: 4)
            Text(title).font(.ui(18, .bold)).foregroundColor(DS.ink)
            Spacer(minLength: 4)

            Group {
                if let t = trailingText {
                    Text(t).font(.ui(15, .semibold)).foregroundColor(DS.sec)
                        .lineLimit(1).minimumScaleFactor(0.8)
                } else if let s = trailingSymbol {
                    Button(action: { Haptics.tap(); onTrailing?() }) { roundIcon(s) }
                        .buttonStyle(PressStyle())
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .frame(width: 78, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
    }

    private func roundIcon(_ s: String) -> some View {
        ZStack {
            Circle().fill(Color.white).shadow(color: .black.opacity(0.1), radius: 3, y: 1)
            Image(systemName: s).font(.system(size: 18, weight: .semibold)).foregroundColor(DS.ink)
        }
        .frame(width: 44, height: 44)
    }
}

// MARK: - 步驟條

struct StepBar: View {
    var current: Int
    var total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i < current ? DS.acc : Color(hex: 0xDDD6C5))
                    .frame(height: 4)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: current)
    }
}

// MARK: - 底部面板

/// 只有上方兩角是圓的形狀（iOS 16 沒有 UnevenRoundedRectangle，自己畫）
struct TopRoundedShape: Shape {
    var radius: CGFloat = 28
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = min(radius, rect.width / 2)
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r,
                 startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r,
                 startAngle: .degrees(270), endAngle: .degrees(360), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct BottomSheet<Content: View>: View {
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        VStack(spacing: 12) {
            Capsule().fill(Color(hex: 0xD5CFC0)).frame(width: 36, height: 5).padding(.top, 8)
            content
        }
        .padding(.horizontal, DS.pad)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(
            TopRoundedShape()
                .fill(Color.white)
                .shadow(color: .black.opacity(0.14), radius: 16, y: -4)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - 浮在地圖上的小圓鈕 / 膠囊

struct MapPill: View {
    var text: String
    var symbol: String? = nil
    var bg: Color = Color.white.opacity(0.94)
    var fg: Color = DS.ink

    var body: some View {
        HStack(spacing: 7) {
            if let symbol = symbol {
                Image(systemName: symbol).font(.system(size: 14, weight: .bold))
            }
            Text(text).font(.ui(14, .semibold))
        }
        .foregroundColor(fg)
        .padding(.horizontal, 15)
        .frame(height: 38)
        .background(Capsule().fill(bg))
        .shadow(color: .black.opacity(0.14), radius: 10, y: 2)
    }
}

struct MapRoundButton: View {
    var symbol: String
    var tint: Color = DS.ink
    var action: () -> Void

    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            ZStack {
                Circle().fill(Color.white.opacity(0.92))
                Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).foregroundColor(tint)
            }
            .frame(width: 44, height: 44)
            .shadow(color: .black.opacity(0.14), radius: 10, y: 2)
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - 提示小卡

struct TipCard: View {
    var symbol: String = "lightbulb"
    var text: String
    var bold: String? = nil
    var bg: Color = DS.yelT

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundColor(DS.ink)
            VStack(alignment: .leading, spacing: 2) {
                if let bold = bold {
                    Text(bold).font(.ui(14, .bold)).foregroundColor(DS.ink)
                }
                Text(text).font(.ui(14)).foregroundColor(DS.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 14).fill(bg))
    }
}
