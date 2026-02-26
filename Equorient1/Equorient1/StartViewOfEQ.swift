import SwiftUI
import Combine
import Speech
import AVFoundation

struct AppColors {
    static let teal = Color(red: 0.25, green: 0.84, blue: 0.79)
    static let navy = Color(red: 0.02, green: 0.12, blue: 0.28)
    static let text = Color.black.opacity(0.85)
    static let subtext = Color.black.opacity(0.45)
    static let border = Color.black.opacity(0.12)
}
struct EQLogoSimple: View {
    var body: some View {
        HStack(spacing: 0) {
            Text("EQ")
                .font(.system(size: 56, weight: .heavy))
                .foregroundStyle(AppColors.teal)
                .overlay(
                    Text("EQ")
                        .font(.system(size: 56, weight: .heavy))
                        .foregroundStyle(Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 0)
                                .stroke(AppColors.navy.opacity(0.9), lineWidth: 2)
                        )
                        .mask(
                            Text("EQ")
                                .font(.system(size: 56, weight: .heavy))
                        )
                )
        }
    }
}
final class SpeechTranscriber: NSObject, ObservableObject {
    @Published var transcript: String = ""
    @Published var isRecording: Bool = false

    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    func requestPermissions(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                completion(status == .authorized)
            }
        }
    }
    func start() {
        if isRecording { return }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement, options: [.duckOthers, .allowBluetooth])
        try? session.setActive(true, options: .notifyOthersOnDeactivation)

        request = SFSpeechAudioBufferRecognitionRequest()
        guard let request else { return }
        request.shouldReportPartialResults = true
        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        audioEngine.prepare()
        try? audioEngine.start()

        task = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                DispatchQueue.main.async {
                    self.transcript = result.bestTranscription.formattedString
                }
            }
            if error != nil || (result?.isFinal == true) {
                self.stop()
            }
        }
        DispatchQueue.main.async {
            self.isRecording = true
        }
    }

    func stop() {
        if !audioEngine.isRunning {
            DispatchQueue.main.async { self.isRecording = false }
            return
        }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()

        task?.cancel()
        task = nil
        request = nil

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        DispatchQueue.main.async {
            self.isRecording = false
        }
    }
    func toggle() {
        if isRecording { stop() } else { start() }
    }
}

final class OnboardingFlow: ObservableObject {
    @Published var currentScreen: Int = 0
    let totalSteps: Int = 10

    @Published var mentalSpaceText: String = ""
    @Published var broughtYouHere: String? = nil
}

struct RootFlowView: View {
    @StateObject private var flow = OnboardingFlow()
    var body: some View {
        Group {
            if flow.currentScreen == 0 {
                StartViewOfEQ()
            } else {
                SecondPage()
            }
        }
        .environmentObject(flow)
    }
}

struct StartViewOfEQ: View {
    @EnvironmentObject private var flow: OnboardingFlow
    @StateObject private var speech = SpeechTranscriber()
    @State private var hasPermission = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 28)

            EQLogoSimple()
                .padding(.top, 8)

            Spacer().frame(height: 52)

            VStack(alignment: .leading, spacing: 18) {
                Text("What's taking up your\nmental space right\nnow?")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(AppColors.text)
                    .lineSpacing(6)

                Text("Speak or type it out. Don’t worry about\nmaking it make sense.")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(AppColors.subtext)
                    .padding(.top, 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)

            Spacer()

            HStack(spacing: 14) {
                TextField("Type here", text: $flow.mentalSpaceText, axis: .vertical)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(AppColors.text)
                    .textInputAutocapitalization(.sentences)
                    .disableAutocorrection(false)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 40)
                            .stroke(AppColors.teal.opacity(0.7), lineWidth: 2)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 40))
                    .onChange(of: speech.transcript) { newVal in
                        if speech.isRecording {
                            flow.mentalSpaceText = newVal
                        }
                    }

                Button {
                    if !hasPermission {
                        speech.requestPermissions { ok in
                            hasPermission = ok
                            if ok { speech.toggle() }
                        }
                    } else {
                        speech.toggle()
                    }
                } label: {
                    Image(systemName: speech.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.85))
                        .frame(width: 56, height: 56)
                        .background(AppColors.teal)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(AppColors.teal.opacity(0.7), lineWidth: 2))
                }
                .buttonStyle(.plain)
                Button {
                    let trimmed = flow.mentalSpaceText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.isEmpty { return }
                    speech.stop()
                    withAnimation(.easeInOut(duration: 0.25)) {
                        flow.currentScreen = 1
                    }
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.85))
                        .frame(width: 56, height: 56)
                        .background(AppColors.teal)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(AppColors.teal.opacity(0.7), lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 32)
        }
        .background(Color.white)
        .onDisappear {
            speech.stop()
        }
    }
}
