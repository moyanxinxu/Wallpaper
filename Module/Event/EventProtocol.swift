//
//  EventProtocol.swift
//  Wallpaper
//
//  Created by 田健翔 on 2026/12/14.
//

import Foundation

enum EventTopic: Hashable {
    case download
}

enum EventPayload {
    // 下载模块相关的事件
    case downloadProgress(UUID, progress: Double)
    case downloadCompleted(UUID, URL)
    case downloadFailed(UUID, Error)
    case downloadCancelled(UUID)
}

extension EventPayload {
    var id: UUID {
        switch self {
        case .downloadProgress(let id, _),
            .downloadCompleted(let id, _),
            .downloadFailed(let id, _),
            .downloadCancelled(let id):
            return id
        }
    }
}

struct Event {
    let topic: EventTopic
    let payload: EventPayload
}
