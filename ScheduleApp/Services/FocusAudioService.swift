import AVFoundation
import AudioToolbox
import Foundation

final class FocusAudioService {
    static let shared = FocusAudioService()

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var isPlaying = false
    private let lock = NSLock()

    private var currentType: AmbientSoundType = .off
    private var volume: Float = 0.45
    private var lastOut: Float = 0.0
    private var phase1: Double = 0.0
    private var phase2: Double = 0.0
    private var phase3: Double = 0.0
    private var lfoPhase: Double = 0.0

    private init() {}

    func setAmbient(_ type: AmbientSoundType, volume: Float) {
        lock.lock()
        currentType = type
        self.volume = volume
        lock.unlock()

        if type == .off {
            stopAmbient()
            return
        }

        configureSession()

        if !isPlaying {
            startEngine()
        }
    }

    func updateVolume(_ newVolume: Float) {
        lock.lock()
        volume = newVolume
        lock.unlock()
    }

    func stopAmbient() {
        if isPlaying {
            engine.stop()
            if let node = sourceNode {
                engine.detach(node)
                sourceNode = nil
            }
            isPlaying = false
        }
    }

    func playChime(enabled: Bool, isAlarm: Bool = false) {
        guard enabled else { return }
        if isAlarm {
            AudioServicesPlaySystemSound(1005)
        } else {
            AudioServicesPlaySystemSound(1057)
        }
    }

    private func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func startEngine() {
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)

            self.lock.lock()
            let soundType = self.currentType
            let vol = self.volume
            var last = self.lastOut
            var p1 = self.phase1
            var p2 = self.phase2
            var p3 = self.phase3
            var lp = self.lfoPhase
            self.lock.unlock()

            let twoPi = 2.0 * Double.pi

            for frame in 0..<Int(frameCount) {
                var sample: Float = 0.0
                switch soundType {
                case .off:
                    sample = 0.0
                case .brown:
                    let white = Float.random(in: -1.0...1.0)
                    last = (last + 0.02 * white) / 1.02
                    sample = max(-0.9, min(0.9, last * 2.8)) * vol * 0.45
                case .rain:
                    let white = Float.random(in: -1.0...1.0)
                    last = (last + 0.14 * white) / 1.14
                    let shimmer = white * 0.18
                    sample = max(-0.9, min(0.9, (last * 1.4 + shimmer))) * vol * 0.35
                case .pad:
                    let lfo = 0.65 + 0.35 * sin(lp)
                    let s1 = sin(p1)
                    let s2 = sin(p2) * 0.65
                    let s3 = sin(p3) * 0.4
                    sample = Float((s1 + s2 + s3) * 0.16 * lfo) * vol
                    p1 += twoPi * 220.0 / sampleRate
                    p2 += twoPi * 329.63 / sampleRate
                    p3 += twoPi * 493.88 / sampleRate
                    lp += twoPi * 0.14 / sampleRate
                    if p1 > twoPi { p1 -= twoPi }
                    if p2 > twoPi { p2 -= twoPi }
                    if p3 > twoPi { p3 -= twoPi }
                    if lp > twoPi { lp -= twoPi }
                }

                for buffer in ablPointer {
                    if let data = buffer.mData?.assumingMemoryBound(to: Float.self) {
                        data[frame] = sample
                    }
                }
            }

            self.lock.lock()
            self.lastOut = last
            self.phase1 = p1
            self.phase2 = p2
            self.phase3 = p3
            self.lfoPhase = lp
            self.lock.unlock()

            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)

        do {
            try engine.start()
            isPlaying = true
        } catch {
            stopAmbient()
        }
    }
}
