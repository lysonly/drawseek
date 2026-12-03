//
//  LaunchView.swift
//  畫尋樂 DrawSeek
//
//  01 開始畫面：建立房間 / 輸入代碼加入。
//

import SwiftUI

struct LaunchView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            wordmark
            headline
            subline
            heroMap
            features
            Spacer(minLength: 8)
            demoToggle
            BigButton(title: "建立房間", kind: .primary, symbol: "plus") {
                game.tapCreateRoom()
            }
            BigButton(title: "輸入代碼加入", kind: .secondary, symbol: "person.2.fill") {
                game.tapJoinRoom()
            }
        }
        .padding(.horizontal, DS.pad)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    // MARK: 區塊

    private var wordmark: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(DS.acc)
                .frame(width: 38, height: 38)
                .overlay(
                    Image(systemName: "pencil")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                )
            Text("畫尋樂").font(.brand(24)).foregroundColor(DS.ink)
        }
        .frame(height: 44)
        .appearUp(0)
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("今天也準備好").font(.ui(33, .bold))
            HStack(spacing: 0) {
                Text("尋找")
                    .font(.ui(33, .bold))
                    .background(alignment: .bottom) {
                        DS.yel.frame(height: 13).offset(y: -3)
                    }
                Text("了嗎？").font(.ui(33, .bold))
            }
        }
        .foregroundColor(DS.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appearUp(0.05)
    }

    private var subline: some View {
        Text("先畫後找　·　認識新地方")
            .font(.ui(14))
            .foregroundColor(DS.sec)
            .appearUp(0.1)
    }

    private var heroMap: some View {
        ZStack(alignment: .bottomLeading) {
            GameMapView(center: WPoint(215, 250),
                        metersAcross: 260,
                        mode: .display,
                        polygon: CampusWorld.defaultRange,
                        me: WPoint(292, 300))
                .frame(height: 198)

            HStack(spacing: 10) {
                HStack(spacing: -8) {
                    ForEach(0..<3, id: \.self) { i in
                        AvatarView(name: ["小", "阿", "美"][i], colorIndex: i, size: 28)
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("一起出題、一起找").font(.ui(15, .bold)).foregroundColor(DS.ink)
                    Text("房間人數不限").font(.ui(12)).foregroundColor(DS.sec)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.white.opacity(0.95)))
            .shadow(color: .black.opacity(0.16), radius: 10, y: 2)
            .padding(12)
        }
        .clipShape(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
        .appearUp(0.15)
    }

    private var features: some View {
        VStack(spacing: 6) {
            featureRow("pencil", DS.yelT, DS.ink, "出題", "圈範圍、拍謎底、把它畫下來", 0.2)
            featureRow("magnifyingglass", DS.bluT, DS.blu, "猜題", "走進範圍，找到並拍下謎底", 0.25)
            featureRow("scope", DS.accT, DS.accD, "計分", "猜對率越接近一半，出題者越高分", 0.3)
        }
    }

    private func featureRow(_ symbol: String, _ bg: Color, _ fg: Color,
                            _ title: String, _ desc: String, _ delay: Double) -> some View {
        HStack(spacing: 14) {
            IconCircle(symbol: symbol, bg: bg, fg: fg)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.ui(16, .bold)).foregroundColor(DS.ink)
                Text(desc).font(.ui(14)).foregroundColor(DS.sec)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 48)
        .appearUp(delay)
    }

    private var demoToggle: some View {
        HStack(spacing: 12) {
            IconCircle(symbol: "wand.and.stars", bg: DS.group, fg: DS.ink, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text("展示模式").font(.ui(15, .semibold)).foregroundColor(DS.ink)
                Text("模擬機沒有 GPS，用點地圖的方式移動")
                    .font(.ui(12)).foregroundColor(DS.sec)
            }
            Spacer(minLength: 0)
            Toggle("", isOn: $game.demoMode)
                .labelsHidden()
                .tint(DS.grn)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .appearUp(0.35)
    }
}
