import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var wallpapers = Wallpaper.samples
    @State private var searchText = ""
    @State private var selectedSort = "Recommended"
    @State private var selectedVideo: PhotosPickerItem?
    @State private var importedVideoURL: URL?
    @State private var isLoading = false

    private let sortOptions = ["Recommended", "Trending", "Newest"]

    private var visibleWallpapers: [Wallpaper] {
        let filtered = wallpapers.filter { wallpaper in
            searchText.isEmpty ||
            wallpaper.title.localizedCaseInsensitiveContains(searchText) ||
            wallpaper.category.localizedCaseInsensitiveContains(searchText) ||
            wallpaper.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
        switch selectedSort {
        case "Trending":
            return filtered.sorted { $0.likes > $1.likes }
        case "Newest":
            return filtered.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
        default:
            return filtered
        }
    }

    var body: some View {
        TabView {
            NavigationStack {
                ScrollView {
                    Picker("Sort", selection: $selectedSort) {
                        ForEach(sortOptions, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if isLoading {
                        ProgressView().padding()
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(visibleWallpapers) { wallpaper in
                            NavigationLink(value: wallpaper) {
                                WallpaperTile(wallpaper: wallpaper)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
                .navigationTitle("Discover")
                .searchable(text: $searchText, prompt: "Search wallpapers and tags")
                .navigationDestination(for: Wallpaper.self) { wallpaper in
                    WallpaperDetailView(wallpaper: wallpaper)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        PhotosPicker(selection: $selectedVideo, matching: .videos) {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Import a video")
                    }
                }
                .task {
                    isLoading = true
                    defer { isLoading = false }
                    if let remote = try? await SupabaseService.shared.fetchWallpapers(), !remote.isEmpty {
                        wallpapers = remote
                    }
                }
                .onChange(of: selectedVideo) { _, item in
                    Task {
                        guard let item,
                              let data = try? await item.loadTransferable(type: Data.self) else { return }
                        let url = FileManager.default.temporaryDirectory.appending(path: "wallmotion-import.mov")
                        do {
                            try data.write(to: url, options: .atomic)
                            importedVideoURL = url
                        } catch {
                            importedVideoURL = nil
                        }
                    }
                }
            }
            .tabItem { Label("Catalog", systemImage: "square.grid.2x2") }

            NavigationStack {
                ContentUnavailableView(
                    "Community",
                    systemImage: "person.3",
                    description: Text("Publishing, likes, ratings and comments will be added in the next development stage.")
                )
                .navigationTitle("Community")
            }
            .tabItem { Label("Community", systemImage: "person.3") }

            NavigationStack {
                List {
                    Section("Imported media") {
                        if let importedVideoURL {
                            ShareLink(item: importedVideoURL) {
                                Label("Share imported video", systemImage: "square.and.arrow.up")
                            }
                        } else {
                            Text("Import a video from the catalog tab.")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Section("About") {
                        Text("WallMotion — animated wallpaper discovery")
                    }
                }
                .navigationTitle("Profile")
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}

private struct WallpaperTile: View {
    let wallpaper: Wallpaper

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 18)
                .fill(LinearGradient(colors: [.indigo, .black, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 190)
                .overlay {
                    Image(systemName: "play.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.white.opacity(0.9))
                }
            Text(wallpaper.title)
                .font(.headline)
                .lineLimit(1)
            HStack {
                Text(wallpaper.category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Label("\(wallpaper.likes)", systemImage: "heart")
                    .font(.caption)
            }
        }
    }
}
