import Foundation

struct PatternWeights: Codable, Equatable, Sendable {
    let generic: Double
    let alignment: Double
    let levelChange: Double
}

struct TextureProfile: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let subtitle: String
    let minSpacing: Double
    let maxSpacing: Double
    let minIntervalMs: Double
    let moveMultiplier: Double
    let scrollMultiplier: Double
    let includeMomentumScroll: Bool
    let patternWeights: PatternWeights
}

enum ProfileLoaderError: Error, LocalizedError {
    case fileNotFound(String)
    case emptyProfiles

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let name):
            return "Could not find \(name) in bundle."
        case .emptyProfiles:
            return "Profile list is empty."
        }
    }
}

enum ProfileLoader {
    static func loadProfiles(from bundle: Bundle = .main) throws -> [TextureProfile] {
        guard let url = bundle.url(
            forResource: AppConstants.Profiles.resourceName,
            withExtension: AppConstants.Profiles.resourceExtension
        ) else {
            throw ProfileLoaderError.fileNotFound(
                "\(AppConstants.Profiles.resourceName).\(AppConstants.Profiles.resourceExtension)"
            )
        }

        let data = try Data(contentsOf: url)
        let profiles = try JSONDecoder().decode([TextureProfile].self, from: data)
        guard !profiles.isEmpty else {
            throw ProfileLoaderError.emptyProfiles
        }
        return profiles
    }

    static func loadProfilesOrDefault(from bundle: Bundle = .main) -> (profiles: [TextureProfile], error: Error?) {
        do {
            return (try loadProfiles(from: bundle), nil)
        } catch {
            return ([fallbackProfile], error)
        }
    }

    static let fallbackProfile = TextureProfile(
        id: AppConstants.DefaultsValue.selectedProfileID,
        name: Strings.Profile.riverPebblesName,
        subtitle: "",
        minSpacing: 28,
        maxSpacing: 58,
        minIntervalMs: AppConstants.Engine.defaultMinIntervalMs,
        moveMultiplier: 1.0,
        scrollMultiplier: 1.2,
        includeMomentumScroll: false,
        patternWeights: PatternWeights(generic: 0.4, alignment: 0.35, levelChange: 0.25)
    )
}
