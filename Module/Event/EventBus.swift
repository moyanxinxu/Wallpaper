//
//  EventBus.swift
//  Wallpaper
//
//  Created by 田健翔 on 2026/12/14.
//

import Combine
import Foundation
import os

final class EventBus: @unchecked Sendable {
    static let shared = EventBus()

    private init() {}

    private let lock = OSAllocatedUnfairLock()
    private var subjects: [EventTopic: PassthroughSubject<Event, Never>] = [:]

    private func subject(for topic: EventTopic)
        -> PassthroughSubject<Event, Never>
    {
        lock.withLock {
            if let existing = subjects[topic] {
                return existing
            }
            let created = PassthroughSubject<Event, Never>()
            subjects[topic] = created
            return created
        }
    }

    func publish(_ event: Event) {
        let target = subject(for: event.topic)
        target.send(event)
    }

    func subscribe(to topic: EventTopic) -> AnyPublisher<Event, Never> {
        subject(for: topic).eraseToAnyPublisher()
    }
}
