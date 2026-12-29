import Flutter
import UIKit
import AVFoundation

#if USE_SPM_EXTERNAL_FRAMEWORK
import Swifty360Player
#endif

final class Video360View: UIView, Video360Host {
    private let messenger: FlutterBinaryMessenger
    private let suffix: String
    private var player: AVPlayer?
    private var scene: Swifty360View?
    private var endObserver: NSObjectProtocol?
    private var sinks: [ObjectIdentifier: VideoPigeonEventSink<Playback>] = [:]
    private var timeObserver: Any?
    private var observations: [NSKeyValueObservation] = []
    private var disposed = false
    private var useSensor = true
    private var loop = false
    private var reachedEnd = false

    init(viewId: String, messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        suffix = viewId
        super.init(frame: .zero)
        Video360HostSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func mediaURL(_ source: String) -> URL? {
        let prefix = "flutter-asset:"
        guard source.hasPrefix(prefix) else { return URL(string: source) }
        let asset = String(source.dropFirst(prefix.count))
        let key = FlutterDartProject.lookupKey(forAsset: asset)
        return Bundle.main.url(forResource: key, withExtension: nil)
    }

    func initialize(url: String, width: Double, height: Double, repeatVideo: Bool) {
        clearPlayer()
        loop = repeatVideo
        guard !url.isEmpty, let url = mediaURL(url) else {
            publish()
            return
        }
        let player = AVPlayer(url: url)
        self.player = player
        // Flutter may create the platform view before UIKit has assigned its bounds.
        // Starting at the Dart size here would add that size twice on first layout.
        let motion = Swifty360MotionManager.shared
        let scene = Swifty360View(withFrame: bounds, player: player, motionManager: motion)
        scene.useSensor = useSensor
        scene.setup(player: player, motionManager: motion)
        scene.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        player.automaticallyWaitsToMinimizeStalling = true
        self.scene = scene
        addSubview(scene)
        if let item = player.currentItem {
            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
            ) { [weak self, weak item] _ in
                guard let self = self, self.player?.currentItem === item else { return }
                self.reachedEnd = true
                if self.loop { self.play() }
                else { self.stop() }
            }
        }
        observePlayback()
    }

    func playbackEvents(sink: VideoPigeonEventSink<Playback>) -> (() -> Void)? {
        let id = ObjectIdentifier(sink)
        sinks[id] = sink
        if sinks.count == 1 { observePlayback() }
        else { sink.success(snapshot()) }
        return { [weak self] in
            guard let self = self else { return }
            self.sinks.removeValue(forKey: id)
            if self.sinks.isEmpty { self.stopObserving() }
        }
    }

    private func observePlayback() {
        guard !sinks.isEmpty else { return }
        publish()
        guard let player = player, let item = player.currentItem else { return }
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(value: 1, timescale: 4), queue: .main
        ) { [weak self] _ in self?.publish() }
        observations = [
            player.observe(\.timeControlStatus) { [weak self] _, _ in
                DispatchQueue.main.async { self?.publish() }
            },
            item.observe(\.duration) { [weak self] _, _ in
                DispatchQueue.main.async { self?.publish() }
            }
        ]
    }

    private func stopObserving() {
        observations.removeAll()
        if let token = timeObserver { player?.removeTimeObserver(token) }
        timeObserver = nil
    }

    private func publish() {
        guard !sinks.isEmpty else { return }
        let state = snapshot()
        for sink in sinks.values { sink.success(state) }
    }

    func snapshot() -> Playback {
        func milliseconds(_ time: CMTime?) -> Int64 {
            guard let seconds = time?.seconds, seconds.isFinite, seconds > 0 else { return 0 }
            return Int64(seconds * 1000)
        }
        return Playback(position: milliseconds(player?.currentTime()),
                        duration: milliseconds(player?.currentItem?.duration),
                        playing: player?.timeControlStatus == .playing)
    }

    func setUseSensor(enabled: Bool) {
        useSensor = enabled
        scene?.useSensor = enabled
    }

    func setLoop(enabled: Bool) { loop = enabled }
    func play() {
        if reachedEnd {
            reset()
            return
        }
        scene?.play()
    }
    func stop() { scene?.pause() }
    func reset() { jumpTo(milliseconds: 0) }

    func jumpTo(milliseconds: Double) {
        guard milliseconds.isFinite else { return }
        reachedEnd = false
        let target = CMTime(seconds: max(0, milliseconds) / 1000, preferredTimescale: 1000)
        player?.seek(to: target) { [weak self] finished in
            if finished { DispatchQueue.main.async { self?.publish() } }
        }
        scene?.play()
    }

    func seekTo(milliseconds: Double) {
        jumpTo(milliseconds: Double(snapshot().position) + milliseconds)
    }

    func pan(start: Bool, x: Double, y: Double) {
        scene?.cameraController.handlePan(isStart: start, point: CGPoint(x: x, y: y))
    }

    private func clearPlayer() {
        reachedEnd = false
        stopObserving()
        if let token = endObserver { NotificationCenter.default.removeObserver(token) }
        endObserver = nil
        scene?.tearDown()
        scene?.removeFromSuperview()
        scene = nil
        player?.replaceCurrentItem(with: nil)
        player = nil
    }

    func dispose() {
        guard !disposed else { return }
        disposed = true
        for sink in Array(sinks.values) { sink.endOfStream() }
        sinks.removeAll()
        clearPlayer()
        Video360HostSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
    }
}
