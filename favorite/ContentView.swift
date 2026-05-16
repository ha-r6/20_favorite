import MapKit
import PhotosUI
import SwiftData
import SwiftUI

/// 抹茶記録アプリのメイン画面です。
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MatchaRecord.createdAt, order: .reverse) private var records: [MatchaRecord]
    @State private var viewModel = MatchaViewModel()

    var body: some View {
        @Bindable var viewModel = viewModel

        TabView {
            NavigationStack {
                backgroundView {
                    ScrollView {
                        VStack(spacing: 16) {
                            mapCard(viewModel: viewModel)
                            filterBar(viewModel: viewModel)
                            entryList(viewModel: viewModel)
                        }
                        .padding()
                    }
                }
                .navigationTitle("記録一覧")
                .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("一覧", systemImage: "list.bullet.rectangle")
            }

            NavigationStack {
                backgroundView {
                    ScrollView {
                        VStack(spacing: 16) {
                            titleCard
                            inputCard(viewModel: viewModel)
                        }
                        .padding()
                    }
                }
                .navigationTitle("抹茶きろく")
                .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("記録", systemImage: "square.and.pencil")
            }
        }
        .task {
            viewModel.updateMapCamera(records: records)
        }
        .onChange(of: records.count) { _, _ in
            viewModel.updateMapCamera(records: records)
        }
        .onChange(of: viewModel.selectedPhotoItem) { _, _ in
            Task { await viewModel.updateSelectedPhotoData() }
        }
    }

    /// 全画面で使う和風背景です。
    private func backgroundView<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.87, green: 0.93, blue: 0.84),
                    Color(red: 0.76, green: 0.86, blue: 0.72)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            content()
        }
    }

    /// 記録タブ上部の説明カードです。
    private var titleCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("好きな抹茶を残そう")
                .font(.title3.weight(.bold))
                .foregroundStyle(Color(red: 0.08, green: 0.25, blue: 0.12))
            Text("スイーツも飲み物も、あとで見返せる自分だけの記録。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(red: 0.93, green: 0.97, blue: 0.90))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(red: 0.33, green: 0.53, blue: 0.30), lineWidth: 1)
        )
    }

    /// 新規記録の入力カードです。
    private func inputCard(viewModel: MatchaViewModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("新しく記録")
                .font(.headline)

            Picker("種類", selection: $viewModel.selectedKind) {
                ForEach(MatchaKind.allCases, id: \.self) { kind in
                    Text(kind.rawValue).tag(kind)
                }
            }
            .pickerStyle(.segmented)

            TextField(
                viewModel.selectedKind == .drink ? "名前（例: 抹茶ラテ）" : "名前（例: 抹茶ティラミス）",
                text: $viewModel.name
            )
                .textFieldStyle(.roundedBorder)
            TextField("お店・場所", text: $viewModel.shop)
                .textFieldStyle(.roundedBorder)

            VStack(alignment: .leading, spacing: 6) {
                Text("ひとことメモ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(red: 0.33, green: 0.53, blue: 0.30), lineWidth: 1)
                    if viewModel.memo.isEmpty {
                        Text("香りや味の感想をメモ")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.top, 10)
                    }
                    TextEditor(text: $viewModel.memo)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 8)
                        .padding(.top, 6)
                }
                .frame(height: 92)
            }

            PhotosPicker(selection: $viewModel.selectedPhotoItem, matching: .images) {
                Label(viewModel.selectedPhotoData == nil ? "写真を選ぶ" : "写真を変更", systemImage: "photo")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            if let data = viewModel.selectedPhotoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 160)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            TextField("地図用エリア名（例: 渋谷駅 / 京都駅）", text: $viewModel.mapPlaceName)
                .textFieldStyle(.roundedBorder)
            Text("地名を入れるだけで、保存時に地図へ反映します。")
                .font(.caption)
                .foregroundStyle(.secondary)
            if !viewModel.mapInputMessage.isEmpty {
                Text(viewModel.mapInputMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            DatePicker("飲んだ・食べた日", selection: $viewModel.tastedAt, displayedComponents: .date)
                .datePickerStyle(.compact)

            VStack(alignment: .leading, spacing: 6) {
                Text("満足度: \(viewModel.rating) / 5")
                    .font(.subheadline)
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { value in
                        Button {
                            viewModel.rating = value
                        } label: {
                            Image(systemName: value <= viewModel.rating ? "star.fill" : "star")
                                .foregroundStyle(Color(red: 0.14, green: 0.41, blue: 0.18))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Button {
                Task { await viewModel.addRecord(context: modelContext) }
            } label: {
                Text("記録する")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.13, green: 0.40, blue: 0.18))
            .disabled(viewModel.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
        .background(.white.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// 地図付き記録を表示するカードです。
    private func mapCard(viewModel: MatchaViewModel) -> some View {
        let mapRecords = viewModel.mapRecords(from: records)

        return VStack(alignment: .leading, spacing: 10) {
            Text("抹茶マップ")
                .font(.headline)

            if mapRecords.isEmpty {
                Text("地図付き記録がまだありません。記録タブでエリア名を入れてみましょう。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Map(position: $viewModel.mapCamera) {
                    ForEach(mapRecords) { record in
                        if let lat = record.latitude, let lon = record.longitude {
                            Marker(record.name, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))
                                .tint(.green)
                        }
                    }
                }
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding()
        .background(.white.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// 種類の絞り込みUIです。
    private func filterBar(viewModel: MatchaViewModel) -> some View {
        Picker("絞り込み", selection: $viewModel.filter) {
            ForEach(viewModel.filterItems, id: \.self) { item in
                Text(item).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    /// 記録一覧カードを生成します。
    private func entryList(viewModel: MatchaViewModel) -> some View {
        let filteredRecords = viewModel.filteredRecords(from: records)

        return VStack(alignment: .leading, spacing: 10) {
            Text("記録一覧")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.25, blue: 0.12))

            if filteredRecords.isEmpty {
                Text("まだ記録がありません。最初の一品を残してみましょう。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                ForEach(filteredRecords) { record in
                    HStack(alignment: .top, spacing: 12) {
                        Text(record.kind == .sweet ? "🍵" : "🫖")
                            .font(.title3)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(record.name)
                                .font(.headline)
                            Text("\(record.shop) ・ \(record.kind.rawValue)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(viewModel.dateText(record.createdAt))
                                .font(.caption2)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 3) {
                                ForEach(1...5, id: \.self) { value in
                                    Image(systemName: value <= record.rating ? "star.fill" : "star")
                                        .font(.caption)
                                        .foregroundStyle(Color(red: 0.14, green: 0.41, blue: 0.18))
                                }
                            }

                            if !record.memo.isEmpty {
                                Text(record.memo)
                                    .font(.footnote)
                            }

                            if let data = record.photoData, let image = UIImage(data: data) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(height: 110)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }

                            if record.latitude != nil, record.longitude != nil {
                                Text("📍\(record.placeName ?? "地図あり")")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                    }
                    .padding()
                    .background(Color.white.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.deleteRecord(record, context: modelContext)
                        } label: {
                            Text("削除")
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: MatchaRecord.self, inMemory: true)
}
