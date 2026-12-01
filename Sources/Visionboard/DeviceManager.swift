import SwiftUI
import VisionboardKit

struct DeviceManagerView: View {
    var session: Session

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    Text("MIDI, cameras, and the other inputs.")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.vbDim)
                    Spacer()
                    Button("Refresh") { session.refreshDevices() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
                midiSection
                cameraSection
                audioSection
                networkSection
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear { session.refreshDevices() }
    }

    private var midiSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("MIDI")
            if session.midiDevices.isEmpty {
                Text("No MIDI input. Quit Serato DJ Lite, then plug in the Mixtrack Go.")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.vbDim)
            } else {
                ForEach(session.midiDevices) { device in
                    midiRow(device)
                }
            }
            Text("Turn a port off to ignore it. Serato DJ Lite keeps the Mixtrack port until Serato quits. LEDs go to a Mixtrack that is still on.")
                .font(.system(size: 10))
                .foregroundStyle(Color.vbDim)
        }
    }

    private func midiRow(_ device: MIDIDevice) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Toggle("", isOn: Binding(
                get: { device.listening },
                set: { session.setMIDIListening(device.id, $0) }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
            .controlSize(.small)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(device.name)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    if device.mixtrack {
                        Text("Mixtrack")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.vbA.opacity(0.25)))
                            .foregroundStyle(Color.vbA)
                    }
                }
                Text(midiDetail(device))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(device.listening ? Color.vbDim : Color.vbB)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.vbRaise))
    }

    private func midiDetail(_ device: MIDIDevice) -> String {
        var parts: [String] = []
        if device.input { parts.append("In") }
        if device.output { parts.append("Out") }
        if device.mixtrack && device.output && device.listening { parts.append("LEDs") }
        if !device.listening { parts.append("Ignored") }
        return parts.joined(separator: " · ")
    }

    private var cameraSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Camera")
            Picker("Camera", selection: Binding(
                get: { session.cameraID },
                set: { session.setCamera($0) }
            )) {
                Text("Automatic · front camera").tag("")
                ForEach(session.cameras) { camera in
                    Text(cameraLabel(camera)).tag(camera.id)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            if !session.cameraID.isEmpty && !session.cameras.contains(where: { $0.id == session.cameraID }) {
                Text("That camera is unplugged. The front camera is on until it comes back.")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.vbB)
            }
            Text(session.cameraNote)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(Color.vbDim)
            Text("The Funny Mirror and Camera layers use this pick. The desk show keeps its own sources.")
                .font(.system(size: 10))
                .foregroundStyle(Color.vbDim)
        }
    }

    private func cameraLabel(_ camera: CameraChoice) -> String {
        switch camera.position {
        case "front": "\(camera.name) · front"
        case "back": "\(camera.name) · back"
        default: camera.name
        }
    }

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionTitle("Audio")
            Text(session.audioStatus)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Color.vbDim)
            if session.audioInputs.isEmpty {
                Text("No audio input is published yet.")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.vbDim)
            } else {
                ForEach(session.audioInputs) { input in
                    HStack {
                        Text(input.name)
                            .font(.system(size: 12))
                            .lineLimit(1)
                        Spacer()
                        if input.active {
                            Text("In use")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color.vbA)
                        }
                    }
                }
            }
            Text("The microphone follows System Settings → Sound → Input.")
                .font(.system(size: 10))
                .foregroundStyle(Color.vbDim)
        }
    }

    private var networkSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            sectionTitle("Network")
            Text(session.oscStatus).font(.system(size: 11, design: .monospaced))
            Text(session.artnetStatus).font(.system(size: 11, design: .monospaced))
            Text(session.serialStatus).font(.system(size: 11, design: .monospaced))
            Text("OSC, Art-Net, and serial stay on the Routes panel. Syphon, NDI, and DeckLink are not linked.")
                .font(.system(size: 10))
                .foregroundStyle(Color.vbDim)
        }
        .foregroundStyle(Color.vbText)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(Color.vbText)
            .textCase(.uppercase)
    }
}
