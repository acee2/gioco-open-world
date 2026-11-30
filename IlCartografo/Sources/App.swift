import UIKit
import SpriteKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        Settings.load()
        Sound.shared.prepare()
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = GameViewController()
        w.makeKeyAndVisible()
        window = w
        return true
    }
}

final class GameViewController: UIViewController {
    private var presented = false

    override func loadView() {
        let v = SKView(frame: UIScreen.main.bounds)
        v.ignoresSiblingOrder = true
        v.isMultipleTouchEnabled = true
        v.preferredFramesPerSecond = 60
        v.backgroundColor = .black
        view = v
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !presented, let sk = view as? SKView, view.bounds.width > 0 else { return }
        presented = true
        let scene = TitleScene(size: view.bounds.size)
        scene.scaleMode = .resizeFill
        sk.presentScene(scene)
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
}
