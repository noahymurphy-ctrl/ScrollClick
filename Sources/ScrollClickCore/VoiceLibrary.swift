import AVFoundation

struct VoiceParameters {
    let baseFrequency: Double
    let noiseMix: Double       // 0 = pure tone, 1 = pure noise
    let decaySeconds: Double
    let filterCutoff: Double   // Hz, one-pole lowpass applied to the noise component
}

public enum VoiceLibrary {
    public static let sampleRate: Double = 44_100

    private static func parameters(for voice: Voice) -> VoiceParameters {
        switch voice {
        case .nok: return VoiceParameters(baseFrequency: 900, noiseMix: 0.2, decaySeconds: 0.02, filterCutoff: 4000)
        case .vyl: return VoiceParameters(baseFrequency: 500, noiseMix: 0.5, decaySeconds: 0.04, filterCutoff: 2500)
        case .glu: return VoiceParameters(baseFrequency: 300, noiseMix: 0.6, decaySeconds: 0.06, filterCutoff: 1200)
        case .dib: return VoiceParameters(baseFrequency: 1200, noiseMix: 0.1, decaySeconds: 0.015, filterCutoff: 6000)
        case .plo: return VoiceParameters(baseFrequency: 220, noiseMix: 0.3, decaySeconds: 0.05, filterCutoff: 900)
        case .tok: return VoiceParameters(baseFrequency: 700, noiseMix: 0.15, decaySeconds: 0.03, filterCutoff: 3000)
        case .rub: return VoiceParameters(baseFrequency: 400, noiseMix: 0.7, decaySeconds: 0.045, filterCutoff: 1800)
        }
    }

    /// Synthesizes a short click: a tone/filtered-noise mix shaped by an exponential decay envelope.
    public static func makeBuffer(for voice: Voice) -> AVAudioPCMBuffer {
        let params = parameters(for: voice)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frameCount = AVAudioFrameCount(params.decaySeconds * 4 * sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: max(frameCount, 1))!
        buffer.frameLength = buffer.frameCapacity

        var rngState: UInt64 = 0x9E3779B97F4A7C15 &+ UInt64(params.baseFrequency)
        func nextNoise() -> Double {
            rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
            return (Double(rngState >> 11) / Double(1 << 53)) * 2 - 1
        }

        let channel = buffer.floatChannelData![0]
        let sampleCount = Int(buffer.frameLength)
        let dt = 1.0 / sampleRate
        var filteredNoise = 0.0
        let rc = 1.0 / (2 * Double.pi * params.filterCutoff)
        let alpha = dt / (rc + dt)

        for i in 0..<sampleCount {
            let t = Double(i) * dt
            let envelope = exp(-t / params.decaySeconds)
            let tone = sin(2 * Double.pi * params.baseFrequency * t)
            let rawNoise = nextNoise()
            filteredNoise += alpha * (rawNoise - filteredNoise)
            let sample = ((1 - params.noiseMix) * tone + params.noiseMix * filteredNoise) * envelope
            channel[i] = Float(sample)
        }
        return buffer
    }
}
