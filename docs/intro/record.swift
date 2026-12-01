// Frame-exact recorder: loads a page in WKWebView with a virtual clock, steps it frame by frame, writes H.264 mp4.
// usage: ./record <page.html|page.html?query> <out.mp4|out.gif> <seconds> [fps] [width height]
import Cocoa
import WebKit
import AVFoundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
let pparts = args[1].split(separator: "?", maxSplits: 1).map(String.init)
let pageFile = URL(fileURLWithPath: pparts[0])
let page = pparts.count > 1 ? URL(string: pageFile.absoluteString + "?" + pparts[1])! : pageFile
let out = URL(fileURLWithPath: args[2])
let secs = Double(args[3]) ?? 35, fps = Int(args.count > 4 ? args[4] : "30") ?? 30
let W = args.count > 6 ? Int(args[5])! : 1920, H = args.count > 6 ? Int(args[6])! : 1080

// Virtual time for every frame (incl. iframes): performance.now / Date.now / rAF / setTimeout / setInterval
let clock = """
(()=>{let VT=0;const S=Date.now();const _D=Date;const raf=new Map();let rid=0;const tm=new Map();let tid=0;
performance.now=()=>VT;Date.now=()=>S+VT;
window.requestAnimationFrame=cb=>{raf.set(++rid,cb);return rid};window.cancelAnimationFrame=id=>raf.delete(id);
window.setTimeout=(cb,ms,...a)=>{tm.set(++tid,{at:VT+(ms||0),cb,a});return tid};window.clearTimeout=id=>tm.delete(id);
window.setInterval=(cb,ms,...a)=>{const id=++tid;const o={at:VT+(ms||0),cb,a,every:Math.max(1,ms||1)};tm.set(id,o);return id};window.clearInterval=id=>tm.delete(id);
document.addEventListener('DOMContentLoaded',()=>{const st=document.createElement('style');st.textContent='*,*::before,*::after{transition:none!important;animation:none!important}';document.head.appendChild(st)});
window.__step=ms=>{const end=VT+ms;for(;;){let n=null,k=null;for(const [id,o] of tm)if(o.at<=end&&(!n||o.at<n.at)){n=o;k=id}if(!n)break;VT=n.at;if(n.every)n.at+=n.every;else tm.delete(k);try{n.cb(...n.a)}catch(e){}}VT=end;
 for(const f of document.querySelectorAll('iframe')){try{f.contentWindow.__step&&f.contentWindow.__step(ms)}catch(e){}}
 const q=[...raf.values()];raf.clear();q.forEach(cb=>{try{cb(VT)}catch(e){}})};})();
"""

final class Rec: NSObject, WKNavigationDelegate {
    let web: WKWebView; let win: NSWindow
    override init() {
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.addUserScript(WKUserScript(source: clock, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        cfg.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: W, height: H), configuration: cfg)
        win = NSWindow(contentRect: NSRect(x: -4000, y: 0, width: W, height: H), styleMask: .borderless, backing: .buffered, defer: false)
        win.contentView = web; win.orderBack(nil)
        super.init(); web.navigationDelegate = self
        web.loadFileURL(page, allowingReadAccessTo: pageFile.deletingLastPathComponent().deletingLastPathComponent())
    }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { Task { await self.run() } } }
    @MainActor func run() async {
        if out.pathExtension.lowercased() == "gif" { await gif(); return }
        try? FileManager.default.removeItem(at: out)
        let wr = try! AVAssetWriter(outputURL: out, fileType: .mp4)
        let inp = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 6_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel]])
        let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: inp, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
        wr.add(inp); wr.startWriting(); wr.startSession(atSourceTime: .zero)
        let total = Int(secs * Double(fps)); let cfg = WKSnapshotConfiguration(); cfg.snapshotWidth = NSNumber(value: W)
        for i in 0..<total {
            _ = try? await web.evaluateJavaScript("window.__step(\(1000.0 / Double(fps)));1")
            guard let img = try? await web.takeSnapshot(configuration: cfg), let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            var pb: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pb); guard let buf = pb else { continue }
            CVPixelBufferLockBaseAddress(buf, [])
            let ctx = CGContext(data: CVPixelBufferGetBaseAddress(buf), width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buf), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))
            CVPixelBufferUnlockBaseAddress(buf, [])
            while !inp.isReadyForMoreMediaData { try? await Task.sleep(nanoseconds: 2_000_000) }
            ad.append(buf, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(fps)))
            if i % 150 == 0 { print("frame \(i)/\(total)") }
        }
        inp.markAsFinished(); await wr.finishWriting(); print("✅ \(out.path)"); exit(0)
    }
}
extension Rec {
    @MainActor func gif() async {
        let total = Int(secs * Double(fps)); let cfg = WKSnapshotConfiguration(); cfg.snapshotWidth = NSNumber(value: W)
        try? FileManager.default.removeItem(at: out)
        let dst = CGImageDestinationCreateWithURL(out as CFURL, UTType.gif.identifier as CFString, total, nil)!
        CGImageDestinationSetProperties(dst, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        let fp = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1.0 / Double(fps), kCGImagePropertyGIFUnclampedDelayTime: 1.0 / Double(fps)]] as CFDictionary
        for _ in 0..<total {
            _ = try? await web.evaluateJavaScript("window.__step(\(1000.0 / Double(fps)));1")
            guard let img = try? await web.takeSnapshot(configuration: cfg), let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))
            CGImageDestinationAddImage(dst, ctx.makeImage()!, fp)
        }
        CGImageDestinationFinalize(dst); print("✅ \(out.path)"); exit(0)
    }
}
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
let r = Rec()
app.run()
