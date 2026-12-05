// WaterReminder — a water reminder for macOS 💧. Default: "Appa mode" — your daughter asks you (Appa) to drink
// water in cute Tamil. Other characters: a 3D chibi (rigged from a Meshy .glb),
// 8-angle turntable + real walking / sad-walking frames. Your photo or any picture can replace her.
//
//  • Every 45 min you walk in from the LEFT, turn to the screen and ask "Thanni kudichiya?",
//    holding out a glass 🥛 with two comic buttons and a water bottle meter beside you.
//  • Drink → a random comic gag (burp, plant on head, whale spout, fish, muscles, glow-up,
//    rocket, spin dance), the bottle fills, then you jog off to the RIGHT.
//  • Reach the daily goal → GOAL party: victory spin, crown, fireworks, trophy, water wave.
//  • Skip → it gets sadder (and funnier) every time in a row:
//      1 sulk under a rain cloud · 2 anime tear fountains · 3 desert + vulture + crawl
//      4 faint + ambulance · 5 rescued by a camel
//  • Settings in the 💧 menu: daily goal (4–20 drinks), ml per drink, interval,
//    and your own picture as the character (background removed on macOS 14+).

import Cocoa
import QuartzCore
import CoreImage
import Vision
import UniformTypeIdentifiers

// MARK: - Lines

let askLines = ["Thanni kudichiya? 💧", "Thanni break time! 🥛", "Throat dry-ah irukka? 🌵", "Oru glass podu boss! 🥛"]
let nudgeBubbles = ["Hello? Thanni kudi! 👀", "Enna silent-ah irukeenga? 🤨", "Oru glass thaan! 🙄", "Glass kai valikudhu! 😩"]
let tickleBubbles = ["Ayyo, kichu kichu! 😆", "Enna touch-u? Thanni kudi! 💧", "Glass-ah click pannu! 🥛"]

/// Scolding (first bubble) and the sad line (second bubble) for each skip level 1…5.
let scoldByLevel: [[String]] = [
    ["Apram-ah? Seri... 😒", "Ippo illa na eppo? ⏰", "Coffee thanni illa boss! ☕"],
    ["Rendavathu thadavai! 😤", "Kidney phone panni azhudhudhu 📞", "Unakkaga naan azharen paaru 😭"],
    ["Moonu thadavai?! Desert aagiduva 🏜️", "Cactus kooda unna vida hydrated 🌵", "Body-la thanni illa, verum dust 💨"],
    ["Naalu thadavai!! Ambulance kooptachu 🚑", "Doctor: 'thanni kudikalaya?' 🩺", "Dehydration emergency! 🚨"],
    ["Anju thadavai... naane poren 🐫", "Sahara-ve shock aagiduchu 🐪", "Ini camel thaan en friend 🐫"],
]
let sadByLevel = [
    "Seri... apram nu sonna... 😔",
    "Naan azhuven... 😭😭",
    "Thanni... thanni... 🥵",
    "WEE-WOO! Thanni drip venum! 🚑",
    "Camel kitta thanni kadan vaanga poren 🐫",
]
let cheerBubbles = ["Semma! 🎉", "Vera level! 🔥", "Mass! 😎", "Thanni power! 💧"]

/// All the words a character says. "{ml}" is replaced with today's amount.
struct Script {
    let ask: [String]
    let nudge: [String]
    let tickle: [String]
    let scold: [[String]]
    let sad: [String]
    let cheer: [String]
    let bonus: String
    let goalSay: String
    let banner: String
    let king: String
}

let funnyScript = Script(ask: askLines, nudge: nudgeBubbles, tickle: tickleBubbles, scold: scoldByLevel, sad: sadByLevel,
                         cheer: cheerBubbles, bonus: "Bonus thanni! 🌊", goalSay: "GOAL!!! {ml} 🏆",
                         banner: "HYDRATION KING! 👑", king: "Hydration King 👑 {ml}!")

/// Daughter → Appa, in Tamil. Cute, never mean.
let appaScript = Script(
    ask: ["அப்பா, தண்ணி குடிச்சீங்களா? 🥺💧",
          "அப்பா செல்லம், தண்ணி டைம்! 💕",
          "அப்பா, எனக்காக ஒரு கிளாஸ் குடிங்க ப்ளீஸ்! 🥛",
          "வேலை அப்புறம் அப்பா… முதல்ல தண்ணி! 😘",
          "அப்பா, தண்ணி கொண்டு வந்திருக்கேன் பாருங்க! 🥛"],
    nudge: ["அப்பா… நான் வெயிட் பண்றேன் 🥺", "அப்பா! கேக்குதா? 👀", "கை வலிக்குது அப்பா, கிளாஸ் வாங்குங்க! 🥛",
            "அப்பா, ப்ளீஸ் ப்ளீஸ் ப்ளீஸ்! 🙏"],
    tickle: ["ஹிஹி! கிச்சு கிச்சு அப்பா 😆", "அப்பா, முதல்ல தண்ணி! 🥛", "என்னை தூக்குங்க அப்பா! 🤗"],
    scold: [
        ["அப்புறமா?? சரி… 😤", "அப்பா, பொய் சொல்லக்கூடாது! 🙅‍♀️"],
        ["ரெண்டாவது தடவை அப்பா! 😢", "நான் அழுவேன் பாருங்க! 🥺"],
        ["அப்பா கூட பேச மாட்டேன்! 😤", "டூ… டூ… டூ! 🙅‍♀️"],
        ["அம்மா கிட்ட சொல்லுவேன்! 📞", "இருங்க, அம்மாவ கூப்பிடுறேன்! 📢"],
        ["வாஆஆ! அப்பா ப்ளீஸ் தண்ணி குடிங்க 😭", "நான் தரையில உருளுவேன்! 😭"],
    ],
    sad: ["சரி… நான் போறேன் 🥺", "அப்பா தண்ணி குடிக்கலனா நான் அழுவேன் 😭",
          "அப்பா கூட டூ! 💔", "அம்மா! அப்பா தண்ணி குடிக்கல! 📢", "அப்பா தண்ணி குடிக்கிற வரை அழுவேன்! 😭"],
    cheer: ["சூப்பர் அப்பா! 🎉", "என் அப்பா தான் பெஸ்ட்! ❤️", "குட் பாய் அப்பா! ⭐", "லவ் யூ அப்பா! 😘"],
    bonus: "எக்ஸ்ட்ரா தண்ணி! சூப்பர் அப்பா 🌊",
    goalSay: "ஹேய்! {ml} முடிச்சாச்சு! 🏆",
    banner: "SUPER APPA! 👑",
    king: "என் அப்பா தான் கிங்! 👑")

/// Pragathi: the same Appa-mode lines, plus a few with her name.
let pragathiScript = Script(
    ask: appaScript.ask + ["அப்பா, பிரகதி சொல்றேன்… தண்ணி குடிங்க! 💛",
                           "பிரகதி தண்ணி கொண்டு வந்திருக்கா அப்பா! 🥛💛"],
    nudge: appaScript.nudge + ["பிரகதி கோபப்படுவா அப்பா! 😤💛"],
    tickle: appaScript.tickle,
    scold: appaScript.scold,
    sad: appaScript.sad,
    cheer: appaScript.cheer + ["பிரகதிக்கு ரொம்ப ஹேப்பி அப்பா! 💛"],
    bonus: appaScript.bonus,
    goalSay: appaScript.goalSay,
    banner: "SUPER APPA! 💛👑",
    king: "பிரகதியோட அப்பா தான் கிங்! 👑")

// MARK: - Drawing helpers

func emojiImage(_ e: String, _ size: CGFloat) -> NSImage {
    let s = NSAttributedString(string: e, attributes: [.font: NSFont.systemFont(ofSize: size)])
    let sz = s.size()
    return NSImage(size: NSSize(width: ceil(sz.width), height: ceil(sz.height)), flipped: false) { _ in
        s.draw(at: .zero)
        return true
    }
}

func textImage(_ text: String, size: CGFloat, color: NSColor = .white) -> NSImage {
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.85)
    shadow.shadowBlurRadius = 3
    shadow.shadowOffset = NSSize(width: 0, height: -1)
    let s = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: size, weight: .heavy),
                                                         .foregroundColor: color, .shadow: shadow])
    let sz = s.size()
    return NSImage(size: NSSize(width: ceil(sz.width) + 8, height: ceil(sz.height) + 6), flipped: false) { _ in
        s.draw(at: NSPoint(x: 4, y: 3))
        return true
    }
}

/// White comic speech bubble with a tail at the bottom-left.
func bubbleImage(_ text: String) -> NSImage {
    let s = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 19, weight: .heavy),
                                                         .foregroundColor: NSColor.black])
    let sz = s.size()
    let w = ceil(sz.width) + 30, h = ceil(sz.height) + 16
    return NSImage(size: NSSize(width: w, height: h + 12), flipped: false) { _ in
        let body = NSBezierPath(roundedRect: NSRect(x: 1.5, y: 12, width: w - 3, height: h - 1.5), xRadius: h / 2, yRadius: h / 2)
        let tail = NSBezierPath()
        tail.move(to: NSPoint(x: 18, y: 14))
        tail.line(to: NSPoint(x: 6, y: 1))
        tail.line(to: NSPoint(x: 36, y: 14))
        tail.close()
        NSColor(white: 0.1, alpha: 1).setStroke()
        tail.lineWidth = 2.5; tail.stroke()
        body.lineWidth = 2.5; body.stroke()
        NSColor.white.setFill()
        tail.fill(); body.fill()
        s.draw(at: NSPoint(x: 15, y: 12 + (h - sz.height) / 2))
        return true
    }
}

/// Comic "BURP!" style starburst.
func burstImage(_ text: String, font: CGFloat, fill: NSColor) -> NSImage {
    let s = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: font, weight: .black),
                                                         .foregroundColor: NSColor.black])
    let sz = s.size()
    let w = ceil(sz.width) + font * 2.6, h = ceil(sz.height) + font * 2.2
    return NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
        let cx = w / 2, cy = h / 2
        let n = 14
        let p = NSBezierPath()
        for i in 0..<(n * 2) {
            let a = CGFloat(i) * .pi / CGFloat(n)
            let r: CGFloat = (i % 2 == 0) ? 1.0 : 0.76
            let pt = NSPoint(x: cx + cos(a) * (w / 2 - 3) * r, y: cy + sin(a) * (h / 2 - 3) * r)
            if i == 0 { p.move(to: pt) } else { p.line(to: pt) }
        }
        p.close()
        fill.setFill(); p.fill()
        NSColor.black.setStroke(); p.lineWidth = 3; p.stroke()
        s.draw(at: NSPoint(x: cx - sz.width / 2, y: cy - sz.height / 2))
        return true
    }
}

/// Chunky comic pill button: dark outline + offset shadow.
func chipImage(_ text: String, fill: NSColor, ink: NSColor, size: CGFloat) -> NSImage {
    let s = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: size, weight: .heavy),
                                                         .foregroundColor: ink])
    let sz = s.size()
    let w = ceil(sz.width) + 34, h = ceil(sz.height) + 16, sh: CGFloat = 4
    return NSImage(size: NSSize(width: w + sh, height: h + sh), flipped: false) { _ in
        let shadow = NSBezierPath(roundedRect: NSRect(x: sh, y: 0, width: w - 2, height: h - 2), xRadius: h / 2, yRadius: h / 2)
        NSColor(white: 0.1, alpha: 0.9).setFill(); shadow.fill()
        let pill = NSBezierPath(roundedRect: NSRect(x: 1.5, y: sh + 1.5, width: w - 3, height: h - 3), xRadius: h / 2, yRadius: h / 2)
        fill.setFill(); pill.fill()
        NSColor(white: 0.1, alpha: 1).setStroke(); pill.lineWidth = 2.5; pill.stroke()
        s.draw(at: NSPoint(x: 17, y: sh + (h - sz.height) / 2))
        return true
    }
}

func dotImage(_ c: NSColor, _ w: CGFloat, _ h: CGFloat, round: Bool = false) -> CGImage? {
    let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { r in
        c.setFill()
        if round { NSBezierPath(ovalIn: r).fill() } else { NSBezierPath(rect: r).fill() }
        return true
    }
    return img.cgImage(forProposedRect: nil, context: nil, hints: nil)
}

func cg(_ img: NSImage) -> CGImage? { img.cgImage(forProposedRect: nil, context: nil, hints: nil) }

func swing(_ key: String, _ from: CGFloat, _ to: CGFloat, _ d: CFTimeInterval) -> CABasicAnimation {
    let a = CABasicAnimation(keyPath: key)
    a.fromValue = from
    a.toValue = to
    a.duration = d
    a.autoreverses = true
    a.repeatCount = .infinity
    a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    return a
}

func keyframes(_ key: String, _ values: [Any], _ times: [NSNumber]? = nil, _ d: CFTimeInterval,
               repeatCount: Float = 0, delay: CFTimeInterval = 0) -> CAKeyframeAnimation {
    let a = CAKeyframeAnimation(keyPath: key)
    a.values = values
    a.keyTimes = times
    a.duration = d
    a.repeatCount = repeatCount
    if delay > 0 {
        a.beginTime = CACurrentMediaTime() + delay
        a.fillMode = .backwards
    }
    return a
}

// MARK: - Avatar (your photo from 8 angles, or an uploaded picture)

struct Face {
    var eyes: [CGPoint]   // normalized, x right, y DOWN from the top of the image
    var mouth: CGPoint
    var top: CGPoint
}

final class Avatar {
    var views: [Int: CGImage] = [:]
    var faces: [Int: Face] = [:]
    var isCustom = false

    var aspect: CGFloat {
        guard let f = views[0] else { return 0.35 }
        return CGFloat(f.width) / CGFloat(max(f.height, 1))
    }
    func image(_ a: Int) -> CGImage? { views[a] ?? views[0] }
    func face(_ a: Int) -> Face {
        faces[a] ?? faces[0] ?? Face(eyes: [CGPoint(x: 0.42, y: 0.12), CGPoint(x: 0.58, y: 0.12)],
                                     mouth: CGPoint(x: 0.5, y: 0.17), top: CGPoint(x: 0.5, y: 0.01))
    }
    var spinFrames: [CGImage] { [0, 45, 90, 135, 180, 225, 270, 315].compactMap { views[$0] } }

    var clips: [String: [CGImage]] = [:]
    var fps: Double = 20
    var contentFrac: CGFloat = 1     // how much of the image width is the character (rest is empty margin)

    /// Loads Resources/<folder>/a000…a315.png + avatar.json (face points per angle, walk clips).
    static func bundled(_ folder: String) -> Avatar? {
        let av = Avatar()
        let exe = Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])
        let bases: [URL?] = [
            Bundle.main.resourceURL?.appendingPathComponent(folder),
            exe.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/" + folder),
            exe.deletingLastPathComponent().appendingPathComponent("Resources/" + folder),
        ]
        for case let base? in bases {
            for a in [0, 45, 90, 135, 180, 225, 270, 315] {
                let u = base.appendingPathComponent(String(format: "a%03d.png", a))
                if let img = NSImage(contentsOf: u), let c = cg(img) { av.views[a] = c }
            }
            guard av.views[0] != nil else { continue }
            if let data = try? Data(contentsOf: base.appendingPathComponent("avatar.json")),
               let js = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let fs = js["faces"] as? [String: [String: Any]] {
                    for (k, f) in fs {
                        guard let ang = Int(k),
                              let m = f["mouth"] as? [Double], m.count == 2,
                              let t = f["top"] as? [Double], t.count == 2 else { continue }
                        let eyes = (f["eyes"] as? [[Double]] ?? []).filter { $0.count == 2 }.map { CGPoint(x: $0[0], y: $0[1]) }
                        av.faces[ang] = Face(eyes: eyes, mouth: CGPoint(x: m[0], y: m[1]), top: CGPoint(x: t[0], y: t[1]))
                    }
                }
                if let cl = js["clips"] as? [String: Int] {
                    for (name, n) in cl {
                        var frames: [CGImage] = []
                        for i in 0..<n {
                            let u = base.appendingPathComponent(String(format: "%@/%03d.png", name, i))
                            if let img = NSImage(contentsOf: u), let c = cg(img) { frames.append(c) }
                        }
                        if !frames.isEmpty { av.clips[name] = frames }
                    }
                }
                if let f = js["fps"] as? Double { av.fps = f }
                if let c = js["contentFrac"] as? Double { av.contentFrac = CGFloat(c) }
            }
            return av
        }
        return nil
    }

    static func custom(_ url: URL) -> Avatar? {
        guard let img = NSImage(contentsOf: url), let c = cg(img) else { return nil }
        let av = Avatar()
        av.isCustom = true
        av.views[0] = c
        av.faces[0] = detectFace(c) ?? Face(eyes: [CGPoint(x: 0.42, y: 0.16), CGPoint(x: 0.58, y: 0.16)],
                                           mouth: CGPoint(x: 0.5, y: 0.24), top: CGPoint(x: 0.5, y: 0.02))
        return av
    }
}

/// Finds eyes / mouth / top of head in a picture so the comic effects land on the face.
func detectFace(_ image: CGImage) -> Face? {
    let req = VNDetectFaceLandmarksRequest()
    let handler = VNImageRequestHandler(cgImage: image, options: [:])
    do { try handler.perform([req]) } catch { return nil }
    guard let f = req.results?.first else { return nil }
    let bb = f.boundingBox   // normalized, origin bottom-left
    func center(_ r: VNFaceLandmarkRegion2D?) -> CGPoint? {
        guard let r = r, r.pointCount > 0 else { return nil }
        var x: CGFloat = 0, y: CGFloat = 0
        for p in r.normalizedPoints { x += p.x; y += p.y }
        x /= CGFloat(r.pointCount); y /= CGFloat(r.pointCount)
        return CGPoint(x: bb.minX + x * bb.width, y: 1 - (bb.minY + y * bb.height))
    }
    let l = center(f.landmarks?.leftPupil) ?? center(f.landmarks?.leftEye)
        ?? CGPoint(x: bb.minX + bb.width * 0.3, y: 1 - (bb.minY + bb.height * 0.62))
    let r = center(f.landmarks?.rightPupil) ?? center(f.landmarks?.rightEye)
        ?? CGPoint(x: bb.minX + bb.width * 0.7, y: 1 - (bb.minY + bb.height * 0.62))
    let m = center(f.landmarks?.outerLips) ?? CGPoint(x: bb.midX, y: 1 - (bb.minY + bb.height * 0.22))
    let top = CGPoint(x: bb.midX, y: max(0.0, 1 - bb.maxY - bb.height * 0.3))
    return Face(eyes: [l, r].sorted { $0.x < $1.x }, mouth: m, top: top)
}

/// Cuts the person out of a photo (macOS 14+). Returns nil if not possible.
func removeBackground(_ image: CGImage) -> CGImage? {
    if #available(macOS 14.0, *) {
        let req = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([req])
            guard let res = req.results?.first else { return nil }
            let buf = try res.generateMaskedImage(ofInstances: res.allInstances, from: handler, croppedToInstancesExtent: true)
            let ci = CIImage(cvPixelBuffer: buf)
            return CIContext().createCGImage(ci, from: ci.extent)
        } catch {
            return nil
        }
    }
    return nil
}

func downscaled(_ image: CGImage, maxSide: CGFloat) -> CGImage {
    let w = CGFloat(image.width), h = CGFloat(image.height)
    let k = min(1, maxSide / max(w, h))
    if k >= 1 { return image }
    let nw = Int(w * k), nh = Int(h * k)
    guard let ctx = CGContext(data: nil, width: nw, height: nh, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: nw, height: nh))
    return ctx.makeImage() ?? image
}

func savePNG(_ image: CGImage, to url: URL) -> Bool {
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else { return false }
    do { try data.write(to: url); return true } catch { return false }
}

// MARK: - Water bottle meter

final class Meter {
    let root = CALayer()
    let shell = CAShapeLayer()
    let fill = CALayer()
    let fillMask = CAShapeLayer()
    let label = CALayer()
    let w: CGFloat = 50, h: CGFloat = 104

    init() {
        root.bounds = CGRect(x: 0, y: 0, width: w, height: h + 26)
        root.anchorPoint = CGPoint(x: 0.5, y: 0)
        let bodyPath = CGPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: h), cornerWidth: 14, cornerHeight: 14, transform: nil)
        let full = CGMutablePath()
        full.addPath(bodyPath)
        full.addRect(CGRect(x: w / 2 - 10, y: h, width: 20, height: 12))
        full.addRoundedRect(in: CGRect(x: w / 2 - 13, y: h + 11, width: 26, height: 10), cornerWidth: 3, cornerHeight: 3)
        let back = CAShapeLayer()
        back.path = full
        back.fillColor = NSColor(white: 1, alpha: 0.22).cgColor
        root.addSublayer(back)
        fill.backgroundColor = NSColor(calibratedRed: 0.2, green: 0.6, blue: 1, alpha: 0.95).cgColor
        fill.anchorPoint = CGPoint(x: 0.5, y: 0)
        fill.bounds = CGRect(x: 0, y: 0, width: w, height: 0)
        fill.position = CGPoint(x: w / 2, y: 0)
        let fillHolder = CALayer()
        fillHolder.frame = CGRect(x: 0, y: 0, width: w, height: h)
        fillMask.path = bodyPath
        fillHolder.mask = fillMask
        fillHolder.addSublayer(fill)
        root.addSublayer(fillHolder)
        shell.path = full
        shell.fillColor = NSColor.clear.cgColor
        shell.strokeColor = NSColor.white.cgColor
        shell.lineWidth = 3
        shell.shadowColor = NSColor.black.cgColor
        shell.shadowOpacity = 0.4
        shell.shadowRadius = 2
        shell.shadowOffset = .zero
        root.addSublayer(shell)
        label.anchorPoint = CGPoint(x: 0.5, y: 1)
        label.position = CGPoint(x: w / 2, y: -4)
        root.addSublayer(label)
        root.opacity = 0
    }

    func set(ml: Int, goal: Int, animated: Bool) {
        let frac = CGFloat(min(1.0, Double(ml) / Double(max(goal, 1))))
        let newH = h * frac
        CATransaction.begin()
        CATransaction.setAnimationDuration(animated ? 0.9 : 0)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
        fill.bounds = CGRect(x: 0, y: 0, width: w, height: newH)
        CATransaction.commit()
        let img = textImage(fmtL(ml) + " / " + fmtL(goal), size: 13)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        label.contents = img
        label.bounds = CGRect(origin: .zero, size: img.size)
        CATransaction.commit()
    }

    func glow(_ on: Bool) {
        if on {
            shell.strokeColor = NSColor(calibratedRed: 1, green: 0.85, blue: 0.3, alpha: 1).cgColor
            shell.shadowColor = NSColor(calibratedRed: 1, green: 0.85, blue: 0.3, alpha: 1).cgColor
            shell.add(swing("shadowRadius", 2, 16, 0.4), forKey: "glow")
            shell.shadowOpacity = 1
        } else {
            shell.removeAnimation(forKey: "glow")
            shell.strokeColor = NSColor.white.cgColor
            shell.shadowColor = NSColor.black.cgColor
            shell.shadowOpacity = 0.4
        }
    }
}

func fmtL(_ ml: Int) -> String {
    if ml < 1000 { return "\(ml) ml" }
    var s = String(format: "%.2f", Double(ml) / 1000)
    while s.hasSuffix("0") { s.removeLast() }
    if s.hasSuffix(".") { s.removeLast() }
    return s + " L"
}

func play(_ name: String) { NSSound(named: NSSound.Name(name))?.play() }

// MARK: - Click handling view

final class HostView: NSView {
    var onDown: ((NSPoint) -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { onDown?(convert(event.locationInWindow, from: nil)) }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}

enum Hit { case yes, no }

// MARK: - Stage: a transparent strip along the bottom of the screen

final class Stage: NSObject {
    static let stripH: CGFloat = 500
    let actorW: CGFloat = 260
    let parkX: CGFloat = 160
    let window: NSWindow
    let host = HostView()
    let actor = CALayer()      // everything that travels with him
    let shadow = CALayer()     // soft floor shadow
    let body = CALayer()       // the photo
    let faceFX = CALayer()     // effects glued to his face/body (they follow tilts)
    let fx = CALayer()         // effects around him (props, clouds, vehicles)
    let world = CALayer()      // screen-wide effects (wave, fireworks)
    let bubble = CALayer()
    let glass = CALayer()
    let yesChip = CALayer()
    let noChip = CALayer()
    let meter = Meter()
    let confetti = CAEmitterLayer()
    var avatar = Avatar.bundled("chibi") ?? Avatar.bundled("photo") ?? Avatar()
    var bodyH: CGFloat = 300
    var angle = 0
    var asking = false
    var token = 0
    var screenW: CGFloat = 1440
    var onHit: ((Hit) -> Void)?
    var hoverTimer: Timer?
    var kidMode = false
    var script = funnyScript

    override init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: Stage.stripH),
                          styleMask: .borderless, backing: .buffered, defer: false)
        super.init()
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .statusBar
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.sharingType = .none   // ask screen-share / recording apps to leave her out (not all of them obey)

        host.frame = NSRect(x: 0, y: 0, width: 800, height: Stage.stripH)
        host.wantsLayer = true
        host.layerUsesCoreImageFilters = true
        window.contentView = host

        actor.bounds = CGRect(x: 0, y: 0, width: actorW, height: Stage.stripH)
        actor.anchorPoint = CGPoint(x: 0.5, y: 0)

        shadow.backgroundColor = NSColor(white: 0, alpha: 0.28).cgColor
        shadow.bounds = CGRect(x: 0, y: 0, width: 90, height: 14)
        shadow.cornerRadius = 7
        shadow.position = CGPoint(x: actorW / 2, y: 6)

        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        body.position = CGPoint(x: actorW / 2, y: 2)
        body.contentsGravity = .resize
        body.addSublayer(faceFX)

        let glassImg = emojiImage("🥛", 46)
        glass.contents = glassImg
        glass.bounds = CGRect(origin: .zero, size: glassImg.size)
        glass.anchorPoint = CGPoint(x: 0.5, y: 0.2)
        glass.opacity = 0

        bubble.anchorPoint = CGPoint(x: 0.05, y: 0)
        fx.frame = actor.bounds

        actor.addSublayer(shadow)
        actor.addSublayer(body)
        actor.addSublayer(fx)
        actor.addSublayer(glass)
        actor.addSublayer(bubble)
        actor.addSublayer(confetti)

        for (chip, img) in [
            (yesChip, chipImage("🥛 Kudichitten!", fill: NSColor(calibratedRed: 0.25, green: 0.62, blue: 1, alpha: 1), ink: .white, size: 18)),
            (noChip, chipImage("😅 Apram", fill: NSColor(calibratedRed: 1, green: 0.86, blue: 0.35, alpha: 1), ink: .black, size: 15)),
        ] {
            chip.contents = img
            chip.bounds = CGRect(origin: .zero, size: img.size)
            chip.anchorPoint = CGPoint(x: 0, y: 0.5)
            chip.opacity = 0
            actor.addSublayer(chip)
        }
        meter.root.position = CGPoint(x: actorW / 2 + 312, y: 40)
        actor.addSublayer(meter.root)

        host.layer?.addSublayer(world)
        host.layer?.addSublayer(actor)

        let colors: [NSColor] = [
            NSColor(calibratedRed: 0.95, green: 0.75, blue: 0.2, alpha: 1), .white,
            NSColor(calibratedRed: 0.3, green: 0.7, blue: 1, alpha: 1),
            NSColor(calibratedRed: 0.3, green: 0.8, blue: 0.4, alpha: 1),
            NSColor(calibratedRed: 0.95, green: 0.35, blue: 0.45, alpha: 1),
        ]
        confetti.emitterCells = colors.map { c -> CAEmitterCell in
            let cell = CAEmitterCell()
            cell.contents = dotImage(c, 8, 13)
            cell.birthRate = 14
            cell.lifetime = 3
            cell.velocity = 260
            cell.velocityRange = 90
            cell.emissionLongitude = .pi / 2
            cell.emissionRange = 0.9
            cell.yAcceleration = -330
            cell.spin = 3
            cell.spinRange = 6
            cell.alphaSpeed = -0.3
            return cell
        }
        confetti.emitterShape = .point
        confetti.birthRate = 0

        host.onDown = { [weak self] p in self?.clicked(at: p) }
        hoverTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            self?.updateMouseThrough()
        }
        applyAvatar()
    }

    // MARK: Avatar + geometry

    func setAvatar(_ av: Avatar) {
        avatar = av
        applyAvatar()
    }

    private func applyAvatar() {
        var h: CGFloat = 300
        if h * avatar.aspect > 250 { h = 250 / avatar.aspect }
        bodyH = h
        CATransaction.begin(); CATransaction.setDisableActions(true)
        body.bounds = CGRect(x: 0, y: 0, width: h * avatar.aspect, height: h)
        faceFX.frame = body.bounds
        shadow.bounds = CGRect(x: 0, y: 0, width: max(60, min(130, h * avatar.aspect * avatar.contentFrac * 0.9)), height: 14)
        CATransaction.commit()
        setAngle(0, fade: 0)
        layoutAroundBody()
    }

    private func layoutAroundBody() {
        let bw = body.bounds.width * avatar.contentFrac
        glass.position = CGPoint(x: actorW / 2 + bw / 2 + 18, y: bodyH * 0.42)
        yesChip.position = CGPoint(x: actorW / 2 + max(80, bw / 2 + 44), y: bodyH * 0.6)
        noChip.position = CGPoint(x: yesChip.position.x, y: bodyH * 0.6 - 50)
        confetti.emitterPosition = CGPoint(x: actorW / 2, y: bodyH * 0.95)
    }

    func setAngle(_ a: Int, fade: CFTimeInterval = 0.1) {
        angle = a
        guard let img = avatar.image(a) else { return }
        if fade > 0 {
            let t = CATransition()
            t.type = .fade
            t.duration = fade
            body.add(t, forKey: "turn")
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        body.contents = img
        CATransaction.commit()
    }

    /// A face point (normalized, y down) → body layer coordinates.
    private func bodyPoint(_ p: CGPoint) -> CGPoint {
        CGPoint(x: p.x * body.bounds.width, y: (1 - p.y) * body.bounds.height)
    }
    private var face: Face { avatar.face(angle) }
    private var headSize: CGFloat { min(95, max(26, (face.mouth.y - face.top.y) * bodyH * 1.1)) }
    /// Same point in actor coordinates (for props outside the body).
    private func actorPoint(_ p: CGPoint) -> CGPoint { body.convert(bodyPoint(p), to: actor) }
    private var headTopY: CGFloat { actorPoint(face.top).y }

    // MARK: Mouse

    private func clickRect() -> NSRect {
        let a = actor.presentation() ?? actor
        let x = a.position.x - actorW / 2
        return NSRect(x: window.frame.minX + x, y: window.frame.minY, width: actorW + 260, height: bodyH + 20)
    }

    private func updateMouseThrough() {
        guard window.isVisible else { return }
        let over = asking && clickRect().contains(NSEvent.mouseLocation)
        if window.ignoresMouseEvents == over { window.ignoresMouseEvents = !over }
    }

    private func clicked(at p: NSPoint) {
        guard asking else { return }
        let a = actor.presentation() ?? actor
        let q = CGPoint(x: p.x - (a.position.x - actorW / 2), y: p.y)
        func hit(_ l: CALayer) -> Bool { l.opacity > 0 && l.frame.insetBy(dx: -8, dy: -8).contains(q) }
        if hit(yesChip) || hit(glass) {
            onHit?(.yes)
        } else if hit(noChip) {
            onHit?(.no)
        } else if body.frame.insetBy(dx: -10, dy: 0).contains(q) {
            hop(22)
            squish()
            say(script.tickle.randomElement()!)
        }
    }

    // MARK: Small building blocks

    private func fit() {
        guard let s = NSScreen.main else { return }
        window.setFrame(NSRect(x: s.frame.minX, y: s.visibleFrame.minY, width: s.frame.width, height: Stage.stripH), display: false)
        host.frame = NSRect(x: 0, y: 0, width: s.frame.width, height: Stage.stripH)
        world.frame = host.bounds
        screenW = s.frame.width
        let k = s.backingScaleFactor
        for l in [actor, body, glass, bubble, confetti, yesChip, noChip, meter.label] { l.contentsScale = k }
    }

    @discardableResult
    private func prop(_ e: String, _ size: CGFloat, at p: CGPoint, in parent: CALayer? = nil, pop: Bool = true) -> CALayer {
        let img = emojiImage(e, size)
        let l = CALayer()
        l.contents = img
        l.contentsScale = window.backingScaleFactor
        l.bounds = CGRect(origin: .zero, size: img.size)
        l.position = p
        (parent ?? fx).addSublayer(l)
        if pop {
            let a = CASpringAnimation(keyPath: "transform.scale")
            a.fromValue = 0.05
            a.toValue = 1
            a.damping = 9
            a.duration = a.settlingDuration
            l.add(a, forKey: "pop")
        }
        return l
    }

    private func burst(_ text: String, at p: CGPoint, font: CGFloat = 20, fill: NSColor = NSColor(calibratedRed: 1, green: 0.9, blue: 0.2, alpha: 1), in parent: CALayer? = nil) -> CALayer {
        let img = burstImage(text, font: font, fill: fill)
        let l = CALayer()
        l.contents = img
        l.contentsScale = window.backingScaleFactor
        l.bounds = CGRect(origin: .zero, size: img.size)
        l.position = p
        (parent ?? fx).addSublayer(l)
        let a = CASpringAnimation(keyPath: "transform.scale")
        a.fromValue = 0.1
        a.toValue = 1
        a.damping = 7
        a.duration = a.settlingDuration
        l.add(a, forKey: "pop")
        l.add(swing("transform.rotation.z", -0.06, 0.06, 0.12), forKey: "shake")
        return l
    }

    private func vanish(_ l: CALayer, after d: CFTimeInterval, _ t: Int) {
        after(d, t) {
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.3)
            CATransaction.setCompletionBlock { l.removeFromSuperlayer() }
            l.opacity = 0
            CATransaction.commit()
        }
    }

    private func say(_ text: String) {
        let img = bubbleImage(text)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        bubble.bounds = CGRect(origin: .zero, size: img.size)
        bubble.contents = img
        let top = actorPoint(face.top)
        bubble.position = CGPoint(x: max(actorW / 2 + 10, top.x + 18), y: max(top.y + 14, 60))
        CATransaction.commit()
        let pop = CASpringAnimation(keyPath: "transform.scale")
        pop.fromValue = 0.3
        pop.toValue = 1
        pop.damping = 12
        pop.duration = pop.settlingDuration
        bubble.add(pop, forKey: "pop")
    }

    private func hop(_ h: CGFloat, _ d: CFTimeInterval = 0.32) {
        actor.add(keyframes("transform.translation.y", [0, h, 0], [0, 0.45, 1], d), forKey: "hop")
    }

    private func squish() {
        body.add(keyframes("transform.scale.y", [1, 0.85, 1.1, 1], [0, 0.3, 0.65, 1], 0.35), forKey: "squish")
    }

    private func walking(sad: Bool = false) {
        if angle == 90, let frames = avatar.clips[sad ? "sadwalk" : "walk"] ?? avatar.clips["walk"] {
            // rendered 3D walk cycle: the legs really move
            let a = CAKeyframeAnimation(keyPath: "contents")
            a.values = frames
            a.calculationMode = .discrete
            a.duration = Double(frames.count) / (sad ? avatar.fps : avatar.fps * 1.5)
            a.repeatCount = .infinity
            body.add(a, forKey: "legs")
            if sad { body.add(swing("transform.scale.y", 0.97, 0.95, 0.5), forKey: "slump") }
            return
        }
        let step: CFTimeInterval = sad ? 0.42 : 0.17
        actor.add(swing("transform.translation.y", 0, sad ? 3 : 8, step), forKey: "bob")
        let lean: CGFloat = sad ? -0.07 : -0.02
        body.add(swing("transform.rotation.z", lean - (sad ? 0.03 : 0.05), lean + (sad ? 0.03 : 0.05), step), forKey: "waddle")
        if sad { body.add(swing("transform.scale.y", 0.96, 0.93, step), forKey: "slump") }
    }

    private func idle() {
        actor.removeAnimation(forKey: "bob")
        body.removeAnimation(forKey: "waddle")
        body.add(swing("transform.scale.y", 1, 1.012, 1.6), forKey: "breathe")
        body.add(swing("transform.rotation.z", -0.012, 0.012, 2.2), forKey: "sway")
    }

    private func still() {
        for k in ["bob", "hop"] { actor.removeAnimation(forKey: k) }
        for k in ["waddle", "breathe", "sway", "slump", "legs"] { body.removeAnimation(forKey: k) }
    }

    private func turn(_ seq: [Int], _ t: Int, then done: (() -> Void)? = nil) {
        guard let first = seq.first else { done?(); return }
        setAngle(first, fade: 0.1)
        after(0.1, t) { [weak self] in self?.turn(Array(seq.dropFirst()), t, then: done) }
    }

    /// Full turntable spin through the 8 photos (or a flip for an uploaded picture).
    private func spin(turns: Int, period: CFTimeInterval) {
        let frames = avatar.spinFrames
        if frames.count >= 8 {
            let a = CAKeyframeAnimation(keyPath: "contents")
            a.values = frames + [frames[0]]
            a.calculationMode = .discrete
            a.duration = period
            a.repeatCount = Float(turns)
            body.add(a, forKey: "spin")
        } else {
            body.add(keyframes("transform.scale.x", [1, 0.05, -1, 0.05, 1], [0, 0.25, 0.5, 0.75, 1], period,
                               repeatCount: Float(turns)), forKey: "spin")
        }
    }

    private func showChoices(_ on: Bool) {
        asking = on
        for (i, l) in [glass, yesChip, noChip].enumerated() {
            if on {
                l.opacity = 1
                let pop = CASpringAnimation(keyPath: "transform.scale")
                pop.fromValue = 0.1
                pop.toValue = 1
                pop.damping = 10
                pop.beginTime = CACurrentMediaTime() + Double(i) * 0.08
                pop.fillMode = .backwards
                pop.duration = pop.settlingDuration
                l.add(pop, forKey: "pop")
            } else {
                CATransaction.begin(); CATransaction.setDisableActions(true)
                l.opacity = 0
                CATransaction.commit()
                l.removeAllAnimations()
            }
        }
        if on {
            glass.add(swing("transform.rotation.z", -0.15, 0.15, 0.5), forKey: "offer")
            let pulse = swing("transform.scale", 1, 1.08, 0.55)
            pulse.beginTime = CACurrentMediaTime() + 0.7
            yesChip.add(pulse, forKey: "pulse")
        }
    }

    private func showMeter(ml: Int, goal: Int) {
        meter.set(ml: ml, goal: goal, animated: false)
        CATransaction.begin(); CATransaction.setAnimationDuration(0.3)
        meter.root.opacity = 1
        CATransaction.commit()
    }

    private func tint(_ filter: CIFilter?) {
        if let f = filter { body.filters = [f] } else { body.filters = nil }
    }

    private func reset() {
        showChoices(false)
        still()
        for l in [actor, body, glass, bubble, meter.root] { l.removeAllAnimations() }
        confetti.birthRate = 0
        CATransaction.begin(); CATransaction.setDisableActions(true)
        bubble.contents = nil
        body.filters = nil
        body.opacity = 1
        body.transform = CATransform3DIdentity
        actor.transform = CATransform3DIdentity
        fx.sublayers?.forEach { $0.removeFromSuperlayer() }
        faceFX.sublayers?.forEach { $0.removeFromSuperlayer() }
        world.sublayers?.forEach { $0.removeFromSuperlayer() }
        meter.root.opacity = 0
        meter.glow(false)
        layoutAroundBody()
        CATransaction.commit()
    }

    /// Stops what he's doing. If he's offscreen he starts at the left edge (walkIn) or pops in where he asks.
    private func begin(walkIn: Bool) -> Int {
        token += 1
        let wasVisible = window.isVisible
        let x = actor.presentation()?.position.x ?? actor.position.x
        reset()
        fit()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        actor.position = CGPoint(x: wasVisible ? x : (walkIn ? -actorW / 2 : parkX), y: 0)
        CATransaction.commit()
        window.orderFrontRegardless()
        return token
    }

    private func move(to x: CGFloat, speed: CGFloat, easeOut: Bool = false) -> CFTimeInterval {
        let from = actor.presentation()?.position.x ?? actor.position.x
        let d = max(0.4, Double(abs(x - from) / speed))
        let a = CABasicAnimation(keyPath: "position.x")
        a.fromValue = from
        a.toValue = x
        a.duration = d
        a.timingFunction = CAMediaTimingFunction(name: easeOut ? .easeOut : .linear)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        actor.position = CGPoint(x: x, y: 0)
        CATransaction.commit()
        actor.add(a, forKey: "move")
        return d
    }

    private func after(_ d: CFTimeInterval, _ t: Int, _ block: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + d) { [weak self] in
            guard let self = self, self.token == t else { return }
            block()
        }
    }

    private func leave(_ t: Int, after d: CFTimeInterval) {
        after(d + 0.15, t) { [weak self] in
            guard let self = self else { return }
            self.reset()
            self.window.ignoresMouseEvents = true
            self.window.orderOut(nil)
        }
    }

    private func walkOffRight(_ t: Int, sad: Bool = false, speed: CGFloat = 360) {
        turn(angle == 0 ? [45, 90] : [90], t) { [weak self] in
            guard let self = self else { return }
            self.still()
            self.walking(sad: sad)
            self.leave(t, after: self.move(to: self.screenW + self.actorW, speed: speed))
        }
    }

    // MARK: - Scene: the reminder

    func ask(_ question: String, ml: Int, goal: Int) {
        let t = begin(walkIn: true)
        setAngle(avatar.isCustom ? 0 : 90, fade: 0)
        walking()
        let d = move(to: parkX, speed: 300, easeOut: true)
        after(d, t) { [weak self] in
            guard let self = self else { return }
            self.still()
            self.turn(self.avatar.isCustom ? [0] : [45, 0], t) {
                self.idle()
                self.say(question)
                self.showChoices(true)
                self.showMeter(ml: ml, goal: goal)
            }
        }
    }

    func nudge() {
        guard asking else { return }
        hop(26)
        say(script.nudge.randomElement()!)
        yesChip.add(keyframes("transform.rotation.z", [0, 0.12, -0.12, 0.12, 0], nil, 0.4), forKey: "wiggle")
    }

    /// Nobody answered: say a soft line and walk off, no sulk.
    func giveUp(_ line: String) {
        let t = begin(walkIn: false)
        setAngle(0, fade: 0.1)
        idle()
        say(line)
        after(1.6, t) { [weak self] in self?.walkOffRight(t) }
    }

    // MARK: - Scene: drank a glass

    /// gulp → comic gag → happy hops → jog off right.
    func drink(gag: Int, before: Int, ml: Int, goal: Int, line: String) {
        let t = begin(walkIn: false)
        setAngle(0, fade: 0.1)
        idle()
        showMeter(ml: before, goal: goal)
        gulp(t)
        after(0.8, t) { [weak self] in self?.meter.set(ml: ml, goal: goal, animated: true) }
        let gagTime: CFTimeInterval = 0.85
        after(gagTime, t) { [weak self] in self?.runGag(gag, t) }
        after(gagTime + 2.4, t) { [weak self] in
            guard let self = self else { return }
            self.say(line)
            self.hop(30, 0.3)
        }
        after(gagTime + 3.4, t) { [weak self] in
            guard let self = self else { return }
            CATransaction.begin(); CATransaction.setAnimationDuration(0.25)
            self.meter.root.opacity = 0
            CATransaction.commit()
            self.walkOffRight(t)
        }
    }

    private func gulp(_ t: Int) {
        say("Gulp gulp gulp... 💧")
        CATransaction.begin(); CATransaction.setDisableActions(true)
        glass.opacity = 1
        CATransaction.commit()
        let mouth = actorPoint(face.mouth)
        let toMouth = CABasicAnimation(keyPath: "position")
        toMouth.fromValue = NSValue(point: glass.position)
        toMouth.toValue = NSValue(point: NSPoint(x: mouth.x + 16, y: mouth.y - 10))
        toMouth.duration = 0.3
        toMouth.fillMode = .forwards
        toMouth.isRemovedOnCompletion = false
        let tip = CABasicAnimation(keyPath: "transform.rotation.z")
        tip.fromValue = 0
        tip.toValue = 1.35
        tip.beginTime = CACurrentMediaTime() + 0.3
        tip.duration = 0.45
        tip.fillMode = .both
        tip.isRemovedOnCompletion = false
        glass.add(toMouth, forKey: "toMouth")
        glass.add(tip, forKey: "tip")
        after(0.8, t) { [weak self] in
            guard let self = self else { return }
            CATransaction.begin(); CATransaction.setAnimationDuration(0.2)
            self.glass.opacity = 0
            CATransaction.commit()
        }
    }

    static let gagCount = 8

    private func runGag(_ g: Int, _ t: Int) {
        if kidMode { runKidGag(g, t); return }
        let top = actorPoint(face.top)
        let mouth = actorPoint(face.mouth)
        let hs = headSize
        switch g % Stage.gagCount {
        case 0: // water-balloon belly → BURP
            play("Pop")
            body.add(keyframes("transform.scale.x", [1, 1.4, 1.42, 0.92, 1.04, 1], [0, 0.3, 0.55, 0.65, 0.8, 1], 1.5), forKey: "bloat")
            body.add(keyframes("transform.scale.y", [1, 0.93, 0.93, 1.06, 0.99, 1], [0, 0.3, 0.55, 0.65, 0.8, 1], 1.5), forKey: "bloat2")
            after(0.85, t) { [weak self] in
                guard let self = self else { return }
                play("Frog")
                let b = self.burst("BUUURRP!", at: CGPoint(x: mouth.x + 70, y: mouth.y + 10))
                let gas = self.prop("💨", 34, at: CGPoint(x: mouth.x + 30, y: mouth.y))
                gas.add(keyframes("position.x", [mouth.x + 30, mouth.x + 150], nil, 1.2), forKey: "drift")
                self.vanish(b, after: 1.3, t)
                self.vanish(gas, after: 1.0, t)
                self.say("Excuse me 😳")
            }
        case 1: // a plant sprouts on his head, then a sunflower with a bee
            let p = CGPoint(x: top.x, y: top.y + hs * 0.25)
            let sprout = prop("🌱", hs * 0.8, at: p)
            say("Ennamo valarudhu... 🌱")
            after(1.0, t) { [weak self] in
                guard let self = self else { return }
                sprout.removeFromSuperlayer()
                let flower = self.prop("🌻", hs * 1.3, at: CGPoint(x: p.x, y: p.y + hs * 0.25))
                flower.add(swing("transform.rotation.z", -0.15, 0.15, 0.4), forKey: "sway")
                let bee = self.prop("🐝", hs * 0.5, at: p)
                let path = CGMutablePath()
                path.addEllipse(in: CGRect(x: p.x - hs, y: p.y - hs * 0.1, width: hs * 2, height: hs * 0.9))
                let orbit = CAKeyframeAnimation(keyPath: "position")
                orbit.path = path
                orbit.duration = 0.9
                orbit.repeatCount = .infinity
                bee.add(orbit, forKey: "orbit")
                self.say("Photosynthesis ON 🌻")
            }
        case 2: // whale spout
            say("Whale mode activated 🐳")
            let spout = CAEmitterLayer()
            spout.emitterPosition = CGPoint(x: top.x, y: top.y + 4)
            let drop = CAEmitterCell()
            drop.contents = dotImage(NSColor(calibratedRed: 0.4, green: 0.75, blue: 1, alpha: 1), 9, 12, round: true)
            drop.birthRate = 90
            drop.lifetime = 1.4
            drop.velocity = 330
            drop.velocityRange = 60
            drop.emissionLongitude = .pi / 2
            drop.emissionRange = 0.35
            drop.yAcceleration = -520
            drop.alphaSpeed = -0.5
            drop.scaleRange = 0.4
            spout.emitterCells = [drop]
            fx.addSublayer(spout)
            prop("🐳", hs * 0.9, at: CGPoint(x: top.x - hs * 1.4, y: top.y + hs * 0.5))
            after(1.6, t) { spout.birthRate = 0 }
        case 3: // a fish jumps out of his mouth
            play("Bottle")
            body.add(keyframes("transform.scale", [1, 1.08, 1], nil, 0.3), forKey: "gasp")
            let fish = prop("🐟", hs * 0.9, at: mouth, pop: false)
            let path = CGMutablePath()
            path.move(to: mouth)
            path.addQuadCurve(to: CGPoint(x: mouth.x + 150, y: 18), control: CGPoint(x: mouth.x + 90, y: mouth.y + 140))
            let jump = CAKeyframeAnimation(keyPath: "position")
            jump.path = path
            jump.duration = 0.8
            jump.rotationMode = .rotateAuto
            jump.fillMode = .forwards
            jump.isRemovedOnCompletion = false
            fish.add(jump, forKey: "jump")
            after(0.8, t) { fish.add(swing("transform.rotation.z", -0.5, 0.5, 0.12), forKey: "flop") }
            say("Thanni-la meen irundhuchu?! 🐟")
        case 4: // muscles
            say("Hydration gains 💪 Mass!")
            let y = bodyH * 0.72
            for (s, flip) in [(-1.0, true), (1.0, false)] {
                let m = prop("💪", min(hs * 1.1, 60), at: CGPoint(x: actorW / 2 + CGFloat(s) * (body.bounds.width * avatar.contentFrac / 2 + 30), y: y))
                if flip { m.transform = CATransform3DMakeScale(-1, 1, 1) }
                m.add(swing("transform.scale.y", 1, 1.25, 0.18), forKey: "pump")
            }
            body.add(swing("transform.scale.x", 1, 1.08, 0.18), forKey: "flex")
            after(1.8, t) { [weak self] in self?.body.removeAnimation(forKey: "flex") }
        case 5: // glow-up sparkle
            say("Skin glowing ✨ filter thevaiyilla")
            let sp = CAEmitterLayer()
            sp.emitterShape = .rectangle
            sp.emitterPosition = CGPoint(x: actorW / 2, y: bodyH / 2)
            sp.emitterSize = CGSize(width: body.bounds.width * avatar.contentFrac + 40, height: bodyH)
            let c = CAEmitterCell()
            c.contents = cg(emojiImage("✨", 16))
            c.birthRate = 16
            c.lifetime = 1.0
            c.scale = 1
            c.scaleRange = 0.5
            c.alphaSpeed = -0.9
            c.spin = 2
            sp.emitterCells = [c]
            fx.addSublayer(sp)
            body.shadowColor = NSColor(calibratedRed: 1, green: 0.95, blue: 0.6, alpha: 1).cgColor
            body.shadowOffset = .zero
            body.shadowRadius = 14
            body.add(keyframes("shadowOpacity", [0, 1, 1, 0], [0, 0.2, 0.8, 1], 2.0), forKey: "glow")
            after(1.8, t) { sp.birthRate = 0 }
        case 6: // rocket boots
            say("Full charge! 🔋100% 🚀")
            let fire = CAEmitterLayer()
            fire.emitterPosition = CGPoint(x: actorW / 2, y: 4)
            fire.emitterShape = .line
            fire.emitterSize = CGSize(width: 40, height: 1)
            let f = CAEmitterCell()
            f.contents = cg(emojiImage("🔥", 22))
            f.birthRate = 40
            f.lifetime = 0.5
            f.velocity = 200
            f.emissionLongitude = -.pi / 2
            f.emissionRange = 0.3
            f.alphaSpeed = -1.8
            f.scaleSpeed = -1
            fire.emitterCells = [f]
            actor.addSublayer(fire)
            actor.add(keyframes("transform.translation.y", [0, 150, 140, 150, 0], [0, 0.35, 0.55, 0.75, 1], 1.8), forKey: "rocket")
            body.add(swing("transform.rotation.z", -0.05, 0.05, 0.08), forKey: "rumble")
            after(1.8, t) { [weak self] in
                fire.removeFromSuperlayer()
                self?.body.removeAnimation(forKey: "rumble")
                if let self = self {
                    let dust = self.prop("💨", 30, at: CGPoint(x: self.actorW / 2 - 50, y: 14))
                    self.vanish(dust, after: 0.6, t)
                }
            }
        default: // spin dance
            say("Water dance! 💃🕺")
            spin(turns: 3, period: 0.5)
            actor.add(keyframes("transform.translation.y", [0, 30, 0, 30, 0, 30, 0], nil, 1.5), forKey: "hops")
        }
    }

    // MARK: - Scene: GOAL reached

    func goalParty(before: Int, ml: Int, goal: Int) {
        let t = begin(walkIn: false)
        setAngle(0, fade: 0.1)
        idle()
        showMeter(ml: before, goal: goal)
        gulp(t)
        after(0.8, t) { [weak self] in
            guard let self = self else { return }
            play("Hero")
            self.meter.set(ml: ml, goal: goal, animated: true)
            self.meter.glow(true)
            // overflow drops spilling from the bottle
            let spill = CAEmitterLayer()
            spill.emitterPosition = CGPoint(x: self.meter.root.position.x, y: self.meter.root.position.y + 124)
            let d = CAEmitterCell()
            d.contents = dotImage(NSColor(calibratedRed: 0.4, green: 0.78, blue: 1, alpha: 1), 8, 11, round: true)
            d.birthRate = 30
            d.lifetime = 1.2
            d.velocity = 110
            d.emissionLongitude = .pi / 2
            d.emissionRange = 1.2
            d.yAcceleration = -400
            spill.emitterCells = [d]
            self.fx.addSublayer(spill)
            self.after(2.5, t) { spill.birthRate = 0 }
        }
        after(1.4, t) { [weak self] in
            guard let self = self else { return }
            // victory spin with big jumps
            self.still()
            self.spin(turns: 4, period: 0.55)
            self.actor.add(keyframes("transform.translation.y", [0, 70, 0, 70, 0, 70, 0, 70, 0], nil, 2.2), forKey: "jumps")
            self.say(self.script.goalSay.replacingOccurrences(of: "{ml}", with: fmtL(ml)))
            self.confetti.birthRate = 1
            self.fireworks(t)
            self.waterWave(t)
            // trophy rises, flips in 3D
            let trophy = self.prop("🏆", 70, at: CGPoint(x: self.actorW / 2 - self.body.bounds.width * self.avatar.contentFrac / 2 - 60, y: 50))
            trophy.add(keyframes("transform.translation.y", [-80, 0], nil, 0.5), forKey: "rise")
            var tr = CATransform3DIdentity
            tr.m34 = -1 / 300
            trophy.transform = tr
            trophy.add(swing("transform.rotation.y", -0.6, 0.6, 0.5), forKey: "flip")
            let banner = self.burst(self.script.banner, at: CGPoint(x: self.screenW / 2, y: Stage.stripH - 90), font: 30,
                                    fill: NSColor(calibratedRed: 0.35, green: 0.8, blue: 1, alpha: 1), in: self.world)
            self.vanish(banner, after: 3.5, t)
        }
        after(3.6, t) { [weak self] in
            guard let self = self else { return }
            self.confetti.birthRate = 0
            self.setAngle(0, fade: 0)
            self.idle()
            // crown drops onto his head and stays
            let crownP = self.bodyPoint(self.face.top)
            let crown = self.prop("👑", self.headSize * 1.0, at: CGPoint(x: crownP.x, y: crownP.y + self.headSize * 0.2), in: self.faceFX, pop: false)
            crown.add(keyframes("transform.translation.y", [160, 0, 12, 0], [0, 0.6, 0.8, 1], 0.6), forKey: "drop")
            play("Glass")
            self.say(self.script.king.replacingOccurrences(of: "{ml}", with: fmtL(ml)))
        }
        after(5.4, t) { [weak self] in
            guard let self = self else { return }
            CATransaction.begin(); CATransaction.setAnimationDuration(0.25)
            self.meter.root.opacity = 0
            CATransaction.commit()
            self.walkOffRight(t, speed: 380)
        }
    }

    private func fireworks(_ t: Int) {
        let colors: [NSColor] = [.systemPink, .systemYellow, .systemTeal, .systemOrange, .systemGreen]
        for (i, xf) in [0.2, 0.5, 0.8].enumerated() {
            let e = CAEmitterLayer()
            e.emitterPosition = CGPoint(x: screenW * CGFloat(xf), y: 0)
            e.emitterShape = .point
            e.renderMode = .additive
            let rocket = CAEmitterCell()
            rocket.birthRate = 1.6
            rocket.lifetime = 1.0
            rocket.velocity = 380
            rocket.velocityRange = 70
            rocket.emissionLongitude = .pi / 2
            rocket.emissionRange = 0.25
            rocket.yAcceleration = -150
            rocket.contents = dotImage(.white, 5, 5, round: true)
            rocket.color = colors[i % colors.count].cgColor
            let burst = CAEmitterCell()
            burst.birthRate = 1
            burst.beginTime = 0.9
            burst.duration = 0.1
            burst.lifetime = 0.2
            burst.velocity = 0
            let spark = CAEmitterCell()
            spark.contents = dotImage(.white, 5, 5, round: true)
            spark.birthRate = 500
            spark.lifetime = 1.4
            spark.velocity = 140
            spark.velocityRange = 30
            spark.emissionRange = 2 * .pi
            spark.yAcceleration = -90
            spark.alphaSpeed = -0.7
            spark.scaleSpeed = -0.3
            spark.color = colors[(i + 2) % colors.count].cgColor
            spark.greenRange = 0.4
            burst.emitterCells = [spark]
            rocket.emitterCells = [burst]
            e.emitterCells = [rocket]
            world.addSublayer(e)
            after(2.6, t) { e.birthRate = 0 }
        }
    }

    private func waterWave(_ t: Int) {
        func path(_ phase: CGFloat, _ height: CGFloat, _ amp: CGFloat) -> CGPath {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: 0))
            var x: CGFloat = 0
            while x <= screenW + 12 {
                p.addLine(to: CGPoint(x: x, y: height + amp * sin(x / 70 + phase)))
                x += 12
            }
            p.addLine(to: CGPoint(x: screenW + 12, y: 0))
            p.closeSubpath()
            return p
        }
        for (k, (col, h, amp)) in [(NSColor(calibratedRed: 0.2, green: 0.55, blue: 1, alpha: 0.35), CGFloat(70), CGFloat(10)),
                                   (NSColor(calibratedRed: 0.45, green: 0.8, blue: 1, alpha: 0.35), CGFloat(55), CGFloat(8))].enumerated() {
            let w = CAShapeLayer()
            w.path = path(0, h, amp)
            w.fillColor = col.cgColor
            world.addSublayer(w)
            let a = CABasicAnimation(keyPath: "path")
            a.fromValue = path(0, h, amp)
            a.toValue = path(.pi * (k == 0 ? 1 : -1), h, amp)
            a.duration = 0.7
            a.autoreverses = true
            a.repeatCount = .infinity
            w.add(a, forKey: "wave")
            w.add(keyframes("transform.translation.y", [-h - 20, 0, 0, -h - 20], [0, 0.25, 0.8, 1], 4.2), forKey: "rise")
            after(4.2, t) { w.removeFromSuperlayer() }
        }
    }

    // MARK: - Scene: skipped (sadness level 1…5)

    func sulk(level: Int, scold: String, sad: String) {
        let t = begin(walkIn: false)
        setAngle(0, fade: 0.1)
        idle()
        say(scold)
        play((kidMode ? ["Pop", "Tink", "Purr", "Ping", "Blow"] : ["Basso", "Sosumi", "Funk", "Submarine", "Blow"])[min(level, 5) - 1])
        after(1.3, t) { [weak self] in
            guard let self = self else { return }
            self.say(sad)
            if self.kidMode { self.kidSad(level, t); return }
            switch level {
            case 1: self.sad1(t)
            case 2: self.sad2(t)
            case 3: self.sad3(t)
            case 4: self.sad4(t)
            default: self.sad5(t)
            }
        }
    }

    // MARK: - Daughter mode: cute gags and cute sulks

    private func floatUp(_ e: String, _ size: CGFloat, from p: CGPoint, rate: Float, t: Int, stopAfter: CFTimeInterval) {
        let em = CAEmitterLayer()
        em.emitterPosition = p
        em.emitterShape = .line
        em.emitterSize = CGSize(width: body.bounds.width * avatar.contentFrac, height: 1)
        let c = CAEmitterCell()
        c.contents = cg(emojiImage(e, size))
        c.birthRate = rate
        c.lifetime = 2.2
        c.velocity = 90
        c.velocityRange = 30
        c.emissionLongitude = .pi / 2
        c.emissionRange = 0.5
        c.scaleRange = 0.4
        c.alphaSpeed = -0.4
        c.spinRange = 1
        em.emitterCells = [c]
        fx.addSublayer(em)
        after(stopAfter, t) { em.birthRate = 0 }
    }

    private func orbit(_ e: String, _ size: CGFloat, around p: CGPoint, rx: CGFloat, ry: CGFloat, period: CFTimeInterval, offset: Double = 0) {
        let l = prop(e, size, at: p, pop: false)
        let path = CGMutablePath()
        path.addEllipse(in: CGRect(x: p.x - rx, y: p.y - ry, width: rx * 2, height: ry * 2))
        let o = CAKeyframeAnimation(keyPath: "position")
        o.path = path
        o.duration = period
        o.repeatCount = .infinity
        o.timeOffset = period * offset
        l.add(o, forKey: "orbit")
    }

    private func runKidGag(_ g: Int, _ t: Int) {
        let top = actorPoint(face.top)
        let mouth = actorPoint(face.mouth)
        let hs = headSize
        let bw = body.bounds.width * avatar.contentFrac
        switch g % Stage.gagCount {
        case 0: // hearts floating up
            say("லவ் யூ அப்பா! ❤️")
            floatUp("❤️", 22, from: CGPoint(x: actorW / 2, y: bodyH * 0.6), rate: 7, t: t, stopAfter: 1.8)
            hop(16)
        case 1: // flying kiss to Appa
            say("உம்ம்ம்மா! 😘")
            body.add(keyframes("transform.rotation.z", [0, 0.08, 0], nil, 0.5), forKey: "lean")
            let kiss = prop("💋", 26, at: CGPoint(x: mouth.x + 10, y: mouth.y))
            let fly = CABasicAnimation(keyPath: "position")
            fly.toValue = NSValue(point: NSPoint(x: mouth.x + 280, y: mouth.y + 70))
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.toValue = 3.2
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1
            fade.toValue = 0
            let grp = CAAnimationGroup()
            grp.animations = [fly, grow, fade]
            grp.duration = 1.3
            grp.beginTime = CACurrentMediaTime() + 0.3
            grp.fillMode = .forwards
            grp.isRemovedOnCompletion = false
            kiss.add(grp, forKey: "fly")
            after(0.4, t) { [weak self] in
                self?.floatUp("💕", 18, from: CGPoint(x: mouth.x + 40, y: mouth.y), rate: 6, t: t, stopAfter: 1.0)
            }
        case 2: // clapping and hopping
            say("ஹே! சூப்பர் அப்பா! 👏")
            for s in [-1.0, 1.0] {
                let c = prop("👏", 40, at: CGPoint(x: actorW / 2 + CGFloat(s) * (bw / 2 + 28), y: bodyH * 0.55))
                c.add(swing("transform.scale", 0.8, 1.2, 0.15), forKey: "clap")
            }
            actor.add(keyframes("transform.translation.y", [0, 22, 0, 22, 0, 22, 0], nil, 1.2), forKey: "hops")
        case 3: // flowers for Appa, with a butterfly
            say("அப்பாவுக்கு பூ! 🌸")
            let p = CGPoint(x: top.x, y: top.y + hs * 0.15)
            let f = prop("🌸", hs * 0.75, at: p)
            f.add(swing("transform.rotation.z", -0.2, 0.2, 0.5), forKey: "sway")
            prop("🌼", hs * 0.5, at: CGPoint(x: p.x - hs * 0.5, y: p.y - hs * 0.12))
            prop("🌷", hs * 0.5, at: CGPoint(x: p.x + hs * 0.5, y: p.y - hs * 0.12))
            orbit("🦋", hs * 0.45, around: p, rx: hs * 1.1, ry: hs * 0.45, period: 1.4)
        case 4: // little spin dance
            say("டான்ஸ் ஆடலாமா அப்பா? 💃")
            spin(turns: 2, period: 0.7)
            actor.add(keyframes("transform.translation.y", [0, 18, 0, 18, 0], nil, 1.4), forKey: "hops")
        case 5: // gives Appa a star sticker
            say("குட் பாய் அப்பா! ⭐ ஸ்டிக்கர்!")
            let st = prop("⭐️", 70, at: CGPoint(x: actorW / 2 + bw / 2 + 70, y: bodyH * 0.72))
            st.add(keyframes("transform.rotation.z", [0, -0.4, 0.15, 0], nil, 0.6), forKey: "stamp")
            let sp = burst("GOOD JOB!", at: CGPoint(x: actorW / 2 + bw / 2 + 70, y: bodyH * 0.72 - 55), font: 13,
                           fill: NSColor(calibratedRed: 1, green: 0.85, blue: 0.3, alpha: 1))
            vanish(sp, after: 1.8, t)
        case 6: // balloons lift her up a little
            say("ஹேப்பியா இருக்கேன்! 🎈")
            let holder = CALayer()
            holder.position = CGPoint(x: top.x, y: top.y + hs * 0.9)
            fx.addSublayer(holder)
            for (i, dx) in [-22.0, 0.0, 22.0].enumerated() {
                let b = prop("🎈", 34, at: CGPoint(x: CGFloat(dx), y: CGFloat(i == 1 ? 14 : 0)), in: holder)
                b.add(swing("transform.rotation.z", -0.12, 0.12, 0.6 + Double(i) * 0.1), forKey: "sway")
            }
            let lift = keyframes("transform.translation.y", [0, 70, 60, 70, 0], [0, 0.35, 0.55, 0.75, 1], 2.0)
            actor.add(lift, forKey: "lift")
        default: // butterflies
            say("அப்பா தண்ணி குடிச்சாச்சு! 🦋")
            let c = CGPoint(x: actorW / 2, y: bodyH * 0.75)
            orbit("🦋", 26, around: c, rx: bw * 0.9, ry: 40, period: 1.6)
            orbit("🦋", 22, around: c, rx: bw * 0.7, ry: 60, period: 1.2, offset: 0.5)
            floatUp("✨", 14, from: CGPoint(x: actorW / 2, y: bodyH * 0.5), rate: 6, t: t, stopAfter: 1.5)
        }
    }

    /// Cute sulks for daughter mode: pout → crocodile tears → "டூ!" → calls Amma → floor tantrum.
    private func kidSad(_ level: Int, _ t: Int) {
        let pink = NSColor(calibratedRed: 1, green: 0.75, blue: 0.85, alpha: 1)
        switch level {
        case 1:
            tint(gray(0.25))
            let h = burst("ஹ்ம்ம்! 😤", at: CGPoint(x: actorW / 2 - 85, y: headTopY), font: 15, fill: pink)
            vanish(h, after: 1.2, t)
            _ = rainCloud(size: 34)
            after(1.2, t) { [weak self] in self?.walkOffRight(t, sad: true, speed: 150) }
        case 2:
            tint(gray(0.3))
            tearFountains(strength: 0.7)
            body.add(swing("transform.translation.x", -2, 2, 0.06), forKey: "sob")
            let w = burst("வாஆஆ! 😭", at: CGPoint(x: actorW / 2 - 90, y: headTopY), font: 15,
                          fill: NSColor(calibratedRed: 0.6, green: 0.85, blue: 1, alpha: 1))
            vanish(w, after: 1.6, t)
            let puddle = CALayer()
            puddle.backgroundColor = NSColor(calibratedRed: 0.35, green: 0.65, blue: 1, alpha: 0.5).cgColor
            puddle.bounds = CGRect(x: 0, y: 0, width: 120, height: 14)
            puddle.cornerRadius = 7
            puddle.position = CGPoint(x: actorW / 2, y: 6)
            fx.insertSublayer(puddle, at: 0)
            puddle.add(keyframes("transform.scale.x", [0.1, 1.2], nil, 1.6), forKey: "grow")
            after(1.8, t) { [weak self] in
                guard let self = self else { return }
                puddle.removeFromSuperlayer()
                self.actor.add(swing("transform.translation.y", 0, 3, 0.2), forKey: "bob")
                self.leave(t, after: self.move(to: self.screenW + self.actorW, speed: 180))
            }
        case 3:
            // turns her back on Appa: "டூ!" with a broken heart
            tint(gray(0.2))
            turn(avatar.isCustom ? [0] : [315, 270, 225, 180], t) { [weak self] in
                guard let self = self else { return }
                self.idle()
                let heart = self.prop("💔", 40, at: CGPoint(x: self.actorW / 2, y: self.headTopY + 40))
                heart.add(swing("transform.scale", 1, 1.15, 0.4), forKey: "beat")
                let d = self.burst("டூ!", at: CGPoint(x: self.actorW / 2 + 85, y: self.headTopY - 10), font: 20, fill: pink)
                self.vanish(d, after: 1.8, t)
                self.after(2.2, t) {
                    heart.removeFromSuperlayer()
                    self.turn(self.avatar.isCustom ? [0] : [135, 90], t) {
                        self.still()
                        self.walking(sad: true)
                        self.leave(t, after: self.move(to: self.screenW + self.actorW, speed: 150))
                    }
                }
            }
        case 4:
            // calls Amma on the phone, then runs off to tell her
            let ear = actorPoint(face.mouth)
            let phone = prop("📱", headSize * 0.55, at: CGPoint(x: ear.x + headSize * 0.45, y: ear.y + headSize * 0.25))
            phone.add(swing("transform.rotation.z", -0.15, 0.15, 0.08), forKey: "ring")
            let r = burst("ட்ரிங் ட்ரிங் 📞", at: CGPoint(x: actorW / 2 + 110, y: headTopY - 30), font: 13, fill: pink)
            vanish(r, after: 1.4, t)
            after(1.8, t) { [weak self] in
                guard let self = self else { return }
                phone.removeFromSuperlayer()
                self.say("அம்மாஆஆ! 🏃‍♀️")
                self.walkOffRight(t, speed: 650)
            }
        default:
            // floor tantrum: lies down, kicks, cries — then gets up and walks off
            tint(gray(0.3))
            body.add(keyframes("transform.rotation.z", [0, -1.65, -1.5708], [0, 0.7, 1], 0.5), forKey: "flop")
            body.transform = CATransform3DMakeRotation(-1.5708, 0, 0, 1)
            after(0.5, t) { [weak self] in
                guard let self = self else { return }
                self.body.add(swing("transform.translation.x", -4, 4, 0.07), forKey: "kick")
                self.tearFountains(strength: 1)
                let w = self.burst("வாஆஆஆ!! 😭😭", at: CGPoint(x: self.actorW / 2 + 40, y: 110), font: 17,
                                   fill: NSColor(calibratedRed: 0.6, green: 0.85, blue: 1, alpha: 1))
                self.vanish(w, after: 2.0, t)
            }
            after(2.8, t) { [weak self] in
                guard let self = self else { return }
                self.faceFX.sublayers?.forEach { $0.removeFromSuperlayer() }
                self.body.removeAnimation(forKey: "kick")
                self.body.add(keyframes("transform.rotation.z", [-1.5708, 0], nil, 0.4), forKey: "up")
                self.body.transform = CATransform3DIdentity
                self.say("அப்பா தண்ணி குடிங்க… 🥺")
                self.after(0.9, t) { self.walkOffRight(t, sad: true, speed: 150) }
            }
        }
    }

    private func gray(_ amount: Double) -> CIFilter? {
        CIFilter(name: "CIColorControls", parameters: [kCIInputSaturationKey: 1 - amount, kCIInputBrightnessKey: -0.04 * amount])
    }

    private func rainCloud(size: CGFloat) -> CALayer {
        let holder = CALayer()
        holder.position = CGPoint(x: actorW / 2, y: headTopY + size * 0.75)
        fx.addSublayer(holder)
        let cloud = prop("🌧️", size, at: .zero, in: holder)
        cloud.add(swing("transform.translation.y", 0, 5, 0.6), forKey: "float")
        let rain = CAEmitterLayer()
        rain.emitterShape = .line
        rain.emitterPosition = CGPoint(x: 0, y: -size * 0.3)
        rain.emitterSize = CGSize(width: size * 0.7, height: 1)
        let drop = CAEmitterCell()
        drop.contents = dotImage(NSColor(calibratedRed: 0.5, green: 0.75, blue: 1, alpha: 0.9), 2, 10)
        drop.birthRate = Float(size)
        drop.lifetime = 0.9
        drop.velocity = 220
        drop.emissionLongitude = -.pi / 2
        drop.yAcceleration = -200
        rain.emitterCells = [drop]
        holder.addSublayer(rain)
        return holder
    }

    private func tearFountains(strength: Float) {
        for e in face.eyes {
            let p = bodyPoint(e)
            let em = CAEmitterLayer()
            em.emitterPosition = p
            let left = p.x < body.bounds.width * 0.55 && face.eyes.count > 1 && e == face.eyes.first
            let c = CAEmitterCell()
            c.contents = dotImage(NSColor(calibratedRed: 0.35, green: 0.72, blue: 1, alpha: 1), 6, 8, round: true)
            c.birthRate = 45 * strength
            c.lifetime = 0.9
            c.velocity = CGFloat(110 * strength)
            c.velocityRange = 25
            c.emissionLongitude = left ? .pi * 0.85 : .pi * 0.15
            c.emissionRange = 0.25
            c.yAcceleration = -420
            c.scaleRange = 0.4
            em.emitterCells = [c]
            faceFX.addSublayer(em)
        }
    }

    /// Level 1: sulks off under a little rain cloud, greyed out, with a sweat drop.
    private func sad1(_ t: Int) {
        tint(gray(0.5))
        _ = rainCloud(size: 46)
        let fp = bodyPoint(face.top)
        let sweat = prop("💧", headSize * 0.45, at: CGPoint(x: fp.x + headSize * 0.45, y: fp.y - headSize * 0.35), in: faceFX)
        sweat.add(keyframes("transform.translation.y", [0, -12], nil, 0.9, repeatCount: .infinity), forKey: "slide")
        after(1.0, t) { [weak self] in self?.walkOffRight(t, sad: true, speed: 150) }
    }

    /// Level 2: anime tear fountains, sobbing shake, a growing puddle; shuffles sideways, still crying at you.
    private func sad2(_ t: Int) {
        tint(gray(0.65))
        _ = rainCloud(size: 60)
        tearFountains(strength: 1)
        body.add(swing("transform.translation.x", -2.5, 2.5, 0.05), forKey: "sob")
        let puddle = CALayer()
        puddle.backgroundColor = NSColor(calibratedRed: 0.35, green: 0.65, blue: 1, alpha: 0.55).cgColor
        puddle.bounds = CGRect(x: 0, y: 0, width: 150, height: 16)
        puddle.cornerRadius = 8
        puddle.position = CGPoint(x: actorW / 2, y: 6)
        fx.insertSublayer(puddle, at: 0)
        puddle.add(keyframes("transform.scale.x", [0.1, 1.3], nil, 1.6), forKey: "grow")
        let sob = burst("HUAAA! 😭", at: CGPoint(x: actorW / 2 - 90, y: headTopY + 10), font: 16,
                        fill: NSColor(calibratedRed: 0.6, green: 0.85, blue: 1, alpha: 1))
        vanish(sob, after: 1.6, t)
        after(1.6, t) { [weak self] in
            guard let self = self else { return }
            puddle.removeFromSuperlayer()
            self.actor.add(swing("transform.translation.y", 0, 4, 0.2), forKey: "bob")
            self.leave(t, after: self.move(to: self.screenW + self.actorW, speed: 200))
        }
    }

    /// Level 3: desert mode — sun, cactus, vulture, sun-dried colours; he crawls away.
    private func sad3(_ t: Int) {
        tint(CIFilter(name: "CISepiaTone", parameters: [kCIInputIntensityKey: 0.85]))
        let sun = prop("☀️", 70, at: CGPoint(x: actorW / 2 - 80, y: headTopY + 70))
        sun.add(swing("transform.scale", 1, 1.2, 0.5), forKey: "beat")
        sun.add(keyframes("transform.rotation.z", [0, -2 * CGFloat.pi], nil, 6, repeatCount: .infinity), forKey: "turn")
        prop("🌵", 60, at: CGPoint(x: actorW / 2 + body.bounds.width * avatar.contentFrac / 2 + 40, y: 32))
        let vulture = prop("🦅", 36, at: CGPoint(x: actorW / 2, y: headTopY + 60), pop: false)
        let path = CGMutablePath()
        path.addEllipse(in: CGRect(x: actorW / 2 - 80, y: headTopY + 40, width: 160, height: 46))
        let circle = CAKeyframeAnimation(keyPath: "position")
        circle.path = path
        circle.duration = 2.2
        circle.repeatCount = .infinity
        vulture.add(circle, forKey: "circle")
        body.add(keyframes("transform.scale.y", [1, 0.86], nil, 1.0), forKey: "dry")
        body.transform = CATransform3DMakeScale(1, 0.86, 1)
        let heat = burst("THANNI... 🥵", at: CGPoint(x: actorW / 2 + 100, y: headTopY - 20), font: 15,
                         fill: NSColor(calibratedRed: 1, green: 0.65, blue: 0.3, alpha: 1))
        vanish(heat, after: 1.4, t)
        after(1.5, t) { [weak self] in
            guard let self = self else { return }
            // drops down and crawls (leaning flat to the right)
            self.setAngle(self.avatar.isCustom ? 0 : 90, fade: 0.1)
            var tr = CATransform3DMakeRotation(-1.25, 0, 0, 1)
            tr = CATransform3DScale(tr, 1, 0.86, 1)
            self.body.add(keyframes("transform.rotation.z", [0, -1.25], nil, 0.4), forKey: "drop")
            self.body.transform = tr
            self.body.add(swing("transform.translation.y", -3, 3, 0.25), forKey: "crawl")
            sun.removeFromSuperlayer()
            self.leave(t, after: self.move(to: self.screenW + self.actorW, speed: 140))
        }
    }

    /// Level 4: dizzy, faints flat, an ambulance comes to pick him up. WEE-WOO.
    private func sad4(_ t: Int) {
        tint(gray(0.75))
        // stars circling his head
        let ring = CALayer()
        let fp = bodyPoint(face.top)
        ring.position = CGPoint(x: fp.x, y: fp.y + 6)
        faceFX.addSublayer(ring)
        let hs = headSize
        for i in 0..<3 {
            let s = prop(i == 1 ? "💫" : "⭐️", hs * 0.45, at: .zero, in: ring, pop: false)
            let path = CGMutablePath()
            path.addEllipse(in: CGRect(x: -hs * 0.9, y: -hs * 0.2, width: hs * 1.8, height: hs * 0.45))
            let o = CAKeyframeAnimation(keyPath: "position")
            o.path = path
            o.duration = 0.8
            o.repeatCount = .infinity
            o.timeOffset = 0.8 * Double(i) / 3
            s.add(o, forKey: "orbit")
        }
        body.add(swing("transform.rotation.z", -0.14, 0.14, 0.22), forKey: "dizzy")
        after(1.3, t) { [weak self] in
            guard let self = self else { return }
            // TIMBER! falls flat to the right with a bounce
            self.body.removeAnimation(forKey: "dizzy")
            self.body.removeAnimation(forKey: "sway")
            self.body.removeAnimation(forKey: "breathe")
            play("Bottle")
            self.body.add(keyframes("transform.rotation.z", [0, -1.62, -1.5, -1.5708], [0, 0.6, 0.8, 1], 0.6), forKey: "fall")
            self.body.transform = CATransform3DMakeRotation(-1.5708, 0, 0, 1)
            let thud = self.burst("THUD!", at: CGPoint(x: self.actorW / 2 + 120, y: 50), font: 18)
            self.vanish(thud, after: 1.0, t)
        }
        after(2.2, t) { [weak self] in
            guard let self = self else { return }
            // ambulance drives in from the far left
            let amb = self.prop("🚑", 120, at: CGPoint(x: -self.parkX - 160, y: 52), pop: false)
            amb.transform = CATransform3DMakeScale(-1, 1, 1)   // face right
            amb.add(swing("transform.translation.y", 0, 3, 0.1), forKey: "rumble")
            let siren = self.burst("WEE-WOO 🚨", at: CGPoint(x: 0, y: 110), font: 15,
                                   fill: NSColor(calibratedRed: 1, green: 0.35, blue: 0.35, alpha: 1), in: amb)
            siren.transform = CATransform3DMakeScale(-1, 1, 1)
            siren.add(swing("opacity", 1, 0.35, 0.18), forKey: "flash")
            play("Ping")
            amb.add(keyframes("position.x", [-self.parkX - 160, self.actorW / 2 - 30], nil, 1.0), forKey: "arrive")
            amb.position = CGPoint(x: self.actorW / 2 - 30, y: 52)
            self.after(1.1, t) {
                // he gets loaded in…
                self.body.add(keyframes("opacity", [1, 0], nil, 0.3), forKey: "load")
                self.body.opacity = 0
                self.shadow.opacity = 0
                self.after(0.4, t) {
                    self.leave(t, after: self.move(to: self.screenW + self.actorW + 200, speed: 650))
                }
            }
        }
    }

    /// Level 5+: collapsed in the desert; a camel walks up and carries him off.
    private func sad5(_ t: Int) {
        tint(CIFilter(name: "CISepiaTone", parameters: [kCIInputIntensityKey: 1.0]))
        prop("☀️", 64, at: CGPoint(x: actorW / 2 + 110, y: headTopY + 60))
        prop("🌵", 54, at: CGPoint(x: actorW / 2 - 110, y: 30))
        body.add(keyframes("transform.rotation.z", [0, -1.5708], nil, 0.5), forKey: "fall")
        body.transform = CATransform3DMakeRotation(-1.5708, 0, 0, 1)
        after(0.8, t) { [weak self] in
            guard let self = self else { return }
            let camel = self.prop("🐫", 150, at: CGPoint(x: -self.parkX - 180, y: 70), pop: false)
            camel.transform = CATransform3DMakeScale(-1, 1, 1)
            camel.add(swing("transform.translation.y", 0, 6, 0.25), forKey: "plod")
            camel.add(keyframes("position.x", [-self.parkX - 180, self.actorW / 2 - 40], nil, 1.8), forKey: "arrive")
            camel.position = CGPoint(x: self.actorW / 2 - 40, y: 70)
            self.after(1.9, t) {
                // hop onto the camel's back, sitting small and sad
                self.body.add(keyframes("transform.translation.y", [0, 120, 95], nil, 0.4), forKey: "hopup")
                var tr = CATransform3DMakeTranslation(-30, 95, 0)
                tr = CATransform3DScale(tr, 0.5, 0.5, 1)
                self.body.transform = tr
                self.shadow.opacity = 0
                camel.add(swing("transform.translation.y", 0, 6, 0.3), forKey: "plod2")
                self.after(0.5, t) {
                    self.actor.add(swing("transform.translation.y", 0, 4, 0.3), forKey: "bob")
                    self.leave(t, after: self.move(to: self.screenW + self.actorW + 200, speed: 170))
                }
            }
        }
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let d = UserDefaults.standard
    var statusItem: NSStatusItem!
    var ticker: Timer?
    var nagTimer: Timer?
    var asking = false
    lazy var stage = Stage()
    var nextFire = Date()
    var lastGag = -1
    var nudges = 0
    let maxNudges = 5          // then she walks off quietly instead of pinging forever
    var backSince: Date?       // when you came back to the Mac; nil while away / asleep / locked

    // settings
    var interval: Int {
        get { let v = d.integer(forKey: "intervalMinutes"); return v > 0 ? v : 45 }
        set { d.set(newValue, forKey: "intervalMinutes") }
    }
    var goal: Int {
        get { let v = d.integer(forKey: "goalDrinks"); return v > 0 ? v : 8 }
        set { d.set(newValue, forKey: "goalDrinks") }
    }
    var mlPer: Int {
        get { let v = d.integer(forKey: "mlPerDrink"); return v > 0 ? v : 250 }
        set { d.set(newValue, forKey: "mlPerDrink") }
    }
    var removeBg: Bool {
        get { d.object(forKey: "removeBg") == nil ? true : d.bool(forKey: "removeBg") }
        set { d.set(newValue, forKey: "removeBg") }
    }
    var goalMl: Int { goal * mlPer }

    var pausedUntil: Date? {
        get { (d.object(forKey: "pausedUntil") as? Date).flatMap { $0 > Date() ? $0 : nil } }
        set { d.set(newValue, forKey: "pausedUntil") }
    }
    /// Reminders only between these hours (e.g. 9 and 19). Equal values = any time.
    var activeStart: Int { get { d.integer(forKey: "activeStart") } set { d.set(newValue, forKey: "activeStart") } }
    var activeEnd: Int { get { d.integer(forKey: "activeEnd") } set { d.set(newValue, forKey: "activeEnd") } }

    func isQuietHour() -> Bool {
        guard activeStart != activeEnd else { return false }
        let h = Calendar.current.component(.hour, from: Date())
        return !(h >= activeStart && h < activeEnd)
    }

    /// Screen locked, or no keyboard / mouse for 2 minutes.
    func userAway() -> Bool {
        if let s = CGSessionCopyCurrentDictionary() as? [String: Any], s["CGSSessionScreenIsLocked"] as? Bool == true { return true }
        let anyInput = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput) > 120
    }

    /// The app in front covers the whole screen (full-screen app, slideshow, video).
    func frontAppIsFullScreen() -> Bool {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              pid != ProcessInfo.processInfo.processIdentifier,
              let screen = NSScreen.main,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return false }
        return list.contains { w in
            guard w[kCGWindowOwnerPID as String] as? pid_t == pid, w[kCGWindowLayer as String] as? Int == 0,
                  let b = w[kCGWindowBounds as String], let r = CGRect(dictionaryRepresentation: b as! CFDictionary) else { return false }
            return r.width >= screen.frame.width && r.height >= screen.frame.height
        }
    }

    /// A due reminder waits while paused, in quiet hours, while you're away (and for 1 min after you're back),
    /// or while a full-screen app is in front.
    func canRemindNow() -> Bool {
        guard pausedUntil == nil, !isQuietHour() else { return false }
        guard let back = backSince, Date().timeIntervalSince(back) >= 60 else { return false }
        return !frontAppIsFullScreen()
    }

    // today
    var ml: Int { get { rollDay(); return d.integer(forKey: "todayMl") } set { d.set(newValue, forKey: "todayMl") } }
    var drinks: Int { get { rollDay(); return d.integer(forKey: "todayDrinks") } set { d.set(newValue, forKey: "todayDrinks") } }
    var streak: Int { get { rollDay(); return d.integer(forKey: "skipStreak") } set { d.set(newValue, forKey: "skipStreak") } }
    var history: [Int] {
        get { rollDay(); return d.array(forKey: "history") as? [Int] ?? [] }
        set { d.set(newValue, forKey: "history") }
    }

    func today() -> String { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: Date()) }
    func rollDay() {
        if d.string(forKey: "day") != today() {
            d.set(today(), forKey: "day")
            for k in ["todayMl", "todayDrinks", "skipStreak"] { d.set(0, forKey: k) }
            d.set([Int](), forKey: "history")
        }
    }

    var appSupport: URL {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("WaterReminder")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var customURL: URL { appSupport.appendingPathComponent("custom.png") }

    var character: String {
        get { d.string(forKey: "character") ?? (d.bool(forKey: "useCustom") ? "custom" : "daughter") }
        set { d.set(newValue, forKey: "character") }
    }

    var script: Script {
        switch character {
        case "daughter": return appaScript
        case "pragathi": return pragathiScript
        default: return funnyScript
        }
    }

    func loadCharacter() {
        let folder = ["photo": "photo", "chibi": "chibi", "daughter": "daughter", "pragathi": "pragathi"][character] ?? "daughter"
        if character == "custom", let av = Avatar.custom(customURL) {
            stage.setAvatar(av)
        } else if let av = Avatar.bundled(folder) ?? Avatar.bundled("photo") {
            stage.setAvatar(av)
        }
        stage.kidMode = character == "daughter" || character == "pragathi"
        stage.script = script
    }

    // MARK: Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        loadCharacter()
        stage.onHit = { [weak self] hit in
            if hit == .yes { self?.drank() } else { self?.later() }
        }
        schedule(minutes: interval)
        ticker = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.tick() }
        // sleeping / screen off / switched user = away; the 1-minute "back" wait starts again after
        let ws = NSWorkspace.shared.notificationCenter
        for n in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                  NSWorkspace.sessionDidResignActiveNotification] {
            ws.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in self?.backSince = nil }
        }
        if CommandLine.arguments.contains("--demo") { remind() }
    }

    func schedule(minutes: Int) {
        nextFire = Date().addingTimeInterval(TimeInterval(minutes * 60))
        refreshTitle()
    }

    func tick() {
        if userAway() { backSince = nil } else if backSince == nil { backSince = Date() }
        if !asking && Date() >= nextFire && canRemindNow() { remind() }
        refreshTitle()
    }

    func refreshTitle() {
        statusItem.button?.title = "💧 " + (pausedUntil != nil ? "⏸ " : "") + fmtL(ml)
    }

    func hhmm(_ date: Date) -> String {
        let f = DateFormatter(); f.timeStyle = .short; f.dateStyle = .none
        return f.string(from: date)
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        info(menu, "WaterReminder · " + characterName)
        let mins = max(0, Int(ceil(nextFire.timeIntervalSinceNow / 60)))
        let frac = min(1.0, Double(ml) / Double(max(goalMl, 1)))
        let bars = Int((frac * 10).rounded())
        info(menu, "Today: \(fmtL(ml)) of \(fmtL(goalMl))")
        info(menu, String(repeating: "▰", count: bars) + String(repeating: "▱", count: 10 - bars) + "  \(drinks)/\(goal) drinks")
        if streak > 0 { info(menu, "Skipped in a row: \(streak) " + String(repeating: "😢", count: min(streak, 5))) }
        if asking { info(menu, "Reminding you right now 👀") }
        else if let p = pausedUntil { info(menu, "Paused until \(hhmm(p)) ⏸") }
        else if isQuietHour() { info(menu, "Quiet hours — back at \(activeStart):00 🌙") }
        else if mins == 0 { info(menu, "Reminder due — waiting till you're free") }
        else { info(menu, "Next reminder in \(mins) min") }
        menu.addItem(.separator())
        add(menu, "Remind me now", #selector(askNow))
        add(menu, "I just drank one 💧 (+\(mlPer) ml)", #selector(drankFromMenu))
        add(menu, "Undo last drink", #selector(undo))
        menu.addItem(.separator())

        if pausedUntil != nil {
            add(menu, "Resume reminders ▶️", #selector(resume))
        } else {
            add(menu, "Pause for 1 hour", #selector(pause1h))
            add(menu, "Pause for 2 hours", #selector(pause2h))
            add(menu, "Pause until tomorrow", #selector(pauseTomorrow))
        }
        submenu(menu, "Remind only: " + hoursTitle(activeStart * 100 + activeEnd), [0, 820, 918, 919, 1022],
                current: activeStart == activeEnd ? 0 : activeStart * 100 + activeEnd,
                title: { self.hoursTitle($0) }, action: #selector(setHours(_:)))
        menu.addItem(.separator())

        submenu(menu, "Daily goal: \(goal) drinks (\(fmtL(goalMl)))", Array(stride(from: 4, through: 20, by: 1)), current: goal,
                title: { "\($0) drinks  (\(fmtL($0 * self.mlPer)))" }, action: #selector(setGoal(_:)))
        submenu(menu, "Each drink: \(mlPer) ml", [100, 150, 200, 250, 300, 350, 400, 500], current: mlPer,
                title: { "\($0) ml" }, action: #selector(setMl(_:)))
        submenu(menu, "Remind every: \(interval) min", [15, 20, 30, 45, 60, 90], current: interval,
                title: { "Every \($0) min" }, action: #selector(setInterval(_:)))

        let charMenu = NSMenu()
        for (title, key, sel) in [("Pragathi — Appa mode 💛", "pragathi", #selector(usePragathi)),
                                  ("My daughter — Appa mode 👧", "daughter", #selector(useDaughter)),
                                  ("Chibi girl (3D)", "chibi", #selector(useChibi)), ("Abdul", "photo", #selector(usePhoto))]
                                 + (FileManager.default.fileExists(atPath: customURL.path)
                                    ? [(customName, "custom", #selector(useCustom))] : [])
                                 + [("Upload a picture…", "upload", #selector(upload))] {
            let it = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            it.target = self
            it.state = character == key ? .on : .off
            charMenu.addItem(it)
        }
        charMenu.addItem(.separator())
        let bg = NSMenuItem(title: "Remove background from uploads (macOS 14+)", action: #selector(toggleBg), keyEquivalent: "")
        bg.target = self
        bg.state = removeBg ? .on : .off
        charMenu.addItem(bg)
        let ci = NSMenuItem(title: "Character", action: nil, keyEquivalent: "")
        ci.submenu = charMenu
        menu.addItem(ci)

        menu.addItem(.separator())
        add(menu, "Reset today", #selector(resetToday))
        add(menu, "Quit (dehydration wins 🥵)", #selector(quit))
    }

    func info(_ menu: NSMenu, _ s: String) { menu.addItem(withTitle: s, action: nil, keyEquivalent: "") }

    func add(_ menu: NSMenu, _ title: String, _ action: Selector) {
        let it = NSMenuItem(title: title, action: action, keyEquivalent: "")
        it.target = self
        menu.addItem(it)
    }

    func submenu(_ menu: NSMenu, _ name: String, _ values: [Int], current: Int, title: (Int) -> String, action: Selector) {
        let sub = NSMenu()
        for v in values {
            let it = NSMenuItem(title: title(v), action: action, keyEquivalent: "")
            it.target = self
            it.tag = v
            it.state = v == current ? .on : .off
            sub.addItem(it)
        }
        let item = NSMenuItem(title: name, action: nil, keyEquivalent: "")
        item.submenu = sub
        menu.addItem(item)
    }

    @objc func setGoal(_ s: NSMenuItem) { goal = s.tag; refreshTitle() }
    @objc func setMl(_ s: NSMenuItem) { mlPer = s.tag; refreshTitle() }
    @objc func setInterval(_ s: NSMenuItem) { interval = s.tag; schedule(minutes: interval) }
    @objc func toggleBg() { removeBg.toggle() }

    func hoursTitle(_ code: Int) -> String {
        let s = code / 100, e = code % 100
        return s == e ? "any time" : "\(s):00 – \(e):00"
    }
    @objc func setHours(_ s: NSMenuItem) { activeStart = s.tag / 100; activeEnd = s.tag % 100 }

    func pause(until date: Date) {
        pausedUntil = date
        nextFire = date            // first reminder right when the pause ends
        if asking { finishAsking(); stage.giveUp(byeLine) }
        refreshTitle()
    }
    @objc func pause1h() { pause(until: Date().addingTimeInterval(3600)) }
    @objc func pause2h() { pause(until: Date().addingTimeInterval(7200)) }
    @objc func pauseTomorrow() {
        let cal = Calendar.current
        let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))!
        let hour = activeStart != activeEnd ? activeStart : 8
        pause(until: cal.date(bySettingHour: hour, minute: 0, second: 0, of: tomorrow)!)
    }
    @objc func resume() { pausedUntil = nil; schedule(minutes: interval) }

    @objc func askNow() { if !asking { remind() } }
    @objc func drankFromMenu() { drank() }
    @objc func quit() { NSApp.terminate(nil) }

    @objc func undo() {
        var h = history
        guard let last = h.popLast() else { return }
        history = h
        ml = max(0, ml - last)
        drinks = max(0, drinks - 1)
        refreshTitle()
    }

    @objc func resetToday() {
        ml = 0; drinks = 0; streak = 0; history = []
        refreshTitle()
    }

    @objc func usePragathi() { character = "pragathi"; loadCharacter(); if !asking { remind() } }
    @objc func useDaughter() { character = "daughter"; loadCharacter(); if !asking { remind() } }
    @objc func useChibi() { character = "chibi"; loadCharacter(); if !asking { remind() } }
    @objc func usePhoto() { character = "photo"; loadCharacter(); if !asking { remind() } }
    @objc func useCustom() { character = "custom"; loadCharacter(); if !asking { remind() } }

    var customName: String {
        get { d.string(forKey: "customName") ?? "My picture" }
        set { d.set(newValue, forKey: "customName") }
    }

    var characterName: String {
        switch character {
        case "pragathi": return "Pragathi 💛"
        case "daughter": return "Appa mode 👧"
        case "photo": return "Abdul"
        case "chibi": return "Chibi girl"
        default: return customName
        }
    }

    /// Asks what to call the new character. nil = cancelled.
    func askName(suggested: String) -> String? {
        let alert = NSAlert()
        alert.messageText = "Name your character"
        alert.informativeText = "This name shows in the 💧 → Character menu."
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.stringValue = suggested
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? suggested : name
    }

    @objc func upload() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.title = "Choose a picture for your water buddy"
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url,
              let img = NSImage(contentsOf: url), let c0 = cg(img),
              let name = askName(suggested: url.deletingPathExtension().lastPathComponent) else { return }
        let wantBg = removeBg
        let dest = customURL
        DispatchQueue.global(qos: .userInitiated).async {
            var c = downscaled(c0, maxSide: 1100)
            if wantBg, let cut = removeBackground(c) { c = cut }
            let ok = savePNG(c, to: dest)
            DispatchQueue.main.async {
                guard ok, let av = Avatar.custom(dest) else { return }
                self.customName = name
                self.character = "custom"
                self.stage.kidMode = false
                self.stage.script = funnyScript
                self.stage.setAvatar(av)
                if !self.asking { self.remind() }   // show it off right away
            }
        }
    }

    // MARK: The flow

    func remind() {
        asking = true
        stage.ask(script.ask.randomElement()! + "  (\(drinks)/\(goal))", ml: ml, goal: goalMl)
        play("Glass")
        nagTimer?.invalidate()
        nudges = 0
        nagTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self = self, self.asking else { return }
            self.nudges += 1
            if self.nudges > self.maxNudges { self.noAnswer(); return }
            self.stage.nudge()
            play("Tink")
        }
    }

    var byeLine: String { stage.kidMode ? "சரி அப்பா, அப்புறம் வரேன் 👋" : "Seri, apram varen 👋" }

    /// No answer after all the nudges (you're probably away): leave quietly, ask again in 10 min. Not a skip.
    func noAnswer() {
        finishAsking()
        schedule(minutes: 10)
        stage.giveUp(byeLine)
    }

    func finishAsking() {
        asking = false
        nagTimer?.invalidate()
        nagTimer = nil
    }

    func drank() {
        finishAsking()
        let before = ml
        ml = before + mlPer
        drinks += 1
        history = history + [mlPer]
        streak = 0
        schedule(minutes: interval)
        refreshTitle()
        if before < goalMl && ml >= goalMl {
            stage.goalParty(before: before, ml: ml, goal: goalMl)
        } else {
            var g = Int.random(in: 0..<Stage.gagCount)
            if g == lastGag { g = (g + 1) % Stage.gagCount }
            lastGag = g
            let line = (ml >= goalMl ? script.bonus : script.cheer.randomElement()!) + "  \(fmtL(ml))"
            play("Hero")
            stage.drink(gag: g, before: before, ml: ml, goal: goalMl, line: line)
        }
    }

    func later() {
        finishAsking()
        streak += 1
        let level = min(streak, 5)
        schedule(minutes: 10)
        refreshTitle()
        stage.sulk(level: level, scold: script.scold[level - 1].randomElement()!, sad: script.sad[level - 1])
    }
}

// MARK: - Main

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // menu bar only, no Dock icon
app.run()
