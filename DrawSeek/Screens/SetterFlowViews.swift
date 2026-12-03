//
//  SetterFlowViews.swift
//  畫尋樂 DrawSeek
//
//  09 出題者：拍謎底　10 出題者：畫謎底　11 出題者：等待結果
//

import SwiftUI
import UIKit
import PhotosUI

// MARK: - 09 拍謎底

struct SetterShootView: View {
    @EnvironmentObject var game: GameStore

    @State private var photos: [UIImage] = ScreenshotMode.isOn ? [PhotoSource.sample].compactMap { $0 } : []
    @State private var selected: Int = 0
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    private var currentPhoto: UIImage? {
        photos.indices.contains(selected) ? photos[selected] : nil
    }

    var body: some View {
        CameraFrame(image: currentPhoto) {
            topBar
        } overlay: {
            overlay
        } bottom: {
            bottomBar
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(isPresented: $showCamera) { img in
                append(img)
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { item in
            guard let item = item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    append(img)
                }
            }
        }
    }

    private func append(_ img: UIImage) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            photos.append(img)
            selected = photos.count - 1
        }
        Haptics.success()
    }

    private var topBar: some View {
        HStack {
            DarkRoundButton(symbol: "xmark") { game.go(.setterDrawRange) }
            Spacer()
            DarkPill(text: "2 / 3　拍謎底")
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private var overlay: some View {
        VStack {
            HStack {
                Chip(text: "謎底　僅你可見", bg: .white.opacity(0.94))
                Spacer()
            }
            Spacer()
            HStack {
                Chip(text: game.inRange ? "你在範圍內" : "拍照位置就是謎底位置",
                     bg: game.inRange ? DS.grnT : .white.opacity(0.9),
                     fg: game.inRange ? DS.grnD : DS.ink,
                     symbol: game.inRange ? "checkmark" : "mappin")
                Spacer()
                Chip(text: "可從不同角度拍多張", bg: .black.opacity(0.45), fg: .white)
            }
        }
        .padding(18)
    }

    private var bottomBar: some View {
        VStack(spacing: 14) {
            HStack {
                thumbStrip.frame(width: 110, alignment: .leading)
                Spacer()
                shutterArea
                Spacer()
                doneButton.frame(width: 110, alignment: .trailing)
            }

            Text(photos.isEmpty ? "拍下你要出的謎底，猜題者之後要找到它"
                                : "已拍 \(photos.count) 張　·　可以再多拍幾張")
                .font(.ui(14)).foregroundColor(.white.opacity(0.75))
                .multilineTextAlignment(.center)
        }
    }

    private var thumbStrip: some View {
        HStack(spacing: 7) {
            ForEach(Array(photos.suffix(3).enumerated()), id: \.offset) { pair in
                Image(uiImage: pair.element)
                    .resizable().scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.6), lineWidth: 2))
            }
        }
    }

    @ViewBuilder
    private var shutterArea: some View {
        if PhotoSource.cameraAvailable {
            ShutterButton { showCamera = true }
        } else {
            // 模擬機沒有相機，改成兩個一定點得到的來源
            VStack(spacing: 8) {
                Button(action: { Haptics.heavy(); useSample() }) {
                    ZStack {
                        Circle().stroke(Color.white, lineWidth: 4).frame(width: 70, height: 70)
                        VStack(spacing: 1) {
                            Image(systemName: "photo").font(.system(size: 20, weight: .semibold))
                            Text("範例").font(.ui(11, .bold))
                        }
                        .foregroundColor(DS.ink)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(Color.white))
                    }
                }
                .buttonStyle(PressStyle())
            }
        }
    }

    private var doneButton: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                if !PhotoSource.cameraAvailable {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Text("相簿")
                            .font(.ui(14, .bold)).foregroundColor(.white)
                            .padding(.horizontal, 14).frame(height: 34)
                            .background(Capsule().fill(Color.white.opacity(0.18)))
                    }
                }
                Button(action: {
                    Haptics.medium()
                    SetterDraftBox.shared.photos = photos
                    game.go(.setterDraw)
                }) {
                    Text("完成")
                        .font(.ui(16, .bold))
                        .foregroundColor(photos.isEmpty ? Color.white.opacity(0.4) : DS.ink)
                        .padding(.horizontal, 18).frame(height: 42)
                        .background(Capsule().fill(photos.isEmpty ? Color.white.opacity(0.18) : Color.white))
                }
                .buttonStyle(PressStyle())
                .disabled(photos.isEmpty)
            }
        }
    }

    private func useSample() {
        if let s = PhotoSource.sample { append(s) }
    }
}

/// 把拍好的照片從「拍謎底」帶到「畫謎底」那一步
final class SetterDraftBox {
    static let shared = SetterDraftBox()
    var photos: [UIImage] = []
    private init() {}
}

// MARK: - 10 畫謎底

struct SetterDrawView: View {
    @EnvironmentObject var game: GameStore

    @State private var sketch: Sketch = ScreenshotMode.isOn ? .samplePlane : Sketch()
    @State private var penIndex = 0
    @State private var eraseMode = false
    @State private var title = ""

    private var photos: [UIImage] {
        if ScreenshotMode.isOn { return [PhotoSource.sample].compactMap { $0 } }
        return SetterDraftBox.shared.photos
    }

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "畫下謎底", trailingText: "3 / 3",
                   onBack: { game.go(.setterShoot) })
            StepBar(current: 3, total: 3).padding(.horizontal, DS.pad)
            referenceStrip
            canvasArea
            titleField
            TipCard(symbol: "lock.fill",
                    text: "照片會等到揭曉才公開。",
                    bold: "猜題者只看得到這張畫")
                .padding(.horizontal, DS.pad)
            Spacer(minLength: 0)
            BigButton(title: "完成，送出題目",
                      kind: sketch.isEmpty ? .disabled : .primary) {
                game.publishPuzzle(photos: photos, sketch: sketch, title: finalTitle)
            }
            .padding(.horizontal, DS.pad)
        }
        .padding(.bottom, 10)
    }

    private var finalTitle: String {
        title.isEmpty ? "出題者拍的謎底" : title
    }

    private var referenceStrip: some View {
        HStack(spacing: 10) {
            ForEach(Array(photos.prefix(3).enumerated()), id: \.offset) { pair in
                Image(uiImage: pair.element)
                    .resizable().scaledToFill()
                    .frame(width: 54, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("你拍的謎底").font(.ui(15, .bold)).foregroundColor(DS.ink)
                Text("照著畫，別畫出文字").font(.ui(13)).foregroundColor(DS.sec)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: DS.rCard).fill(Color.white))
        .padding(.horizontal, DS.pad)
    }

    private var canvasArea: some View {
        ZStack(alignment: .bottom) {
            SketchCanvas(sketch: $sketch, penIndex: $penIndex, eraseMode: $eraseMode)
            PenPalette(penIndex: $penIndex, eraseMode: $eraseMode) {
                if !sketch.strokes.isEmpty {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        sketch.strokes.removeLast()
                    }
                }
            }
            .padding(.bottom, 14)
        }
        .frame(height: 280)
        .padding(.horizontal, DS.pad)
    }

    private var titleField: some View {
        HStack(spacing: 12) {
            Text("謎底名稱").font(.ui(16, .semibold)).foregroundColor(DS.ink)
            TextField("例如：丘逢甲紀念館前的飛機", text: $title)
                .font(.ui(16))
                .textFieldStyle(.plain)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(RoundedRectangle(cornerRadius: DS.rCard).fill(Color.white))
        .padding(.horizontal, DS.pad)
    }
}

// MARK: - 11 等待結果

struct SetterWaitView: View {
    @EnvironmentObject var game: GameStore

    var body: some View {
        VStack(spacing: 14) {
            NavBar(title: "猜題進行中", trailingText: "第 \(game.round) 回合")
            gaugeCard
            header
            seekerList
            Spacer(minLength: 0)
            if game.demoMode {
                BigButton(title: "展示：讓大家馬上提交", kind: .secondary, symbol: "wand.and.stars") {
                    game.forceAllSubmit()
                }
                .padding(.horizontal, DS.pad)
            }
            BigButton(title: "等所有人提交後公布", kind: .disabled) {}
                .padding(.horizontal, DS.pad)
        }
        .padding(.bottom, 10)
    }

    private var gaugeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("猜對率").font(.ui(15, .bold)).foregroundColor(DS.ink)
            HiddenGauge()
                .frame(height: 150)
                .frame(maxWidth: .infinity)
            Text("全員提交後公布。目標是讓約一半的人猜對。")
                .font(.ui(14)).foregroundColor(DS.sec)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: DS.rLarge, style: .continuous).fill(Color.white))
        .padding(.horizontal, DS.pad)
    }

    private var header: some View {
        HStack {
            Text("猜題者").font(.ui(20, .bold)).foregroundColor(DS.ink)
            Spacer()
            Text("\(game.submissions.count) / \(game.seekers.count) 已提交")
                .font(.ui(15, .semibold)).foregroundColor(DS.sec)
        }
        .padding(.horizontal, 24)
    }

    private var seekerList: some View {
        CardGroup {
            ForEach(Array(game.seekers.enumerated()), id: \.element.id) { pair in
                if pair.offset > 0 { HairLine() }
                PlayerRow(player: pair.element,
                          trailing: game.submissions[pair.element.id] != nil ? .submitted : .searching)
            }
        }
        .padding(.horizontal, DS.pad)
    }
}

// MARK: - 還沒公布的猜對率儀表

struct HiddenGauge: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("50% 最高分").font(.ui(14, .bold)).foregroundColor(DS.grnD)
            ZStack {
                GaugeArc(progress: 1)
                    .stroke(Color(hex: 0xE7E1D3),
                            style: StrokeStyle(lineWidth: 18, lineCap: .butt))
                GaugeArc(progress: 1, from: 0.40, to: 0.60)
                    .stroke(DS.grn, style: StrokeStyle(lineWidth: 18, lineCap: .butt))
                VStack(spacing: 0) {
                    Spacer()
                    Text("?").font(.mono(44, .bold)).foregroundColor(DS.ter)
                    HStack {
                        Text("0%").font(.ui(13)).foregroundColor(DS.sec)
                        Spacer()
                        Text("100%").font(.ui(13)).foregroundColor(DS.sec)
                    }
                    .padding(.top, 6)
                }
            }
            .frame(height: 118)
        }
        .padding(.horizontal, 26)
    }
}

/// 半圓弧，從左邊（0%）畫到右邊（100%），底邊貼齊框的下緣
struct GaugeArc: Shape {
    var progress: Double
    var from: Double = 0
    var to: Double = 1

    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width / 2 - 10, rect.height - 28)
        let center = CGPoint(x: rect.midX, y: rect.maxY - 22)
        let start = Angle.degrees(180 + 180 * from)
        let end = Angle.degrees(180 + 180 * (from + (to - from) * progress))
        var p = Path()
        p.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
        return p
    }
}
