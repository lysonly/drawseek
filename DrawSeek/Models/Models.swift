//
//  Models.swift
//  畫尋樂 DrawSeek
//
//  遊戲資料模型與計分規則。
//

import SwiftUI
import UIKit

// MARK: - 玩家

struct Player: Identifiable, Equatable {
    let id: UUID
    var name: String
    var colorIndex: Int
    var isHost: Bool = false
    var isMe: Bool = false
    var score: Int = 0
    /// 本回合拿到幾分（結果頁顯示 +10 / +100 用）
    var lastGain: Int = 0

    static func == (a: Player, b: Player) -> Bool { a.id == b.id }

    /// 名字已經是「你」的話就不再重複標記
    var displayName: String {
        (isMe && name != "你") ? "\(name)（你）" : name
    }
    var needsMeChip: Bool { isMe && name != "你" }
}

// MARK: - 題目

struct Puzzle {
    var setterID: UUID
    var polygon: [WPoint]
    /// 謎底的真實位置，只有出題者知道
    var answer: WPoint
    /// 出題者拍的照片，揭曉前不公開
    var photos: [UIImage]
    /// 出題者畫的圖，這是猜題者唯一的線索
    var sketch: Sketch
    /// 揭曉時顯示的文字，例如「丘逢甲紀念館前的飛機」
    var title: String
}

// MARK: - 作答

struct Submission: Identifiable {
    var id: UUID { playerID }
    var playerID: UUID
    var location: WPoint
    var correct: Bool
    var photo: UIImage?
}

// MARK: - 範圍投票

enum VoteChoice {
    case accept, reject
}

// MARK: - 計分規則
//
// 猜題者：猜對 +10。
// 出題者：猜對率越接近 50% 分數越高，0% 或 100% 都是 0 分。
//        公式 100 × (1 − 2 × |猜對率 − 0.5|)
//        例如 50% → 100 分、25% 或 75% → 50 分、0% 或 100% → 0 分。

enum Scoring {
    static let correctGuessPoints = 10
    static let setterMaxPoints = 100

    /// 判定猜對的距離門檻（公尺）
    static let hitRadius: Double = 30

    static func setterPoints(hitRate: Double) -> Int {
        let v = Double(setterMaxPoints) * (1 - 2 * abs(hitRate - 0.5))
        return Int(max(0, v).rounded())
    }

    /// 範圍越大越難找，用面積推估「其他玩家」的猜中機率
    /// 讓模擬出來的結果和玩家的操作有關聯，不是純亂數。
    static func botHitProbability(area: Double) -> Double {
        let p = 1.15 - area / 55_000.0
        return min(max(p, 0.12), 0.94)
    }

    /// 給出題者的即時建議文字
    static func rangeAdvice(area: Double) -> (text: String, good: Bool) {
        switch area {
        case ..<8_000:
            return ("範圍偏小，可能大家都找得到，分數會變低", false)
        case 8_000..<45_000:
            return ("大小剛好，有機會讓一半的人找到", true)
        default:
            return ("範圍偏大，可能太少人找得到，分數會變低", false)
        }
    }
}

// MARK: - 遊戲階段

enum Phase: Hashable {
    case launch            // 01 開始畫面
    case permission        // 02 定位說明
    case hostRoom          // 03 房主：建立房間
    case joinRoom          // 04 成員：輸入代碼
    case lobby             // 05 成員：等候室
    case pickSetter        // 06 選出題者

    case setterDrawRange   // 07 出題者：圈選範圍
    case setterWaitVotes   // 07b 出題者：等大家投票
    case setterShoot       // 09 出題者：拍謎底
    case setterDraw        // 10 出題者：畫謎底
    case setterWait        // 11 出題者：等待結果

    case seekerVote        // 08 成員：確認範圍
    case seekerWaitPuzzle  // 08b 等出題者準備題目
    case seekerGo          // 12 猜題者：前往範圍
    case seekerShoot       // 13 猜題者：拍下答案
    case seekerWaitOthers  // 13b 等其他人提交

    case roundResult       // 14 本回合結果
    case scoreboard        // 15 總排行
}

// MARK: - 設定

enum AppConfig {
    /// 預設開啟展示模式：用模擬定位，方便在模擬機上完整體驗。
    /// 要在真機上用真實 GPS，把這個改成 false。
    static let useRealLocationByDefault = false

    /// 地圖原點對應的真實經緯度（逢甲大學附近），換成真實定位時會用到
    static let originLatitude = 24.1792
    static let originLongitude = 120.6469
}
