//
//  ResultViews.swift
//  畫尋樂 DrawSeek
//
//  14 本回合結果　15 總排行
//

import SwiftUI
import UIKit

// MARK: - 14 本回合結果

struct RoundResultView: View {
    @EnvironmentObject var game: GameStore
    @State private var revealRate: Double = 0
    @State private var revealGain: Double = 0
    @State private var confetti = false

    private var iAmSetter: Bool { game.iAmSetter }

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    NavBar(title: "本回合結果", trailingSymbol: "square.and.arrow.up",
                           onBack: { game.showScoreboard() }, onTrailing: {})
                    myVerdict
                    answerCard
                    rateCard
                    Spacer(minLength: 10)
                }
                .padding(.bottom, 90)
            }

            VStack {
                Spacer()
                BigButton(title: "查看總排行") { game.showScoreboard() }
                    .padding(.horizontal, DS.pad)
                    .padding(.bottom, 10)
                    .background(
                        LinearGradient(colors: [DS.bg.opacity(0), DS.bg, DS.bg],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: 110)
                            .ignoresSafeArea(edges: .bottom)
                    )
            }

            if confetti { ConfettiView(active: confetti) }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.1).delay(0.25)) {
                revealRate = game.hitRate
                revealGain = Double(game.setterGain)
            }
            let worthCelebrating = iAmSetter ? game.setterGain >= 70 : game.iGuessedRight
            if worthCelebrating {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { confetti = true }
            }
        }
    }

    // MARK: 我的結果

    @ViewBuilder
    private var myVerdict: some View {
        if iAmSetter {
            verdictBanner(symbol: "pencil",
                          text: "你這題讓 \(Int((game.hitRate * 100).rounded()))% 的人找到",
                          gain: game.setterGain,
                          good: game.setterGain >= 50)
        } else {
            verdictBanner(symbol: game.iGuessedRight ? "checkmark" : "xmark",
                          text: game.iGuessedRight ? "你猜對了！" : "這次沒找到，下次再來",
                          gain: game.iGuessedRight ? Scoring.correctGuessPoints : 0,
                          good: game.iGuessedRight)
        }
    }

    private func verdictBanner(symbol: String, text: String, gain: Int, good: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 20, weight: .bold))
            Text(text).font(.ui(18, .bold))
            Spacer(minLength: 0)
            Text("+\(gain)").font(.mono(18, .bold))
        }
        .foregroundColor(good ? DS.grnD : DS.sec)
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(RoundedRectangle(cornerRadius: 18).fill(good ? DS.grnT : DS.group))
        .padding(.horizontal, DS.pad)
        .appearUp(0)
    }

    // MARK: 謎底揭曉

    private var answerCard: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let img = game.puzzle?.photos.first {
                    Image(uiImage: img).resizable().scaledToFill()
                } else if let sample = PhotoSource.sample {
                    Image(uiImage: sample).resizable().scaledToFill()
                } else {
                    DS.group
                }
            }
            .frame(height: 230)
            .frame(maxWidth: .infinity)
            .clipped()

            LinearGradient(colors: [.clear, .black.opacity(0.78)],
                           startPoint: .center, endPoint: .bottom)
                .frame(height: 130)
                .frame(maxWidth: .infinity, alignment: .bottom)

            VStack(alignment: .leading, spacing: 2) {
                Text("謎底").font(.ui(13)).foregroundColor(.white.opacity(0.9))
                Text(game.puzzle?.title ?? "謎底")
                    .font(.ui(26, .bold)).foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)

            VStack {
                HStack {
                    Chip(text: "\(game.setter?.name ?? "出題者")拍的謎底", bg: .white.opacity(0.94))
                    Spacer()
                }
                Spacer()
            }
            .padding(14)
        }
        .frame(height: 230)
        .clipShape(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
        .padding(.horizontal, DS.pad)
        .appearUp(0.08)
    }

    // MARK: 猜對率

    private var rateCard: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("猜對率").font(.ui(14, .semibold)).foregroundColor(DS.sec)
                    CountingText(value: revealRate * 100, suffix: "%",
                                 font: .mono(40, .bold), color: DS.ink)
                    Text("\(game.seekers.count) 人裡有 \(correctCount) 人猜對")
                        .font(.ui(14)).foregroundColor(DS.sec)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 8) {
                        if let s = game.setter {
                            AvatarView(name: s.name, colorIndex: s.colorIndex, size: 26)
                        }
                        Text("出題者得分").font(.ui(14, .semibold)).foregroundColor(DS.ink)
                    }
                    CountingText(value: revealGain, suffix: "",
                                 font: .mono(34, .bold), color: DS.grnD)
                    Text(gainComment).font(.ui(12)).foregroundColor(DS.sec)
                }
            }

            rateBar
            guesserStrip
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous).fill(Color.white))
        .padding(.horizontal, DS.pad)
        .appearUp(0.16)
    }

    private var correctCount: Int {
        game.submissions.values.filter { $0.correct }.count
    }

    private var gainComment: String {
        switch game.setterGain {
        case 90...: return "最接近 50%，滿分"
        case 60..<90: return "很接近理想難度"
        case 30..<60: return "難度有點偏掉了"
        default: return "太簡單或太難了"
        }
    }

    private var rateBar: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xE7E1D3))
                    Capsule().fill(DS.grn)
                        .frame(width: geo.size.width * 0.2)
                        .offset(x: geo.size.width * 0.4)
                    Circle()
                        .fill(Color.white)
                        .overlay(Circle().stroke(DS.ink, lineWidth: 4))
                        .frame(width: 24, height: 24)
                        .offset(x: geo.size.width * CGFloat(revealRate) - 12)
                }
            }
            .frame(height: 14)

            HStack {
                Text("0%").font(.ui(12)).foregroundColor(DS.sec)
                Spacer()
                Text("50%").font(.ui(12)).foregroundColor(DS.sec)
                Spacer()
                Text("100%").font(.ui(12)).foregroundColor(DS.sec)
            }
        }
        .padding(.top, 4)
    }

    private var guesserStrip: some View {
        HStack(spacing: 4) {
            ForEach(game.seekers) { p in
                let correct = game.submissions[p.id]?.correct ?? false
                VStack(spacing: 6) {
                    ZStack(alignment: .bottomTrailing) {
                        AvatarView(name: p.name, colorIndex: p.colorIndex, size: 44)
                        ZStack {
                            Circle().fill(correct ? DS.grn : DS.acc)
                            Image(systemName: correct ? "checkmark" : "xmark")
                                .font(.system(size: 10, weight: .black)).foregroundColor(.white)
                        }
                        .frame(width: 19, height: 19)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .offset(x: 2, y: 2)
                    }
                    Text(p.isMe ? "\(p.name)（你）" : p.name)
                        .font(.ui(13, .semibold)).foregroundColor(DS.ink)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - 15 總排行

struct ScoreboardView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "總排行", trailingText: "第 \(game.round) 回合",
                   onBack: { game.go(.roundResult) })

            rankingList
            nextSetterCard
            TipCard(text: "猜對率越接近 50%，出題者得分越高；太簡單或太難都會變低。")
                .padding(.horizontal, DS.pad)

            Spacer(minLength: 0)

            BigButton(title: "下一回合") { game.nextRound() }
                .padding(.horizontal, DS.pad)
            BigButton(title: "結束遊戲", kind: .plain, height: 38) { game.endGame() }
                .padding(.horizontal, DS.pad)
        }
        .padding(.bottom, 10)
    }

    private var rankingList: some View {
        CardGroup {
            ForEach(Array(game.ranking.enumerated()), id: \.element.id) { pair in
                if pair.offset > 0 { HairLine() }
                scoreRow(rank: rankNumber(for: pair.offset), player: pair.element)
                    .appearUp(Double(pair.offset) * 0.06)
            }
        }
        .padding(.horizontal, DS.pad)
    }

    /// 同分同名次
    private func rankNumber(for index: Int) -> Int {
        let list = game.ranking
        guard index > 0 else { return 1 }
        var rank = 1
        for i in 1...index {
            if list[i].score != list[i - 1].score { rank = i + 1 }
        }
        return rank
    }

    private func scoreRow(rank: Int, player: Player) -> some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.mono(17, .bold)).foregroundColor(DS.sec)
                .frame(width: 22, alignment: .leading)
            AvatarView(name: player.name, colorIndex: player.colorIndex, size: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text(player.isMe ? "\(player.name)（你）" : player.name)
                    .font(.ui(17, player.isMe ? .bold : .semibold)).foregroundColor(DS.ink)
                gainChip(player)
            }
            Spacer(minLength: 4)
            Text("\(player.score)").font(.mono(22, .bold)).foregroundColor(DS.ink)
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
        .background(player.isMe ? DS.yelT.opacity(0.8) : Color.white)
    }

    @ViewBuilder
    private func gainChip(_ player: Player) -> some View {
        if player.id == game.setterID {
            Chip(text: "出題 +\(player.lastGain)", bg: DS.yelT)
        } else if player.lastGain > 0 {
            Chip(text: "猜對 +\(player.lastGain)", bg: DS.grnT, fg: DS.grnD)
        } else {
            Chip(text: "猜錯 +0", bg: DS.group, fg: DS.sec)
        }
    }

    private var nextSetterCard: some View {
        HStack(spacing: 12) {
            if let n = game.nextSetter {
                AvatarView(name: n.name, colorIndex: n.colorIndex, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("下一回合出題者").font(.ui(13)).foregroundColor(DS.sec)
                    Text(n.name).font(.ui(18, .bold)).foregroundColor(DS.ink)
                }
            }
            Spacer(minLength: 0)
            Chip(text: "第 \(game.round + 1) 回合", bg: DS.group)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: DS.rCard).fill(Color.white))
        .padding(.horizontal, DS.pad)
    }
}
