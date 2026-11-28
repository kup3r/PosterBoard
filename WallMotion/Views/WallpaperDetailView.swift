import SwiftUI
import AVKit
import Photos

struct WallpaperDetailView: View {
    let wallpaper: Wallpaper
    @State private var player: AVPlayer?
    @State private var isSaving = false
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Group {
                    if let url = wallpaper.mediaURL {
                        VideoPlayer(player: player)
                            .onAppear {
                                player = AVPlayer(url: url)
                                player?.play()
                            }
                            .onDisappear {
                                player?.pause()
                                player = nil
                            }
                    } else {
                        previewPlaceholder
                    }
                }
                .frame(height: 470)
                .clipShape(RoundedRectangle(cornerRadius: 24))

                Text(wallpaper.title).font(.title2.bold())
                Text(wallpaper.tags.map { "#\($0)" }.joined(separator: " "))
                    .foregroundStyle(.secondary)

                if let url = wallpaper.mediaURL {
                    Button {
                        saveVideoToPhotos(url)
                    } label: {
                        if isSaving {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Label("Save video to Photos", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isSaving)

                    ShareLink(item: url) {
                        Label("Share original video", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("About setting animated wallpapers")
                        .font(.headline)
                    Text("iOS does not let third-party apps set an arbitrary MP4 or GIF directly as a moving wallpaper. This button saves the original video to Photos; it does not convert it into a Live Photo. To get motion on the Lock Screen, the source must be a valid Live Photo and your iOS version must support Live Photo wallpapers.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
        }
        .navigationTitle("Wallpaper")
        .navigationBarTitleDisplayMode(.inline)
        .alert("WallMotion", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("OK", role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    private var previewPlaceholder: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(LinearGradient(colors: [.black, .blue, .purple], startPoint: .top, endPoint: .bottom))
            .overlay {
                VStack(spacing: 10) {
                    Image(systemName: "sparkles").font(.system(size: 54))
                    Text("Wallpaper preview").font(.headline)
                }
                .foregroundStyle(.white)
            }
    }

    private func saveVideoToPhotos(_ url: URL) {
        isSaving = true
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    isSaving = false
                    message = "Allow WallMotion to add items to Photos in Settings."
                }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            } completionHandler: { success, error in
                DispatchQueue.main.async {
                    isSaving = false
                    message = success ? "Video saved to Photos. It is still a video, not a Live Photo." :
                        (error?.localizedDescription ?? "Could not save this video.")
                }
            }
        }
    }
}
