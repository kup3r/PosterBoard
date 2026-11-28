import AVFoundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers
import UIKit
import ZIPFoundation

enum PosterBoardGeneratorError: LocalizedError {
    case unsupportedFile
    case invalidMedia
    case tooLong
    case noFrames
    case archiveFailed

    var errorDescription: String? {
        switch self {
        case .unsupportedFile: return "Выбери видео MOV/MP4 или GIF."
        case .invalidMedia: return "Не удалось прочитать выбранный файл."
        case .tooLong: return "Длительность обоев не должна превышать 12 секунд."
        case .noFrames: return "В файле не найдены кадры."
        case .archiveFailed: return "Не удалось создать архив .tendies."
        }
    }
}

struct PosterBoardGenerationResult {
    let url: URL
    let frameCount: Int
    let duration: Double
}

enum PosterBoardPackageGenerator {
    static func generate(from source: URL, autoReverse: Bool = false, fps: Int = 15) async throws -> PosterBoardGenerationResult {
        let ext = source.pathExtension.lowercased()
        guard ["mov", "mp4", "m4v", "gif"].contains(ext) else { throw PosterBoardGeneratorError.unsupportedFile }

        let workspace = FileManager.default.temporaryDirectory.appending(path: "WallMotion-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: workspace, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: workspace) }

        let descriptor = workspace.appending(path: "descriptor", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: descriptor, withIntermediateDirectories: true)
        let framesDirectory = workspace.appending(path: "frames", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: framesDirectory, withIntermediateDirectories: true)

        let duration: Double
        let frameURLs: [URL]
        if ext == "gif" {
            (frameURLs, duration) = try extractGIF(source, to: framesDirectory, fps: max(1, min(fps, 30)))
        } else {
            (frameURLs, duration) = try await extractVideo(source, to: framesDirectory, fps: max(1, min(fps, 30)))
        }
        guard duration <= 12.0 else { throw PosterBoardGeneratorError.tooLong }
        guard !frameURLs.isEmpty else { throw PosterBoardGeneratorError.noFrames }

        let deviceBounds = UIScreen.main.nativeBounds.size
        let longEdge = min(max(deviceBounds.width, deviceBounds.height), 1920)
        let shortEdge = max(2, (longEdge * min(deviceBounds.width, deviceBounds.height) / max(deviceBounds.width, deviceBounds.height) / 2).rounded(.down) * 2)
        let width = Int(shortEdge), height = Int(longEdge)

        let id = Int.random(in: 10000...99999)
        let folder = descriptor.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let wallpaperName = "9183.Custom-810w-1080h@2x~ipad.wallpaper"
        let backgroundName = "9183.Custom_Background-810w-1080h@2x~ipad.ca"
        let floatingName = "9183.Custom_Floating-810w-1080h@2x~ipad.ca"
        let contents = folder.appending(path: "versions/1/contents", directoryHint: .isDirectory)
        let animation = contents.appending(path: backgroundName, directoryHint: .isDirectory)
        let assets = animation.appending(path: "assets", directoryHint: .isDirectory)
        let floating = contents.appending(path: floatingName, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: floating, withIntermediateDirectories: true)

        var names: [String] = []
        for (index, frame) in frameURLs.enumerated() {
            let name = "\(index).jpg"
            try FileManager.default.copyItem(at: frame, to: assets.appending(path: name))
            names.append(name)
        }

        try Data(String(id).utf8).write(to: folder.appending(path: "com.apple.posterkit.provider.descriptor.identifier"))
        try Data("PRPosterRoleLockScreen".utf8).write(to: folder.appending(path: "com.apple.posterkit.role.identifier"))
        let providerInfo = try NSKeyedArchiver.archivedData(withRootObject: ["kConfigurationLastUseDateKey": Date()], requiringSecureCoding: false)
        try providerInfo.write(to: folder.appending(path: "providerInfo.plist"))
        let userInfo: [String: Any] = [
            "posterEnvironmentOverrides": Data("{}".utf8),
            "wallpaperRepresentingFileName": wallpaperName,
            "wallpaperRepresentingIdentifier": id
        ]
        try writePlist(userInfo, to: contents.appending(path: "com.apple.posterkit.provider.contents.userInfo"))
        let wallpaper: [String: Any] = [
            "appearanceAware": true,
            "assets": ["lockAndHome": ["default": [
                "backgroundAnimationFileName": backgroundName,
                "floatingAnimationFileNameKey": floatingName,
                "identifier": 9183,
                "name": "WallMotion",
                "type": "LayeredAnimation"
            ]]],
            "contentVersion": 2.01,
            "family": "Chip",
            "identifier": id,
            "logicalScreenClass": "810w-1080h@2x~ipad",
            "name": "WallMotion",
            "preferredProminentColor": ["dark": "#000000", "default": "#FFFFFF"],
            "version": 1
        ]
        try writePlist(wallpaper, to: contents.appending(path: wallpaperName, directoryHint: .isDirectory).appending(path: "Wallpaper.plist"))

        let values = names.map { "        <CGImage src=\"assets/\($0)\"/>" }.joined(separator: "\n")
        let caml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <caml xmlns="http://www.apple.com/CoreAnimation/1.0">
          <CALayer bounds="0 0 \(width) \(height)" name="_FLOATING" position="\(width / 2) \(height / 2)">
            <sublayers><CATransformLayer bounds="0 0 \(width) \(height)" name="Chip" position="\(width / 2) \(height / 2)">
              <sublayers><CALayer bounds="0 0 \(width) \(height)" name="CALayer1" position="\(width / 2) \(height / 2)">
                <contents type="CGImage" src="assets/0.jpg"/>
                <animations><animation type="CAKeyframeAnimation" calculationMode="linear" keyPath="contents" beginTime="1e-100" duration="\(duration)" removedOnCompletion="0" repeatCount="inf" speed="1" autoreverses="\(autoReverse ? 1 : 0)"><values>
        \(values)
                </values></animation></animations>
              </CALayer></sublayers>
            </CATransformLayer></sublayers>
            <states><LKState name="Locked"><elements/></LKState><LKState name="Unlock"><elements/></LKState><LKState name="Sleep"><elements/></LKState></states>
          </CALayer>
        </caml>
        """
        try caml.write(to: animation.appending(path: "main.caml"), atomically: true, encoding: .utf8)
        try indexXML(width: width, height: height).write(to: animation.appending(path: "index.xml"), atomically: true, encoding: .utf8)
        try blankCAML().write(to: floating.appending(path: "main.caml"), atomically: true, encoding: .utf8)
        try indexXML(width: 3176, height: 3176).write(to: floating.appending(path: "index.xml"), atomically: true, encoding: .utf8)

        let output = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appending(path: "PosterBoardPackages", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let packageURL = output.appending(path: "WallMotion-\(UUID().uuidString).tendies")
        guard let archive = Archive(url: packageURL, accessMode: .create) else { throw PosterBoardGeneratorError.archiveFailed }
        guard let enumerator = FileManager.default.enumerator(at: descriptor, includingPropertiesForKeys: [.isDirectoryKey]) else { throw PosterBoardGeneratorError.archiveFailed }
        for case let fileURL as URL in enumerator {
            let values = try fileURL.resourceValues(forKeys: [.isDirectoryKey])
            if values.isDirectory == true { continue }
            let relative = fileURL.path.replacingOccurrences(of: descriptor.path + "/", with: "")
            try archive.addEntry(with: "descriptors/\(folder.lastPathComponent)/\(relative)", relativeTo: descriptor, compressionMethod: .deflate)
        }
        return PosterBoardGenerationResult(url: packageURL, frameCount: frameURLs.count, duration: duration)
    }

    private static func extractVideo(_ url: URL, to directory: URL, fps: Int) async throws -> ([URL], Double) {
        let asset = AVURLAsset(url: url)
        let duration = CMTimeGetSeconds(try await asset.load(.duration))
        guard duration.isFinite, duration > 0 else { throw PosterBoardGeneratorError.invalidMedia }
        guard duration <= 12 else { throw PosterBoardGeneratorError.tooLong }
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw PosterBoardGeneratorError.invalidMedia }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)])
        guard reader.canAdd(output) else { throw PosterBoardGeneratorError.invalidMedia }
        reader.add(output)
        guard reader.startReading() else { throw reader.error ?? PosterBoardGeneratorError.invalidMedia }
        let ciContext = CIContext()
        let interval = CMTime(seconds: 1.0 / Double(fps), preferredTimescale: 600)
        var last: CMTime?
        var result: [URL] = []
        while let sample = output.copyNextSampleBuffer() {
            let time = CMSampleBufferGetPresentationTimeStamp(sample)
            if let last, CMTimeCompare(CMTimeSubtract(time, last), interval) < 0 { continue }
            guard let buffer = CMSampleBufferGetImageBuffer(sample) else { continue }
            let image = CIImage(cvPixelBuffer: buffer)
            let extent = image.extent
            let targetW: CGFloat = 1080, targetH: CGFloat = 1920
            let scale = max(targetW / extent.width, targetH / extent.height)
            let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            let crop = CGRect(x: scaled.extent.midX - targetW/2, y: scaled.extent.midY - targetH/2, width: targetW, height: targetH)
            guard let cg = ciContext.createCGImage(scaled.cropped(to: crop), from: CGRect(origin: .zero, size: crop.size)) else { continue }
            let data = UIImage(cgImage: cg).jpegData(compressionQuality: 0.72)!
            let frame = directory.appending(path: "\(result.count).jpg")
            try data.write(to: frame, options: .atomic)
            result.append(frame); last = time
        }
        guard reader.status == .completed, !result.isEmpty else { throw reader.error ?? PosterBoardGeneratorError.noFrames }
        return (result, duration)
    }

    private static func extractGIF(_ url: URL, to directory: URL, fps: Int) throws -> ([URL], Double) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { throw PosterBoardGeneratorError.invalidMedia }
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { throw PosterBoardGeneratorError.noFrames }
        var delays: [Double] = []
        for i in 0..<count {
            let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [CFString: Any]
            let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            delays.append((gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double) ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1)
        }
        let duration = delays.reduce(0, +)
        guard duration > 0, duration <= 12 else { throw PosterBoardGeneratorError.tooLong }
        let step = 1.0 / Double(fps)
        var output: [URL] = []
        var time = 0.0
        while time < duration {
            var cursor = 0.0
            var selected = 0
            for i in 0..<count { cursor += delays[i]; if time < cursor { selected = i; break } }
            guard let cg = CGImageSourceCreateImageAtIndex(source, selected, nil) else { throw PosterBoardGeneratorError.invalidMedia }
            let frame = directory.appending(path: "\(output.count).jpg")
            guard let data = UIImage(cgImage: cg).jpegData(compressionQuality: 0.72) else { throw PosterBoardGeneratorError.invalidMedia }
            try data.write(to: frame, options: .atomic)
            output.append(frame)
            time += step
        }
        return (output, duration)
    }

    private static func writePlist(_ value: Any, to url: URL) throws {
        let data = try PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
        try data.write(to: url, options: .atomic)
    }

    private static func indexXML(width: Int, height: Int) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict>
        <key>assetManifest</key><string>assetManifest.caml</string>
        <key>documentHeight</key><real>\(height)</real><key>documentResizesToView</key><true/>
        <key>documentWidth</key><real>\(width)</real><key>geometryFlipped</key><false/>
        <key>loopEnd</key><real>0</real><key>loopStart</key><real>0</real><key>loopingEnabled</key><false/>
        <key>rootDocument</key><string>main.caml</string><key>scalesToFitInPlayer</key><true/>
        </dict></plist>
        """
    }

    private static func blankCAML() -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <caml xmlns="http://www.apple.com/CoreAnimation/1.0"><CALayer bounds="0 0 3176 3176" name="_BACKGROUND" position="1588 1588"><states><LKState name="Locked"><elements/></LKState><LKState name="Unlock"><elements/></LKState><LKState name="Sleep"><elements/></LKState></states></CALayer></caml>
        """
    }
}
