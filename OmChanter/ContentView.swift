import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: Player

    @State private var importing = false
    @State private var importError: String?
    @State private var pendingRemoval: Track?
    @State private var showCredits = false

    var body: some View {
        NavigationStack {
            // Read the status bar height here; inside the full-bleed scroll view it reports zero.
            GeometryReader { outer in
                ScrollView {
                    VStack(spacing: 0) {
                        Hero(topInset: outer.safeAreaInsets.top,
                             onAdd: { importing = true }, onCredits: { showCredits = true })
                        VStack(spacing: 0) {
                            ForEach(Section.allCases, id: \.self) { section in
                                sectionRows(section)
                            }
                        }
                        .frame(maxWidth: Theme.readableWidth)
                    }
                }
                .ignoresSafeArea(edges: .top)
            }
            .background(Theme.background)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if player.track != nil { PlayerPanel() }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showCredits) { CreditsView() }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
            do {
                for url in try result.get() { try library.importFile(url) }
            } catch {
                importError = error.localizedDescription
            }
        }
        .alert("Couldn’t add audio", isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importError ?? "")
        }
        .alert("Remove from library?", isPresented: Binding(get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }),
               presenting: pendingRemoval) { track in
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                if player.track?.id == track.id { player.clear() }
                library.remove(track)
            }
        } message: { track in
            Text("“\(track.title)” will be removed from My Audio. The original file is not deleted.")
        }
    }

    @ViewBuilder
    private func sectionRows(_ section: Section) -> some View {
        let tracks = library.tracks.filter { $0.section == section }
        if !tracks.isEmpty || section == .mine {
            Text(section.title.uppercased())
                .font(.subheadline.weight(.semibold))
                .tracking(1.1)
                .foregroundStyle(Theme.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 6)
            ForEach(tracks) { track in
                TrackRow(track: track, playing: player.isPlaying && player.track?.id == track.id) {
                    player.select(track)
                }
                .contextMenu {
                    if track.section == .mine {
                        Button("Remove", systemImage: "trash", role: .destructive) { pendingRemoval = track }
                    }
                }
            }
            if section == .mine {
                AddRow { importing = true }
            }
        }
    }
}

private struct Hero: View {
    let topInset: CGFloat
    let onAdd: () -> Void
    let onCredits: () -> Void

    @AppStorage(Appearance.storageKey) private var appearance = Appearance.system
    @State private var image: UIImage?
    private let height: CGFloat = 290

    var body: some View {
        // Stretches when pulled down and scrolls away with the list, like the collapsing app bar.
        GeometryReader { geo in
            let pull = max(0, geo.frame(in: .global).minY)
            ZStack(alignment: .bottomLeading) {
                // The photo sits in an overlay so its fill size can't stretch the stack on wide screens.
                Theme.night.overlay {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                }
                .clipped()
                LinearGradient(colors: [.black.opacity(0.4), .black.opacity(0.13), .black.opacity(0.8)],
                               startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ॐ").font(.system(size: 56)).foregroundStyle(Theme.saffronLight)
                    Text("Om Chanter").font(.largeTitle.weight(.regular)).foregroundStyle(.white)
                    Text("Chants, mantras and bells").font(.subheadline).foregroundStyle(.white.opacity(0.87))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .frame(width: geo.size.width, height: height + pull)
            .clipped()
            .offset(y: -pull)
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 8) {
                    Menu {
                        Picker("Appearance", selection: $appearance) {
                            ForEach(Appearance.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                        }
                    } label: {
                        heroIcon(appearance.symbol)
                    }
                    .accessibilityLabel("Appearance")
                    Button(action: onAdd) { heroIcon("plus") }
                        .accessibilityLabel("Add audio")
                    Button(action: onCredits) { heroIcon("info") }
                        .accessibilityLabel("Credits")
                }
                .padding(.top, topInset + 4)
                .padding(.trailing, 16)
                .offset(y: -pull)
            }
        }
        .frame(height: height)
        .task { image = await Images.load("img_himalaya", pixels: 1400) }
    }

    private func heroIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .glass(in: Circle(), interactive: true)
    }
}

private struct TrackRow: View {
    let track: Track
    let playing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Thumbnail(name: track.imageName, size: 64, radius: 16)
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title).font(.headline.weight(.medium)).foregroundStyle(Theme.onSurface)
                    Text(track.subtitle).font(.subheadline).foregroundStyle(Theme.muted)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "waveform")
                    .foregroundStyle(Theme.primary)
                    .symbolEffect(.variableColor.iterative, isActive: playing)
                    .opacity(playing ? 1 : 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityValue(playing ? "Playing" : "")
    }
}

private struct AddRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Theme.surface)
                    .strokeBorder(Theme.primary, lineWidth: 1)
                    .frame(width: 64, height: 64)
                    .overlay { Image(systemName: "plus").font(.title2).foregroundStyle(Theme.primary) }
                Text("Add audio from your device")
                    .font(.headline.weight(.medium))
                    .foregroundStyle(Theme.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
    }
}

struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(configuration.isPressed ? Theme.primary.opacity(0.1) : .clear)
    }
}

struct Thumbnail: View {
    let name: String
    let size: CGFloat
    let radius: CGFloat

    @Environment(\.displayScale) private var scale
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Theme.surface
            if let image { Image(uiImage: image).resizable().scaledToFill() }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius))
        .task(id: name) {
            let pixels = Int(size * scale * 1.6) // thumbnails are cropped square from wider photos
            image = Images.cached(name, pixels: pixels)
            if image == nil { image = await Images.load(name, pixels: pixels) }
        }
    }
}
