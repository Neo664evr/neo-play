// Run swift Icon.swift, then iconutil -c icns AppIcon.iconset
import AppKit
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex:Int,_ alpha:CGFloat = 1) -> CGColor {
    CGColor(colorSpace:space,components:[CGFloat(hex>>16)/255,CGFloat(hex>>8&255)/255,CGFloat(hex&255)/255,alpha])!
}
func render(_ size:Int,_ file:String) throws {
    let c = CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x:CGFloat(size)/1024,y:CGFloat(size)/1024)
    func tile(_ x:CGFloat) -> CGPath {
        CGPath(roundedRect:CGRect(x:x,y:x,width:1024-2*x,height:1024-2*x),cornerWidth:192,cornerHeight:192,transform:nil)
    }
    func paint(_ path:CGPath,_ colors:[Int],_ a:CGPoint,_ b:CGPoint) {
        c.saveGState(); c.addPath(path); c.clip()
        c.drawLinearGradient(CGGradient(colorsSpace:space,colors:colors.map{color($0)} as CFArray,locations:nil)!,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        c.restoreGState()
    }
    func glow(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ hue:Int,_ opacity:CGFloat) {
        let p = CGPoint(x:x,y:y)
        c.drawRadialGradient(CGGradient(colorsSpace:space,colors:[color(hue,opacity),color(hue,0)] as CFArray,locations:nil)!,startCenter:p,startRadius:0,endCenter:p,endRadius:r,options:[])
    }
    c.saveGState()
    c.setShadow(offset:CGSize(width:0,height:-12),blur:24,color:color(0x000000,0.34))
    c.addPath(tile(100)); c.setFillColor(color(0x101122)); c.fillPath(); c.restoreGState()
    let top = CGPoint(x:360,y:924), bottom = CGPoint(x:540,y:100)
    paint(tile(100),[0xa39cdc,0x3d3f67,0x050613],top,bottom)
    paint(tile(106),[0x292448,0x101126,0x090a19],top,bottom)
    c.saveGState(); c.addPath(tile(107)); c.clip()
    glow(220,820,535,0x803afa,0.48)
    glow(840,225,495,0x00d9d1,0.23)
    glow(540,530,360,0x6357ff,0.30)
    c.restoreGState()
    func line(_ points:[CGPoint],_ width:CGFloat) -> CGPath {
        let path = CGMutablePath(); path.addLines(between:points)
        return path.copy(strokingWithWidth:width,lineCap:.round,lineJoin:.round,miterLimit:1)
    }
    let ribbon = line([CGPoint(x:290,y:646),CGPoint(x:461,y:746),CGPoint(x:795,y:512),CGPoint(x:461,y:278),CGPoint(x:290,y:378)],105)
    let ray = line([CGPoint(x:235,y:512),CGPoint(x:476,y:512)],81)
    let core = CGMutablePath()
    core.move(to:CGPoint(x:428,y:589)); core.addQuadCurve(to:CGPoint(x:460,y:607),control:CGPoint(x:428,y:627))
    core.addLine(to:CGPoint(x:589,y:531)); core.addQuadCurve(to:CGPoint(x:589,y:493),control:CGPoint(x:622,y:512))
    core.addLine(to:CGPoint(x:460,y:417)); core.addQuadCurve(to:CGPoint(x:428,y:435),control:CGPoint(x:428,y:397))
    core.closeSubpath()
    for path in [ribbon,ray,core] {
        c.saveGState(); c.setShadow(offset:CGSize(width:0,height:-12),blur:17,color:color(0x04051c,0.8))
        c.addPath(path); c.setFillColor(color(0x393380)); c.fillPath(); c.restoreGState()
    }
    paint(ribbon,[0xecaaff,0xa169ff,0x637bff,0x26ddff,0x7affce],CGPoint(x:350,y:790),CGPoint(x:609,y:274))
    for path in [ray,core] {paint(path,[0x65eaff,0xfdffff],CGPoint(x:199,y:440),CGPoint(x:470,y:536))}
    let png = NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
    try png.write(to:URL(fileURLWithPath:file))
}
try FileManager.default.createDirectory(atPath:"AppIcon.iconset",withIntermediateDirectories:true)
for n in [16,32,128,256,512] {
    for s in [1,2] {
        try render(n*s,"AppIcon.iconset/icon_\(n)x\(n)"+(s==2 ? "@2x" : "")+".png")
    }
}
try render(1024,"AppIcon.png")
