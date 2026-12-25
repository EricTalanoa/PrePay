import XCTest

/// Nothing that opens a keyboard or a picker may leave the user stuck behind it.
final class KeyboardTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        XCTAssertTrue(app.buttons["Clock in"].waitForExistence(timeout: 30))
    }

    func testNumberPadClosesAndDayCanBeRecorded() {
        type("12", into: "Credit card tips")
        closeKeyboard()
        type("30", into: "POV miles driven")
        closeKeyboard()
        let record = app.buttons["Record day"]
        reveal(record)
        record.tap()
        XCTAssertTrue(app.navigationBars["Pay day"].waitForExistence(timeout: 5))
    }

    func testDraggingDownClosesNumberPad() {
        type("12", into: "Credit card tips")
        let top = app.navigationBars.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1.5))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    func testTimesNeverOpenAKeyboard() {
        for row in ["Clock in", "Clock out"] {
            // Even with the number pad already up.
            type("5", into: "Credit card tips")
            closeKeyboard()
            let button = app.buttons[row]
            reveal(button, up: false)
            button.tap()
            let hour = app.pickerWheels.element(boundBy: 0)
            XCTAssertTrue(hour.waitForExistence(timeout: 5))
            hour.tap() // this is what opened the pad on the system picker
            XCTAssertFalse(app.keyboards.firstMatch.waitForExistence(timeout: 2))
            hour.adjust(toPickerWheelValue: "9")
            app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "05")
            app.pickerWheels.element(boundBy: 2).adjust(toPickerWheelValue: "PM")
            attach("\(row) picker")
            app.buttons["Done"].tap()
            XCTAssertTrue(hour.waitForNonExistence(timeout: 5))
            XCTAssertTrue((button.value as? String ?? "").contains("9:05"), "\(row) shows \(button.value ?? "nothing")")
        }
    }

    func testDateSheetCloses() {
        app.buttons["Date"].tap()
        let calendar = app.datePickers.firstMatch
        XCTAssertTrue(calendar.waitForExistence(timeout: 5))
        attach("Date picker")
        app.buttons["Done"].tap()
        XCTAssertTrue(calendar.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    func testSettingsNumberBoxesClose() {
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        for field in ["Base rate", "New rate", "Per mile", "Available"] {
            type("1", into: field)
            closeKeyboard()
        }
    }

    // MARK: - steps

    private func type(_ text: String, into name: String) {
        let field = app.textFields[name]
        reveal(field)
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "no keyboard for \(name)")
        let focus = expectation(for: NSPredicate(format: "hasKeyboardFocus == true"), evaluatedWith: field)
        if XCTWaiter.wait(for: [focus], timeout: 5) != .completed {
            let state = app.debugDescription.split(separator: "\n")
                .filter { $0.contains("TextField") || $0.contains("Keyboard") || $0.contains("Alert") || $0.contains("Sheet") }
                .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " | ")
            XCTFail("\(name) lost focus after the tap: \(state)")
        }
        field.typeText(text)
    }

    private func closeKeyboard() {
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "no Done button over the keyboard")
        attach("Number pad")
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "keyboard stayed up")
    }

    private func reveal(_ element: XCUIElement, up: Bool = true) {
        for _ in 0..<10 where !(element.exists && element.isHittable) {
            if up { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
        }
        XCTAssertTrue(element.isHittable, "can't reach \(element)")
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
