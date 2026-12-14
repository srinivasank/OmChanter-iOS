import SwiftUI

/// The bottom card: current track, repetition status, repeat count, sleep timer and volume.
/// It floats as a glass card so the list shows through as it scrolls underneath.
struct PlayerPanel: View {
    @EnvironmentObject private var player: Player

    var body: some View {
        if let track = player.track {
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Thumbnail(name: track.imageName, size: 52, radius: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title).font(.headline.weight(.medium)).foregroundStyle(Theme.onSurface)
                        Text(status).font(.footnote).foregroundStyle(Theme.muted).monospacedDigit()
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                    playCount
                    Button(action: player.toggle) {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Theme.onPrimary)
                            .frame(width: 52, height: 52)
                            .contentTransition(.symbolEffect(.replace))
                            .glass(in: Circle(), tint: Theme.primary, interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(player.isPlaying ? "Pause" : "Play")
                }
                HStack(spacing: 8) {
                    pill(repeatLabel, action: player.cycleRepeat)
                    pill(sleepLabel, action: player.cycleSleep)
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                        .padding(.leading, 2)
                    Slider(value: $player.volume, in: 0...1)
                        .accessibilityLabel("Volume")
                }
            }
            .padding(14)
            .glass(in: RoundedRectangle(cornerRadius: 30))
            .shadow(color: .black.opacity(0.12), radius: 16, y: 4)
            .frame(maxWidth: Theme.readableWidth)
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
        }
    }

    /// How many times the current track has been played, counting the pass in progress.
    private var playCount: some View {
        VStack(spacing: 0) {
            Text("×\(player.repetition)")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.primary)
                .contentTransition(.numericText(value: Double(player.repetition)))
            Text("played")
                .font(.caption2)
                .foregroundStyle(Theme.muted)
        }
        .monospacedDigit()
        .animation(.snappy, value: player.repetition)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(player.repetition == 1 ? "Played once" : "Played \(player.repetition) times")
    }

    private var status: String {
        if player.repeatCount == Player.infinite { return "Looping" }
        if player.finished { return "Finished \(player.repeatCount) repetitions" }
        return "Repetition \(player.repetition) of \(player.repeatCount)"
    }

    private var repeatLabel: String {
        player.repeatCount == Player.infinite ? "Repeat ∞" : "Repeat \(player.repeatCount)×"
    }

    private var sleepLabel: String {
        guard let left = player.sleepRemaining else { return "Sleep off" }
        let seconds = Int(left.rounded(.up))
        return String(format: "Sleep %d:%02d", seconds / 60, seconds % 60)
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.onTonal)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .glass(in: Capsule(), tint: Theme.tonal.opacity(0.6), interactive: true)
        }
        .buttonStyle(.plain)
    }
}
