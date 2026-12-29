import XCTest
@testable import TrajectaCore

final class HardwareTests: XCTestCase {
    private func run(_ inputs: [(Int,Bool)], interrupted: Int? = nil) -> [EngineOutput] {
        var session = HardwareSession()
        var engine = ControlPadEngine()
        var outputs: [EngineOutput] = []
        let layout = Layout()
        for (i,pair) in inputs.enumerated() {
            if i == interrupted { session.interrupt(); engine.reset() }
            engine.setModifier(pair.1)
            let event = session.accept(phase: pair.0,id: 42,point: Point(0.5,0.92),time: Double(i+1),allowed: pair.1)
            switch event {
            case .cancel: engine.reset()
            case .frame(let frame): outputs += engine.process(frame,layout: layout)
            case nil: break
            }
        }
        return outputs
    }
    func testVolumeStartsAtDeviceValueAndIgnoresJitter() {
        var engine = ControlPadEngine()
        engine.setModifier(true)
        let layout = Layout()
        func touch(_ t: Double, _ y: Double) -> TouchFrame {
            TouchFrame(timestamp: t, contacts: [Contact(id: 2,point: Point(0.03,y),phase: t == 1 ? .began : .moved)])
        }
        _ = engine.process(touch(1,0.5),layout: layout,sliderOrigin: 0.15)
        XCTAssertTrue(engine.process(touch(2,0.503),layout: layout).isEmpty)
        XCTAssertEqual(engine.process(touch(3,0.55),layout: layout),[.slider(.left,0.2)])
    }
    func testPhysicalLifecycle() {
        XCTAssertEqual(run([(0,false),(3,true),(4,true),(5,true),(6,true),(7,true)]), [.action(ActionCatalog.action("play"))])
    }
    func testReleaseBeforeLiftAndRepress() {
        XCTAssertTrue(run([(0,false),(3,true),(4,false),(4,true),(5,true)]).isEmpty)
        XCTAssertTrue(run([(0,false),(3,true),(5,false)]).isEmpty)
    }
    func testLateActivationAndUnknownInitialContact() {
        XCTAssertTrue(run([(4,true),(5,true)]).isEmpty)
        XCTAssertTrue(run([(0,false),(3,false),(4,true),(5,true)]).isEmpty)
    }
    func testMultipleFingersCancelUntilLift() {
        XCTAssertEqual(run([(0,false),(3,true),(8,true),(4,true),(5,true),(3,true),(5,true)]), [.action(ActionCatalog.action("play"))])
    }
    func testFocusChangeAndMissingEndNeverCommit() {
        XCTAssertTrue(run([(0,false),(3,true),(4,true),(5,true)],interrupted: 2).isEmpty)
        XCTAssertTrue(run([(0,false),(3,true),(0,true)]).isEmpty)
    }
}
