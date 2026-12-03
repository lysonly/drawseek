//
//  Palette.swift
//  畫尋樂 DrawSeek
//
//  設計系統：顏色、字體、間距。
//  全專案只從這裡取色，不在畫面裡寫死顏色值。
//

import SwiftUI

extension Color {
    /// 用十六進位色碼建立顏色，例如 Color(hex: 0xC93F22)
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Design System：整個 App 的視覺語彙
enum DS {

    // MARK: 文字與底色
    static let ink = Color(hex: 0x1D1B16)      // 主要文字
    static let sec = Color(hex: 0x6B665A)      // 次要文字
    static let ter = Color(hex: 0x8F897A)      // 提示文字
    static let bg = Color(hex: 0xF7F3EA)       // 畫面底色（紙感）
    static let group = Color(hex: 0xF2EDE2)    // 淺色標籤底
    static let hair = Color(hex: 0x1D1B16, alpha: 0.10)   // 分隔線

    // MARK: 主色（紅）
    static let acc = Color(hex: 0xC93F22)
    static let accT = Color(hex: 0xFBE4DC)     // 淡
    static let accD = Color(hex: 0xA8321A)     // 深

    // MARK: 輔助色
    static let yel = Color(hex: 0xFFD84D)
    static let yelT = Color(hex: 0xFFF3C4)
    static let blu = Color(hex: 0x2F6FDE)
    static let bluT = Color(hex: 0xE3EDFC)
    static let grn = Color(hex: 0x2E8B57)
    static let grnT = Color(hex: 0xDDF1E4)
    static let grnD = Color(hex: 0x1F6B41)

    // MARK: 地圖用色
    static let mapGround = Color(hex: 0xEEE8D9)
    static let mapCampus = Color(hex: 0xF7F3E7)
    static let mapBlock = Color(hex: 0xE6DFCB)
    static let mapBuilding = Color(hex: 0xE4DCC6)
    static let mapBuildingEdge = Color(hex: 0xCDC3A8)
    static let mapHall = Color(hex: 0xEBD8A4)
    static let mapPark = Color(hex: 0xD3E6B9)
    static let mapWater = Color(hex: 0xBDDFEE)
    static let mapRoad = Color.white
    static let mapRoadCasing = Color(hex: 0xD8CFB7)
    static let mapPath = Color(hex: 0xDCD3BB)
    static let mapPlaza = Color(hex: 0xFAF6EA)

    static let treeColors: [Color] = [
        Color(hex: 0xA9CC85), Color(hex: 0x9DC27A), Color(hex: 0xB6D595)
    ]

    /// 玩家頭像底色
    static let avatarColors: [Color] = [
        Color(hex: 0xF9D6C9), Color(hex: 0xD6E5F9), Color(hex: 0xDDEFD2),
        Color(hex: 0xF6E3A8), Color(hex: 0xE4D6F3), Color(hex: 0xCDE7E4)
    ]

    /// 畫筆顏色（出題者畫圖時可選）
    static let penColors: [Color] = [
        Color(hex: 0x1D1B16), Color(hex: 0xC93F22), Color(hex: 0x2F6FDE), Color(hex: 0x3FA15C)
    ]

    // MARK: 圓角與間距
    static let rCard: CGFloat = 20
    static let rLarge: CGFloat = 28
    static let rButton: CGFloat = 16
    static let pad: CGFloat = 20
}

extension Font {
    /// 一般文字（系統字，中文會自動用蘋方）
    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    /// 等寬數字：計時、分數、房間代碼
    static func mono(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
    /// 標題用襯線字（Logo）
    static func brand(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .serif)
    }
}
