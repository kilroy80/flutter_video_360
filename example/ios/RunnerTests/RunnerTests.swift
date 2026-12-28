import AVFoundation
import CoreMotion
import UIKit
import SceneKit
import XCTest

#if canImport(Swifty360Player)
@testable import Swifty360Player
#else
@testable import video_360
#endif

final class RunnerTests: XCTestCase {
    func testMotionFollowsInterfaceWithoutRotatingExistingPosition() {
        let start = CGPoint(x: 0.3, y: -0.2)
        func check(_ orientation: UIInterfaceOrientation, _ yaw: CGFloat, _ pitch: CGFloat) {
            let result = Swifty360DeviceMotionCalculation(
                position: start,
                rotationRate: CMRotationRate(x: 1, y: 2, z: 3),
                orientation: orientation,
                allowedPanningAxes: [.horizontal, .vertical],
                noiseThreshold: 0)
            XCTAssertEqual(result.position.x, start.x + yaw * 0.02, accuracy: 0.00001)
            XCTAssertEqual(result.position.y, start.y + pitch * 0.02, accuracy: 0.00001)
        }
        check(.portrait, 2, 1)
        check(.landscapeRight, 1, -2)
        check(.landscapeLeft, -1, 2)
        check(.portraitUpsideDown, -2, -1)
        check(.unknown, 0, 0)
    }

    @MainActor
    func testSceneFollowsViewportAndUpdatesVerticalFOV() throws {
        let player = AVPlayer()
        let portrait = CGRect(x: 0, y: 0, width: 402, height: 874)
        let view = Swifty360View(withFrame: portrait, player: player, motionManager: nil)
        view.setup(player: player, motionManager: nil)
        defer { view.tearDown() }
        let scene = try XCTUnwrap(view.subviews.compactMap { $0 as? SCNView }.first)
        let camera = try XCTUnwrap(scene.pointOfView?.camera)
        XCTAssertEqual(scene.frame, portrait)
        let portraitFOV = camera.fieldOfView

        view.bounds.size = CGSize(width: 874, height: 402)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        XCTAssertEqual(scene.frame, view.bounds)
        XCTAssertLessThan(camera.fieldOfView, portraitFOV)

        view.bounds = portrait
        view.setNeedsLayout()
        view.layoutIfNeeded()
        XCTAssertEqual(scene.frame, portrait)
        XCTAssertEqual(camera.fieldOfView, portraitFOV, accuracy: 0.01)
    }

    func testRenderScaleLimitsBothAxesWithoutUpscaling() {
        for size in [CGSize(width: 402, height: 874), CGSize(width: 874, height: 402)] {
            XCTAssertEqual(Swifty360CameraController.renderScale(size: size, displayScale: 3), 3)
        }
        for size in [CGSize(width: 3000, height: 5000), CGSize(width: 5000, height: 3000)] {
            let scale = Swifty360CameraController.renderScale(size: size, displayScale: 3)
            XCTAssertLessThanOrEqual(max(size.width, size.height) * scale, 4096)
        }
    }
}
