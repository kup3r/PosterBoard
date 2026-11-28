import SwiftUI
import AVKit

struct WallpaperDetailView: View {
    let wallpaper: Wallpaper
    @State private var player: AVPlayer?

    var body: some View {
        VStack(spacing: 18) {
            Group {
                if let url = wallpaper.mediaURL {
                    if url.isFileURL || url.scheme == "https" || url.scheme == "http" {
                        VideoPlayer(player: player)
                            .onAppear { player = AVPlayer(url: url) }
                            .onDisappear {
                                player?.pause()
                                player = nil
                            }
                    } else {
                        previewPlaceholder
                    }
                } else {
                    previewPlaceholder
                }
            }
            .frame(height: 440)
            .clipShape(RoundedRectangle(cornerRadius: 24))

            Text(wallpaper.title).font(.title2.bold())
            Text(wallpaper.tags.map { "#\($0)" }.joined(separator: " "))
                .foregroundStyle(.secondary)

            if let url = wallpaper.mediaURL {
                ShareLink(item: url) {
                    Label("Export video", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            Text("WallMotion prepares and exports video files. iOS does not provide a public API for silently setting arbitrary MP4 or GIF files as system wallpapers.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding()
        .navigationTitle("Wallpaper")
        .navigationBarTitleDisplayMode(.inline)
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
}
