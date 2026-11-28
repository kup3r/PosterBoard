import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var wallpapers = Wallpaper.samples
    @State private var searchText = ""
    @State private var selectedSort = "Recommended"
    @State private var selectedVideo: PhotosPickerItem?
    @State private var importError: String?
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
        case "Trending": return filtered.sorted { $0.likes > $1.likes }
        case "Newest": return filtered.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
        default: return filtered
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

                    if isLoading { ProgressView().padding() }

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
                .navigationTitle("Каталог")
                .searchable(text: $searchText, prompt: "Поиск обоев и тегов")
                .navigationDestination(for: Wallpaper.self) { wallpaper in
                    WallpaperDetailView(wallpaper: wallpaper)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        PhotosPicker(selection: $selectedVideo, matching: .videos) {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Импортировать видео")
                    }
                }
                .alert("Не удалось импортировать видео", isPresented: Binding(
                    get: { importError != nil },
                    set: { if !$0 { importError = nil } }
                )) {
                    Button("OK", role: .cancel) { importError = nil }
                } message: {
                    Text(importError ?? "Попробуй выбрать другое видео.")
                }
                .task {
                    isLoading = true
                    defer { isLoading = false }
                    if let remote = try? await SupabaseService.shared.fetchWallpapers(), !remote.isEmpty {
                        wallpapers = remote
                    }
                }
                .onChange(of: selectedVideo) { _, item in
                    guard let item else { return }
                    Task { await importVideo(item) }
                }
            }
            .tabItem { Label("Каталог", systemImage: "square.grid.2x2") }

            NavigationStack {
                List {
                    Section("Imported videos") {
                        ForEach(wallpapers.filter { $0.mediaURL?.isFileURL == true }) { wallpaper in
                            NavigationLink(value: wallpaper) {
                                Label(wallpaper.title, systemImage: "play.rectangle")
                            }
                        }
                        if wallpapers.allSatisfy({ $0.mediaURL?.isFileURL != true }) {
                            Text("Здесь появятся выбранные видео.")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .navigationTitle("Мои обои")
                .navigationDestination(for: Wallpaper.self) { wallpaper in
                    WallpaperDetailView(wallpaper: wallpaper)
                }
            }
            .tabItem { Label("Мои обои", systemImage: "play.rectangle.on.rectangle") }

            NavigationStack {
                ConverterView()
            }
            .tabItem { Label("Конвертер", systemImage: "arrow.trianglehead.2.clockwise") }

            NavigationStack {
                List {
                    Section("Tools") {
                        NavigationLink {
                            WalletCardStudioView()
                        } label: {
                            Label("Card Studio", systemImage: "creditcard")
                        }
                        NavigationLink {
                            PosterBoardView()
                        } label: {
                            Label("PosterBoard manager", systemImage: "sparkles.rectangle.stack")
                        }
                        NavigationLink {
                            SafeControlsView()
                        } label: {
                            Label("System controls", systemImage: "slider.horizontal.3")
                        }
                    }
                }
                .navigationTitle("Ещё")
            }
            .tabItem { Label("Ещё", systemImage: "ellipsis") }
        }
        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
    }

    @MainActor
    private func importVideo(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self), !data.isEmpty else {
                throw ImportFailure.invalidData
            }
            let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appending(path: "ImportedWallpapers", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = directory.appending(path: UUID().uuidString).appendingPathExtension("mov")
            try data.write(to: destination, options: .atomic)
            let imported = Wallpaper(
                id: UUID(),
                title: "My video wallpaper",
                category: "Imported",
                tags: ["my video"],
                mediaURL: destination,
                likes: 0,
                createdAt: .now
            )
            wallpapers.insert(imported, at: 0)
            selectedSort = "Newest"
        } catch {
            importError = error.localizedDescription
        }
        selectedVideo = nil
    }
}

private enum ImportFailure: LocalizedError {
    case invalidData
    var errorDescription: String? { "Не удалось прочитать выбранное видео." }
}

private struct WallpaperTile: View {
    let wallpaper: Wallpaper

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 18)
                .fill(LinearGradient(colors: [.indigo, .black, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 190)
                .overlay {
                    Image(systemName: wallpaper.mediaURL == nil ? "sparkles" : "play.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.white.opacity(0.9))
                }
            Text(wallpaper.title).font(.headline).lineLimit(1)
            HStack {
                Text(wallpaper.category).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Label("\(wallpaper.likes)", systemImage: "heart").font(.caption)
            }
        }
    }
}
