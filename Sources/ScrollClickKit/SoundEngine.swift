import AVFoundation
import ScrollClickCore

public final class SoundEngine: SoundPlaying {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffers: [Voice: AVAudioPCMBuffer] = [:]

    public init() {
        engine.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: VoiceLibrary.sampleRate, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        for voice in Voice.allCases {
            buffers[voice] = VoiceLibrary.makeBuffer(for: voice)
        }
        try? engine.start()
    }

    public func play(voice: Voice, volume: Float) {
        guard let buffer = buffers[voice] else { return }
        player.volume = AudioMath.clampVolume(volume)
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying {
            player.play()
        }
    }
}
