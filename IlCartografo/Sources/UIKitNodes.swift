import SpriteKit

enum UIStyle {
    static let panel = SKColor(red: 0.08, green: 0.07, blue: 0.11, alpha: 0.95)
    static let panel2 = SKColor(red: 0.13, green: 0.11, blue: 0.17, alpha: 1)
    static let border = SKColor(red: 0.79, green: 0.64, blue: 0.36, alpha: 1)
    static let text = SKColor(red: 0.93, green: 0.89, blue: 0.80, alpha: 1)
    static let dim = SKColor(red: 0.62, green: 0.6, blue: 0.68, alpha: 1)
    static let accent = SKColor(red: 0.95, green: 0.65, blue: 0.26, alpha: 1)
    static let rune = SKColor(red: 0.56, green: 0.89, blue: 0.91, alpha: 1)
    static let good = SKColor(red: 0.55, green: 0.82, blue: 0.5, alpha: 1)
    static let bad = SKColor(red: 0.88, green: 0.42, blue: 0.4, alpha: 1)
    static let button = SKColor(red: 0.17, green: 0.15, blue: 0.23, alpha: 1)
    static let buttonOn = SKColor(red: 0.45, green: 0.33, blue: 0.15, alpha: 1)
    static let font = "AvenirNext-DemiBold"
    static let fontBold = "AvenirNext-Bold"
    static let fontRegular = "AvenirNext-Medium"
    static let titleFont = "Georgia-BoldItalic"
}

func makeLabel(_ text: String, size: CGFloat, color: SKColor = UIStyle.text, font: String = UIStyle.font,
               align: SKLabelHorizontalAlignmentMode = .center) -> SKLabelNode {
    let l = SKLabelNode(fontNamed: font)
    l.text = text
    l.fontSize = size
    l.fontColor = color
    l.horizontalAlignmentMode = align
    l.verticalAlignmentMode = .center
    return l
}

func makeParagraph(_ text: String, size: CGFloat, width: CGFloat, color: SKColor = UIStyle.text,
                   align: SKLabelHorizontalAlignmentMode = .left) -> SKLabelNode {
    let l = makeLabel(text, size: size, color: color, font: UIStyle.fontRegular, align: align)
    l.numberOfLines = 0
    l.preferredMaxLayoutWidth = width
    l.lineBreakMode = .byWordWrapping
    l.verticalAlignmentMode = .top
    return l
}

func pixelSprite(_ tex: SKTexture, scale: CGFloat) -> SKSpriteNode {
    let s = SKSpriteNode(texture: tex)
    s.size = CGSize(width: tex.size().width * scale, height: tex.size().height * scale)
    return s
}

final class ButtonNode: SKNode {
    let size: CGSize
    let bg: SKShapeNode
    let label: SKLabelNode
    var action: () -> Void
    var enabled = true { didSet { alpha = enabled ? 1 : 0.4 } }

    init(_ text: String, size: CGSize, fontSize: CGFloat = 15, selected: Bool = false, icon: SKTexture? = nil,
         action: @escaping () -> Void) {
        self.size = size
        self.action = action
        bg = SKShapeNode(rectOf: size, cornerRadius: min(9, size.height / 3))
        bg.fillColor = selected ? UIStyle.buttonOn : UIStyle.button
        bg.strokeColor = UIStyle.border.withAlphaComponent(selected ? 1 : 0.5)
        bg.lineWidth = 1.5
        label = makeLabel(text, size: fontSize)
        super.init()
        addChild(bg)
        addChild(label)
        if let icon = icon {
            let s = pixelSprite(icon, scale: 2)
            s.position = CGPoint(x: -size.width / 2 + 20, y: 0)
            addChild(s)
            label.position = CGPoint(x: 10, y: 0)
        }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) non supportato") }

    func hit(_ touch: UITouch) -> Bool {
        let p = touch.location(in: self)
        return abs(p.x) <= size.width / 2 + 4 && abs(p.y) <= size.height / 2 + 4
    }
}

/// Livello modale: riceve i tocchi finché è in cima alla pila.
class Modal: SKNode {
    var buttons: [ButtonNode] = []
    var onBackgroundTap: (() -> Void)?
    var onTouch: ((UITouch) -> Void)?
    var onClose: (() -> Void)?

    override init() { super.init() }
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) non supportato") }

    @discardableResult
    func addButton(_ b: ButtonNode, to parent: SKNode? = nil) -> ButtonNode {
        (parent ?? self).addChild(b)
        buttons.append(b)
        return b
    }

    func handleTap(_ touch: UITouch) {
        for b in buttons.reversed() where b.enabled && b.parent != nil && !b.isHidden {
            if b.hit(touch) {
                Sound.shared.play("click", volume: 0.4)
                b.action()
                return
            }
        }
        if let f = onTouch { f(touch); return }
        onBackgroundTap?()
    }

    func update(_ dt: Double) {}
}

protocol ModalHost: AnyObject {
    var modalLayer: SKNode { get }
    var modals: [Modal] { get set }
}

extension ModalHost {
    func present(_ m: Modal) {
        m.zPosition = CGFloat(10 + modals.count * 10)
        modalLayer.addChild(m)
        modals.append(m)
        m.alpha = 0
        m.run(.fadeIn(withDuration: 0.12))
    }

    func dismiss(_ m: Modal) {
        modals.removeAll { $0 === m }
        m.removeFromParent()
        m.onClose?()
    }

    func dismissAll() {
        for m in modals { m.removeFromParent() }
        modals.removeAll()
    }
}

/// Pannello centrale con titolo e tasto di chiusura.
final class PanelModal: Modal {
    let content = SKNode()
    let panelSize: CGSize
    var closeAction: (() -> Void)?

    init(title: String, screen: CGSize, size: CGSize) {
        panelSize = CGSize(width: min(size.width, screen.width - 24), height: min(size.height, screen.height - 16))
        super.init()
        let dim = SKSpriteNode(color: .black, size: CGSize(width: screen.width * 2, height: screen.height * 2))
        dim.alpha = 0.55
        addChild(dim)
        let bg = SKShapeNode(rectOf: panelSize, cornerRadius: 14)
        bg.fillColor = UIStyle.panel
        bg.strokeColor = UIStyle.border
        bg.lineWidth = 2
        addChild(bg)
        let inner = SKShapeNode(rectOf: CGSize(width: panelSize.width - 10, height: panelSize.height - 10), cornerRadius: 10)
        inner.fillColor = .clear
        inner.strokeColor = UIStyle.border.withAlphaComponent(0.25)
        inner.lineWidth = 1
        addChild(inner)
        let t = makeLabel(title, size: 22, color: UIStyle.accent, font: UIStyle.titleFont)
        t.position = CGPoint(x: 0, y: panelSize.height / 2 - 26)
        addChild(t)
        addChild(content)
        let close = ButtonNode("✕", size: CGSize(width: 40, height: 34), fontSize: 18) { [weak self] in
            self?.closeAction?()
        }
        close.position = CGPoint(x: panelSize.width / 2 - 30, y: panelSize.height / 2 - 26)
        addButton(close)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) non supportato") }

    var top: CGFloat { panelSize.height / 2 - 52 }
    var left: CGFloat { -panelSize.width / 2 + 22 }
    var right: CGFloat { panelSize.width / 2 - 22 }
    var bottom: CGFloat { -panelSize.height / 2 + 20 }
}

/// Riquadro di dialogo in basso: tocca per proseguire.
final class DialogModal: Modal {
    private var lines: [(String, String)]
    private var index = 0
    private let nameLabel: SKLabelNode
    private let textLabel: SKLabelNode
    private let hint: SKLabelNode
    private let boxW: CGFloat
    private var portrait: SKSpriteNode?
    var onFinish: (() -> Void)?
    private var shown = 0.0

    init(lines: [(String, String)], screen: CGSize, portrait: SKTexture? = nil) {
        self.lines = lines
        boxW = min(screen.width - 80, 680)
        let boxH: CGFloat = 128
        nameLabel = makeLabel("", size: 16, color: UIStyle.accent, font: UIStyle.fontBold, align: .left)
        textLabel = makeParagraph("", size: 16, width: boxW - (portrait == nil ? 44 : 110))
        hint = makeLabel("▼", size: 13, color: UIStyle.dim)
        super.init()
        let y = -screen.height / 2 + boxH / 2 + 14
        let box = SKShapeNode(rectOf: CGSize(width: boxW, height: boxH), cornerRadius: 12)
        box.fillColor = UIStyle.panel
        box.strokeColor = UIStyle.border
        box.lineWidth = 2
        box.position = CGPoint(x: 0, y: y)
        addChild(box)
        let textX: CGFloat
        if let p = portrait {
            let frame = SKShapeNode(rectOf: CGSize(width: 64, height: 64), cornerRadius: 8)
            frame.fillColor = UIStyle.panel2
            frame.strokeColor = UIStyle.border.withAlphaComponent(0.5)
            frame.position = CGPoint(x: -boxW / 2 + 46, y: y + 10)
            addChild(frame)
            let s = pixelSprite(p, scale: 3.4)
            s.position = frame.position
            addChild(s)
            self.portrait = s
            textX = -boxW / 2 + 92
        } else {
            textX = -boxW / 2 + 20
        }
        nameLabel.position = CGPoint(x: textX, y: y + boxH / 2 - 18)
        textLabel.position = CGPoint(x: textX, y: y + boxH / 2 - 32)
        hint.position = CGPoint(x: boxW / 2 - 20, y: y - boxH / 2 + 14)
        hint.run(.repeatForever(.sequence([.moveBy(x: 0, y: -3, duration: 0.4), .moveBy(x: 0, y: 3, duration: 0.4)])))
        addChild(nameLabel)
        addChild(textLabel)
        addChild(hint)
        show()
        onBackgroundTap = { [weak self] in self?.advance() }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) non supportato") }

    private func show() {
        guard index < lines.count else { return }
        nameLabel.text = lines[index].0
        textLabel.text = lines[index].1
        shown = 0
    }

    private func advance() {
        guard shown > 0.15 else { return }
        index += 1
        if index >= lines.count {
            onFinish?()
        } else {
            show()
        }
    }

    override func update(_ dt: Double) { shown += dt }
}
