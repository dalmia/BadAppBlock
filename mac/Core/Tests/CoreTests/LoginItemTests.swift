import Testing

@testable import Core

@Suite struct LoginItemTests {
  @Test("an app opened from Applications for the first time is added")
  func firstOpenFromApplications() {
    #expect(LoginItem.shouldAdd(appPath: "/Applications/BadAppBlock.app", alreadyAdded: false))
  }

  @Test("an app already added once is not added again")
  func addedOnce() {
    #expect(!LoginItem.shouldAdd(appPath: "/Applications/BadAppBlock.app", alreadyAdded: true))
  }

  @Test("an app opened from the disk image is not added")
  func diskImage() {
    #expect(
      !LoginItem.shouldAdd(appPath: "/Volumes/BadAppBlock/BadAppBlock.app", alreadyAdded: false))
  }

  @Test("an app run from Xcode's build folder is not added")
  func xcodeBuild() {
    let path =
      "/Users/x/Library/Developer/Xcode/DerivedData/BadAppBlock-abc/Build/Products/Debug/BadAppBlock.app"
    #expect(!LoginItem.shouldAdd(appPath: path, alreadyAdded: false))
  }
}
