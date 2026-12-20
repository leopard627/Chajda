import Foundation

/// Use the language selected in macOS Language & Region for this app.
func L(_ key: String) -> String {
  Bundle.main.localizedString(forKey: key, value: key, table: nil)
}
