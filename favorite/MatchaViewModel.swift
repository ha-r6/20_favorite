import CoreLocation
import MapKit
import Observation
import PhotosUI
import SwiftData
import SwiftUI

/// 記録画面と一覧画面の状態・処理を管理するViewModelです。
@Observable
final class MatchaViewModel {
    var name = ""
    var shop = ""
    var memo = ""
    var selectedKind: MatchaKind = .sweet
    var rating = 3
    var tastedAt = Date()
    var mapPlaceName = ""
    var mapInputMessage = ""

    var filter: String = "すべて"

    var selectedPhotoItem: PhotosPickerItem?
    var selectedPhotoData: Data?
    var mapCamera: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671),
            span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)
        )
    )

    let filterItems = ["すべて", "スイーツ", "飲み物"]

    /// 写真ピッカーの選択結果をDataに読み込みます。
    func updateSelectedPhotoData() async {
        guard let selectedPhotoItem else {
            selectedPhotoData = nil
            return
        }
        if let data = try? await selectedPhotoItem.loadTransferable(type: Data.self) {
            selectedPhotoData = data
        }
    }

    /// 一覧表示用に、種類で記録を絞り込みます。
    func filteredRecords(from records: [MatchaRecord]) -> [MatchaRecord] {
        let base: [MatchaRecord]
        switch filter {
        case MatchaKind.sweet.rawValue:
            base = records.filter { $0.kind == .sweet }
        case MatchaKind.drink.rawValue:
            base = records.filter { $0.kind == .drink }
        default:
            base = records
        }
        return base
    }

    /// 地図に表示可能な記録だけを返します。
    func mapRecords(from records: [MatchaRecord]) -> [MatchaRecord] {
        filteredRecords(from: records).filter { $0.latitude != nil && $0.longitude != nil }
    }

    /// 入力内容から新しい記録を作成して保存します。
    func addRecord(context: ModelContext) async {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let trimmedPlace = mapPlaceName.trimmingCharacters(in: .whitespacesAndNewlines)
        let coordinate = await geocodePlace(trimmedPlace)

        if !trimmedPlace.isEmpty && coordinate == nil {
            mapInputMessage = "場所を特定できませんでした。例: 渋谷駅 / 京都駅で入力してみてください。"
        } else if !trimmedPlace.isEmpty {
            mapInputMessage = "地図に反映しました: \(trimmedPlace)"
        } else {
            mapInputMessage = ""
        }

        let record = MatchaRecord(
            name: trimmedName,
            shop: shop.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: selectedKind,
            rating: rating,
            memo: memo.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: tastedAt,
            placeName: trimmedPlace.isEmpty ? nil : trimmedPlace,
            latitude: coordinate?.latitude,
            longitude: coordinate?.longitude,
            photoData: selectedPhotoData
        )

        context.insert(record)
        try? context.save()

        resetInputForm()
    }

    /// 指定した記録を削除して保存します。
    func deleteRecord(_ record: MatchaRecord, context: ModelContext) {
        context.delete(record)
        try? context.save()
    }

    /// マップ表示が見やすいようにカメラ位置を更新します。
    func updateMapCamera(records: [MatchaRecord]) {
        let coords = records.compactMap { record -> CLLocationCoordinate2D? in
            guard let lat = record.latitude, let lon = record.longitude else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
        guard !coords.isEmpty else { return }

        if coords.count == 1, let only = coords.first {
            mapCamera = .region(
                MKCoordinateRegion(
                    center: only,
                    span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                )
            )
            return
        }

        let lats = coords.map(\.latitude)
        let lons = coords.map(\.longitude)
        guard let minLat = lats.min(),
              let maxLat = lats.max(),
              let minLon = lons.min(),
              let maxLon = lons.max() else { return }

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max((maxLat - minLat) * 1.6, 0.08),
            longitudeDelta: max((maxLon - minLon) * 1.6, 0.08)
        )
        mapCamera = .region(MKCoordinateRegion(center: center, span: span))
    }

    /// 日付表示を日本語フォーマットで返します。
    func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    /// 地名から緯度経度を取得します。
    private func geocodePlace(_ place: String) async -> CLLocationCoordinate2D? {
        guard !place.isEmpty else { return nil }
        let geocoder = CLGeocoder()
        do {
            let results = try await geocoder.geocodeAddressString(place)
            return results.first?.location?.coordinate
        } catch {
            return nil
        }
    }

    /// 記録後に入力フォームを初期化します。
    private func resetInputForm() {
        name = ""
        shop = ""
        memo = ""
        selectedKind = .sweet
        rating = 3
        tastedAt = Date()
        selectedPhotoItem = nil
        selectedPhotoData = nil
        mapPlaceName = ""
        mapInputMessage = ""
    }
}
