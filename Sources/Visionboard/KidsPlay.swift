import AppKit
import SwiftUI
import VisionboardKit

/// Full-window funny mirror. The MacBook camera fills the screen, and the buttons bend it.
struct KidsPlayView: View {
    var session: Session
    @State private var shaderError: String?

    var body: some View {
        ZStack {
            Color.black
            MetalCanvas(session: session, error: $shaderError)
            if let shaderError {
                Text(shaderError)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.red)
                    .padding(10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            if waitingOnCamera {
                cameraHelp
            }
            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                dock
            }
        }
    }

    private var waitingOnCamera: Bool {
        switch session.cameraNote {
        case "Camera blocked", "No camera", "Camera output failed", "Camera is busy", "Camera idle":
            return true
        default:
            return false
        }
    }

    private var cameraHelp: some View {
        VStack(spacing: 8) {
            Text(session.cameraNote == "Camera blocked" ? "Camera is off" : "Wave at the camera")
                .font(.system(size: 36, weight: .heavy, design: .rounded))
            Text(cameraHelpLine)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 460)
        }
        .foregroundStyle(.white)
        .padding(24)
        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.bottom, 280)
    }

    private var cameraHelpLine: String {
        switch session.cameraNote {
        case "Camera blocked":
            return "A grown-up can allow Visionboard in System Settings, under Privacy & Security, then Camera."
        case "No camera", "Camera output failed", "Camera is busy":
            return "This Mac did not share its camera. Quit any other app that is using it, then open Visionboard again."
        default:
            return "Looking for you..."
        }
    }

    private var topBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Funny Mirror")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                Text(prompt)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .lineLimit(2)
                Text(controllerLine)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(2)
            }
            Spacer()
            Button("Start over") { session.resetKids() }
                .buttonStyle(KidsQuietButton())
            Button("Big") { NSApp.keyWindow?.toggleFullScreen(nil) }
                .buttonStyle(KidsQuietButton())
            Button("Devices") { session.showDeviceManager() }
                .buttonStyle(KidsQuietButton())
            Menu {
                ForEach(PictureFormat.presets, id: \.name) { preset in
                    Button(preset.name) {
                        session.setPicture(width: preset.width, height: preset.height, fps: preset.fps)
                    }
                }
            } label: {
                Text("\(session.pictureWidth)×\(session.pictureHeight) · \(session.pictureFPS)")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            Button("Desk") { session.showDesk() }
                .buttonStyle(KidsQuietButton())
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(
            LinearGradient(colors: [.black.opacity(0.72), .black.opacity(0)], startPoint: .top, endPoint: .bottom)
        )
    }

    private var prompt: String {
        if session.kidsBlend > 0, KidsPlay.blends.indices.contains(session.kidsBlend) {
            return KidsPlay.blends[session.kidsBlend].line
        }
        if session.kidsLoop > 0, KidsPlay.loops.indices.contains(session.kidsLoop) {
            return KidsPlay.loops[session.kidsLoop].line
        }
        if session.kidsColor > 0, KidsPlay.colors.indices.contains(session.kidsColor) {
            return KidsPlay.colors[session.kidsColor].line
        }
        if KidsPlay.toys.indices.contains(session.kidsToy) {
            return KidsPlay.toys[session.kidsToy].line
        }
        return "Make a silly face!"
    }

    private var controllerLine: String {
        if session.deviceConnected {
            let page = session.status.hasPrefix("Pads:") ? session.status + " · " : "Mixtrack Go · "
            return page + "crossfader mixes · pitch bends · filter colors · mode changes the pads"
        }
        if session.status.contains("MIDI") || session.status.contains("Serato") || session.status.contains("Mixtrack") {
            return session.status
        }
        return "Plug in the Mixtrack Go. Quit Serato DJ Lite first, or it keeps the controller."
    }

    private var dock: some View {
        VStack(alignment: .leading, spacing: 8) {
            toyRow("Faces", KidsPlay.toys, session.kidsToy) { session.setKidsToy($0) }
            toyRow("Blends", KidsPlay.blends, session.kidsBlend) { session.setKidsBlend($0) }
            Button {
                session.setKidsFloat(!session.kidsFloat)
            } label: {
                HStack(spacing: 10) {
                    Text(session.kidsFloat ? "Floating" : "Static")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                    Text(session.kidsFloat ? "The twin drifts around." : "The blend stays on your face.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(session.kidsFloat ? Color.white.opacity(0.22) : Color.white.opacity(0.1), in: Capsule())
                .overlay(
                    Capsule().stroke(session.kidsFloat ? Color.yellow : Color.white.opacity(0.2), lineWidth: session.kidsFloat ? 2 : 1)
                )
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .accessibilityLabel(session.kidsFloat ? "Floating blend" : "Static blend")
            HStack(alignment: .top, spacing: 16) {
                toyRow("Colors", KidsPlay.colors, session.kidsColor) { session.setKidsColor($0) }
                toyRow("Loops", KidsPlay.loops, session.kidsLoop) { session.setKidsLoop($0) }
            }
            HStack(spacing: 16) {
                HStack(spacing: 8) {
                    Text("Mix")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .frame(width: 44, alignment: .leading)
                    Slider(value: Binding(get: { session.kidsMix }, set: { session.setKidsMix($0) }), in: 0...1)
                        .tint(.yellow)
                }
                HStack(spacing: 8) {
                    Text("Silly")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .frame(width: 44, alignment: .leading)
                    Slider(value: Binding(get: { session.kidsAmount }, set: { session.setKidsAmount($0) }), in: 0.15...1)
                        .tint(.yellow)
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .background(
            LinearGradient(colors: [.black.opacity(0), .black.opacity(0.82)], startPoint: .top, endPoint: .bottom)
        )
    }

    private func toyRow(_ title: String, _ buttons: [KidsPlay.Button], _ selected: Int, _ pick: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
                .padding(.leading, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(buttons.enumerated()), id: \.offset) { index, button in
                        Button {
                            pick(index)
                        } label: {
                            VStack(spacing: 1) {
                                Text(button.mark)
                                    .font(.system(size: 26))
                                Text(button.name)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .lineLimit(1)
                            }
                            .frame(width: 78, height: 64)
                            .background(index == selected ? Color.white : Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(index == selected ? Color.black : Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(index == selected ? Color.yellow : Color.white.opacity(0.18), lineWidth: index == selected ? 3 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(button.name)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

}

private struct KidsQuietButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.white.opacity(configuration.isPressed ? 0.28 : 0.16), in: Capsule())
    }
}
