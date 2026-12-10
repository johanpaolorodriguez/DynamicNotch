import Foundation
import XCTest
@testable import DynamicNotch

final class AudioSpectrumAnalyzerTests: XCTestCase {
    private let sampleRate: Double = 48_000

    func testSilenceProducesZeroLevels() {
        let analyzer = AudioSpectrumAnalyzer(fftSize: 1024, bandCount: 6)
        let silence = [Float](repeating: 0, count: 1024)

        let levels = analyzer.process(samples: silence, sampleRate: sampleRate)

        XCTAssertEqual(levels.count, 6)
        for level in levels {
            XCTAssertEqual(level, 0, accuracy: 0.0001)
        }
    }

    func testLowFrequencySineWaveActivatesLowestBand() {
        let analyzer = AudioSpectrumAnalyzer(fftSize: 1024, bandCount: 6)
        let samples = makeSineWave(frequencyHz: 100, amplitude: 0.6, count: 1024)

        var levels: [CGFloat] = []
        for _ in 0..<5 {
            levels = analyzer.process(samples: samples, sampleRate: sampleRate)
        }

        XCTAssertEqual(levels.count, 6)
        XCTAssertGreaterThan(levels[0], 0.5)
        XCTAssertGreaterThan(levels[0], levels[4])
        XCTAssertGreaterThan(levels[0], levels[5])
    }

    func testHighFrequencySineWaveActivatesHighestBand() {
        let analyzer = AudioSpectrumAnalyzer(fftSize: 1024, bandCount: 6)
        let samples = makeSineWave(frequencyHz: 7_500, amplitude: 0.6, count: 1024)

        var levels: [CGFloat] = []
        for _ in 0..<5 {
            levels = analyzer.process(samples: samples, sampleRate: sampleRate)
        }

        XCTAssertEqual(levels.count, 6)
        XCTAssertGreaterThan(levels[5], 0.5)
        XCTAssertGreaterThan(levels[5], levels[0])
        XCTAssertGreaterThan(levels[5], levels[1])
    }

    func testLevelsDecayCleanlyToZeroAfterSignalStops() {
        let analyzer = AudioSpectrumAnalyzer(fftSize: 1024, bandCount: 6)
        let tone = makeSineWave(frequencyHz: 1_200, amplitude: 0.6, count: 1024)
        let silence = [Float](repeating: 0, count: 1024)

        let activeLevels = analyzer.process(samples: tone, sampleRate: sampleRate)
        XCTAssertGreaterThan(activeLevels.max() ?? 0, 0.3)

        var decayed = activeLevels
        for _ in 0..<40 {
            decayed = analyzer.process(samples: silence, sampleRate: sampleRate)
        }

        for level in decayed {
            XCTAssertEqual(level, 0, accuracy: 0.001)
        }
    }

    func testOutputRemainsClampedBetweenZeroAndOne() {
        let analyzer = AudioSpectrumAnalyzer(fftSize: 1024, bandCount: 6)
        let loudSamples = makeSineWave(frequencyHz: 440, amplitude: 2.0, count: 1024)

        let levels = analyzer.process(samples: loudSamples, sampleRate: sampleRate)

        for level in levels {
            XCTAssertGreaterThanOrEqual(level, 0)
            XCTAssertLessThanOrEqual(level, 1)
        }
    }

    private func makeSineWave(frequencyHz: Double, amplitude: Float, count: Int) -> [Float] {
        (0..<count).map { index in
            let phase = 2.0 * Double.pi * frequencyHz * Double(index) / sampleRate
            return amplitude * Float(sin(phase))
        }
    }
}
