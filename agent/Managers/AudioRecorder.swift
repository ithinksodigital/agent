import AVFoundation

class AudioRecorder: ObservableObject {
    private var audioRecorder: AVAudioRecorder?
    @Published var audioFileURL: URL?

    func startRecording() {
        let audioSession = AVAudioSession.sharedInstance()

        do {
            try audioSession.setCategory(.playAndRecord, mode: .default)
            try audioSession.setActive(true)

            let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let fileURL = documentsDirectory.appendingPathComponent("\(UUID().uuidString).m4a")
            audioFileURL = fileURL

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 12000,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            audioRecorder = try AVAudioRecorder(url: fileURL, settings: settings)
            audioRecorder?.record()
        } catch {
            print("Nie udało się rozpocząć nagrywania: \(error.localizedDescription)")
        }
    }

    func stopRecording() {
        audioRecorder?.stop()
        audioRecorder = nil
    }

    func uploadAudioFile(to urlString: String, additionalData: [String: String] = [:], completion: @escaping (Result<String, Error>) -> Void) {
        guard let fileURL = audioFileURL else {
            completion(.failure(NSError(domain: "Brak pliku audio", code: 0, userInfo: nil)))
            return
        }

        let url = URL(string: urlString)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("454c341e-b59d-4681-ab2d-697b3a40e4e5", forHTTPHeaderField: "X-API-KEY")

        var body = Data()

        // Dodanie dodatkowych danych do body
        for (key, value) in additionalData {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        // Dodanie pliku audio do body
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"audio.m4a\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/m4a\r\n\r\n".data(using: .utf8)!)


        do {
            body.append(try Data(contentsOf: fileURL))
        } catch {
            completion(.failure(error))
            return
        }
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        // Wykonanie żądania
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "Brak danych z serwera", code: 0, userInfo: nil)))
                return
            }

            let responseString = String(data: data, encoding: .utf8) ?? "Brak odpowiedzi z serwera"
            completion(.success(responseString))
        }

        task.resume()
    }
}
