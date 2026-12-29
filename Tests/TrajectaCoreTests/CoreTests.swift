import XCTest
@testable import TrajectaCore

final class CoreTests: XCTestCase {
    func testModifierSidesAndCombinations() {
        XCTAssertTrue(ModifierKey.matches([.rightCommand],pressed: [54]))
        XCTAssertFalse(ModifierKey.matches([.rightCommand],pressed: [55]))
        XCTAssertTrue(ModifierKey.matches([.eitherCommand],pressed: [55]))
        XCTAssertFalse(ModifierKey.matches([.rightCommand,.leftShift],pressed: [54]))
        XCTAssertTrue(ModifierKey.matches([.rightCommand,.leftShift],pressed: [54,56]))
        XCTAssertFalse(ModifierKey.matches([],pressed: []))
        for key in ModifierKey.allCases { XCTAssertTrue(ModifierKey.matches([key],pressed: key.keyCodes)) }
    }
    func testZonesAndCustomWidths() {
        var layout = Layout()
        XCTAssertEqual(ZoneDetector.zone(at: Point(0.02,0.5),layout: layout),.slider(.left))
        XCTAssertEqual(ZoneDetector.zone(at: Point(0.98,0.5),layout: layout),.slider(.right))
        XCTAssertEqual(ZoneDetector.zone(at: Point(0.5,0.5),layout: layout),.center)
        XCTAssertEqual(ZoneDetector.zone(at: Point(0.5,0.02),layout: layout),.center)
        layout.bottom.enabled = true
        XCTAssertEqual(ZoneDetector.zone(at: Point(0.5,0.02),layout: layout),.slider(.bottom))
        layout.buttons[0].width = 3
        XCTAssertEqual(ZoneDetector.zone(at: Point(0.5,0.95),layout: layout),.button(0))
        XCTAssertEqual(ZoneDetector.zone(at: Point(1,1),layout: layout),.button(2))
    }
    func testSliderSensitivityInversionSteppingAndBounds() {
        var slider = SliderConfiguration(); slider.step = 0
        XCTAssertEqual(slider.value(origin: 0.5,delta: 0.1),0.6,accuracy: 0.0001)
        slider.sensitivity = 2
        XCTAssertEqual(slider.value(origin: 0.5,delta: 0.1),0.7,accuracy: 0.0001)
        slider.inverted = true
        XCTAssertEqual(slider.value(origin: 0.5,delta: 0.1),0.3,accuracy: 0.0001)
        XCTAssertEqual(slider.value(origin: 0.5,delta: 100),0)
        slider.step = 0.2; slider.inverted = false; slider.sensitivity = 1
        XCTAssertEqual(slider.value(origin: 0.5,delta: 0.15),0.6,accuracy: 0.0001)
    }
    func testButtonDispatchOnceAndRelease() {
        var engine = ControlPadEngine(); let layout = Layout()
        engine.setModifier(true)
        XCTAssertEqual(engine.process(frame(1,.began,Point(0.1,0.95)),layout: layout),[])
        XCTAssertEqual(engine.process(frame(2,.moved,Point(0.1,0.95)),layout: layout),[])
        XCTAssertEqual(engine.process(frame(3,.ended,Point(0.1,0.95)),layout: layout),[.action(layout.buttons[0].action)])
        XCTAssertEqual(engine.process(frame(3,.ended,Point(0.1,0.95)),layout: layout),[])
        XCTAssertEqual(engine.process(frame(4,.ended,Point(0.1,0.95)),layout: layout),[])
        engine.setModifier(false)
        XCTAssertEqual(engine.state,.inactive); XCTAssertTrue(engine.path.isEmpty)
    }
    func testModifierMustPrecedeTouch() {
        var engine = ControlPadEngine(); let layout = Layout()
        _ = engine.process(frame(1,.began,Point(0.1,0.95)),layout: layout)
        engine.setModifier(true)
        XCTAssertEqual(engine.process(frame(2,.ended,Point(0.1,0.95)),layout: layout),[])
        _ = engine.process(frame(3,.began,Point(0.1,0.95)),layout: layout)
        XCTAssertEqual(engine.process(frame(4,.ended,Point(0.1,0.95)),layout: layout).count,1)
    }
    func testReleaseCancelsPendingAction() {
        var engine = ControlPadEngine(); let layout = Layout(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.1,0.95)),layout: layout)
        engine.setModifier(false)
        XCTAssertTrue(engine.process(frame(2,.ended,Point(0.1,0.95)),layout: layout).isEmpty)
    }
    func testMultiTouchCancelsUntilAllLift() {
        var engine = ControlPadEngine(); let layout = Layout(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.1,0.95)),layout: layout)
        let multi = TouchFrame(timestamp: 2,contacts: [Contact(id: 1,point: Point(0.1,0.95),phase: .stationary),Contact(id: 2,point: Point(0.2,0.95),phase: .began)])
        XCTAssertTrue(engine.process(multi,layout: layout).isEmpty)
        XCTAssertTrue(engine.process(frame(3,.ended,Point(0.1,0.95)),layout: layout).isEmpty)
        XCTAssertEqual(engine.state,.waitingForTouch)
    }
    func testMissingContactCancels() {
        var engine = ControlPadEngine(); let layout = Layout(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.1,0.95)),layout: layout)
        XCTAssertTrue(engine.process(TouchFrame(timestamp: 2,contacts: []),layout: layout).isEmpty)
        XCTAssertTrue(engine.process(frame(3,.ended,Point(0.1,0.95)),layout: layout).isEmpty)
    }
    func testOverlappingLiftAndNewFingerCannotExecuteButton() {
        var engine = ControlPadEngine(); let layout = Layout(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.1,0.95)),layout: layout)
        let overlap = TouchFrame(timestamp: 2,contacts: [
            Contact(id: 1,point: Point(0.1,0.95),phase: .ended),
            Contact(id: 2,point: Point(0.2,0.95),phase: .began)
        ])
        XCTAssertTrue(engine.process(overlap,layout: layout).isEmpty)
        XCTAssertEqual(engine.state,.waitingForTouch)
    }
    func testInvalidCoordinatesCancel() {
        var engine = ControlPadEngine(); engine.setModifier(true)
        XCTAssertTrue(engine.process(frame(1,.began,Point(.nan,0.5)),layout: Layout()).isEmpty)
        XCTAssertEqual(engine.state,.waitingForTouch)
    }
    func testSliderDeduplicatesValues() {
        var engine = ControlPadEngine(); let layout = Layout(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.02,0.5)),layout: layout)
        XCTAssertEqual(engine.process(frame(2,.moved,Point(0.02,0.6)),layout: layout).count,1)
        XCTAssertTrue(engine.process(frame(3,.stationary,Point(0.02,0.6)),layout: layout).isEmpty)
        XCTAssertTrue(engine.process(frame(4,.ended,Point(0.02,0.6)),layout: layout).isEmpty)
    }
    let path = [Point(0.3,0.3),Point(0.5,0.7),Point(0.7,0.3)]
    func testNormalizationTranslationScaleAndSpeed() throws {
        let a = try XCTUnwrap(ShapeRecognitionEngine.normalize(path))
        let b = try XCTUnwrap(ShapeRecognitionEngine.normalize(path.map { Point($0.x*0.5+0.1,$0.y*0.5+0.1) }))
        XCTAssertEqual(a.count,64)
        XCTAssertEqual(ShapeRecognitionEngine.similarity(a,b),1,accuracy: 0.00001)
        let dense = [path[0],Point(0.4,0.5),path[1],Point(0.6,0.5),path[2]]
        XCTAssertEqual(ShapeRecognitionEngine.similarity(a,try XCTUnwrap(ShapeRecognitionEngine.normalize(dense))),1,accuracy: 0.00001)
    }
    func testTinyStrokeRejected() {
        XCTAssertNil(ShapeRecognitionEngine.normalize([Point(0.5,0.5)]))
        XCTAssertNil(ShapeRecognitionEngine.normalize([Point(0.5,0.5),Point(0.51,0.51)]))
        XCTAssertNil(ShapeRecognitionEngine.normalize([Point(0.5,0.5),Point(.infinity,0)]))
        let jitter = (0..<40).map { i in Point(i % 2 == 0 ? 0.50 : 0.51, 0.50) }
        XCTAssertNil(ShapeRecognitionEngine.normalize(jitter))
    }
    func testJumpToDefinitionKeyCode() {
        let action = ActionCatalog.action("definition")
        XCTAssertEqual(action.keyCode,38)
        XCTAssertEqual(action.modifiers,["control","command"])
    }
    func testPadButtonAllowGlobalBackwardsCompatibilityAndEngineFlag() throws {
        let action = ActionCatalog.action("url")
        let legacyJSON = try JSONSerialization.data(withJSONObject: [
            "id": UUID().uuidString,
            "label": action.name,
            "icon": action.icon,
            "width": 1.0,
            "action": try JSONSerialization.jsonObject(with: JSONEncoder().encode(action))
        ])
        let decoded = try JSONDecoder().decode(PadButton.self, from: legacyJSON)
        XCTAssertFalse(decoded.allowGlobal)

        var layout = Layout(buttons: [PadButton(action, allowGlobal: true)])
        var engine = ControlPadEngine(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.5,0.95)),layout: layout)
        XCTAssertEqual(engine.process(frame(2,.ended,Point(0.5,0.95)),layout: layout),[.action(action)])
        XCTAssertTrue(engine.lastActionAllowedGlobally)

        layout.buttons[0].allowGlobal = false
        _ = engine.process(frame(3,.began,Point(0.5,0.95)),layout: layout)
        XCTAssertEqual(engine.process(frame(4,.ended,Point(0.5,0.95)),layout: layout),[.action(action)])
        XCTAssertFalse(engine.lastActionAllowedGlobally)
    }
    func testRecognitionRejectsAmbiguityAndUnknown() throws {
        let sample = try XCTUnwrap(ShapeRecognitionEngine.normalize(path))
        let one = GestureTemplate(name: "V",samples: [sample,sample,sample],action: ActionCatalog.action("copy"))
        XCTAssertNotNil(ShapeRecognitionEngine.recognize(path,templates: [one],threshold: 0.9,margin: 0.1))
        var two = one; two.id = UUID()
        XCTAssertNil(ShapeRecognitionEngine.recognize(path,templates: [one,two],threshold: 0.9,margin: 0.1))
        XCTAssertNil(ShapeRecognitionEngine.recognize([Point(0.2,0.2),Point(0.8,0.2)],templates: [one],threshold: 0.9,margin: 0.1))
    }
    func testLeftAndRightPathsRemainDistinct() throws {
        let left = try XCTUnwrap(ShapeRecognitionEngine.normalize([Point(0.8,0.5),Point(0.2,0.5)]))
        let right = try XCTUnwrap(ShapeRecognitionEngine.normalize([Point(0.2,0.5),Point(0.8,0.5)]))
        XCTAssertLessThan(ShapeRecognitionEngine.similarity(left,right),0.6)
    }
    func testGestureExecutesOnlyOnCompletion() throws {
        var layout = Layout(); let sample = try XCTUnwrap(ShapeRecognitionEngine.normalize(path))
        layout.gestures = [GestureTemplate(name: "V",samples: [sample,sample,sample],action: ActionCatalog.action("copy"))]
        var engine = ControlPadEngine(); engine.setModifier(true)
        XCTAssertTrue(engine.process(frame(1,.began,path[0]),layout: layout).isEmpty)
        XCTAssertTrue(engine.process(frame(2,.moved,path[1]),layout: layout).isEmpty)
        XCTAssertEqual(engine.process(frame(3,.ended,path[2]),layout: layout),[.action(ActionCatalog.action("copy"))])
    }
    func testCenterTapDoesNothing() {
        var engine = ControlPadEngine(); engine.setModifier(true)
        _ = engine.process(frame(1,.began,Point(0.5,0.5)),layout: Layout())
        XCTAssertTrue(engine.process(frame(2,.ended,Point(0.5,0.5)),layout: Layout()).isEmpty)
    }
    func testLayoutResolutionAndDisabledFallback() {
        var settings = AppSettings(); var safari = Layout(name: "Safari"); safari.bundleIDs = ["com.apple.Safari","alias"]
        settings.layouts.append(safari)
        XCTAssertEqual(settings.resolvedLayout(bundleID: "alias").id,safari.id)
        XCTAssertEqual(settings.resolvedLayout(bundleID: "com.apple.safari").name,"Global")
        settings.layouts[1].enabled = false
        XCTAssertEqual(settings.resolvedLayout(bundleID: "com.apple.Safari").name,"Global")
    }
    func testAll42TemplatesValidate() throws {
        XCTAssertEqual(TemplateLibrary.all.count,42)
        XCTAssertEqual(TemplateLibrary.all.filter { !$0.bundleIDs.isEmpty }.count,31)
        XCTAssertEqual(Set(TemplateLibrary.all.map(\.name)).count,42)
        for layout in TemplateLibrary.all { try layout.validate() }
        XCTAssertEqual(Set(ActionCatalog.all.map(\.id)).count,ActionCatalog.all.count)
    }
    func testImportExportRoundTripAndSchemaRejection() throws {
        let layout = TemplateLibrary.all[3]
        XCTAssertEqual(try Persistence.decodeLayout(Persistence.encodeLayout(layout)),layout)
        let data = try Persistence.encodeLayout(layout)
        let string = try XCTUnwrap(String(data: data,encoding: .utf8)).replacingOccurrences(of: "\"schemaVersion\" : 1",with: "\"schemaVersion\" : 999")
        XCTAssertThrowsError(try Persistence.decodeLayout(Data(string.utf8)))
    }
    func testInvalidImportedConfigurationRejected() throws {
        var layout = Layout(); layout.buttons = []
        XCTAssertThrowsError(try Persistence.encodeLayout(layout))
        layout = Layout(); layout.left.width = 0.9
        XCTAssertThrowsError(try layout.validate())
        XCTAssertThrowsError(try Persistence.decodeLayout(Data(repeating: 0,count: 5_000_001)))
    }
    func testAtomicSettingsRoundTrip() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("settings.json")
        var settings = AppSettings(); settings.activation = [.leftControl,.rightShift]
        try Persistence.save(settings,to: url)
        XCTAssertEqual(try Persistence.load(from: url).activation,settings.activation)
        settings.schemaVersion = 2
        XCTAssertThrowsError(try Persistence.save(settings,to: url))
        XCTAssertEqual(try Persistence.load(from: url).schemaVersion,1)
    }
    private func frame(_ timestamp: Double,_ phase: ContactPhase,_ point: Point) -> TouchFrame {
        TouchFrame(timestamp: timestamp,contacts: [Contact(id: 1,point: point,phase: phase)])
    }
}
