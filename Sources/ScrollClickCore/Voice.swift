public enum Voice: String, CaseIterable, Codable, Identifiable {
    case nok, vyl, glu, dib, plo, tok, rub

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .nok: return "Nok"
        case .vyl: return "Vyl"
        case .glu: return "Glu"
        case .dib: return "Dib"
        case .plo: return "Plo"
        case .tok: return "Tok"
        case .rub: return "Rub"
        }
    }
}
