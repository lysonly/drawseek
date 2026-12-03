//
//  RootView.swift
//  畫尋樂 DrawSeek
//
//  依照遊戲階段決定要顯示哪一個畫面，並負責畫面之間的轉場動畫。
//

import SwiftUI

struct RootView: View {
    @StateObject private var game = GameStore()

    var body: some View {
        ZStack(alignment: .top) {
            DS.bg.ignoresSafeArea()

            content
                .id(game.phase)
                .transition(transition(for: game.phase))

            if let text = game.toast {
                ToastView(text: text)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .environmentObject(game)
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private var content: some View {
        switch game.phase {
        case .launch:            LaunchView()
        case .permission:        PermissionView()
        case .hostRoom:          HostRoomView()
        case .joinRoom:          JoinRoomView()
        case .lobby:             LobbyView()
        case .pickSetter:        PickSetterView()

        case .setterDrawRange:   SetterDrawRangeView()
        case .setterWaitVotes:   SetterWaitVotesView()
        case .setterShoot:       SetterShootView()
        case .setterDraw:        SetterDrawView()
        case .setterWait:        SetterWaitView()

        case .seekerVote:        SeekerVoteView()
        case .seekerWaitPuzzle:  WaitPuzzleView()
        case .seekerGo:          SeekerGoView()
        case .seekerShoot:       SeekerShootView()
        case .seekerWaitOthers:  SeekerWaitOthersView()

        case .roundResult:       RoundResultView()
        case .scoreboard:        ScoreboardView()
        }
    }

    private func transition(for phase: Phase) -> AnyTransition {
        switch phase {
        case .roundResult, .scoreboard, .setterShoot, .seekerShoot:
            return .riseUp
        default:
            return .pushForward
        }
    }
}

// MARK: - 浮動提示

struct ToastView: View {
    var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 16, weight: .bold))
            Text(text).font(.ui(15, .bold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 18)
        .frame(height: 44)
        .background(Capsule().fill(DS.ink))
        .shadow(color: .black.opacity(0.25), radius: 14, y: 4)
    }
}
