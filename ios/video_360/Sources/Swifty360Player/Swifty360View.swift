//
//  Swifty360View.swift
//  Swifty360Player
//
//  Copyright © 2017 Abdullah Selek. All rights reserved.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in all
//  copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//  SOFTWARE.

import UIKit
import SceneKit
import AVFoundation

public protocol Swifty360ViewDelegate: AnyObject {
    func didUpdateCompassAngle(withViewController: Swifty360View, compassAngle: Float)
    func userInitallyMovedCameraViaMethod(withView: Swifty360View, method: Swifty360UserInteractionMethod)
}

open class Swifty360View: UIView {

    open weak var delegate: Swifty360ViewDelegate?
    open var player: AVPlayer!
    open var motionManager: Swifty360MotionManagement!
    open var compassAngle: Float! {
        return cameraController.compassAngle()
    }
    open var panRecognizer: Swifty360CameraPanGestureRecognizer! {
        return cameraController.panRecognizer
    }
    open var allowedDeviceMotionPanningAxes: Swifty360PanningAxis {
        set {
            cameraController.allowedDeviceMotionPanningAxes = newValue
        }
        get {
            return cameraController.allowedDeviceMotionPanningAxes
        }
    }
    open var allowedPanGesturePanningAxes: Swifty360PanningAxis {
        set {
            cameraController.allowedPanGesturePanningAxes = newValue
        }
        get {
            return cameraController.allowedPanGesturePanningAxes
        }
    }
    open var cameraController: Swifty360CameraController!

    private var sceneView: SCNView!
    private var playerScene: Swifty360PlayerScene!

    public init(withFrame frame: CGRect,
                player: AVPlayer,
                motionManager: Swifty360MotionManagement?) {
        super.init(frame: frame)
        self.player = player
        self.player.automaticallyWaitsToMinimizeStalling = false
        self.motionManager = motionManager
    }

    required public init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }

    open func setup(player: AVPlayer, motionManager: Swifty360MotionManagement?) {
        sceneView = SCNView(frame: .zero)
        playerScene = Swifty360PlayerScene(withAVPlayer: player, view: sceneView)
        self.motionManager = motionManager
        cameraController = Swifty360CameraController(withView: sceneView, motionManager: self.motionManager)
        cameraController.delegate = self
        weak var weakSelf = self
        cameraController.compassAngleUpdateBlock = { compassAngle in
            guard let strongSelf = weakSelf else {
                return
            }
            strongSelf.delegate?.didUpdateCompassAngle(withViewController: strongSelf,
                                                       compassAngle: strongSelf.compassAngle)
        }

        backgroundColor = UIColor.black
        isOpaque = true

        clipsToBounds = true

        sceneView.backgroundColor = UIColor.black
        sceneView.isOpaque = true
        sceneView.delegate = self
        addSubview(sceneView)

        NotificationCenter.default.addObserver(self, selector: #selector(resignActive),
            name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(becomeActive),
            name: UIApplication.didBecomeActiveNotification, object: nil)

        cameraController.layoutScene(in: self)
    }

    override open func layoutSubviews() {
        super.layoutSubviews()
        cameraController?.layoutScene(in: self)
        updateRendering()
    }

    override open func didMoveToWindow() {
        super.didMoveToWindow()
        cameraController?.layoutScene(in: self)
        updateRendering()
    }

    public var useSensor = true {
        didSet {
            if !useSensor {
                stopMotionUpdates()
            } else if active && renderingRequested && sceneView?.isPlaying == true {
                cameraController?.startMotionUpdates()
            }
        }
    }

    private var renderingRequested = false
    private let pendingFrame = DispatchSemaphore(value: 1)

    private var active = UIApplication.shared.applicationState == .active

    @objc private func resignActive() {
        active = false
        suspendRendering()
    }

    @objc private func becomeActive() {
        active = true
        updateRendering()
    }

    private func suspendRendering() {
        playerScene?.pause()
        sceneView?.isPlaying = false
        stopMotionUpdates()
    }

    private func updateRendering(forcePlay: Bool = false) {
        guard renderingRequested, !bounds.isEmpty, window != nil, active else {
            suspendRendering()
            return
        }
        guard forcePlay || sceneView?.isPlaying == false else { return }
        sceneView?.isPlaying = true
        playerScene?.play()
        if useSensor { cameraController?.startMotionUpdates() }
    }

    open func stopMotionUpdates() {
        cameraController?.stopMotionUpdates()
    }

    open func tearDown() {
        renderingRequested = false
        NotificationCenter.default.removeObserver(self)
        suspendRendering()
        sceneView?.scene = nil
        sceneView?.delegate = nil
        cameraController?.compassAngleUpdateBlock = nil
        cameraController?.delegate = nil
        playerScene = nil
    }

    open func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.setNeedsLayout()
        }
    }

    open func play() {
        renderingRequested = true
        updateRendering(forcePlay: true)
    }

    open func pause() {
        renderingRequested = false
        suspendRendering()
    }

    open func reorientVerticalCameraAngleToHorizon(animated: Bool) {
        cameraController.reorientVerticalCameraAngleToHorizon(animated: animated)
    }

    deinit {
        tearDown()
    }

}

extension Swifty360View: Swifty360CameraControllerDelegate {

    public func userInitallyMovedCamera(withCameraController controller: Swifty360CameraController,
                                        cameraMovedViewMethod: Swifty360UserInteractionMethod) {
        delegate?.userInitallyMovedCameraViaMethod(withView: self, method: cameraMovedViewMethod)
    }

}

extension Swifty360View: SCNSceneRendererDelegate {

    public func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard pendingFrame.wait(timeout: .now()) == .success else { return }
        DispatchQueue.main.async { [weak self, pendingFrame] in
            defer { pendingFrame.signal() }
            guard self?.useSensor == true, self?.sceneView?.isPlaying == true else { return }
            self?.cameraController?.updateCameraAngleForCurrentDeviceMotion()
        }
    }

}
