//
//  RoomViews.swift
//  畫尋樂 DrawSeek
//
//  03 房主：建立房間　04 成員：輸入代碼　05 成員：等候室
//

import SwiftUI
import UIKit

// MARK: - 03 房主：建立房間

struct HostRoomView: View {
    @EnvironmentObject var game: GameStore
    @State private var copied = false

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "建立房間", onBack: { game.go(.launch) })
            codeCard
            header
            playerList
            Spacer(minLength: 0)
            Text("人數不限，大家都到齊後再開始")
                .font(.ui(13)).foregroundColor(DS.sec)
            BigButton(title: "開始遊戲",
                      kind: game.players.count >= 2 ? .primary : .disabled) {
                game.beginRound()
            }
            .padding(.horizontal, DS.pad)
        }
        .padding(.bottom, 10)
    }

    private var codeCard: some View {
        VStack(spacing: 14) {
            Text("房間代碼　·　把它告訴朋友")
                .font(.ui(14)).foregroundColor(.white.opacity(0.7))
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                ForEach(Array(game.roomCode.enumerated()), id: \.offset) { pair in
                    Text(String(pair.element))
                        .font(.mono(32, .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.13)))
                        .appearUp(Double(pair.offset) * 0.06)
                }
            }

            HStack(spacing: 10) {
                darkAction(copied ? "已複製" : "複製代碼",
                           copied ? "checkmark" : "doc.on.doc") {
                    UIPasteboard.general.string = game.roomCode
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { copied = true }
                }
                darkAction("分享", "square.and.arrow.up") { }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous).fill(DS.ink))
        .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
        .padding(.horizontal, DS.pad)
    }

    private func darkAction(_ title: String, _ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 16, weight: .semibold))
                Text(title).font(.ui(16, .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.14)))
        }
        .buttonStyle(PressStyle())
    }

    private var header: some View {
        HStack {
            Text("房間裡的玩家").font(.ui(20, .bold)).foregroundColor(DS.ink)
            Spacer()
            Text("\(game.players.count) 人").font(.ui(15, .semibold)).foregroundColor(DS.sec)
        }
        .padding(.horizontal, 24)
    }

    private var playerList: some View {
        CardGroup {
            ForEach(Array(game.players.enumerated()), id: \.element.id) { pair in
                if pair.offset > 0 { HairLine() }
                PlayerRow(player: pair.element,
                          trailing: pair.element.isMe ? .none : .joined)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, DS.pad)
    }
}

// MARK: - 玩家列

enum PlayerRowTrailing {
    case none, joined, submitted, searching
}

struct PlayerRow: View {
    var player: Player
    var trailing: PlayerRowTrailing = .none
    var extraChip: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(name: player.name, colorIndex: player.colorIndex, size: 38)
            Text(player.name).font(.ui(17, .semibold)).foregroundColor(DS.ink)
            if player.isHost { Chip(text: "房主", bg: DS.yelT) }
            if player.needsMeChip { Chip(text: "你", bg: DS.group) }
            if let e = extraChip { Chip(text: e, bg: DS.group) }
            Spacer(minLength: 4)
            trailingView
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(player.isMe ? DS.yelT.opacity(0.75) : Color.white)
    }

    @ViewBuilder
    private var trailingView: some View {
        switch trailing {
        case .none:
            EmptyView()
        case .joined:
            statusLabel("checkmark", "已加入", DS.grnD)
        case .submitted:
            statusLabel("checkmark", "已提交", DS.grnD)
        case .searching:
            statusLabel("clock", "尋找中", DS.sec)
        }
    }

    private func statusLabel(_ symbol: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 14, weight: .bold))
            Text(text).font(.ui(14, .semibold))
        }
        .foregroundColor(color)
    }
}

// MARK: - 04 成員：輸入代碼

struct JoinRoomView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 16) {
            NavBar(title: "加入房間", onBack: { game.go(.launch) })

            VStack(alignment: .leading, spacing: 6) {
                Text("輸入房主給你的代碼")
                    .font(.ui(27, .bold)).foregroundColor(DS.ink)
                Text("代碼共 6 碼，由英文字母和數字組成。")
                    .font(.ui(16)).foregroundColor(DS.sec)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DS.pad)

            codeBoxes

            BigButton(title: "加入房間",
                      kind: game.typedCode.count == 6 ? .primary : .disabled) {
                game.submitCode()
            }
            .padding(.horizontal, DS.pad)

            Spacer(minLength: 0)
            Keypad()
        }
        .padding(.bottom, 6)
    }

    private var codeBoxes: some View {
        HStack(spacing: 9) {
            ForEach(0..<6, id: \.self) { i in
                let chars = Array(game.typedCode)
                let filled = i < chars.count
                let isCursor = i == chars.count
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(DS.acc, lineWidth: isCursor ? 2.5 : 0)
                    if filled {
                        Text(String(chars[i])).font(.mono(28, .bold)).foregroundColor(DS.ink)
                    } else if isCursor {
                        BlinkingCaret()
                    }
                }
                .frame(height: 62)
            }
        }
        .padding(.horizontal, DS.pad)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: game.typedCode)
    }
}

struct BlinkingCaret: View {
    @State private var on = true
    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(DS.acc)
            .frame(width: 2, height: 30)
            .opacity(on ? 1 : 0)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                    on = false
                }
            }
    }
}

/// 自己畫的數字鍵盤。比叫出系統鍵盤穩定，而且版面不會被推上去。
struct Keypad: View {
    @EnvironmentObject var game: GameStore

    private let rows: [[String]] = [
        ["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.offset) { rowPair in
                HStack(spacing: 10) {
                    ForEach(rowPair.element, id: \.self) { key in
                        keyButton(key)
                    }
                }
            }
        }
        .padding(.horizontal, DS.pad)
    }

    @ViewBuilder
    private func keyButton(_ key: String) -> some View {
        if key.isEmpty {
            Color.clear.frame(maxWidth: .infinity).frame(height: 54)
        } else {
            realKey(key)
        }
    }

    private func realKey(_ key: String) -> some View {
        Button(action: {
            Haptics.tap()
            if key == "⌫" { game.deleteCodeCharacter() } else { game.appendCodeCharacter(key) }
        }) {
            Group {
                if key == "⌫" {
                    Image(systemName: "delete.left").font(.system(size: 22, weight: .medium))
                } else {
                    Text(key).font(.mono(26, .semibold))
                }
            }
            .foregroundColor(DS.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - 05 成員：等候室

struct LobbyView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "等候室", onBack: { game.endGame() })

            VStack(alignment: .leading, spacing: 10) {
                Chip(text: "房間 \(game.roomCode)", bg: DS.yelT)
                Text("等房主開始遊戲")
                    .font(.ui(25, .bold)).foregroundColor(DS.ink)
                HStack(spacing: 8) {
                    PulsingDots()
                    Text("目前 \(game.players.count) 人在房間裡")
                        .font(.ui(15)).foregroundColor(DS.sec)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous).fill(Color.white))
            .padding(.horizontal, DS.pad)

            Text("房間裡的玩家")
                .font(.ui(20, .bold)).foregroundColor(DS.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)

            CardGroup {
                ForEach(Array(game.players.enumerated()), id: \.element.id) { pair in
                    if pair.offset > 0 { HairLine() }
                    PlayerRow(player: pair.element)
                }
            }
            .padding(.horizontal, DS.pad)

            Spacer(minLength: 0)
            BigButton(title: "離開房間", kind: .plain) { game.endGame() }
                .padding(.horizontal, DS.pad)
        }
        .padding(.bottom, 10)
    }
}

/// 三個跳動的點，表示正在等待
struct PulsingDots: View {
    var color: Color = DS.sec
    @State private var animate = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                    .scaleEffect(animate ? 1.45 : 0.8)
                    .opacity(animate ? 1 : 0.4)
                    .animation(
                        .easeInOut(duration: 0.55)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.18),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
    }
}
