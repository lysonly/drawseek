//
//  PickSetterView.swift
//  畫尋樂 DrawSeek
//
//  06 選出題者。三種方式：隨機抽選、房主指定、輪流。
//  隨機抽選會跑一段「轉盤」動畫，先快後慢停下來。
//

import SwiftUI

struct PickSetterView: View {
    @EnvironmentObject var game: GameStore

    private let methods = ["隨機抽選", "房主指定", "輪流"]

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "選出題者", trailingText: "第 \(game.round) 回合",
                   onBack: { game.go(game.iAmHost ? .hostRoom : .lobby) })

            stage
            methodPicker
            hintRow
            Spacer(minLength: 0)
            buttons
        }
        .padding(.bottom, 10)
        .onAppear {
            if game.setterID == nil && !game.isRolling { game.rollSetter() }
        }
    }

    // MARK: 舞台

    private var stage: some View {
        VStack(spacing: 18) {
            VStack(spacing: 2) {
                Text("本回合出題者").font(.ui(14, .semibold)).foregroundColor(DS.sec)
                Text(highlightedName)
                    .font(.ui(40, .bold))
                    .foregroundColor(DS.ink)
                    .contentTransitionIfAvailable()
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(game.players.enumerated()), id: \.element.id) { pair in
                    playerBubble(index: pair.offset, player: pair.element)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous).fill(Color.white))
        .padding(.horizontal, DS.pad)
    }

    private var highlightedIndex: Int {
        if let sid = game.setterID,
           let i = game.players.firstIndex(where: { $0.id == sid }) { return i }
        return game.rouletteIndex
    }

    private var highlightedName: String {
        guard game.players.indices.contains(highlightedIndex) else { return "—" }
        return game.players[highlightedIndex].name
    }

    private func playerBubble(index: Int, player: Player) -> some View {
        let selected = index == highlightedIndex
        return VStack(spacing: 8) {
            AvatarView(name: player.name, colorIndex: player.colorIndex,
                       size: selected ? 68 : 46, ring: selected)
            Text(player.name)
                .font(.ui(selected ? 15 : 13, selected ? .bold : .semibold))
                .foregroundColor(DS.ink)
        }
        .opacity(selected ? 1 : 0.45)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selected)
        .onTapGesture {
            if game.pickMethodIndex == 1 { game.chooseSetter(player) }
        }
    }

    // MARK: 選擇方式

    private var methodPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("選擇方式").font(.ui(14, .semibold)).foregroundColor(DS.sec)
                .padding(.leading, 4)
            HStack(spacing: 0) {
                ForEach(Array(methods.enumerated()), id: \.offset) { pair in
                    segment(title: pair.element, index: pair.offset)
                }
            }
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0xE9E3D5)))
        }
        .padding(.horizontal, DS.pad)
    }

    private func segment(title: String, index: Int) -> some View {
        let active = game.pickMethodIndex == index
        return Button(action: {
            Haptics.tap()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                game.pickMethodIndex = index
            }
            if index == 0 { game.rollSetter() }
        }) {
            Text(title)
                .font(.ui(14, active ? .bold : .semibold))
                .foregroundColor(active ? DS.ink : DS.sec)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 9)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.14), radius: 2, y: 1)
                        .opacity(active ? 1 : 0)
                )
        }
        .buttonStyle(PressStyle())
    }

    // MARK: 說明

    private var hintRow: some View {
        CardGroup {
            IconRow(symbol: hintSymbol, bg: DS.yelT, fg: DS.ink,
                    title: hintTitle, subtitle: hintSubtitle)
        }
        .padding(.horizontal, DS.pad)
    }

    private var hintSymbol: String {
        switch game.pickMethodIndex {
        case 1: return "hand.point.up.left.fill"
        case 2: return "arrow.triangle.2.circlepath"
        default: return "die.face.5"
        }
    }

    private var hintTitle: String {
        switch game.pickMethodIndex {
        case 1: return "點頭像指定出題者"
        case 2: return "依照順序輪流出題"
        default: return "每回合隨機換一個人出題"
        }
    }

    private var hintSubtitle: String {
        switch game.pickMethodIndex {
        case 1: return "房主決定這一回合由誰出題"
        case 2: return "每位玩家都會輪到"
        default: return "每位玩家機會相同"
        }
    }

    // MARK: 按鈕

    private var buttons: some View {
        HStack(spacing: 12) {
            if game.pickMethodIndex == 0 {
                BigButton(title: "再抽一次",
                          kind: game.isRolling ? .disabled : .secondary,
                          symbol: "die.face.5") {
                    game.rollSetter()
                }
                .frame(maxWidth: .infinity)
            }
            BigButton(title: "開始本回合",
                      kind: (game.setterID == nil || game.isRolling) ? .disabled : .primary) {
                game.confirmSetter()
            }
            .frame(maxWidth: game.pickMethodIndex == 0 ? 200 : .infinity)
        }
        .padding(.horizontal, DS.pad)
    }
}

// MARK: - 數字／文字切換的小動畫

extension View {
    /// 名字切換時用淡入淡出，不要硬跳
    func contentTransitionIfAvailable() -> some View {
        self.contentTransition(.opacity)
    }
}
