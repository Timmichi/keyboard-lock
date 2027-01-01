import CoreGraphics

/// Volume, brightness and playback keys have their own numbering, so they are stored as 1000 + that number.
let mediaBase = 1000

struct Key: Identifiable {
    /// Every code this one physical key can send. F12 sends 111 as F12 and 1000 as volume up.
    let codes: [Int]
    let label: String
    let name: String
    let symbol: String?
    /// Position in key widths: a letter key is 1 x 1.
    var frame: CGRect = .zero

    var id: Int { codes[0] }

    init(_ codes: [Int], _ label: String, name: String? = nil, symbol: String? = nil, width: CGFloat = 1) {
        self.codes = codes
        self.label = label
        self.name = name ?? label
        self.symbol = symbol
        frame.size = CGSize(width: width, height: 1)
    }
}

enum Keyboard {
    static let size = CGSize(width: 14.5, height: 6)
    static let soundKeys: Set<Int> = [109, 103, 111]

    // shortcut: US MacBook layout only, add others if someone with a different keyboard uses this.
    static let keys: [Key] = place([
        [Key([53], "esc", name: "Esc", width: 1.5),
         Key([122, 1003, 145], "F1", name: "F1 (brightness down)", symbol: "sun.min"),
         Key([120, 1002, 144], "F2", name: "F2 (brightness up)", symbol: "sun.max"),
         Key([99, 160], "F3", name: "F3 (Mission Control)", symbol: "rectangle.3.group"),
         Key([118, 177, 131], "F4", name: "F4 (Spotlight)", symbol: "magnifyingglass"),
         Key([96, 176, 1022], "F5", name: "F5 (dictation)", symbol: "mic"),
         Key([97, 178, 1021], "F6", name: "F6 (Do Not Disturb)", symbol: "moon"),
         Key([98, 1018, 1020], "F7", name: "F7 (previous)", symbol: "backward"),
         Key([100, 1016], "F8", name: "F8 (play or pause)", symbol: "playpause"),
         Key([101, 1017, 1019], "F9", name: "F9 (next)", symbol: "forward"),
         Key([109, 1007], "F10", name: "F10 (mute)", symbol: "speaker.slash"),
         Key([103, 1001], "F11", name: "F11 (volume down)", symbol: "speaker.wave.1"),
         Key([111, 1000], "F12", name: "F12 (volume up)", symbol: "speaker.wave.3")],
        letters("`1234567890-=", [50, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24])
            + [Key([51], "delete", name: "Delete", width: 1.5)],
        [Key([48], "tab", name: "Tab", width: 1.5)]
            + letters("QWERTYUIOP[]\\", [12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30, 42]),
        [Key([57], "caps", name: "Caps Lock", width: 1.75)]
            + letters("ASDFGHJKL;'", [0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39])
            + [Key([36], "return", name: "Return", width: 1.75)],
        [Key([56], "shift", name: "Left Shift", width: 2.25)]
            + letters("ZXCVBNM,./", [6, 7, 8, 9, 11, 45, 46, 43, 47, 44])
            + [Key([60], "shift", name: "Right Shift", width: 2.25)],
        [Key([63, 179], "fn", name: "Fn"),
         Key([59], "⌃", name: "Left Control"),
         Key([58], "⌥", name: "Left Option"),
         Key([55], "⌘", name: "Left Command", width: 1.25),
         Key([49], "space", name: "Space", width: 5),
         Key([54], "⌘", name: "Right Command", width: 1.25),
         Key([61], "⌥", name: "Right Option"),
         Key([123], "←", name: "Left Arrow"),
         Key([126], "↑", name: "Up Arrow"),
         Key([125], "↓", name: "Down Arrow"),
         Key([124], "→", name: "Right Arrow")],
    ])

    static func name(of code: Int) -> String {
        keys.first { $0.codes.contains(code) }?.name ?? "Key \(code)"
    }

    private static func letters(_ labels: String, _ codes: [Int]) -> [Key] {
        zip(labels, codes).map { Key([$1], String($0)) }
    }

    /// Lays the rows out, stacking the up and down arrows in one key's space.
    private static func place(_ rows: [[Key]]) -> [Key] {
        rows.enumerated().flatMap { row, keys in
            var x: CGFloat = 0
            return keys.map { key in
                var key = key
                key.frame.origin = CGPoint(x: x, y: CGFloat(row))
                switch key.id {
                case 126: key.frame.size.height = 0.5 // the down arrow goes underneath, so x stays put
                case 125:
                    key.frame.origin.y += 0.5
                    key.frame.size.height = 0.5
                    x += key.frame.width
                default: x += key.frame.width
                }
                return key
            }
        }
    }
}
