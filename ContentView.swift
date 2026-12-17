import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var audio: AudioEngineManager
    @State private var showImporter = false
    @State private var searchText = ""

    private var filteredPresets: [(String, [Float])] {
        audio.presets.filter { searchText.isEmpty || $0.0.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    playerCard
                    dspCard
                    presetCard
                    equalizerCard
                    effectsCard
                    footer
                }.padding()
            }
            .background(Color(red: 0.035, green: 0.045, blue: 0.07))
            .toolbar(.hidden, for: .navigationBar)
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.audio, .mp3, .wav, .aiff, .mpeg4Audio],
                          allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls): if let url = urls.first { audio.load(url: url) }
                case .failure(let error): audio.statusMessage = "เลือกไฟล์ไม่สำเร็จ: \(error.localizedDescription)"
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("TDK").font(.system(size: 15, weight: .black, design: .rounded)).tracking(5).foregroundStyle(.cyan)
                    Text("PULSE EQ").font(.system(size: 30, weight: .heavy, design: .rounded))
                }
                Spacer()
                Text("V2 • iOS").font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.cyan.opacity(0.15), in: Capsule()).foregroundStyle(.cyan)
            }
            Text("PERSONAL AUDIO DSP • 45 PRESETS").font(.caption2.weight(.semibold)).tracking(1.5).foregroundStyle(.white.opacity(0.45))
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
    }

    private var playerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("MUSIC PLAYER", icon: "waveform")
            Text(audio.selectedFileName).font(.subheadline.weight(.semibold)).lineLimit(1)
            HStack(spacing: 10) {
                Button { showImporter = true } label: { Label("เลือกเพลง", systemImage: "folder").frame(maxWidth: .infinity) }.buttonStyle(AccentButton())
                Button { audio.playPause() } label: { Label(audio.isPlaying ? "พัก" : "เล่น", systemImage: audio.isPlaying ? "pause.fill" : "play.fill").frame(maxWidth: .infinity) }.buttonStyle(AccentButton())
                Button { audio.stop() } label: { Image(systemName: "stop.fill").frame(width: 46, height: 44) }.buttonStyle(SecondaryButton())
            }
            HStack(spacing: 3) {
                ForEach(0..<36, id: \.self) { i in
                    Capsule().fill(i < Int(audio.meterLevel * 36) ? Color.cyan : Color.white.opacity(0.10))
                        .frame(height: CGFloat(5 + (i % 5) * 3))
                }
            }.frame(height: 24)
            Text(audio.statusMessage).font(.caption).foregroundStyle(.white.opacity(0.55))
        }.cardStyle()
    }

    private var dspCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                sectionTitle("DIGITAL SOUND PROCESSING", icon: "slider.horizontal.3")
                Text(audio.isDSPEnabled ? "DSP เปิดอยู่" : "Bypass • ปิดเอฟเฟกต์").font(.caption).foregroundStyle(.white.opacity(0.5))
            }
            Spacer()
            Toggle("DSP", isOn: Binding(get: { audio.isDSPEnabled }, set: { audio.setDSP($0) })).labelsHidden().tint(.cyan)
        }.cardStyle()
    }

    private var presetCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("45 SOUND PRESETS", icon: "sparkles")
            TextField("ค้นหาพรีเซ็ต", text: $searchText)
                .textFieldStyle(.roundedBorder)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(filteredPresets, id: \.0) { preset in
                    Button { audio.applyPreset(preset) } label: {
                        Text(preset.0).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity).padding(.vertical, 11)
                            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
                            .foregroundStyle(.white)
                    }
                }
            }
        }.cardStyle()
    }

    private var equalizerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("20-BAND EQUALIZER", icon: "chart.bar.xaxis")
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(0..<20, id: \.self) { index in
                    VStack(spacing: 6) {
                        Text("\(Int(audio.gains[index]))").font(.system(size: 8, weight: .medium)).foregroundStyle(.cyan)
                        Slider(value: Binding(get: { Double(audio.gains[index]) },
                                              set: { audio.updateGain(index, Float($0)) }), in: -12...12)
                            .tint(.cyan).rotationEffect(.degrees(-90)).frame(width: 26, height: 128)
                        Text(freqLabel(audio.frequencies[index])).font(.system(size: 7, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55)).rotationEffect(.degrees(-45)).frame(height: 22)
                    }.frame(maxWidth: .infinity)
                }
            }
            Button("รีเซ็ต EQ") { audio.applyPreset(("Flat", Array(repeating: 0, count: 20))) }
                .font(.caption.bold()).foregroundStyle(.cyan).frame(maxWidth: .infinity, alignment: .trailing)
        }.cardStyle()
    }

    private var effectsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("AUDIO EFFECTS", icon: "speaker.wave.3")
            VStack(alignment: .leading) {
                HStack { Text("Bass Boost"); Spacer(); Text("\(Int(audio.bassBoost)) dB").foregroundStyle(.cyan) }
                Slider(value: Binding(get: { Double(audio.bassBoost) }, set: { audio.setBass(Float($0)) }), in: 0...12).tint(.cyan)
            }
            VStack(alignment: .leading) {
                HStack { Text("Reverb"); Spacer(); Text("\(Int(audio.reverbAmount))%").foregroundStyle(.cyan) }
                Slider(value: Binding(get: { Double(audio.reverbAmount) }, set: { audio.setReverb(Float($0)) }), in: 0...60).tint(.cyan)
            }
        }.font(.subheadline).cardStyle()
    }

    private var footer: some View {
        Text("TDK PULSE EQ • iOS prototype • ปรับเสียงเฉพาะเพลงที่เล่นในแอป")
            .font(.caption2).foregroundStyle(.white.opacity(0.35)).multilineTextAlignment(.center).padding(.vertical, 8)
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon).font(.caption.weight(.heavy)).tracking(1.1).foregroundStyle(.cyan)
    }
    private func freqLabel(_ value: Float) -> String { value >= 1000 ? "\(Int(value / 1000))k" : "\(Int(value))" }
}

struct AccentButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.bold()).padding(.vertical, 13)
            .background(Color.cyan.opacity(configuration.isPressed ? 0.55 : 0.9), in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(.black)
    }
}
struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
    }
}
extension View {
    func cardStyle() -> some View {
        self.padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(red: 0.09, green: 0.11, blue: 0.16), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.06), lineWidth: 1))
    }
}
