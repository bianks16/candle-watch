//
//  Persistence.swift
//  CandleWatch
//
//  JSON-on-disk storage for Codable models + image blob storage.
//

import UIKit

enum Persistence {
    static var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var photosURL: URL {
        let url = documentsURL.appendingPathComponent("photos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    private static func url(for name: String) -> URL {
        documentsURL.appendingPathComponent("\(name).json")
    }

    static func save<T: Encodable>(_ value: T, to name: String) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        do {
            let data = try encoder.encode(value)
            try data.write(to: url(for: name), options: .atomic)
        } catch {
            print("Persistence save error [\(name)]: \(error)")
        }
    }

    static func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        let fileURL = url(for: name)
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let data = try Data(contentsOf: fileURL)
            return try decoder.decode(T.self, from: data)
        } catch {
            print("Persistence load error [\(name)]: \(error)")
            return nil
        }
    }

    // MARK: - Photo blobs

    @discardableResult
    static func savePhoto(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.82) else { return nil }
        let name = "\(UUID().uuidString).jpg"
        let fileURL = photosURL.appendingPathComponent(name)
        do {
            try data.write(to: fileURL, options: .atomic)
            return name
        } catch {
            print("Photo save error: \(error)")
            return nil
        }
    }

    static func loadPhoto(_ fileName: String) -> UIImage? {
        let fileURL = photosURL.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }

    static func deletePhoto(_ fileName: String) {
        let fileURL = photosURL.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: fileURL)
    }
}
