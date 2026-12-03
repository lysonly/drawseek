//
//  RangeViews.swift
//  畫尋樂 DrawSeek
//
//  07 出題者：圈選範圍　07b 等待投票　08 成員：確認範圍　08b 等出題者
//

import SwiftUI

// MARK: - 地圖畫面的共用外框

struct MapScaffold<Top: View, Sheet: View>: View {
    var map: GameMapView
    private let top: Top
    private let sheet: Sheet
    var mapButtons: AnyView? = nil

    init(map: GameMapView,
         mapButtons: AnyView? = nil,
         @ViewBuilder top: () -> Top,
         @ViewBuilder sheet: () -> Sheet) {
        self.map = map
        self.mapButtons = mapButtons
        self.top = top()
        self.sheet = sheet()
    }

    var body: some View {
        ZStack(alignment: .top) {
            map.ignoresSafeArea()

            VStack(spacing: 10) {
                top
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)

            if let buttons = mapButtons {
                HStack {
                    Spacer()
                    buttons
                }
                .padding(.trailing, 16)
                .padding(.top, 120)
            }

            VStack(spacing: 0) {
                Spacer()
                sheet
            }
        }
    }
}

// MARK: - 07 出題者：圈選範圍

struct SetterDrawRangeView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        MapScaffold(
            map: GameMapView(center: mapCenter,
                             metersAcross: 330,
                             mode: .lasso,
                             polygon: game.polygon,
                             me: game.myLocation,
                             trail: game.trail,
                             onLassoFinished: { game.setPolygon($0) }),
            mapButtons: AnyView(mapButtons),
            top: { topBar },
            sheet: { sheet }
        )
    }

    private var mapCenter: WPoint {
        game.polygon.isEmpty ? WPoint(game.myLocation.x, game.myLocation.y - 40)
                             : GeoMath.centroid(game.polygon)
    }

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                MapRoundButton(symbol: "chevron.left") { game.go(.pickSetter) }
                Spacer()
                MapPill(text: "1 / 3　圈範圍")
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            MapPill(text: game.polygon.isEmpty ? "用手指在地圖上圈出範圍" : "可以再圈一次，會換成新的範圍",
                    symbol: "hand.draw")
        }
    }

    private var mapButtons: some View {
        VStack(spacing: 10) {
            MapRoundButton(symbol: "location", tint: DS.blu) { }
            if game.demoMode {
                MapRoundButton(symbol: "wand.and.stars") {
                    game.setPolygon(CampusWorld.defaultRange)
                    game.walk(to: CampusWorld.answerSpot)
                }
            }
        }
    }

    private var sheet: some View {
        BottomSheet {
            HStack(spacing: 12) {
                IconCircle(symbol: "pencil", bg: DS.yelT)
                VStack(alignment: .leading, spacing: 1) {
                    Text("圈出遊玩範圍").font(.ui(19, .bold)).foregroundColor(DS.ink)
                    Text("你是本回合的出題者").font(.ui(14)).foregroundColor(DS.sec)
                }
                Spacer(minLength: 0)
            }

            TipCard(text: advice.text, bold: advice.good ? nil : "提醒",
                    bg: advice.good ? DS.grnT : DS.yelT)

            HStack(spacing: 6) {
                Chip(text: areaText, bg: DS.group)
                Chip(text: game.polygonContainsMe ? "已包住你的位置" : "沒有包住你的位置",
                     bg: game.polygonContainsMe ? DS.grnT : DS.accT,
                     fg: game.polygonContainsMe ? DS.grnD : DS.accD)
                Spacer(minLength: 0)
            }

            HStack(spacing: 12) {
                BigButton(title: "重畫", kind: .secondary, symbol: "arrow.uturn.backward") {
                    game.clearPolygon()
                }
                .frame(width: 130)
                BigButton(title: "送出，請大家確認",
                          kind: canSubmit ? .primary : .disabled) {
                    game.submitRangeForVote()
                }
            }

            if !canSubmit {
                Text(game.polygon.count < 4 ? "先用手指圈出一個範圍" : "範圍要包住你現在的位置，你才能去拍謎底")
                    .font(.ui(13)).foregroundColor(DS.sec)
            }
        }
    }

    private var canSubmit: Bool { game.polygon.count >= 4 && game.polygonContainsMe }

    private var advice: (text: String, good: Bool) {
        game.polygon.isEmpty
            ? ("想拿高分？讓大約一半的人找得到。", true)
            : Scoring.rangeAdvice(area: game.rangeArea)
    }

    private var areaText: String {
        let km2 = game.rangeArea / 1_000_000
        return String(format: "面積 約 %.3f km²", km2)
    }
}

// MARK: - 07b 出題者：等大家投票

struct SetterWaitVotesView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        MapScaffold(
            map: GameMapView(center: GeoMath.centroid(game.polygon),
                             metersAcross: 300,
                             mode: .display,
                             polygon: game.polygon,
                             me: game.myLocation),
            top: {
                HStack {
                    Color.clear.frame(width: 44, height: 44)
                    Spacer()
                    MapPill(text: "等大家確認範圍")
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
            },
            sheet: {
                BottomSheet {
                    HStack(spacing: 12) {
                        IconCircle(symbol: "hourglass", bg: DS.bluT, fg: DS.blu)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("你的範圍送出了").font(.ui(19, .bold)).foregroundColor(DS.ink)
                            Text("過半數接受就可以去拍謎底").font(.ui(14)).foregroundColor(DS.sec)
                        }
                        Spacer(minLength: 0)
                    }
                    VoteProgress()
                    VoterStrip()
                }
            }
        )
    }
}

// MARK: - 08 成員：確認範圍

struct SeekerVoteView: View {
    @EnvironmentObject var game: GameStore

    private var iVoted: Bool {
        guard let id = game.me?.id else { return false }
        return game.votes[id] != nil
    }

    var body: some View {
        MapScaffold(
            map: GameMapView(center: GeoMath.centroid(game.polygon),
                             metersAcross: 320,
                             mode: .display,
                             polygon: game.polygon,
                             me: game.myLocation),
            top: {
                HStack {
                    Color.clear.frame(width: 44, height: 44)
                    Spacer()
                    MapPill(text: "\(game.setter?.name ?? "出題者")圈好了範圍")
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
            },
            sheet: {
                BottomSheet {
                    header
                    VoteProgress()
                    VoterStrip()
                    buttons
                    Text("不通過時，\(game.setter?.name ?? "出題者")會重新圈選")
                        .font(.ui(13)).foregroundColor(DS.sec)
                }
            }
        )
    }

    private var header: some View {
        HStack(spacing: 12) {
            if let s = game.setter {
                AvatarView(name: s.name, colorIndex: s.colorIndex, size: 44)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("要接受這個範圍嗎？").font(.ui(19, .bold)).foregroundColor(DS.ink)
                Text("通過後，\(game.setter?.name ?? "出題者")就去拍謎底")
                    .font(.ui(14)).foregroundColor(DS.sec)
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if iVoted {
            HStack(spacing: 8) {
                PulsingDots()
                Text("已送出你的選擇，等其他人")
                    .font(.ui(15, .semibold)).foregroundColor(DS.sec)
            }
            .frame(height: 54)
        } else {
            HStack(spacing: 12) {
                BigButton(title: "不接受", kind: .secondary, symbol: "xmark") {
                    game.castMyVote(.reject)
                }
                BigButton(title: "接受", kind: .primary, symbol: "checkmark") {
                    game.castMyVote(.accept)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - 投票進度

struct VoteProgress: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("已有 \(game.acceptCount) 人接受")
                    .font(.ui(16, .bold)).foregroundColor(DS.ink)
                Spacer()
                Text("過半數（\(game.majorityNeeded) / \(game.votersNeeded) 人）就通過")
                    .font(.ui(13)).foregroundColor(DS.sec)
            }
            HStack(spacing: 6) {
                ForEach(Array(0..<game.votersNeeded), id: \.self) { i in
                    Capsule()
                        .fill(i < game.acceptCount ? DS.grn : Color(hex: 0xDDD6C5))
                        .frame(height: 8)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: game.acceptCount)
        }
    }
}

// MARK: - 投票者頭像列

struct VoterStrip: View {
    @EnvironmentObject var game: GameStore

    private var voters: [Player] {
        game.players.filter { $0.id != game.setterID }
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(voters) { p in
                voterCell(p)
            }
        }
    }

    private func voterCell(_ p: Player) -> some View {
        let choice = game.votes[p.id]
        return VStack(spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                AvatarView(name: p.name, colorIndex: p.colorIndex, size: 46)
                if let c = choice {
                    ZStack {
                        Circle().fill(c == .accept ? DS.grn : DS.acc)
                        Image(systemName: c == .accept ? "checkmark" : "xmark")
                            .font(.system(size: 10, weight: .black)).foregroundColor(.white)
                    }
                    .frame(width: 19, height: 19)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .offset(x: 2, y: 2)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            Text(p.isMe ? "\(p.name)（你）" : p.name)
                .font(.ui(13, .semibold)).foregroundColor(DS.ink)
                .lineLimit(1).minimumScaleFactor(0.8)
            Text(statusText(choice))
                .font(.ui(12, .semibold))
                .foregroundColor(statusColor(choice))
        }
        .frame(maxWidth: .infinity)
    }

    private func statusText(_ c: VoteChoice?) -> String {
        switch c {
        case .accept: return "已接受"
        case .reject: return "不接受"
        case nil: return "未回應"
        }
    }

    private func statusColor(_ c: VoteChoice?) -> Color {
        switch c {
        case .accept: return DS.grnD
        case .reject: return DS.accD
        case nil: return DS.ter
        }
    }
}

// MARK: - 08b 等出題者準備題目

struct WaitPuzzleView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().fill(DS.yelT).frame(width: 110, height: 110)
                if let s = game.setter {
                    AvatarView(name: s.name, colorIndex: s.colorIndex, size: 76)
                }
            }
            .overlay(RippleView(color: DS.yel).frame(width: 110, height: 110))

            VStack(spacing: 8) {
                Text(game.waitMessage)
                    .font(.ui(22, .bold)).foregroundColor(DS.ink)
                    .multilineTextAlignment(.center)
                Text("請稍等一下，準備好就會通知你")
                    .font(.ui(15)).foregroundColor(DS.sec)
            }
            PulsingDots()
            Spacer()
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity)
    }
}
