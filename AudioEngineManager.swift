import Foundation
import AVFoundation
import Combine

final class AudioEngineManager: ObservableObject {
    @Published var isPlaying = false
    @Published var isDSPEnabled = true
    @Published var selectedFileName = "ยังไม่ได้เลือกเพลง"
    @Published var meterLevel: Float = 0
    @Published var isReady = false
    @Published var statusMessage = "เลือกไฟล์เพลงเพื่อเริ่มใช้งาน"
    @Published var gains: [Float] = Array(repeating: 0, count: 20)
    @Published var bassBoost: Float = 0
    @Published var reverbAmount: Float = 0

    let frequencies: [Float] = [31,40,50,63,80,100,125,160,200,250,315,400,500,630,800,1000,1600,2500,4000,8000]
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let eq = AVAudioUnitEQ(numberOfBands: 20)
    private let reverb = AVAudioUnitReverb()
    private var audioFile: AVAudioFile?

    let presets: [(String, [Float])] = [
        ("Flat", [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Bass Boost", [-2.0, -1.0, 1.0, 3.0, 5.0, 6.0, 5.0, 4.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Deep Bass", [-1.0, 0.0, 2.0, 4.0, 6.0, 7.0, 7.0, 5.0, 3.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Sub Bass", [6.0, 6.0, 5.0, 4.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Punch Bass", [1.0, 2.0, 4.0, 6.0, 5.0, 3.0, 1.0, 0.0, -1.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Warm Bass", [2.0, 3.0, 3.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Vocal", [-2.0, -2.0, -1.0, 0.0, 0.0, 0.0, 1.0, 2.0, 3.0, 3.0, 3.0, 2.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0, 0.0, -1.0]),
        ("Clear", [-1.0, -1.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 1.0, 1.0, 0.0]),
        ("Treble", [-2.0, -2.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 5.0, 4.0, 3.0, 2.0]),
        ("Rock", [4.0, 3.0, 2.0, 1.0, -1.0, -2.0, -1.0, 1.0, 3.0, 4.0, 3.0, 1.0, -1.0, -1.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0]),
        ("Pop", [-1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, -1.0, -1.0]),
        ("Jazz", [3.0, 2.0, 1.0, 2.0, -1.0, -2.0, 0.0, 1.0, 2.0, 2.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 2.0, 2.0, 2.0]),
        ("Classical", [4.0, 3.0, 2.0, 1.0, 0.0, 0.0, -1.0, -1.0, 0.0, 1.0, 2.0, 2.0, 2.0, 3.0, 3.0, 3.0, 2.0, 2.0, 1.0, 1.0]),
        ("Electronic", [4.0, 3.0, 1.0, 0.0, -2.0, 1.0, 0.0, 2.0, -1.0, 2.0, 0.0, 2.0, 1.0, 3.0, 2.0, 3.0, 2.0, 2.0, 1.0, 1.0]),
        ("Podcast", [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0, 3.0, 3.0, 2.0, 2.0, 2.0, 2.0, 2.0, 1.0, 0.0, -1.0, -2.0, -2.0, -3.0]),
        ("EDM", [4.0, 3.0, 2.0, 0.0, -2.0, 0.0, 2.0, 3.0, 1.0, 0.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 1.0, 1.0, 0.0, 0.0]),
        ("Hip-Hop", [5.0, 4.0, 3.0, 2.0, 1.0, 0.0, -1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 0.0, 0.0]),
        ("Metal", [4.0, 3.0, 1.0, 0.0, -2.0, -1.0, 2.0, 3.0, 2.0, 0.0, -1.0, 0.0, 2.0, 3.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0]),
        ("R&B", [3.0, 3.0, 2.0, 1.0, 0.0, -1.0, 0.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0, 1.0, 2.0, 2.0, 1.0, 0.0, 0.0, 0.0]),
        ("Acoustic", [2.0, 1.0, 0.0, 1.0, 2.0, 1.0, 0.0, 1.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 1.0, 1.0, 0.0, 0.0, 0.0]),
        ("Voice Clarity", [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 4.0, 3.0, 2.0, 2.0, 3.0, 3.0, 2.0, 1.0, 0.0, -1.0, -2.0, -2.0]),
        ("Female Vocal", [-2.0, -1.0, 0.0, 0.0, 1.0, 1.0, 2.0, 3.0, 3.0, 3.0, 2.0, 2.0, 2.0, 3.0, 3.0, 2.0, 2.0, 1.0, 0.0, -1.0]),
        ("Male Vocal", [0.0, 1.0, 1.0, 2.0, 2.0, 1.0, 1.0, 2.0, 2.0, 2.0, 2.0, 1.0, 1.0, 1.0, 0.0, 0.0, -1.0, -1.0, -1.0, -2.0]),
        ("Gaming", [2.0, 1.0, 0.0, -1.0, -1.0, 0.0, 1.0, 2.0, 3.0, 3.0, 2.0, 2.0, 3.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0]),
        ("Movie", [3.0, 2.0, 1.0, 0.0, -1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0, 1.0, 0.0, 0.0]),
        ("Live", [2.0, 1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 1.0, 2.0, 2.0, 2.0, 1.0, 1.0, 0.0, 0.0]),
        ("Small Speaker", [3.0, 2.0, 1.0, 0.0, 0.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0, 1.0, 2.0, 2.0, 1.0, 0.0, -1.0, -1.0, -2.0, -2.0]),
        ("Headphone", [1.0, 1.0, 0.0, 0.0, -1.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 1.0, 2.0, 2.0, 1.0, 1.0, 0.0, 0.0, 0.0]),
        ("Bluetooth", [1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0]),
        ("Night", [-2.0, -2.0, -1.0, 0.0, 1.0, 2.0, 2.0, 2.0, 2.0, 2.0, 1.0, 1.0, 1.0, 0.0, 0.0, -1.0, -1.0, -2.0, -2.0, -2.0]),
        ("Loudness", [4.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 2.0, 2.0, 1.0, 1.0, 2.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0]),
        ("Soft", [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]),
        ("Bright", [-2.0, -2.0, -1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 4.0, 3.0, 2.0, 2.0, 1.0]),
        ("Warm", [2.0, 2.0, 2.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0, -1.0, -1.0, -1.0, -1.0, -1.0]),
        ("Relax", [1.0, 1.0, 1.0, 0.0, 0.0, -1.0, -1.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, -1.0, -1.0, -1.0, -1.0]),
        ("Workout", [4.0, 3.0, 2.0, 1.0, 0.0, 0.0, 1.0, 2.0, 2.0, 1.0, 0.0, 1.0, 2.0, 2.0, 2.0, 2.0, 1.0, 1.0, 0.0, 0.0]),
        ("Car Audio", [3.0, 2.0, 1.0, 0.0, -1.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 1.0, 2.0, 2.0, 1.0, 0.0, 0.0, -1.0, -1.0]),
        ("Studio Monitor", [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Deep House", [4.0, 3.0, 2.0, 0.0, -2.0, -1.0, 0.0, 2.0, 2.0, 1.0, 0.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0, 0.0, 0.0, 0.0]),
        ("Trance", [3.0, 2.0, 1.0, 0.0, -1.0, 0.0, 1.0, 2.0, 2.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 2.0, 1.0, 0.0, 0.0]),
        ("Reggae", [3.0, 3.0, 2.0, 1.0, 0.0, 0.0, -1.0, 0.0, 1.0, 1.0, 2.0, 2.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
        ("Latin", [3.0, 2.0, 1.0, 0.0, 0.0, 1.0, 2.0, 2.0, 1.0, 1.0, 1.0, 1.0, 2.0, 2.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0]),
        ("Speech", [-4.0, -3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 4.0, 3.0, 2.0, 1.0, 0.0, -1.0, -2.0, -3.0, -3.0, -4.0, -4.0]),
        ("Treble Cut", [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -1.0, -2.0, -3.0, -4.0, -5.0, -5.0, -4.0, -3.0, -2.0]),
        ("V Shape", [4.0, 3.0, 2.0, 1.0, 0.0, -1.0, -2.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 4.0, 3.0, 2.0, 1.0, 0.0, 0.0])
    ]

    init() {
        for (index, band) in eq.bands.enumerated() {
            band.filterType = .parametric
            band.frequency = frequencies[index]
            band.bandwidth = 1
            band.gain = 0
        }
        reverb.loadFactoryPreset(.smallRoom)
        reverb.wetDryMix = 0
        configureSession()
        buildEngine()
    }

    private func configureSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.allowBluetooth, .allowBluetoothA2DP])
            try session.setActive(true)
        } catch {
            statusMessage = "ตั้งค่าเสียงไม่สำเร็จ: \(error.localizedDescription)"
        }
    }

    private func buildEngine() {
        engine.attach(player)
        engine.attach(eq)
        engine.attach(reverb)
        engine.connect(player, to: eq, format: nil)
        engine.connect(eq, to: reverb, format: nil)
        engine.connect(reverb, to: engine.mainMixerNode, format: nil)
        do {
            try engine.start()
            isReady = true
            installMeterTap()
        } catch {
            statusMessage = "เริ่มระบบเสียงไม่สำเร็จ: \(error.localizedDescription)"
        }
    }

    private func installMeterTap() {
        let mixer = engine.mainMixerNode
        mixer.removeTap(onBus: 0)
        mixer.installTap(onBus: 0, bufferSize: 1024, format: mixer.outputFormat(forBus: 0)) { [weak self] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let count = Int(buffer.frameLength)
            guard count > 0 else { return }
            var sum: Float = 0
            for i in 0..<count { sum += channel[i] * channel[i] }
            let rms = sqrt(sum / Float(count))
            let db = 20 * log10(max(rms, 0.00001))
            let level = max(0, min(1, (db + 55) / 55))
            DispatchQueue.main.async { self?.meterLevel = level }
        }
    }

    func load(url: URL) {
        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }
        do {
            let file = try AVAudioFile(forReading: url)
            player.stop()
            audioFile = file
            selectedFileName = url.lastPathComponent
            player.scheduleFile(file, at: nil)
            statusMessage = "พร้อมเล่น: \(url.lastPathComponent)"
            isPlaying = false
        } catch {
            statusMessage = "เปิดไฟล์ไม่ได้: \(error.localizedDescription)"
        }
    }

    func playPause() {
        guard audioFile != nil else { statusMessage = "กรุณาเลือกไฟล์เพลงก่อน"; return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            do {
                if !engine.isRunning { try engine.start() }
                player.play()
                isPlaying = true
            } catch {
                statusMessage = "เริ่มเล่นไม่สำเร็จ: \(error.localizedDescription)"
            }
        }
    }

    func stop() {
        player.stop()
        isPlaying = false
        if let file = audioFile { player.scheduleFile(file, at: nil) }
    }

    func setDSP(_ enabled: Bool) {
        isDSPEnabled = enabled
        eq.bypass = !enabled
        reverb.bypass = !enabled
    }

    func updateGain(_ index: Int, _ value: Float) {
        guard (0..<20).contains(index) else { return }
        gains[index] = value
        if index == 0 && bassBoost > 0 { return }
        eq.bands[index].gain = value
    }

    func applyPreset(_ preset: (String, [Float])) {
        bassBoost = 0
        eq.bands[0].filterType = .parametric
        for index in 0..<20 { updateGain(index, preset.1[index]) }
    }

    func setBass(_ value: Float) {
        bassBoost = value
        eq.bands[0].filterType = .lowShelf
        eq.bands[0].frequency = 100
        eq.bands[0].gain = value
        gains[0] = value
    }

    func setReverb(_ value: Float) {
        reverbAmount = value
        reverb.wetDryMix = value
    }
}
