//
//  GroupMicButton.swift
//  salis
//
//  Small mic button for the group rooms (lobby, waiting). The player can mute or unmute.
//  Asks for the mic the first time it is tapped, not when the app opens.
//

import SwiftUI
import AVFAudio

struct GroupMicButton: View {
    @Binding var isOn: Bool
    var size: CGFloat = GroupTheme.mainButtonHeight
    /// Large: the yellow game mic with a soft ring (turn screens). Small: indigo circle (rooms).
    var isLarge = false

    @State private var showMicAlert = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button { Task { await tap() } } label: {
            if isLarge {
                Image(systemName: isOn ? "mic.fill" : "mic.slash.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(GroupTheme.background)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 64, height: 64)
                    .background(GroupTheme.button, in: Circle())
                    .padding(5)
                    .background(GroupTheme.button.opacity(0.18), in: Circle())
            } else {
                Image(systemName: isOn ? "mic.fill" : "mic.slash.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(GroupTheme.text)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: size, height: size)
                    .background(GroupTheme.indigo, in: Circle())   // same circle on or off; only the icon changes
            }
        }
        .accessibilityLabel(isOn ? "المايك شغّال" : "المايك مقفل")
        .accessibilityHint("اضغط عشان تشغّل أو تكتم المايك")
        .onAppear {
            // In the app: the mic starts on only if permission was given.
            // Previews can't ask for permission, so leave them as they are.
            let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
            if !isPreview { isOn = AVAudioApplication.shared.recordPermission == .granted }
        }
        // Real voice (Game Center room): others hear me only when the mic is on
        .onChange(of: isOn) { _, on in GameCenterSession.shared.setMicOn(on) }
        .alert("المايك مقفل", isPresented: $showMicAlert) {
            Button("مو الحين", role: .cancel) {}
            Button("افتح الإعدادات") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        } message: {
            Text("عشان يسمعونك، شغّل المايك لسَلس من الإعدادات.")
        }
    }

    private func tap() async {
        // In Xcode Previews iOS can't show the permission window, and without the
        // mic text in Info asking makes the app quit. In both cases just switch the look.
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        let hasMicText = Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil
        guard hasMicText, !isPreview else {
            withAnimation(.easeOut(duration: 0.2)) { isOn.toggle() }
            return
        }
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            withAnimation(.easeOut(duration: 0.2)) { isOn.toggle() }
        case .undetermined:
            let granted = await AVAudioApplication.requestRecordPermission()
            isOn = granted
            // Said no in the window: tell them how to turn it on later
            if !granted { showMicAlert = true }
        default:
            showMicAlert = true
        }
    }
}
