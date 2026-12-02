import SwiftUI

/// Attribution for every bundled recording and photo, as their licenses require.
struct CreditsView: View {
    private struct Credit: Decodable, Identifiable {
        let kind: String
        let resource: String
        let title: String
        let author: String?
        let license: String
        let licenseUrl: String?
        let source: String
        var id: String { kind + resource }
    }

    private let credits: [Credit] = {
        guard let url = Bundle.main.url(forResource: "credits", withExtension: "json", subdirectory: "Media"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Credit].self, from: data)) ?? []
    }()

    var body: some View {
        List {
            Text("All bundled recordings and photographs come from Wikimedia Commons and are used under their free licenses. Audio you add yourself stays on your device.")
                .foregroundStyle(Theme.onSurface)
                .listRowBackground(Theme.surface)
            group("Recordings", kind: "audio")
            group("Photographs", kind: "image")
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func group(_ title: String, kind: String) -> some View {
        SwiftUI.Section(title) {
            ForEach(credits.filter { $0.kind == kind }) { c in
                VStack(alignment: .leading, spacing: 4) {
                    Text(c.title).font(.headline.weight(.medium)).foregroundStyle(Theme.onSurface)
                    HStack(spacing: 4) {
                        Text(c.author.flatMap { $0.isEmpty ? nil : $0 } ?? "Unknown author")
                        Text("·")
                        if let license = c.licenseUrl.flatMap(URL.init(string:)) {
                            Link(c.license, destination: license)
                        } else {
                            Text(c.license)
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    if let source = URL(string: c.source) {
                        Link("Wikimedia Commons", destination: source).font(.subheadline)
                    }
                }
                .padding(.vertical, 2)
                .listRowBackground(Theme.surface)
            }
        }
    }
}
