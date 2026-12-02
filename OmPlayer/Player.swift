import AVFoundation
import MediaPlayer
import UIKit

/// Plays one track a chosen number of times (or forever), with a fading sleep timer.
/// The audio background mode keeps it going with the screen locked or the app in the background.
@MainActor
final class Player: NSObject, ObservableObject {

    static let repeatOptions = [infinite, 1, 3, 11, 21, 54, 108]
    static let sleepOptions = [0, 5, 10, 15, 20, 30, 45, 60, 90]
    static let infinite = 0

    @Published private(set) var track: Track?
    @Published private(set) var isPlaying = false
    /// Which pass of the current track is playing, counted in every repeat mode including ∞.
    @Published private(set) var repetition = 1
    @Published private(set) var finished = false
    @Published private(set) var sleepRemaining: TimeInterval? // nil = off

    @Published var repeatIndex: Int {
        didSet {
            defaults.set(repeatIndex, forKey: Self.keyRepeat)
            applyRepeatCount()
        }
    }

    @Published var volume: Float {
        didSet {
            defaults.set(volume, forKey: Self.keyVolume)
            if sleepEndsAt == nil { audio?.volume = volume }
        }
    }

    var repeatCount: Int { Self.repeatOptions[repeatIndex] }

    private var audio: AVAudioPlayer?
    private let defaults = UserDefaults.standard
    private var sleepIndex = 0
    private var sleepEndsAt: Date?
    private var sleepTimer: Timer?
    private var loopWatch: Timer?
    private var lastPosition: TimeInterval = 0

    override init() {
        repeatIndex = min(defaults.integer(forKey: Self.keyRepeat), Self.repeatOptions.count - 1)
        volume = defaults.object(forKey: Self.keyVolume) as? Float ?? 1
        super.init()
        observeSession()
        setUpRemoteCommands()
    }

    // MARK: Playback

    /// Tapping the current track toggles it; any other track starts from the first repetition.
    func select(_ newTrack: Track) {
        if newTrack.id == track?.id {
            toggle()
            return
        }
        guard let player = try? AVAudioPlayer(contentsOf: newTrack.url) else { return }
        audio?.stop()
        player.delegate = self
        player.volume = audio?.volume ?? volume // keeps any sleep fade in progress
        audio = player
        track = newTrack
        repetition = 1
        finished = false
        applyRepeatCount()
        player.prepareToPlay()
        play()
    }

    func toggle() {
        isPlaying ? pause() : play()
    }

    func play() {
        guard let audio else { return }
        if finished {
            finished = false
            repetition = 1
            audio.currentTime = 0
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        audio.play()
        isPlaying = true
        updateNowPlaying()
    }

    func pause() {
        audio?.pause()
        isPlaying = false
        updateNowPlaying()
    }

    /// Stops and forgets the current track, e.g. when it is removed from the library.
    func clear() {
        loopWatch?.invalidate()
        loopWatch = nil
        audio?.stop()
        audio = nil
        track = nil
        isPlaying = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func cycleRepeat() {
        repeatIndex = (repeatIndex + 1) % Self.repeatOptions.count
    }

    /// Infinite loops natively; finite counts are restarted from the delegate so each pass is counted.
    private func applyRepeatCount() {
        audio?.numberOfLoops = repeatCount == Self.infinite ? -1 : 0
        if repeatCount != Self.infinite { repetition = min(repetition, repeatCount) }
        watchLoops()
    }

    /// AVAudioPlayer loops forever without reporting each pass, so ∞ mode counts passes by
    /// watching the position jump back to the start.
    private func watchLoops() {
        loopWatch?.invalidate()
        loopWatch = nil
        guard let audio, repeatCount == Self.infinite else { return }
        lastPosition = audio.currentTime
        let timer = Timer(timeInterval: Self.loopCheckInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkForLoop() }
        }
        RunLoop.main.add(timer, forMode: .common)
        loopWatch = timer
    }

    private func checkForLoop() {
        guard let audio else { return }
        let position = audio.currentTime
        if position + Self.loopCheckInterval < lastPosition {
            repetition += 1
            updateNowPlaying()
        }
        lastPosition = position
    }

    private func didFinishPass() {
        if repeatCount != Self.infinite && repetition < repeatCount {
            repetition += 1
            audio?.currentTime = 0
            audio?.play()
            updateNowPlaying()
        } else {
            finished = true
            isPlaying = false
            updateNowPlaying()
        }
    }

    // MARK: Sleep timer

    var sleepMinutes: Int { Self.sleepOptions[sleepIndex] }

    func cycleSleep() {
        sleepIndex = (sleepIndex + 1) % Self.sleepOptions.count
        setSleepTimer(minutes: Self.sleepOptions[sleepIndex])
    }

    private func setSleepTimer(minutes: Int) {
        sleepTimer?.invalidate()
        sleepTimer = nil
        audio?.volume = volume
        guard minutes > 0 else {
            sleepEndsAt = nil
            sleepRemaining = nil
            return
        }
        sleepEndsAt = Date().addingTimeInterval(TimeInterval(minutes * 60))
        let timer = Timer(timeInterval: Self.fadeStep, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sleepTick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        sleepTimer = timer
        sleepTick()
    }

    /// Counts down, lowers the volume over the last fadeDuration seconds, then pauses.
    private func sleepTick() {
        guard let endsAt = sleepEndsAt else { return }
        let remaining = endsAt.timeIntervalSinceNow
        if remaining <= 0 {
            pause()
            sleepIndex = 0
            setSleepTimer(minutes: 0)
            return
        }
        sleepRemaining = remaining
        if remaining < Self.fadeDuration {
            audio?.volume = volume * Float(remaining / Self.fadeDuration)
        }
    }

    // MARK: System integration

    private func observeSession() {
        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let info = note.userInfo ?? [:]
            let type = (info[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init)
            let options = AVAudioSession.InterruptionOptions(rawValue: info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            MainActor.assumeIsolated {
                guard let self else { return }
                if type == .began {
                    self.isPlaying = false
                    self.updateNowPlaying()
                } else if type == .ended, options.contains(.shouldResume), !self.finished {
                    self.play()
                }
            }
        }
        // Pause when headphones are unplugged, like Android's "becoming noisy".
        center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
                .flatMap(AVAudioSession.RouteChangeReason.init)
            MainActor.assumeIsolated {
                if reason == .oldDeviceUnavailable { self?.pause() }
            }
        }
    }

    private func setUpRemoteCommands() {
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.play() }
            return .success
        }
        commands.pauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.pause() }
            return .success
        }
        commands.togglePlayPauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.toggle() }
            return .success
        }
        commands.nextTrackCommand.isEnabled = false
        commands.previousTrackCommand.isEnabled = false
    }

    private func updateNowPlaying() {
        guard let track, let audio else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.subtitle,
            MPMediaItemPropertyPlaybackDuration: audio.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: audio.currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        let imageName = track.imageName
        if let image = Images.decode(imageName, pixels: 600) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private static let keyRepeat = "repeat_index"
    private static let keyVolume = "volume"
    private static let fadeDuration: TimeInterval = 15
    private static let fadeStep: TimeInterval = 0.25
    private static let loopCheckInterval: TimeInterval = 0.1
}

extension Player: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            guard player === self.audio else { return }
            self.didFinishPass()
        }
    }
}
