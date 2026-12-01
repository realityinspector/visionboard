import AVFoundation
import Foundation

/// One MIDI device, grouped by name so the input and the LED output share one switch.
public struct MIDIDevice: Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var input: Bool
    public var output: Bool
    public var mixtrack: Bool
    /// The user has not muted this device. Muted inputs are not connected, and a muted Mixtrack gets no LEDs.
    public var listening: Bool

    public init(id: String, name: String, input: Bool, output: Bool, mixtrack: Bool, listening: Bool) {
        self.id = id
        self.name = name
        self.input = input
        self.output = output
        self.mixtrack = mixtrack
        self.listening = listening
    }
}

public struct CameraChoice: Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    /// "front", "back", or "external".
    public var position: String

    public init(id: String, name: String, position: String) {
        self.id = id
        self.name = name
        self.position = position
    }
}

public struct AudioInput: Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var active: Bool

    public init(id: String, name: String, active: Bool) {
        self.id = id
        self.name = name
        self.active = active
    }
}

/// Saved with the session. Missing keys keep the old behavior: listen to every port, pick the front camera.
public struct DevicePrefs: Codable, Equatable, Sendable {
    public var mutedMIDI: [String]
    public var cameraID: String

    public init(mutedMIDI: [String] = [], cameraID: String = "") {
        self.mutedMIDI = mutedMIDI
        self.cameraID = cameraID
    }

    private enum CodingKeys: String, CodingKey {
        case mutedMIDI, cameraID
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mutedMIDI = try container.decodeIfPresent([String].self, forKey: .mutedMIDI) ?? []
        cameraID = try container.decodeIfPresent(String.self, forKey: .cameraID) ?? ""
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(mutedMIDI, forKey: .mutedMIDI)
        try container.encode(cameraID, forKey: .cameraID)
    }
}

public enum DeviceDesk {
    /// Stable row id. The same name covers the input endpoint and the output endpoint.
    public static func deviceID(name: String, unique: Int32) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed.lowercased() }
        return "id:\(unique)"
    }

    public static func devices(
        inputs: [(id: String, name: String)],
        outputs: [(id: String, name: String)],
        muted: Set<String>
    ) -> [MIDIDevice] {
        var order: [String] = []
        var map: [String: (name: String, input: Bool, output: Bool)] = [:]
        func add(_ item: (id: String, name: String), input: Bool) {
            if map[item.id] == nil {
                order.append(item.id)
                map[item.id] = (item.name, false, false)
            }
            if input {
                map[item.id]?.input = true
            } else {
                map[item.id]?.output = true
            }
            if map[item.id]?.name.isEmpty == true, !item.name.isEmpty {
                map[item.id]?.name = item.name
            }
        }
        for item in inputs { add(item, input: true) }
        for item in outputs { add(item, input: false) }
        let rows = order.compactMap { id -> MIDIDevice? in
            guard let row = map[id] else { return nil }
            let name = row.name.isEmpty ? id : row.name
            return MIDIDevice(
                id: id,
                name: name,
                input: row.input,
                output: row.output,
                mixtrack: isMixtrackGo(name: name),
                listening: !muted.contains(id)
            )
        }
        return rows.sorted { lhs, rhs in
            if lhs.mixtrack != rhs.mixtrack { return lhs.mixtrack && !rhs.mixtrack }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    /// Saved id when that camera is still connected. Otherwise the front camera, then the first one.
    public static func chooseCamera(from cameras: [CameraChoice], preferred: String) -> String {
        if cameras.contains(where: { $0.id == preferred }) { return preferred }
        if let front = cameras.first(where: { $0.position == "front" }) { return front.id }
        return cameras.first?.id ?? ""
    }

    /// Layouts saved before a panel existed gain that panel, closed, without moving the others.
    public static func mergePanels(_ saved: [PanelSpec]) -> [PanelSpec] {
        var panels = saved
        for spec in PanelSpec.defaultLayout where !panels.contains(where: { $0.kind == spec.kind }) {
            var added = spec
            added.open = false
            panels.append(added)
        }
        return panels
    }
}

public enum CaptureList {
    public static func cameras() -> [CameraChoice] {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera, .deskViewCamera],
            mediaType: .video,
            position: .unspecified
        )
        return discovery.devices.map { device in
            let position: String
            switch device.position {
            case .front: position = "front"
            case .back: position = "back"
            default: position = "external"
            }
            return CameraChoice(id: device.uniqueID, name: device.localizedName, position: position)
        }
    }

    public static func audioInputs() -> [AudioInput] {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.microphone, .external],
            mediaType: .audio,
            position: .unspecified
        )
        let active = AVCaptureDevice.default(for: .audio)?.uniqueID
        return discovery.devices.map { device in
            AudioInput(id: device.uniqueID, name: device.localizedName, active: device.uniqueID == active)
        }
    }
}
