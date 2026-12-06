import Flutter
import UIKit
import XCTest

class RunnerTests: XCTestCase {

  func testExample() {
    // If you add code to the Runner application, consider adding tests here.
    // See https://developer.apple.com/documentation/xctest for more information about using XCTest.
  }

  func testSimulatorInputProbe() {
    let app = XCUIApplication(bundleIdentifier: "com.huyvowkm.gunwave")
    XCUIDevice.shared.orientation = .landscapeLeft
    app.launch()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    sleep(3)
  }

}
