import Foundation
import AppKit

// This tool only replaces one existing profile. It never creates a new GUID.
let domain = "com.googlecode.iterm2"
let key = "New Bookmarks"
let guid = "89C636FA-F109-4D18-BF44-8E474229E0D1"
let defaults = UserDefaults(suiteName: domain)!
typealias Profile = [String: Any]

func stop(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

// iTerm exports long decimal color components. Compare them at plist Double precision.
func plistNumbers(_ value: Any) -> Any {
    if let number = value as? NSDecimalNumber, let real = Double(number.stringValue) { return real }
    if let dict = value as? Profile { return dict.mapValues(plistNumbers) }
    if let array = value as? [Any] { return array.map(plistNumbers) }
    return value
}

func readProfile(_ file: URL) throws -> Profile {
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: file))
    guard let profile = plistNumbers(json) as? Profile,
          profile["Guid"] as? String == guid, profile["Name"] as? String == "Default",
          profile["Normal Font"] is String, profile["Columns"] is Int, profile["Rows"] is Int,
          PropertyListSerialization.propertyList(profile, isValidFor: .binary)
    else { stop("Expected the existing iTerm2 Default profile and GUID.") }
    return profile
}

func snapshot() -> Profile {
    guard let prefs = defaults.persistentDomain(forName: domain),
          prefs["LoadPrefsFromCustomFolder"] as? Bool != true,
          prefs[key] is [Profile] else { stop("Missing profiles or custom preferences folder.") }
    return prefs
}

func checkStopped() {
    guard NSRunningApplication.runningApplications(withBundleIdentifier: domain).isEmpty
    else { stop("Quit iTerm2 before applying a profile.") }
}

func run() throws {
    let args = Array(CommandLine.arguments.dropFirst())
    guard args.count == 2, ["--check", "--apply"].contains(args[0])
    else { stop("Usage: swift iterm2.swift --check|--apply <profile.json>") }
    let profile = try readProfile(URL(fileURLWithPath: args[1]))
    let before = snapshot()
    var profiles = before[key] as! [Profile]
    let matches = profiles.indices.filter { profiles[$0]["Guid"] as? String == guid }
    guard matches.count == 1, let index = matches.first,
          profiles[index]["Name"] as? String == "Default"
    else { stop("Expected one matching Default profile. No changes made.") }
    let old = profiles[index]
    let changes = Set(old.keys).union(profile.keys).filter {
        !((old[$0] as? NSObject)?.isEqual(profile[$0]) ?? false)
    }
    print("Changed keys (\(changes.count)): \(changes.sorted().joined(separator: ", "))")
    guard args[0] == "--apply", !changes.isEmpty else { return }

    checkStopped()
    let fm = FileManager.default
    let dir = fm.homeDirectoryForCurrentUser
        .appendingPathComponent(".dotfiles-backups/iterm2/\(UUID().uuidString)")
    try fm.createDirectory(at: dir, withIntermediateDirectories: true,
                           attributes: [.posixPermissions: 0o700])
    let backup = dir.appendingPathComponent("Default.json")
    let data = try JSONSerialization.data(withJSONObject: old, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: backup, options: .withoutOverwriting)
    try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.path)
    guard NSDictionary(dictionary: old).isEqual(to: try readProfile(backup))
    else { stop("Backup verification failed.") }
    print("Backup: \(backup.path)")

    for name in changes { profiles[index][name] = profile[name] }
    checkStopped()
    guard NSDictionary(dictionary: before).isEqual(to: snapshot())
    else { stop("Preferences changed during backup. Recheck before applying.") }
    defaults.set(profiles, forKey: key)
    guard defaults.synchronize() else { stop("Could not synchronize preferences. Check the backup.") }
    var expected = before
    expected[key] = profiles
    guard NSDictionary(dictionary: expected).isEqual(to: snapshot())
    else { stop("Verification failed. Inspect preferences and the backup.") }
    print("Verified: Default updated, other profiles and preferences unchanged.")
}

do { try run() } catch { stop(error.localizedDescription) }
