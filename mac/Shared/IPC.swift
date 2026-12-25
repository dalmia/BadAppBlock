import Foundation

/// What the app asks the blocker: "send blocked sites to me".
@objc protocol FilterIPC {
  func register(_ reply: @escaping () -> Void)
}

/// What the blocker tells the app: "I just blocked this site for this browser".
@objc protocol AppIPC {
  func blocked(_ site: String, browser: String)
}
