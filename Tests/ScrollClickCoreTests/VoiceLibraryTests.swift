import XCTest
import AVFoundation
@testable import ScrollClickCore

final class VoiceLibraryTests: XCTestCase {
    func test_everyVoice_producesNonEmptyBuffer() {
        for voice in Voice.allCases {
            let buffer = VoiceLibrary.makeBuffer(for: voice)
            XCTAssertGreaterThan(buffer.frameLength, 0, "\(voice) produced an empty buffer")
        }
    }

    func test_differentVoices_produceAcousticallyDistinctBuffers() {
        let nokBuffer = VoiceLibrary.makeBuffer(for: .nok)
        let vylBuffer = VoiceLibrary.makeBuffer(for: .vyl)
        let nokSamples = nokBuffer.floatChannelData![0]
        let vylSamples = vylBuffer.floatChannelData![0]
        let compareCount = min(Int(nokBuffer.frameLength), Int(vylBuffer.frameLength))
        var identicalCount = 0
        for i in 0..<compareCount where nokSamples[i] == vylSamples[i] {
            identicalCount += 1
        }
        XCTAssertLessThan(identicalCount, compareCount, "nok and vyl buffers should not be sample-identical")
    }

    func test_buffer_decaysTowardSilence() {
        let buffer = VoiceLibrary.makeBuffer(for: .tok)
        let samples = buffer.floatChannelData![0]
        let count = Int(buffer.frameLength)
        let headCount = count / 10
        let tailCount = count / 10

        var headEnergy: Float = 0
        for i in 0..<headCount { headEnergy += abs(samples[i]) }
        headEnergy /= Float(headCount)

        var tailEnergy: Float = 0
        for i in (count - tailCount)..<count { tailEnergy += abs(samples[i]) }
        tailEnergy /= Float(tailCount)

        XCTAssertLessThan(tailEnergy, headEnergy, "buffer should decay toward the end, not sustain")
    }
}
