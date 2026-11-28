import SwiftUI

struct WallpaperDetailView: View {
    let wallpaper: Wallpaper

    var body: some View {
        VStack(spacing: 18) {
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(colors: [.black, .blue, .purple], startPoint: .top, endPoint: .bottom))
                .overlay {
                    VStack(spacing: 10) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 54))
                        Text("Preview")
                            .font(.headline)
                    }
                    .foregroundStyle(.white)
                }
                .frame(height: 420)

            Text(wallpaper.title)
                .font(.title2.bold())
            Text(wallpaper.tags.map { "#\($0)" }.joined(separator: " "))
                .foregroundStyle(.secondary)
            Text("iOS does not allow apps to silently set arbitrary MP4 or GIF files as system wallpapers. WallMotion can preview and export compatible media.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding()
        .navigationTitle("Wallpaper")
        .navigationBarTitleDisplayMode(.inline)
    }
}
