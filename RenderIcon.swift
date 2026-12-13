import AppKit
let canvas = NSImage(size:NSSize(width:1024,height:1024))
canvas.lockFocus()
let box = NSRect(x:100,y:100,width:824,height:824)
let shape = NSBezierPath(roundedRect:box,xRadius:185,yRadius:185)
shape.addClip()
NSGradient(starting:NSColor(white:0.34,alpha:1),ending:NSColor(white:0.19,alpha:1))!.draw(in:box,angle:-90)
for (name,x,y) in [("up",-184,38),("down",184,-38)] {
    let icon = NSImage(contentsOfFile:"iperf3.icon/Assets/"+name+".svg")!
    let frame = NSRect(x:512+CGFloat(x-162)*0.805,y:512+CGFloat(y-290)*0.805,width:324*0.805,height:580*0.805)
    NSGraphicsContext.saveGraphicsState()
    let shadow=NSShadow()
    shadow.shadowColor=NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius=16
    shadow.shadowOffset=NSSize(width:0,height:-10)
    shadow.set()
    icon.draw(in:frame)
    NSGraphicsContext.restoreGraphicsState()
}
canvas.unlockFocus()
try NSBitmapImageRep(data:canvas.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"AppIcon.png"))
