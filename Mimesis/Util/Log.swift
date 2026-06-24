import Foundation
import os

/// One unified logger for the app, mirroring the rest of the Atelier native stack.
enum Log {
    static let app = Logger(subsystem: "app.atelier.mimesis", category: "app")
    static let ai = Logger(subsystem: "app.atelier.mimesis", category: "ai")
    static let capture = Logger(subsystem: "app.atelier.mimesis", category: "capture")
    static let media = Logger(subsystem: "app.atelier.mimesis", category: "media")
}
