import Foundation
import NetworkExtension

autoreleasepool { NEProvider.startSystemExtensionMode() }
FilterListener.shared.start()
dispatchMain()
