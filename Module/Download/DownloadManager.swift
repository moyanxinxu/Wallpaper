//
//  DownloadManager.swift
//  Wallpaper
//
//  Created by 田健翔 on 2026/12/14.
//
import Foundation

final class DownloadManager: NSObject {
    static let shared = DownloadManager()

    private var tasks: [UUID: URLSessionDownloadTask] = [:]

    private lazy var session = createSession()

    private override init() {
        super.init()
    }

    private func createSession() -> URLSession {
        return URLSession(
            configuration: .default,
            delegate: self,
            delegateQueue: .main
        )
    }

    func prepare(from url: URL) -> UUID {
        let id = UUID()

        let task = session.downloadTask(with: url)
        task.taskDescription = id.uuidString

        tasks[id] = task

        return id
    }

    @discardableResult
    func start(_ id: UUID) -> Bool {
        guard let task = tasks[id] else { return false }

        task.resume()
        return true
    }

    func cancel(_ id: UUID) {
        tasks[id]?.cancel()
        tasks.removeValue(forKey: id)
    }

    func cancelAll() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
    }

    private func send(_ payload: EventPayload) {
        EventBus.shared.publish(Event(topic: .download, payload: payload))
    }
}

extension DownloadManager: URLSessionDownloadDelegate {
    func urlSession(
        _ session: URLSession, downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        guard let id = downloadTask.taskDescription.flatMap(UUID.init),
            totalBytesExpectedToWrite > 0
        else {
            return
        }

        let p = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)

        send(.downloadProgress(id, progress: p))
    }

    // 下载完成时，系统会把下载好的文件暂时放在location指向的位置。
    func urlSession(
        _ session: URLSession, downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        guard let id = downloadTask.taskDescription.flatMap(UUID.init) else {
            return
        }

        guard
            let response = downloadTask.response as? HTTPURLResponse,
            (200...299).contains(response.statusCode)
        else {
            send(.downloadFailed(id, URLError(.badServerResponse)))
            return
        }

        let downloadsDirectory = FileManager.default.urls(
            for: .downloadsDirectory, in: .userDomainMask
        ).first!

        let fileExtension = response.suggestedFilename
            .map { URL(fileURLWithPath: $0).pathExtension }
            .flatMap { $0.isEmpty ? nil : $0 }

        let fileName = UUID().uuidString
        var destinationUrl = downloadsDirectory.appendingPathComponent(fileName)

        if let fileExtension {
            destinationUrl.appendPathExtension(fileExtension)
        }

        do {
            try FileManager.default.moveItem(at: location, to: destinationUrl)
        } catch {
            send(.downloadFailed(id, error))
            return
        }

        send(.downloadCompleted(id, destinationUrl))
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        guard let id = task.taskDescription.flatMap(UUID.init) else {
            return
        }

        tasks.removeValue(forKey: id)

        guard let error else { return }

        if (error as? URLError)?.code == .cancelled {
            send(.downloadCancelled(id))
            return
        }

        send(.downloadFailed(id, error))
    }
}
