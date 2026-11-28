import SwiftUI
import UniformTypeIdentifiers
import ZIPFoundation

struct PosterBoardView: View {
    @State private var packageURL: URL?
    @State private var packageEntries: [String] = []
    @State private var isImporting = false
    @State private var isMediaImporting = false
    @State private var isGenerating = false
    @State private var errorMessage: String?
    @State private var statusMessage: String?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label("PosterBoard package manager", systemImage: "sparkles.rectangle.stack")
                        .font(.headline)
                    Text("Import a .tendies wallpaper package, check that its ZIP archive can be read, and keep a copy in WallMotion.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button {
                        isMediaImporting = true
                    } label: {
                        Label("Create .tendies from video / GIF", systemImage: "film.stack")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isGenerating)

                    Button {
                        isImporting = true
                    } label: {
                        Label("Import existing .tendies", systemImage: "square.and.arrow.down")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 6)
            }

            if isGenerating {
                Section { HStack { ProgressView(); Text("Creating PosterBoard package…").font(.footnote) } }
            }

            if let packageURL {
                Section("Imported package") {
                    Label(packageURL.lastPathComponent, systemImage: "archivebox")
                        .lineLimit(2)
                    LabeledContent("Archive entries", value: "\(packageEntries.count)")
                    if !packageEntries.isEmpty {
                        DisclosureGroup("View package contents") {
                            ForEach(packageEntries.prefix(80), id: \.self) { entry in
                                Text(entry)
                                    .font(.caption.monospaced())
                                    .textSelection(.enabled)
                            }
                            if packageEntries.count > 80 {
                                Text("Showing first 80 entries.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    ShareLink(item: packageURL) {
                        Label("Share .tendies package", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        removePackage()
                    } label: {
                        Label("Remove imported package", systemImage: "trash")
                    }
                }
            }

            Section("Installation status") {
                Label("Package import and archive inspection are available.", systemImage: "checkmark.circle")
                    .foregroundStyle(.green)
                Text("WallMotion does not yet write into the protected PosterBoard system container. That step depends on undocumented iOS behavior and must be validated on the actual device before it can be enabled.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("For now, this screen safely stores and inspects .tendies files. It does not claim that a wallpaper has been installed.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let statusMessage {
                Section {
                    Text(statusMessage)
                        .font(.footnote)
                }
            }
        }
        .navigationTitle("PosterBoard")
        .fileImporter(
            isPresented: $isMediaImporting,
            allowedContentTypes: [.movie, .mpeg4Movie, .quickTimeMovie, .gif],
            allowsMultipleSelection: false,
            onCompletion: handleMediaImport
        )
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.data],
            allowsMultipleSelection: false,
            onCompletion: handleImport
        )
        .alert("PosterBoard package", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .task {
            restoreSavedPackage()
        }
    }

    private func handleMediaImport(_ result: Result<[URL], Error>) {
        do {
            guard let source = try result.get().first else { return }
            let didAccess = source.startAccessingSecurityScopedResource()
            defer { if didAccess { source.stopAccessingSecurityScopedResource() } }
            let ext = source.pathExtension.lowercased()
            guard ["mov", "mp4", "m4v", "gif"].contains(ext) else { throw PosterBoardGeneratorError.unsupportedFile }
            let temp = FileManager.default.temporaryDirectory.appending(path: "WallMotion-Input-\(UUID().uuidString).\(ext)")
            try FileManager.default.copyItem(at: source, to: temp)
            isGenerating = true
            Task {
                defer { isGenerating = false; try? FileManager.default.removeItem(at: temp) }
                do {
                    let generated = try await PosterBoardPackageGenerator.generate(from: temp)
                    packageURL = generated.url
                    if let archive = Archive(url: generated.url, accessMode: .read) {
                        packageEntries = archive.map(\.path).sorted()
                    }
                    statusMessage = "Created \(generated.frameCount) frames (\(String(format: "%.1f", generated.duration)) sec). .tendies package ready; installation is separate."
                } catch { errorMessage = error.localizedDescription }
            }
        } catch { errorMessage = error.localizedDescription }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        do {
            guard let source = try result.get().first else { return }
            let didAccess = source.startAccessingSecurityScopedResource()
            defer {
                if didAccess { source.stopAccessingSecurityScopedResource() }
            }

            guard source.pathExtension.lowercased() == "tendies" else {
                throw PackageError.wrongExtension
            }

            let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appending(path: "PosterBoardPackages", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = directory.appending(path: "Imported-Wallpaper.tendies")
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: source, to: destination)

            guard let archive = Archive(url: destination, accessMode: .read) else {
                throw PackageError.invalidArchive
            }
            let entries = archive.map(\.path).sorted()
            guard !entries.isEmpty else {
                throw PackageError.emptyArchive
            }

            packageURL = destination
            packageEntries = entries
            statusMessage = "Archive opened successfully. This confirms the file is readable, not that its wallpaper descriptors are compatible with this iOS version."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restoreSavedPackage() {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appending(path: "PosterBoardPackages", directoryHint: .isDirectory)
        let url = directory.appending(path: "Imported-Wallpaper.tendies")
        guard FileManager.default.fileExists(atPath: url.path),
              let archive = Archive(url: url, accessMode: .read) else { return }
        packageURL = url
        packageEntries = archive.map(\.path).sorted()
    }

    private func removePackage() {
        if let packageURL {
            try? FileManager.default.removeItem(at: packageURL)
        }
        packageURL = nil
        packageEntries = []
        statusMessage = "The local imported copy was removed. No system wallpaper was changed."
    }
}

private enum PackageError: LocalizedError {
    case wrongExtension
    case invalidArchive
    case emptyArchive

    var errorDescription: String? {
        switch self {
        case .wrongExtension:
            "Choose a file with the .tendies extension."
        case .invalidArchive:
            "This file is not a readable ZIP-based .tendies archive."
        case .emptyArchive:
            "The archive contains no files."
        }
    }
}
