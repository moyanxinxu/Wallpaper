//
//  TodayWallpaperView.swift
//  Wallpaper
//
//  Created by moyanxinxu on 2026/10/23.
//

import AppKit
import Combine
import SwiftUI
internal import UniformTypeIdentifiers

private enum ViewState {
    case waitNetwork
    case loading
    case downloading(id: UUID, title: String, progress: Double)
    case success(image: NSImage, url: URL, title: String)
    case cancelled
    case failed
}

struct TodayWallpaperView: View {
    private let provider = BingProvider()

    @State private var state: ViewState = .loading
    @State private var eventChan: AnyCancellable?

    var body: some View {
        VStack {
            switch state {
            case .loading:
                WallpaperDownloadProgress(progress: nil, title: nil)

            case .downloading(_, let title, let progress):
                WallpaperDownloadProgress(progress: progress, title: title)

            case .success(let image, let url, let title):
                WallpaperCarousel(image: image, url: url, title: title)

            case .failed, .waitNetwork:
                VStack {
                    ErrorView()

                    HStack {
                        Button("退出", systemImage: "power") {
                            NSApplication.shared.terminate(nil)
                        }

                        Button("重试", systemImage: "goforward") {
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(8)

            case .cancelled:
                VStack {
                    Text("下载已取消")

                    Button("重试", systemImage: "goforward") {
                        Task { await retryWallpaper() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .task {
            await loadWallpaper()
        }
    }

    private func retryWallpaper() async {
        cancelCurrentDownload()
        stopObservingDownloadEvents()
        await loadWallpaper()
    }

    private func cancelCurrentDownload() {
        guard case .downloading(let id, _, _) = state else {
            return
        }

        DownloadManager.shared.cancel(id)
    }

    private func observeDownloadEvents(for id: UUID, title: String) {
        eventChan = EventBus.shared
            .subscribe(to: .download)
            .sink { event in
                guard event.payload.id == id else { return }

                switch event.payload {
                case .downloadProgress(_, let progress):
                    Task { @MainActor in
                        state = .downloading(
                            id: id,
                            title: title,
                            progress: progress
                        )
                    }

                case .downloadCompleted(_, let url):
                    Task.detached(priority: .userInitiated) {
                        await stepAtDownloadCompleted(url: url, title: title)
                    }

                case .downloadFailed:
                    Task { @MainActor in stepAtDownloadFailed() }

                case .downloadCancelled:
                    Task { @MainActor in stepAtDownloadCancelled() }
                }
            }
    }

    private func stopObservingDownloadEvents() {
        eventChan?.cancel()
        eventChan = nil
    }

    private func stepAtDownloadFailed() {
        state = .failed
        stopObservingDownloadEvents()
    }

    private func stepAtDownloadCancelled() {
        state = .cancelled
        stopObservingDownloadEvents()
    }

    // MARK: TODO
    private func stepAtDownloadCompleted(url: URL, title: String) async {
        guard let image = NSImage(contentsOf: url), image.isValid else {
            stepAtDownloadFailed()
            return
        }

        let dir = try! getTodayDirectory()
        let target = dir.appendingPathComponent(title, conformingTo: .jpeg)

        do {
            try FileManager.default.moveItem(at: url, to: target)
        } catch {
            stepAtDownloadFailed()
            return
        }

        stopObservingDownloadEvents()

        try? await Task.sleep(for: .seconds(2))

        state = .success(image: image, url: target, title: title)
    }

    private func stepAtHavingWallpaperCache(_ url: URL) {
        guard let image = NSImage(contentsOf: url), image.isValid else {
            state = .failed
            return
        }
        state = .success(image: image, url: url, title: getFileName(url))
    }

    private func stepAtWifiIsReadyAndNoCache() async throws {
        guard let wallpaper = try await provider.fetch().first else {
            state = .failed
            return
        }

        guard let url = wallpaper.nsUrl else {
            state = .failed
            return
        }

        let id = DownloadManager.shared.prepare(from: url)
        observeDownloadEvents(for: id, title: wallpaper.title)

        state = .downloading(id: id, title: wallpaper.title, progress: 0)

        DownloadManager.shared.start(id)
    }

    private func loadWallpaper() async {
        let lifecycle = Lifecycle<Void>(
            onMutate: {
                state = .loading
            },
            onError: { _ in
                state = .failed
            }
        )

        await lifecycle.invoke {
            // 创建今日壁纸目录
            try createTodayDirectory()

            // 检查本地壁纸缓存
            if let url = try getTodayWallpaperUrl() {
                stepAtHavingWallpaperCache(url)
                return
            }

            // 检查网络状态
            let wifiReady = await NetworkManager.shared.isWifiReady()
            try Task.checkCancellation()

            guard wifiReady else {
                state = .waitNetwork
                return
            }

            // 获取壁纸并启动下载
            try await stepAtWifiIsReadyAndNoCache()
        }
    }
}

#Preview {
    TodayWallpaperView()
}
