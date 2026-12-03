//
//  SeekerFlowViews.swift
//  畫尋樂 DrawSeek
//
//  12 猜題者：前往範圍　13 猜題者：拍下答案　13b 等其他人提交
//

import SwiftUI
import UIKit
import PhotosUI

// MARK: - 12 前往範圍

struct SeekerGoView: View {
    @EnvironmentObject var game: GameStore
    @State private var sketchProgress: CGFloat = 0

    var body: some View {
        MapScaffold(
            map: GameMapView(center: mapCenter,
                             metersAcross: 300,
                             mode: game.demoMode ? .tapToMove : .display,
                             polygon: game.polygon.isEmpty ? (game.puzzle?.polygon ?? []) : game.polygon,
                             me: game.myLocation,
                             ripple: game.nearAnswer,
                             trail: game.trail,
                             onTapWorld: { game.walk(to: $0) }),
            mapButtons: AnyView(mapButtons),
            top: { topBar },
            sheet: { sheet }
        )
        .onAppear {
            sketchProgress = 0
            withAnimation(.easeInOut(duration: 1.5)) { sketchProgress = 1 }
        }
    }

    private var mapCenter: WPoint {
        let poly = game.polygon.isEmpty ? (game.puzzle?.polygon ?? []) : game.polygon
        let target = poly.isEmpty ? CampusWorld.answerSpot : GeoMath.centroid(poly)
        return WPoint((target.x + game.myLocation.x) / 2, (target.y + game.myLocation.y) / 2)
    }

    // MARK: 上方

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                Color.clear.frame(width: 44, height: 44)
                Spacer()
                MapPill(text: "\(game.setter?.name ?? "出題者")出題中")
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            if game.nearAnswer {
                nearBanner.transition(.move(edge: .top).combined(with: .opacity))
            } else if game.inRange {
                MapPill(text: "已進入範圍", symbol: "checkmark",
                        bg: DS.grnT.opacity(0.96), fg: DS.grnD)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private var nearBanner: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("已經在附近了！").font(.ui(23, .bold))
                Text("仔細看看四周，答案就在你附近").font(.ui(14)).opacity(0.95)
            }
            Spacer(minLength: 0)
            Image(systemName: "dot.radiowaves.left.and.right")
                .font(.system(size: 26, weight: .semibold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(DS.acc))
        .shadow(color: DS.acc.opacity(0.4), radius: 14, y: 6)
    }

    private var mapButtons: some View {
        VStack(spacing: 10) {
            MapRoundButton(symbol: "location", tint: DS.blu) { }
            if game.demoMode {
                MapRoundButton(symbol: "figure.walk") { game.teleportIntoRange() }
                MapRoundButton(symbol: "mappin.and.ellipse", tint: DS.acc) { game.teleportToAnswer() }
                MapRoundButton(symbol: "questionmark") { game.teleportToWrongSpot() }
            }
        }
    }

    // MARK: 下方面板

    private var sheet: some View {
        BottomSheet {
            questionHeader
            statusRow
            if game.demoMode && !game.inRange {
                Text("展示模式：點地圖任一處就會走過去，或用右邊的按鈕直接移動")
                    .font(.ui(12)).foregroundColor(DS.ter)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            BigButton(title: game.inRange ? "我找到了，去拍照" : "先走進範圍才能作答",
                      kind: game.inRange ? .primary : .disabled,
                      symbol: game.inRange ? "camera.fill" : nil) {
                game.go(.seekerShoot)
            }
        }
    }

    private var questionHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(hex: 0xFBF8F0))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(DS.hair, lineWidth: 1))
                SketchView(sketch: game.puzzle?.sketch ?? .samplePlane, progress: sketchProgress)
                    .padding(10)
            }
            .frame(width: 104, height: 104)

            VStack(alignment: .leading, spacing: 2) {
                Text("出題者的畫").font(.ui(13)).foregroundColor(DS.sec)
                Text("找出畫裡的\n地方或物品")
                    .font(.ui(20, .bold)).foregroundColor(DS.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Chip(text: "\(game.setter?.name ?? "")出題", bg: DS.group)
                    Chip(text: "\(game.seekers.count) 位猜題者", bg: DS.group)
                }
                .padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
    }

    private var statusRow: some View {
        HStack(spacing: 12) {
            IconCircle(symbol: game.inRange ? "checkmark" : "figure.walk",
                       bg: game.inRange ? DS.grnT : DS.bluT,
                       fg: game.inRange ? DS.grnD : DS.blu)
            VStack(alignment: .leading, spacing: 1) {
                Text(game.inRange ? "你在範圍內" : "距離範圍 \(Int(game.distanceToRange)) 公尺")
                    .font(.ui(17, .bold)).foregroundColor(DS.ink)
                Text(game.inRange ? "找到後拍下來，就能提交答案" : "走進範圍才能開始找")
                    .font(.ui(14)).foregroundColor(DS.sec)
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: - 13 拍下答案

struct SeekerShootView: View {
    @EnvironmentObject var game: GameStore

    @State private var photo: UIImage? = (ScreenshotMode.isOn || AutoDemoMode.isOn) ? PhotoSource.sample : nil
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        CameraFrame(image: photo) {
            topBar
        } overlay: {
            overlay
        } bottom: {
            bottomBar
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(isPresented: $showCamera) { img in
                withAnimation { photo = img }
                Haptics.success()
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { item in
            guard let item = item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    withAnimation { photo = img }
                    Haptics.success()
                }
            }
        }
    }

    private var topBar: some View {
        HStack {
            DarkRoundButton(symbol: "xmark") { game.go(.seekerGo) }
            Spacer()
            DarkPill(text: "拍下你找到的")
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private var overlay: some View {
        VStack {
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0xFBF8F0))
                        SketchView(sketch: game.puzzle?.sketch ?? .samplePlane)
                            .padding(6)
                    }
                    .frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("出題者的畫").font(.ui(12)).foregroundColor(DS.sec)
                        Text("對照著找").font(.ui(14, .bold)).foregroundColor(DS.ink)
                    }
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.94)))
                Spacer()
            }
            Spacer()
            HStack {
                Chip(text: game.inRange ? "你在範圍內" : "你已離開範圍",
                     bg: game.inRange ? DS.grnT : DS.accT,
                     fg: game.inRange ? DS.grnD : DS.accD,
                     symbol: game.inRange ? "checkmark" : "exclamationmark")
                Spacer()
            }
        }
        .padding(18)
    }

    @ViewBuilder
    private var bottomBar: some View {
        if photo == nil {
            VStack(spacing: 14) {
                if PhotoSource.cameraAvailable {
                    ShutterButton { showCamera = true }
                } else {
                    HStack(spacing: 12) {
                        sampleButton
                        albumButton
                    }
                }
                Text("拍到你認為是謎底的地方或物品")
                    .font(.ui(14)).foregroundColor(.white.opacity(0.75))
            }
        } else {
            VStack(spacing: 16) {
                HStack(spacing: 14) {
                    if let p = photo {
                        Image(uiImage: p).resizable().scaledToFill()
                            .frame(width: 76, height: 76)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white, lineWidth: 2))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("已拍下").font(.ui(18, .bold)).foregroundColor(.white)
                        Text("確認照片拍到了你找到的地方，再提交")
                            .font(.ui(14)).foregroundColor(.white.opacity(0.75))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 12) {
                    Button(action: { Haptics.tap(); withAnimation { photo = nil } }) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.uturn.backward")
                            Text("重拍").font(.ui(17, .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 54)
                        .background(RoundedRectangle(cornerRadius: DS.rButton)
                            .fill(Color.white.opacity(0.18)))
                    }
                    .buttonStyle(PressStyle())

                    BigButton(title: "提交答案", kind: .primary, symbol: "checkmark") {
                        game.submitGuess(photo: photo)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var sampleButton: some View {
        Button(action: {
            Haptics.heavy()
            if let s = PhotoSource.sample { withAnimation { photo = s } }
        }) {
            HStack(spacing: 8) {
                Image(systemName: "photo")
                Text("用範例照片").font(.ui(16, .bold))
            }
            .foregroundColor(DS.ink)
            .padding(.horizontal, 18).frame(height: 50)
            .background(Capsule().fill(Color.white))
        }
        .buttonStyle(PressStyle())
    }

    private var albumButton: some View {
        PhotosPicker(selection: $pickerItem, matching: .images) {
            HStack(spacing: 8) {
                Image(systemName: "photo.on.rectangle")
                Text("相簿").font(.ui(16, .bold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 18).frame(height: 50)
            .background(Capsule().fill(Color.white.opacity(0.18)))
        }
    }
}

// MARK: - 13b 等其他人提交

struct SeekerWaitOthersView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "等其他人作答", trailingText: "第 \(game.round) 回合")

            VStack(spacing: 10) {
                ZStack {
                    Circle().fill(DS.bluT).frame(width: 92, height: 92)
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 36, weight: .semibold)).foregroundColor(DS.blu)
                }
                Text("你的答案送出了")
                    .font(.ui(23, .bold)).foregroundColor(DS.ink)
                Text("等所有猜題者提交後，才會公布誰猜對")
                    .font(.ui(15)).foregroundColor(DS.sec)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .background(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous).fill(Color.white))
            .padding(.horizontal, DS.pad)

            HStack {
                Text("猜題者").font(.ui(20, .bold)).foregroundColor(DS.ink)
                Spacer()
                Text("\(game.submissions.count) / \(game.seekers.count) 已提交")
                    .font(.ui(15, .semibold)).foregroundColor(DS.sec)
            }
            .padding(.horizontal, 24)

            CardGroup {
                ForEach(Array(game.seekers.enumerated()), id: \.element.id) { pair in
                    if pair.offset > 0 { HairLine() }
                    PlayerRow(player: pair.element,
                              trailing: game.submissions[pair.element.id] != nil ? .submitted : .searching)
                }
            }
            .padding(.horizontal, DS.pad)

            Spacer(minLength: 0)
            if game.demoMode {
                BigButton(title: "展示：讓大家馬上提交", kind: .secondary, symbol: "wand.and.stars") {
                    game.forceAllSubmit()
                }
                .padding(.horizontal, DS.pad)
            }
        }
        .padding(.bottom, 10)
    }
}
