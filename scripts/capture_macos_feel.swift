#!/usr/bin/env swift
// capture_macos_feel.swift
// Records ground-truth macOS trackpad pointer & scroll/inertia telemetry via CGEventTap
// plus IOKit HID acceleration tables, saving everything to ~/macos_trackpad_capture.json.
//
// Usage on macOS (grant Terminal Accessibility permission if prompted):
//   swift capture_macos_feel.swift [duration_seconds]
// Default duration: 25 seconds. During the capture:
//   1. Move the cursor very slowly, then medium, then fast (several sweeps).
//   2. Do 4-5 two-finger scroll flicks (slow, medium, fast) and let each coast to a full stop.

import Foundation
import CoreGraphics

let durationSec: Double = CommandLine.arguments.count > 1 ? (Double(CommandLine.arguments[1]) ?? 25.0) : 25.0

func runCmd(_ path: String, _ args: [String]) -> String {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    let pipe = Pipe()
    p.standardOutput = pipe
    p.standardError = Pipe()
    try? p.run()
    p.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}

struct PointerSample: Codable {
    let t_ms: Double
    let dx: Double
    let dy: Double
    let x: Double
    let y: Double
}

struct ScrollSample: Codable {
    let t_ms: Double
    let is_continuous: Int64
    let scroll_phase: Int64
    let momentum_phase: Int64
    let point_dy: Double
    let fixed_dy: Double
    let line_dy: Int64
}

struct CaptureReport: Codable {
    let macos_version: String
    let display_points_w: Int
    let display_points_h: Int
    let display_pixels_w: Int
    let display_pixels_h: Int
    let trackpad_scaling: String
    let scrollwheel_scaling: String
    let ioreg_hid: String
    let pointer_samples: [PointerSample]
    let scroll_samples: [ScrollSample]
}

final class Recorder {
    let t0 = DispatchTime.now().uptimeNanoseconds
    var pointerSamples: [PointerSample] = []
    var scrollSamples: [ScrollSample] = []

    func nowMs() -> Double {
        Double(DispatchTime.now().uptimeNanoseconds - t0) / 1_000_000.0
    }
}

let recorder = Recorder()

let mask = (1 << CGEventType.mouseMoved.rawValue) | (1 << CGEventType.scrollWheel.rawValue)
let refcon = Unmanaged.passUnretained(recorder).toOpaque()

guard let tap = CGEvent.tapCreate(
    tap: .cghidEventTap,
    place: .headInsertEventTap,
    options: .listenOnly,
    eventsOfInterest: CGEventMask(mask),
    callback: { _, type, event, userInfo in
        guard let userInfo = userInfo else { return Unmanaged.passUnretained(event) }
        let rec = Unmanaged<Recorder>.fromOpaque(userInfo).takeUnretainedValue()
        let t = rec.nowMs()

        if type == .mouseMoved {
            let loc = event.location
            let dx = event.getDoubleValueField(.mouseEventDeltaX)
            let dy = event.getDoubleValueField(.mouseEventDeltaY)
            rec.pointerSamples.append(PointerSample(t_ms: t, dx: dx, dy: dy, x: Double(loc.x), y: Double(loc.y)))
        } else if type == .scrollWheel {
            let cont = event.getIntegerValueField(.scrollWheelEventIsContinuous)
            let sPhase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
            let mPhase = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
            let ptDy = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1)
            let fxDy = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
            let lnDy = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
            rec.scrollSamples.append(ScrollSample(
                t_ms: t,
                is_continuous: cont,
                scroll_phase: sPhase,
                momentum_phase: mPhase,
                point_dy: ptDy,
                fixed_dy: fxDy,
                line_dy: lnDy
            ))
        }
        return Unmanaged.passUnretained(event)
    },
    userInfo: refcon
) else {
    fputs("ERROR: Failed to create CGEventTap. Grant Terminal Accessibility permission in System Settings > Privacy & Security > Accessibility.\n", stderr)
    exit(1)
}

let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)

print("Recording for \(Int(durationSec))s...")
print("  1. Sweep cursor slowly -> medium -> fast across the screen.")
print("  2. Do 4-5 two-finger scroll flicks (slow, medium, fast) and let each coast to a full stop.")
fflush(stdout)

DispatchQueue.main.asyncAfter(deadline: .now() + durationSec) {
    CFRunLoopStop(CFRunLoopGetCurrent())
}
CFRunLoopRun()

let mainDisp = CGMainDisplayID()
let bounds = CGDisplayBounds(mainDisp)
let mode = CGDisplayCopyDisplayMode(mainDisp)

let report = CaptureReport(
    macos_version: runCmd("/usr/bin/sw_vers", ["-productVersion"]),
    display_points_w: Int(bounds.width),
    display_points_h: Int(bounds.height),
    display_pixels_w: mode?.pixelWidth ?? 0,
    display_pixels_h: mode?.pixelHeight ?? 0,
    trackpad_scaling: runCmd("/usr/bin/defaults", ["read", "-g", "com.apple.trackpad.scaling"]),
    scrollwheel_scaling: runCmd("/usr/bin/defaults", ["read", "-g", "com.apple.scrollwheel.scaling"]),
    ioreg_hid: runCmd("/bin/sh", ["-c", "ioreg -r -c AppleMultitouchDevice -l | grep -iE 'HIDPointerAcceleration|HIDScrollAcceleration|Resolution|Trackpad'"]),
    pointer_samples: recorder.pointerSamples,
    scroll_samples: recorder.scrollSamples
)

let outURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("macos_trackpad_capture.json")
let enc = JSONEncoder()
enc.outputFormatting = [.prettyPrinted, .sortedKeys]
if let data = try? enc.encode(report) {
    try? data.write(to: outURL)
    print("Saved \(recorder.pointerSamples.count) pointer + \(recorder.scrollSamples.count) scroll samples to \(outURL.path)")
}
