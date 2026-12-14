import Foundation

/// The bundled starter library plus audio the user has imported from Files.
@MainActor
final class Library: ObservableObject {

    @Published private(set) var tracks: [Track] = []

    private struct Builtin {
        let file: String
        let title: String
        let subtitle: String
        let image: String
        let section: Section
    }

    /// An imported file, copied into the app's Documents so it stays playable.
    private struct Imported: Codable {
        let file: String
        let title: String
    }

    private let builtins: [Builtin] = [
        // Chants & Mantras
        Builtin(file: "om", title: "Om", subtitle: "Universal sacred sound", image: "img_om_sun", section: .chants),
        Builtin(file: "om_shanti", title: "Om Shanti", subtitle: "Peace mantra for inner quiet", image: "img_om_sunburst", section: .chants),
        Builtin(file: "om_namah_shivaya", title: "Om Namah Shivaya", subtitle: "Panchakshara mantra", image: "img_shiva_nataraja", section: .chants),
        Builtin(file: "om_namah_sivaya", title: "Om Namah Shivaya (Chant)", subtitle: "Rhythmic Shiva chant", image: "img_shiva_nataraja", section: .chants),
        Builtin(file: "om_maha_mrityunjaya", title: "Maha Mrityunjaya Mantra", subtitle: "Om Tryambakam Yajamahe", image: "img_shiva_nataraja", section: .chants),
        Builtin(file: "om_gam_ganapataye_namaha", title: "Om Gam Ganapataye Namaha", subtitle: "Ganesha mantra for removing obstacles", image: "img_ganesha", section: .chants),
        Builtin(file: "om_namo_bhagavate_vasudevaya", title: "Om Namo Bhagavate Vasudevaya", subtitle: "Twelve-syllable Vishnu mantra", image: "img_krishna", section: .chants),
        Builtin(file: "om_namo_narayanaya", title: "Om Namo Narayanaya", subtitle: "Eight-syllable Ashtakshara mantra", image: "img_krishna", section: .chants),
        Builtin(file: "om_shreem_hreem", title: "Om Shreem Hreem", subtitle: "Mahalakshmi mantra for abundance", image: "img_sri_yantra", section: .chants),
        Builtin(file: "om_mani", title: "Om Mani Padme Hum", subtitle: "Mantra of compassion", image: "img_om_mani_wheel", section: .chants),
        Builtin(file: "gayatri", title: "Gayatri Mantra", subtitle: "Rig Veda 3.62.10", image: "img_gayatri_devi", section: .chants),
        Builtin(file: "asato_ma", title: "Asato Ma Sadgamaya", subtitle: "Lead me from unreal to real", image: "img_diya_lamp", section: .chants),
        Builtin(file: "durga", title: "Durga Mantra", subtitle: "Om Dum Durgayei Namaha", image: "img_durga_face", section: .chants),
        Builtin(file: "green_tara", title: "Green Tara Mantra", subtitle: "Om Tare Tuttare Ture Soha", image: "img_green_tara_art", section: .chants),
        Builtin(file: "guru_mantra", title: "Guru Mantra", subtitle: "Gurur Brahma Gurur Vishnu", image: "img_guru_maharishi", section: .chants),
        Builtin(file: "hanuman_mantra", title: "Hanuman Mantra", subtitle: "Mantra for strength and devotion", image: "img_hanuman", section: .chants),
        Builtin(file: "maha_mantra", title: "Maha Mantra", subtitle: "Hare Krishna Hare Rama", image: "img_krishna", section: .chants),
        Builtin(file: "medicine_buddha", title: "Medicine Buddha Mantra", subtitle: "Tayata Om Bekandze Bekandze", image: "img_bodhi_buddha", section: .chants),
        Builtin(file: "mul_mantar", title: "Mul Mantar", subtitle: "Ik Onkar - Root chant of Sikhism", image: "img_ik_onkar", section: .chants),
        Builtin(file: "nam_myoho", title: "Nam Myoho Renge Kyo", subtitle: "Lotus Sutra chant", image: "img_nam_myoho_circle", section: .chants),
        Builtin(file: "navkar_mantra", title: "Navkar Mantra", subtitle: "Fundamental Jain prayer", image: "img_ahimsa_hand", section: .chants),
        Builtin(file: "oneness", title: "Oneness Meditation", subtitle: "Universal harmony chant", image: "img_oneness_earth", section: .chants),
        Builtin(file: "sahana", title: "Om Saha Navavatu", subtitle: "Shanti mantra for study and practice", image: "img_diya_lamp", section: .chants),
        Builtin(file: "saraswati", title: "Saraswati Mantra", subtitle: "Mantra for knowledge and wisdom", image: "img_saraswati_swan", section: .chants),
        Builtin(file: "shani_mantra", title: "Shani Mantra", subtitle: "Om Sham Shanaiscaryaye Namah", image: "img_shani_dev", section: .chants),
        Builtin(file: "soham", title: "Soham", subtitle: "Breath mantra - I am That", image: "img_so_hum", section: .chants),
        Builtin(file: "surya_mantra", title: "Surya Mantra", subtitle: "Sun salutation mantra", image: "img_flaming_sun", section: .chants),
        Builtin(file: "universal", title: "Universal Peace Chant", subtitle: "Sarvesham Svastir Bhavatu", image: "img_oneness_earth", section: .chants),

        // Bowls, Gongs & Bells
        Builtin(file: "conch_shell", title: "Conch Shell (Shankha)", subtitle: "Sacred ritual horn", image: "img_bells", section: .sounds),
        Builtin(file: "double_bell", title: "Double Bell", subtitle: "Two bell strikes", image: "img_bells", section: .sounds),
        Builtin(file: "gong", title: "Gong", subtitle: "Resonant gong strike", image: "img_gong", section: .sounds),
        Builtin(file: "long_bell", title: "Long Bell", subtitle: "Sustained bell tone", image: "img_bell_pavilion", section: .sounds),
        Builtin(file: "silence", title: "Silence", subtitle: "Quiet space for meditation", image: "img_silence_hush", section: .sounds),
        Builtin(file: "simple_bell", title: "Simple Bell", subtitle: "Clear bell ring", image: "img_bells", section: .sounds),
        Builtin(file: "singing_bowl", title: "Singing Bowl", subtitle: "Tibetan bowl strike", image: "img_bodhgaya", section: .sounds),
        Builtin(file: "temple_bell", title: "Temple Bell", subtitle: "Large temple bell", image: "img_bell_pavilion", section: .sounds),
    ]

    private let defaults = UserDefaults.standard
    private let importDir = URL.documentsDirectory.appending(path: "My Audio", directoryHint: .isDirectory)

    init() {
        reload()
    }

    func find(_ id: String) -> Track? { tracks.first { $0.id == id } }

    private func reload() {
        tracks = builtinTracks() + importedTracks()
    }

    /// Built-ins whose files are missing from the build are skipped.
    private func builtinTracks() -> [Track] {
        builtins.compactMap { b in
            guard let url = Bundle.main.url(forResource: b.file, withExtension: "m4a", subdirectory: "Media/Audio")
            else { return nil }
            let image = Images.exists(b.image) ? b.image : Track.defaultImage
            return Track(id: "builtin:\(b.file)", title: b.title, subtitle: b.subtitle,
                         url: url, imageName: image, section: b.section)
        }
    }

    private func importedTracks() -> [Track] {
        imported().map { item in
            Track(id: "user:\(item.file)", title: item.title, subtitle: "From your device",
                  url: importDir.appending(path: item.file), imageName: Track.defaultImage, section: .mine)
        }
    }

    private func imported() -> [Imported] {
        guard let data = defaults.data(forKey: Self.keyImported) else { return [] }
        return (try? JSONDecoder().decode([Imported].self, from: data)) ?? []
    }

    private func save(_ items: [Imported]) {
        defaults.set(try? JSONEncoder().encode(items), forKey: Self.keyImported)
    }

    /// Copies a file picked with the document picker into the app so access never lapses.
    func importFile(_ source: URL) throws {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }

        try FileManager.default.createDirectory(at: importDir, withIntermediateDirectories: true)
        let file = "\(UUID().uuidString).\(source.pathExtension)"
        try FileManager.default.copyItem(at: source, to: importDir.appending(path: file))

        var items = imported()
        items.append(Imported(file: file, title: source.deletingPathExtension().lastPathComponent))
        save(items)
        reload()
    }

    func remove(_ track: Track) {
        guard track.section == .mine else { return }
        save(imported().filter { "user:\($0.file)" != track.id })
        try? FileManager.default.removeItem(at: track.url)
        reload()
    }

    private static let keyImported = "imported"
}
