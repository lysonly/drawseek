//
//  PermissionView.swift
//  畫尋樂 DrawSeek
//
//  02 定位說明。
//  依 HIG 的作法：先用自己的畫面說明「為什麼需要」，使用者按繼續之後
//  才叫出系統的權限詢問，拒絕率會低很多，也比較尊重使用者。
//

import SwiftUI

struct PermissionView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button(action: { game.go(.launch) }) {
                    ZStack {
                        Circle().fill(Color.white).shadow(color: .black.opacity(0.1), radius: 3, y: 1)
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold)).foregroundColor(DS.ink)
                    }
                    .frame(width: 44, height: 44)
                }
                .buttonStyle(PressStyle())
                Spacer()
                Text("1 / 2").font(.ui(14, .semibold)).foregroundColor(DS.sec)
            }
            .frame(height: 44)

            mapCard
            titleBlock
            reasons
            Spacer(minLength: 0)

            BigButton(title: "繼續") { game.finishPermission() }
            Text("接著會出現系統的定位詢問")
                .font(.ui(13)).foregroundColor(DS.sec)
            BigButton(title: "稍後再說", kind: .plain, height: 36) { game.finishPermission() }
        }
        .padding(.horizontal, DS.pad)
        .padding(.bottom, 10)
    }

    private var mapCard: some View {
        ZStack {
            GameMapView(center: WPoint(238, 250), metersAcross: 180, mode: .display,
                        me: WPoint(238, 258), ripple: true)
        }
        .frame(height: 196)
        .clipShape(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
        .appearUp(0)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("用定位，找到你的位置")
                .font(.ui(27, .bold)).foregroundColor(DS.ink)
            Text("圈範圍和找謎底，都需要知道你在哪。")
                .font(.ui(16)).foregroundColor(DS.sec)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appearUp(0.06)
    }

    private var reasons: some View {
        CardGroup {
            IconRow(symbol: "scope", bg: DS.accT, fg: DS.accD,
                    title: "圈範圍、判斷是否在範圍內",
                    subtitle: "只在遊戲進行時使用")
            HairLine()
            IconRow(symbol: "camera.fill", bg: DS.bluT, fg: DS.blu,
                    title: "拍下謎底與答案",
                    subtitle: "拍照時才會另外詢問相機")
            HairLine()
            IconRow(symbol: "checkmark.shield", bg: DS.grnT, fg: DS.grnD,
                    title: "留意四周安全",
                    subtitle: "請停下來再看手機，不進入禁止區域")
        }
        .appearUp(0.12)
    }
}
