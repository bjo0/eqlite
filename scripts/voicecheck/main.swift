import Foundation
import Speech

// Transcribes each mp3 in a folder with on-device speech recognition and writes one JSON line per
// file to the output: the words heard, each with its start and end in seconds ("word@1.20-1.56").
let args = CommandLine.arguments
let dir = URL(fileURLWithPath: args[1]), out = args[2]
FileManager.default.createFile(atPath: out, contents: nil)
let fh = FileHandle(forWritingAtPath: out)!
func log(_ s: String) { fh.write((s + "\n").data(using: .utf8)!) }
let sem = DispatchSemaphore(value: 0)
SFSpeechRecognizer.requestAuthorization { st in log("{\"auth\": \(st.rawValue)}"); sem.signal() }
sem.wait()
let rec = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))!
rec.queue = OperationQueue()
log("{\"ondevice\": \(rec.supportsOnDeviceRecognition)}")
let files = try! FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).filter { $0.pathExtension == "mp3" }.sorted { $0.path < $1.path }
for f in files {
    let req = SFSpeechURLRecognitionRequest(url: f)
    req.requiresOnDeviceRecognition = rec.supportsOnDeviceRecognition
    req.shouldReportPartialResults = false
    var text = "", err = ""
    let done = DispatchSemaphore(value: 0)
    var finished = false
    let task = rec.recognitionTask(with: req) { r, e in
        if let r = r, r.isFinal { text = r.bestTranscription.segments.map { String(format: "%@@%.2f-%.2f", $0.substring, $0.timestamp, $0.timestamp + $0.duration) }.joined(separator: " "); if !finished { finished = true; done.signal() } }
        else if let e = e { err = e.localizedDescription; if !finished { finished = true; done.signal() } }
    }
    if done.wait(timeout: .now() + 60) == .timedOut { task.cancel(); err = "timeout" }
    let o: [String: String] = ["file": f.deletingPathExtension().lastPathComponent, "text": text, "err": err]
    log(String(data: try! JSONSerialization.data(withJSONObject: o), encoding: .utf8)!)
}
log("{\"done\": true}")
exit(0)
