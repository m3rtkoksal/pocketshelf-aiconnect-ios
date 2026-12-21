import Foundation

/// Messages the embedded AI Connect page posts through `webkit.messageHandlers.pocketShelf`.
public struct BridgeRequest: Equatable, Sendable, Codable {
    public enum Kind: String, Codable, Sendable {
        case listTools
        case callTool
        case ready
        case log
    }

    public var id: String
    public var type: Kind
    public var name: String?
    public var arguments: [String: JSONValue]
    public var message: String?

    public init(
        id: String,
        type: Kind,
        name: String? = nil,
        arguments: [String: JSONValue] = [:],
        message: String? = nil
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.arguments = arguments
        self.message = message
    }

    public static func decode(from body: Any) throws -> BridgeRequest {
        let data: Data
        if let dictionary = body as? [String: Any] {
            data = try JSONSerialization.data(withJSONObject: dictionary, options: [])
        } else if let string = body as? String, let encoded = string.data(using: .utf8) {
            data = encoded
        } else if let encoded = body as? Data {
            data = encoded
        } else {
            throw BridgeCodecError.unsupportedBody
        }
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(BridgeRequest.self, from: data)
        } catch {
            throw BridgeCodecError.invalidRequest(error.localizedDescription)
        }
    }
}

public struct BridgeResponse: Equatable, Sendable, Codable {
    public var id: String
    public var ok: Bool
    public var result: JSONValue?
    public var error: String?

    public init(id: String, ok: Bool, result: JSONValue? = nil, error: String? = nil) {
        self.id = id
        self.ok = ok
        self.result = result
        self.error = error
    }

    public static func success(id: String, result: JSONValue) -> BridgeResponse {
        BridgeResponse(id: id, ok: true, result: result, error: nil)
    }

    public static func failure(id: String, error: String) -> BridgeResponse {
        BridgeResponse(id: id, ok: false, result: nil, error: error)
    }

    public func jsonObject() throws -> [String: Any] {
        let data = try JSONEncoder().encode(self)
        let object = try JSONSerialization.jsonObject(with: data, options: [])
        guard let dictionary = object as? [String: Any] else {
            throw BridgeCodecError.encodingFailed
        }
        return dictionary
    }
}

public enum BridgeCodecError: Error, Equatable, Sendable {
    case unsupportedBody
    case invalidRequest(String)
    case encodingFailed
}

/// JSON values that round-trip through the WKScriptMessageHandler bridge without force unwraps.
public enum JSONValue: Equatable, Sendable, Codable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }

    public var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    public var boolValue: Bool? {
        if case .bool(let value) = self { return value }
        return nil
    }

    public var stringArray: [String]? {
        guard case .array(let values) = self else { return nil }
        let strings = values.compactMap(\.stringValue)
        return strings.count == values.count ? strings : nil
    }

    public static func encode<T: Encodable>(_ value: T) throws -> JSONValue {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(JSONValue.self, from: data)
    }
}

extension BridgeRequest {
    enum CodingKeys: String, CodingKey {
        case id, type, name, arguments, message
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        type = try container.decode(Kind.self, forKey: .type)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        arguments = try container.decodeIfPresent([String: JSONValue].self, forKey: .arguments) ?? [:]
        message = try container.decodeIfPresent(String.self, forKey: .message)
    }
}
