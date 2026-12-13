import AppKit
let url=URL(fileURLWithPath:CommandLine.arguments[1])
let dest=CGImageDestinationCreateWithURL(URL(fileURLWithPath:CommandLine.arguments[2]) as CFURL,"com.apple.icns" as CFString,10,nil)!
for size in [512,256,128,32,16] {
 for scale in [2,1] {
 let filename="icon_\(size)x\(size)"+(scale==2 ? "@2x":"")+".png"
 let src=CGImageSourceCreateWithURL(url.appendingPathComponent(filename) as CFURL,nil)!
 CGImageDestinationAddImageFromSource(dest,src,0,[kCGImagePropertyDPIWidth:72*scale,kCGImagePropertyDPIHeight:72*scale] as CFDictionary)
 }}
if !CGImageDestinationFinalize(dest){exit(1)}
