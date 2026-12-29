import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class UpdateChecker {
    private(set) var isChecking = false
    private(set) var isDownloading = false
    private(set) var isUpdateAvailable = false
    private(set) var statusMessage = "Check manually for a published update."
    private(set) var releaseVersion: String?
    private(set) var releaseNotes: String?
    private(set) var downloadAssetName: String?
    private(set) var downloadedFile: URL?

    private var downloadURL: URL?

    func checkForUpdates() {
        guard !isChecking, !isDownloading else { return }

        isChecking = true
        isUpdateAvailable = false
        releaseVersion = nil
        releaseNotes = nil
        downloadAssetName = nil
        downloadURL = nil
        downloadedFile = nil
        statusMessage = "Checking for updates…"

        Task {
            defer { isChecking = false }
            do {
                guard let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
                    throw UpdateError.missingCurrentVersion
                }

                let release = try await fetchLatestRelease()
                guard let comparison = Self.compareVersions(release.tagName, currentVersion) else {
                    throw UpdateError.invalidVersion(release.tagName)
                }

                guard comparison == .orderedDescending else {
                    statusMessage = "You’re up to date (\(currentVersion))."
                    return
                }

                releaseVersion = release.tagName
                releaseNotes = release.body?.trimmingCharacters(in: .whitespacesAndNewlines)
                isUpdateAvailable = true

                if let asset = Self.downloadableAsset(in: release.assets) {
                    downloadAssetName = asset.name
                    downloadURL = asset.browserDownloadURL
                    statusMessage = "Version \(release.tagName) is available."
                } else {
                    statusMessage = "Version \(release.tagName) is available, but its release has no downloadable .dmg or .zip asset."
                }
            } catch {
                statusMessage = error.localizedDescription
            }
        }
    }

    func downloadUpdate() {
        guard !isChecking, !isDownloading else { return }
        guard let downloadURL, let downloadAssetName else {
            statusMessage = "No downloadable release is selected. Check for updates again."
            return
        }

        isDownloading = true
        downloadedFile = nil
        statusMessage = "Downloading \(downloadAssetName)…"

        Task {
            defer { isDownloading = false }
            do {
                let (temporaryURL, response) = try await URLSession.shared.download(from: downloadURL)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200..<300).contains(httpResponse.statusCode) else {
                    throw UpdateError.downloadFailed
                }
                guard let finalURL = response.url, Self.isAllowedRedirectURL(finalURL) else {
                    throw UpdateError.invalidDownloadDestination
                }

                let attributes = try FileManager.default.attributesOfItem(atPath: temporaryURL.path)
                guard let fileSize = (attributes[.size] as? NSNumber)?.intValue,
                      fileSize <= Self.maximumDownloadSize else {
                    throw UpdateError.downloadTooLarge
                }

                let downloadsDirectory = try FileManager.default.url(
                    for: .downloadsDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
                let destination = Self.uniqueDestination(for: downloadAssetName, in: downloadsDirectory)
                try FileManager.default.moveItem(at: temporaryURL, to: destination)

                downloadedFile = destination
                statusMessage = "Downloaded \(destination.lastPathComponent). Review it before opening; Trajecta does not install updates automatically."
            } catch {
                statusMessage = "Download failed: \(error.localizedDescription)"
            }
        }
    }

    private func fetchLatestRelease() async throws -> GitHubRelease {
        guard let endpoint = URL(string: "https://api.github.com/repos/HR-894/Trajecta/releases/latest") else {
            throw UpdateError.invalidEndpoint
        }

        var request = URLRequest(url: endpoint)
        request.timeoutInterval = 20
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Trajecta macOS app", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw UpdateError.invalidResponse
        }
        if httpResponse.statusCode == 404 {
            throw UpdateError.noPublishedRelease
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw UpdateError.serverResponse(httpResponse.statusCode)
        }

        return try JSONDecoder().decode(GitHubRelease.self, from: data)
    }

    private static func downloadableAsset(in assets: [GitHubReleaseAsset]) -> GitHubReleaseAsset? {
        assets
            .filter { isValidReleaseAsset($0) }
            .sorted { priority(of: $0) < priority(of: $1) }
            .first
    }

    private static func isValidReleaseAsset(_ asset: GitHubReleaseAsset) -> Bool {
        let fileExtension = URL(fileURLWithPath: asset.name).pathExtension.lowercased()
        return (fileExtension == "dmg" || fileExtension == "zip")
            && asset.size <= maximumDownloadSize
            && asset.browserDownloadURL.scheme?.lowercased() == "https"
            && asset.browserDownloadURL.host?.lowercased() == "github.com"
            && asset.browserDownloadURL.path.hasPrefix("/HR-894/Trajecta/releases/download/")
    }

    private static func priority(of asset: GitHubReleaseAsset) -> Int {
        URL(fileURLWithPath: asset.name).pathExtension.lowercased() == "dmg" ? 0 : 1
    }

    private static func isAllowedRedirectURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased() else {
            return false
        }
        return [
            "github.com",
            "objects.githubusercontent.com",
            "release-assets.githubusercontent.com",
        ].contains(host)
    }

    private static func compareVersions(_ lhs: String, _ rhs: String) -> ComparisonResult? {
        guard let left = numericVersion(lhs), let right = numericVersion(rhs) else {
            return nil
        }

        for index in 0..<max(left.count, right.count) {
            let leftComponent = index < left.count ? left[index] : 0
            let rightComponent = index < right.count ? right[index] : 0
            if leftComponent != rightComponent {
                return leftComponent < rightComponent ? .orderedAscending : .orderedDescending
            }
        }
        return .orderedSame
    }

    private static func numericVersion(_ version: String) -> [Int]? {
        var value = version.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.first == "v" || value.first == "V" {
            value.removeFirst()
        }
        guard let numericPart = value.split(whereSeparator: { $0 == "-" || $0 == "+" }).first else {
            return nil
        }

        let components = numericPart.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...4).contains(components.count) else { return nil }
        let numbers = components.compactMap { Int($0) }
        guard numbers.count == components.count, numbers.allSatisfy({ $0 >= 0 }) else {
            return nil
        }
        return numbers
    }

    private static func uniqueDestination(for filename: String, in directory: URL) -> URL {
        let safeName = URL(fileURLWithPath: filename).lastPathComponent
        let original = directory.appendingPathComponent(safeName)
        guard FileManager.default.fileExists(atPath: original.path) else { return original }

        let fileURL = URL(fileURLWithPath: safeName)
        let stem = fileURL.deletingPathExtension().lastPathComponent
        let fileExtension = fileURL.pathExtension
        var suffix = 2
        while true {
            let candidateName = fileExtension.isEmpty
                ? "\(stem) (\(suffix))"
                : "\(stem) (\(suffix)).\(fileExtension)"
            let candidate = directory.appendingPathComponent(candidateName)
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
            suffix += 1
        }
    }

    private static let maximumDownloadSize = 250 * 1024 * 1024
}

private struct GitHubRelease: Decodable {
    let tagName: String
    let body: String?
    let assets: [GitHubReleaseAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case body
        case assets
    }
}

private struct GitHubReleaseAsset: Decodable {
    let name: String
    let size: Int
    let browserDownloadURL: URL

    enum CodingKeys: String, CodingKey {
        case name
        case size
        case browserDownloadURL = "browser_download_url"
    }
}

private enum UpdateError: LocalizedError {
    case invalidEndpoint
    case invalidResponse
    case noPublishedRelease
    case serverResponse(Int)
    case missingCurrentVersion
    case invalidVersion(String)
    case downloadFailed
    case invalidDownloadDestination
    case downloadTooLarge

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            "The update service URL is invalid."
        case .invalidResponse:
            "GitHub returned an invalid response."
        case .noPublishedRelease:
            "There are no stable Trajecta releases published yet."
        case .serverResponse(let statusCode):
            "GitHub returned HTTP \(statusCode). Try again later."
        case .missingCurrentVersion:
            "The installed app version could not be determined."
        case .invalidVersion(let version):
            "The release version “\(version)” is not in a supported numeric format."
        case .downloadFailed:
            "The release download returned an unsuccessful response."
        case .invalidDownloadDestination:
            "The download redirected to an untrusted destination; it was stopped."
        case .downloadTooLarge:
            "The update archive exceeds the 250 MB download limit."
        }
    }
}
