import SwiftUI
import UniformTypeIdentifiers
import PhotosUI

struct ConverterView: View {
    @State private var sourceURL: URL?
    @State private var sourceName = ""
    @State private var outputURL: URL?
    @State private var frameCount = 0
    @State private var duration = 0.0
    @State private var isChoosing = false
    @State private var selectedPhotoVideo: PhotosPickerItem?
    @State private var isConverting = false
    @State private var errorMessage: String?
    @State private var statusMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Video → .tendies")
                        .font(.title.bold())
                    Text("Выбери обычное видео или GIF — WallMotion соберёт пакет PosterBoard.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 14) {
                    Image(systemName: sourceURL == nil ? "film.stack" : "film")
                        .font(.system(size: 42))
                        .foregroundStyle(.tint)
                    Text(sourceURL == nil ? "Файл ещё не выбран" : sourceName)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                    PhotosPicker(selection: $selectedPhotoVideo, matching: .videos) {
                        Label("Выбрать видео из Фото", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        isChoosing = true
                    } label: {
                        Label("Выбрать видео или GIF в Файлах", systemImage: "folder")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity)
                .padding(22)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))

                VStack(alignment: .leading, spacing: 8) {
                    Label("Ограничения конвертации", systemImage: "info.circle")
                        .font(.headline)
                    Text("MOV, MP4, M4V или GIF • до 12 секунд • 15 кадров/сек • вертикальный формат 9:16.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Button {
                    convert()
                } label: {
                    HStack {
                        if isConverting { ProgressView().tint(.white) }
                        Text(isConverting ? "Создаю пакет…" : "Преобразовать в .tendies")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                }
                .buttonStyle(.borderedProminent)
                .disabled(sourceURL == nil || isConverting)

                if let outputURL {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Пакет создан", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                        Text(outputURL.lastPathComponent)
                            .font(.subheadline)
                            .textSelection(.enabled)
                        LabeledContent("Кадров", value: "\(frameCount)")
                        LabeledContent("Длительность", value: String(format: "%.1f сек.", duration))
                        ShareLink(item: outputURL) {
                            Label("Сохранить или отправить .tendies", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                NavigationLink {
                    PosterBoardView()
                } label: {
                    Label("Открыть менеджер PosterBoard", systemImage: "archivebox")
                }
                .padding(.top, 4)
            }
            .padding()
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .safeAreaPadding(.bottom, 24)
        .scrollBounceBehavior(.basedOnSize)
        .navigationTitle("Конвертер")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $isChoosing,
            allowedContentTypes: [.movie, .mpeg4Movie, .quickTimeMovie, .gif],
            allowsMultipleSelection: false,
            onCompletion: importSource
        )
        .onChange(of: selectedPhotoVideo) { _, item in
            guard let item else { return }
            Task { await importPhotoVideo(item) }
        }
        .alert("Не удалось преобразовать файл", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func importSource(_ result: Result<[URL], Error>) {
        do {
            guard let source = try result.get().first else { return }
            let didAccess = source.startAccessingSecurityScopedResource()
            defer { if didAccess { source.stopAccessingSecurityScopedResource() } }
            let ext = source.pathExtension.lowercased()
            guard ["mov", "mp4", "m4v", "gif"].contains(ext) else {
                throw PosterBoardGeneratorError.unsupportedFile
            }
            let destination = FileManager.default.temporaryDirectory
                .appending(path: "WallMotion-Source-\(UUID().uuidString).\(ext)")
            try FileManager.default.copyItem(at: source, to: destination)
            if let old = sourceURL { try? FileManager.default.removeItem(at: old) }
            sourceURL = destination
            sourceName = source.lastPathComponent
            outputURL = nil
            statusMessage = "Файл выбран. Нажми «Преобразовать в .tendies»."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func importPhotoVideo(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self), !data.isEmpty else {
                throw PosterBoardGeneratorError.invalidMedia
            }
            let destination = FileManager.default.temporaryDirectory
                .appending(path: "WallMotion-Photos-\(UUID().uuidString).mov")
            try data.write(to: destination, options: .atomic)
            if let old = sourceURL { try? FileManager.default.removeItem(at: old) }
            sourceURL = destination
            sourceName = "Видео из Фото"
            outputURL = nil
            statusMessage = "Видео выбрано. Теперь нажми «Преобразовать в .tendies»."
        } catch {
            errorMessage = error.localizedDescription
        }
        selectedPhotoVideo = nil
    }

    private func convert() {
        guard let sourceURL else { return }
        isConverting = true
        statusMessage = nil
        Task {
            defer { isConverting = false }
            do {
                let result = try await PosterBoardPackageGenerator.generate(from: sourceURL)
                outputURL = result.url
                frameCount = result.frameCount
                duration = result.duration
                statusMessage = "Готово. Пакет создан локально; его установка в системный PosterBoard пока не выполняется."
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
