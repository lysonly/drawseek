//
//  PhotoCapture.swift
//  畫尋樂 DrawSeek
//
//  取得照片的三種方式：
//   1. 相機（只有真機有，模擬機會自動隱藏）
//   2. 相簿（模擬機可用）
//   3. 範例照片（展示模式用，不需要任何權限，評審一定點得到）
//

import SwiftUI
import PhotosUI
import UIKit

enum PhotoSource {
    /// 模擬機沒有相機，先問過再決定要不要顯示拍照按鈕
    static var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    /// 內建範例照片（Assets 裡的 DemoPhoto）
    static var sample: UIImage? {
        UIImage(named: "DemoPhoto")
    }
}

// MARK: - 相機

struct CameraPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onImage: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let c = UIImagePickerController()
        c.sourceType = .camera
        c.delegate = context.coordinator
        return c
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onImage(img)
            }
            parent.isPresented = false
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }
    }
}

// MARK: - 相機畫面外框
// 不管照片從哪裡來，呈現方式都一樣：黑底、取景框、底部工具列。

struct CameraFrame<Top: View, Overlay: View, Bottom: View>: View {
    var image: UIImage?
    private let top: Top
    private let overlay: Overlay
    private let bottom: Bottom

    init(image: UIImage?,
         @ViewBuilder top: () -> Top,
         @ViewBuilder overlay: () -> Overlay,
         @ViewBuilder bottom: () -> Bottom) {
        self.image = image
        self.top = top()
        self.overlay = overlay()
        self.bottom = bottom()
    }

    var body: some View {
        VStack(spacing: 0) {
            top
                .frame(height: 56)
                .padding(.horizontal, 16)

            ZStack {
                if let img = image {
                    // 用 Color.clear 當容器，照片才不會把整個版面撐寬
                    Color.clear.overlay(
                        Image(uiImage: img).resizable().scaledToFill()
                    )
                } else {
                    ZStack {
                        Color(hex: 0x23211C)
                        VStack(spacing: 10) {
                            Image(systemName: "camera.viewfinder")
                                .font(.system(size: 44, weight: .light))
                                .foregroundColor(.white.opacity(0.5))
                            Text("還沒有照片")
                                .font(.ui(15)).foregroundColor(.white.opacity(0.6))
                        }
                    }
                }
                Reticle()
                overlay
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            bottom
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 16)
        }
        .background(Color.black.ignoresSafeArea())
    }
}

/// 取景框四個角
struct Reticle: View {
    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = 26
            let len: CGFloat = 26
            let w = geo.size.width, h = geo.size.height
            Path { p in
                p.move(to: CGPoint(x: inset, y: inset + len))
                p.addLine(to: CGPoint(x: inset, y: inset))
                p.addLine(to: CGPoint(x: inset + len, y: inset))

                p.move(to: CGPoint(x: w - inset - len, y: inset))
                p.addLine(to: CGPoint(x: w - inset, y: inset))
                p.addLine(to: CGPoint(x: w - inset, y: inset + len))

                p.move(to: CGPoint(x: w - inset, y: h - inset - len))
                p.addLine(to: CGPoint(x: w - inset, y: h - inset))
                p.addLine(to: CGPoint(x: w - inset - len, y: h - inset))

                p.move(to: CGPoint(x: inset + len, y: h - inset))
                p.addLine(to: CGPoint(x: inset, y: h - inset))
                p.addLine(to: CGPoint(x: inset, y: h - inset - len))
            }
            .stroke(Color.white.opacity(0.9),
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 快門鈕

struct ShutterButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: { Haptics.heavy(); action() }) {
            ZStack {
                Circle().stroke(Color.white, lineWidth: 4).frame(width: 74, height: 74)
                Circle().fill(Color.white).frame(width: 58, height: 58)
            }
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - 深色小鈕（相機畫面上用）

struct DarkRoundButton: View {
    var symbol: String
    var action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            ZStack {
                Circle().fill(Color.white.opacity(0.18))
                Image(systemName: symbol).font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(PressStyle())
    }
}

struct DarkPill: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.ui(15, .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .frame(height: 36)
            .background(Capsule().fill(Color.white.opacity(0.18)))
    }
}
