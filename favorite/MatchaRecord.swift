import Foundation
import SwiftData

/// 抹茶スイーツ・飲み物の1件分の記録データです。
enum MatchaKind: String, Codable, CaseIterable {
    case sweet = "スイーツ"
    case drink = "飲み物"
}

/// アプリ内で永続化する抹茶記録モデルです。
@Model
final class MatchaRecord {
    var id: UUID
    var name: String
    var shop: String
    var kindRawValue: String
    var rating: Int
    var memo: String
    var createdAt: Date
    var placeName: String?
    var latitude: Double?
    var longitude: Double?
    var photoData: Data?

    /// 文字列で保存した種類を、扱いやすい列挙型として返します。
    var kind: MatchaKind {
        get { MatchaKind(rawValue: kindRawValue) ?? .sweet }
        set { kindRawValue = newValue.rawValue }
    }

    /// 新しい抹茶記録を作成します。
    init(
        id: UUID = UUID(),
        name: String,
        shop: String,
        kind: MatchaKind,
        rating: Int,
        memo: String,
        createdAt: Date,
        placeName: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        photoData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.shop = shop
        self.kindRawValue = kind.rawValue
        self.rating = rating
        self.memo = memo
        self.createdAt = createdAt
        self.placeName = placeName
        self.latitude = latitude
        self.longitude = longitude
        self.photoData = photoData
    }
}
