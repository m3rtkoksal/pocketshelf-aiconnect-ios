import Foundation
import Network

/// Serves the bundled `Web/` folder over http://127.0.0.1 so AI Connect sees a real localhost origin.
/// Site keys work on 127.0.0.1, and `safariLink` can build an `x-safari-http://127.0.0.1:…` handoff.
actor LocalWebServer {
    enum ServerError: Error, LocalizedError {
        case missingWebRoot
        case failedToBind
        case invalidPort

        var errorDescription: String? {
            switch self {
            case .missingWebRoot: "The Web folder is missing from the app bundle."
            case .failedToBind: "The local AI Connect server could not bind to 127.0.0.1."
            case .invalidPort: "The local AI Connect server started without a port."
            }
        }
    }

    private var listener: NWListener?
    private var root: URL?
    private(set) var port: UInt16?

    func start(root: URL) async throws -> URL {
        self.root = root
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        parameters.requiredInterfaceType = .loopback
        let listener = try NWListener(using: parameters, on: .any)
        self.listener = listener

        return try await withCheckedThrowingContinuation { continuation in
            let resumed = ResumeFlag()
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    guard let rawPort = listener.port?.rawValue, rawPort > 0 else {
                        if resumed.take() {
                            continuation.resume(throwing: ServerError.invalidPort)
                        }
                        return
                    }
                    Task { await self.setPort(rawPort) }
                    if resumed.take() {
                        if let url = URL(string: "http://127.0.0.1:\(rawPort)/") {
                            continuation.resume(returning: url)
                        } else {
                            continuation.resume(throwing: ServerError.invalidPort)
                        }
                    }
                case .failed:
                    if resumed.take() {
                        continuation.resume(throwing: ServerError.failedToBind)
                    }
                default:
                    break
                }
            }
            listener.newConnectionHandler = { connection in
                Task { await self.serve(connection) }
            }
            listener.start(queue: .global(qos: .userInitiated))
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
        port = nil
    }

    private func setPort(_ value: UInt16) {
        port = value
    }

    private func serve(_ connection: NWConnection) {
        connection.start(queue: .global(qos: .userInitiated))
        receive(on: connection, buffer: Data())
    }

    private func receive(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, isComplete, error in
            Task {
                await self.handleReceive(
                    connection: connection,
                    buffer: buffer,
                    data: data,
                    isComplete: isComplete,
                    error: error
                )
            }
        }
    }

    private func handleReceive(
        connection: NWConnection,
        buffer: Data,
        data: Data?,
        isComplete: Bool,
        error: NWError?
    ) {
        if error != nil {
            connection.cancel()
            return
        }
        var next = buffer
        if let data {
            next.append(data)
        }
        if let range = next.range(of: Data("\r\n\r\n".utf8)) {
            let headerData = next.subdata(in: next.startIndex..<range.lowerBound)
            respond(to: headerData, on: connection)
            return
        }
        if isComplete {
            connection.cancel()
            return
        }
        receive(on: connection, buffer: next)
    }

    private func respond(to headerData: Data, on connection: NWConnection) {
        guard let header = String(data: headerData, encoding: .utf8) else {
            send(status: 400, contentType: "text/plain", body: Data("Bad request".utf8), on: connection)
            return
        }
        let firstLine = header.split(separator: "\r\n", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
        let parts = firstLine.split(separator: " ")
        guard parts.count >= 2, parts[0] == "GET" else {
            send(status: 405, contentType: "text/plain", body: Data("GET only".utf8), on: connection)
            return
        }
        let rawPath = String(parts[1])
        let path = rawPath.split(separator: "?").first.map(String.init) ?? "/"
        serveFile(path: path, on: connection)
    }

    private func serveFile(path: String, on connection: NWConnection) {
        guard let root else {
            send(status: 500, contentType: "text/plain", body: Data("Server has no root".utf8), on: connection)
            return
        }
        let relative = path == "/" ? "index.html" : String(path.drop(while: { $0 == "/" }))
        if relative.contains("..") {
            send(status: 403, contentType: "text/plain", body: Data("Forbidden".utf8), on: connection)
            return
        }
        let fileURL = root.appendingPathComponent(relative).standardizedFileURL
        let rootPath = root.standardizedFileURL.path
        let allowedPrefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        guard fileURL.path.hasPrefix(allowedPrefix), FileManager.default.fileExists(atPath: fileURL.path) else {
            send(status: 404, contentType: "text/plain", body: Data("Not found".utf8), on: connection)
            return
        }
        do {
            let body = try Data(contentsOf: fileURL)
            send(status: 200, contentType: mimeType(for: fileURL.pathExtension), body: body, on: connection)
        } catch {
            send(status: 500, contentType: "text/plain", body: Data("Read failed".utf8), on: connection)
        }
    }

    private func mimeType(for ext: String) -> String {
        switch ext.lowercased() {
        case "html": "text/html; charset=utf-8"
        case "js": "text/javascript; charset=utf-8"
        case "css": "text/css; charset=utf-8"
        case "json": "application/json; charset=utf-8"
        case "map": "application/json; charset=utf-8"
        case "svg": "image/svg+xml"
        case "png": "image/png"
        default: "application/octet-stream"
        }
    }

    private func send(status: Int, contentType: String, body: Data, on connection: NWConnection) {
        let reason: String
        switch status {
        case 200: reason = "OK"
        case 400: reason = "Bad Request"
        case 403: reason = "Forbidden"
        case 404: reason = "Not Found"
        case 405: reason = "Method Not Allowed"
        default: reason = "Error"
        }
        var header = "HTTP/1.1 \(status) \(reason)\r\n"
        header += "Content-Type: \(contentType)\r\n"
        header += "Content-Length: \(body.count)\r\n"
        header += "Connection: close\r\n"
        header += "Cache-Control: no-store\r\n"
        header += "\r\n"
        var payload = Data(header.utf8)
        payload.append(body)
        connection.send(content: payload, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

/// Ensures a checked continuation is resumed once from NWListener callbacks.
private final class ResumeFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var open = true

    func take() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard open else { return false }
        open = false
        return true
    }
}

enum WebRoot {
    static func bundled() -> URL? {
        if let url = Bundle.main.url(forResource: "Web", withExtension: nil) {
            return url
        }
        if let resource = Bundle.main.resourceURL {
            let candidate = resource.appendingPathComponent("Web", isDirectory: true)
            if FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return nil
    }
}
