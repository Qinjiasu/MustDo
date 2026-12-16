import PhotosUI
import SwiftUI
import UIKit

/// 拍照留证 / 时间水印凭证：选项页 → 生成后切到凭证查看页。
struct ProofSheet: View {
    let itemID: String
    let dayKey: String
    let startInViewer: Bool
    var onClose: () -> Void

    @EnvironmentObject private var store: MustDoStore

    @State private var showViewer = false
    @State private var showPhotoChoices = false
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var errorText = ""

    private var item: CheckItem? {
        store.item(id: itemID)
    }

    private var record: ProofRecord? {
        store.proofRecord(itemID: itemID, dayKey: dayKey)
    }

    private var proofImage: UIImage? {
        store.proofImage(record)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: showViewer ? "凭证" : "「\(item?.name ?? "")」留证",
                            onClose: { onClose() })

                if showViewer, let record, let proofImage {
                    viewerContent(record: record, image: proofImage)
                } else {
                    optionsContent
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .background(Theme.card.ignoresSafeArea())
        .onAppear {
            if startInViewer, record != nil {
                showViewer = true
            }
        }
        .confirmationDialog("添加照片凭证", isPresented: $showPhotoChoices, titleVisibility: .visible) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("拍照") { showCamera = true }
            }
            Button("从相册选") { showLibrary = true }
            Button("取消", role: .cancel) {}
        }
        .photosPicker(isPresented: $showLibrary, selection: $pickerItem, matching: .images, photoLibrary: .shared())
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(onImage: { image in
                handlePickedImage(image)
            })
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, newItem in
            guard let newItem else { return }
            Task { await loadPickerItem(newItem) }
        }
    }

    // MARK: - 选项页

    private var optionsContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("留一份带时间的凭证，比记忆可靠。照片只存在这台设备，不会上传。")
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            OptionRow(icon: "camera",
                      title: "拍一张 / 从相册选",
                      detail: "会压缩后存在本机，约 100KB") {
                errorText = ""
                showPhotoChoices = true
            }

            OptionRow(icon: "clock.badge.checkmark",
                      title: "生成时间水印凭证",
                      detail: "没有拍照时，生成一张带时间章的凭证图") {
                generateTextProof()
            }

            if record != nil {
                OptionRow(icon: "eye",
                          title: "查看已有凭证",
                          detail: "放大看，或删掉重拍") {
                    showViewer = true
                }
            }

            if isLoadingPhoto {
                HStack(spacing: 8) {
                    ProgressView().tint(Theme.seal)
                    Text("正在处理照片…")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.seal)
            }

            Button(action: onClose) {
                Text("关闭")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.rule, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    // MARK: - 凭证查看页

    private func viewerContent(record: ProofRecord, image: UIImage) -> some View {
        let checkTime = store.checkTime(itemID, dayKey: dayKey) ?? record.createdAt
        return VStack(alignment: .leading, spacing: 12) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.rule, lineWidth: 1))

            VStack(alignment: .leading, spacing: 4) {
                Text(item?.name ?? "")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text("确认时间 \(DateText.time(checkTime)) · \(record.kind.label)")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.ink2)
                Text("只存在这台设备，不上传")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
            }

            HStack(spacing: 8) {
                Button {
                    store.deleteProof(itemID: itemID, dayKey: dayKey)
                    onClose()
                } label: {
                    Text("删除凭证")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.seal)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sealSoft))
                }
                .buttonStyle(.plain)

                Button(action: onClose) {
                    Text("关闭")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.rule, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 动作

    @MainActor
    private func handlePickedImage(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.95) ?? image.pngData() else {
            errorText = "这张照片处理失败，换一张试试"
            return
        }
        save(data: data, kind: .photo)
    }

    @MainActor
    private func loadPickerItem(_ picked: PhotosPickerItem) async {
        isLoadingPhoto = true
        defer {
            isLoadingPhoto = false
            pickerItem = nil
        }
        do {
            guard let data = try await picked.loadTransferable(type: Data.self), !data.isEmpty else {
                errorText = "这张照片读不出来，换一张试试"
                return
            }
            save(data: data, kind: .photo)
        } catch {
            errorText = "读取照片失败，换一张试试"
        }
    }

    @MainActor
    private func generateTextProof() {
        guard let item else { return }
        guard let data = ProofStore.makeTimeCredential(itemName: item.name,
                                                       subtitle: item.sub,
                                                       date: Date()) else {
            errorText = "凭证生成失败，请再试一次"
            return
        }
        save(data: data, kind: .text)
    }

    @MainActor
    private func save(data: Data, kind: ProofKind) {
        let saved = store.saveProof(itemID: itemID, dayKey: dayKey, kind: kind, data: data)
        if saved {
            errorText = ""
            withAnimation(.easeOut(duration: 0.2)) {
                showViewer = true
            }
        } else {
            errorText = kind == .photo ? "这张照片处理失败，换一张试试" : "凭证生成失败，请再试一次"
        }
    }
}
