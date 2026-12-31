import Foundation

public enum LoginItem {
  /// Adds the app to Open at Login only once, and only from Applications, not the disk image or Xcode.
  public static func shouldAdd(appPath: String, alreadyAdded: Bool) -> Bool {
    !alreadyAdded && appPath.hasPrefix("/Applications/")
  }
}
