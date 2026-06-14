import SwiftUI
import AVFoundation

struct ContentView: View {
   @StateObject private var audioRecorder = AudioRecorder()
   @State private var messages: [Message] = []
   @State private var isRecording = false
   @State private var isLoading = false
   @State private var userInput = ""
   
   @State private var conversationID: String? = nil // Przechowywanie conversation_id
   @State private var conversationExpirationDate: Date? = nil // Przechowywanie expiration_date
   @StateObject private var textToSpeech = TextToSpeech()
    @State private var audioLevel: CGFloat = 1.0


   private let baseURL = "http://192.168.1.105:5001"

   var body: some View {
       ZStack {
           if isRecording {
//               AudioWave()
//                          .frame(height: 100)
//                          .padding()

               PulsatingCircles(audioLevel: .constant(1.0), isRecording: $isRecording, size: 300)
                   .edgesIgnoringSafeArea(.all)
           }

           VStack(spacing: 20) {
               Spacer()

               ScrollViewReader { proxy in
                   ScrollView {
                       VStack(alignment: .leading, spacing: 10) {
                           ForEach(messages) { message in
                               messageBubble(for: message)
                                   .id(message.id)
                           }

                           if isLoading {
                               HStack {
                                   Spacer()
                                   TypingIndicator()

//                                   ProgressView()
//                                       .progressViewStyle(CircularProgressViewStyle())
                                   Spacer()
                               }
                               .padding()
                               .id("loader")
                           }
                       }
                   }
                   .onChange(of: isLoading) { loading in
                       if loading {
                           withAnimation {
                               proxy.scrollTo("loader", anchor: .bottom)
                           }
                       }
                   }
                   .onChange(of: messages) { _ in
                       if let lastMessage = messages.last {
                           withAnimation {
                               proxy.scrollTo(lastMessage.id, anchor: .bottom)
                           }
                       }
                   }
                   .frame(maxHeight: .infinity)
               }

               Spacer()

               // Kontrolki odtwarzania
               // Dynamiczne kontrolki odczytu
               if textToSpeech.isSpeaking || textToSpeech.isPaused {
                   HStack {
                       Button(action: {
                           textToSpeech.stopSpeaking()
                       }) {
                           Image(systemName: "stop.circle")
                               .font(.title)
                               .foregroundColor(.red)
                       }

                       Button(action: {
                           textToSpeech.togglePlayPause()
                       }) {
                           Image(systemName: textToSpeech.isPaused ? "play.circle" : "pause.circle")
                               .font(.title)
                               .foregroundColor(textToSpeech.isPaused ? .green : .yellow)
                       }
                   }
                   .padding()
               }

               HStack {
                   TextField("Wpisz wiadomość...", text: $userInput)
                       .padding(.horizontal, 12)
                       .padding(.vertical, 12)
                       // Dodajemy extra odstęp z prawej, aby tekst nie nachodził na ikonę
                       .padding(.trailing, 30)
                       .background(Color(UIColor.systemGray5))
                       .cornerRadius(20)
                       .overlay(
                           HStack {
                               Spacer()
                               Button(action: {
                                     toggleRecording()
                                 }) {
                                     Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                         .font(.largeTitle)
                                         .foregroundColor(isRecording ? .red : .blue)
                                 }
                                .padding(.trailing, 10)

                    
                               
//                               Button(action: sendText) {
//                                   Image(systemName: "paperplane.fill")
//                                       .font(.title2)
//                                       .foregroundColor(userInput.isEmpty ? Color.gray : Color.blue)
//                               }
//                               .padding(.trailing, 10)
//                               .disabled(userInput.isEmpty)
                           }
                       )
                       .padding(.horizontal, 10)
                       .onSubmit(sendText)
//
//                   Button(action: {
//                       if isRecording {
//                           audioRecorder.stopRecording()
//                           isRecording = false
//                           sendAudio()
//                       } else {
//                           audioRecorder.startRecording()
//                           isRecording = true
//                       }
//                   }) {
//                       Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle.fill")
//                           .font(.title2)
//                           .frame(width: 44, height: 44)
//                           .background(isRecording ? Color.red : Color.green)
//                           .foregroundColor(.white)
//                           .clipShape(Circle())
//                   }
               }

               Text("© 2024 ithinkso.digital")
                   .font(.footnote)
                   .foregroundColor(Color.gray)
                   .padding(.top, 10)
                   .padding(.bottom, 5)
           }
           .padding()
       }
       .background(Color(UIColor.systemGroupedBackground))
   }

   private func sendAudio() {
       guard let fileURL = audioRecorder.audioFileURL else {
           print("Brak pliku audio do wysłania.")
           return
       }

       print("Rozpoczynam wysyłanie audio...")
       isLoading = true

       var formData: [String: String] = [:]

       // Debugowanie: sprawdź warunki dla conversation_id
       if let conversationID = conversationID {
           if conversationExpirationDate == nil {
               print("conversation_id: \(conversationID) zostanie wysłany (expirationDate: nil).")
               formData["conversation_id"] = conversationID
           } else if conversationExpirationDate! > Date() {
               print("conversation_id: \(conversationID) zostanie wysłany (expirationDate: \(conversationExpirationDate!)).")
               formData["conversation_id"] = conversationID
           } else {
               print("conversation_id: \(conversationID) NIE zostanie wysłany, ponieważ expirationDate wygasło (\(conversationExpirationDate!)).")
           }
       } else {
           print("conversation_id jest nil, nie zostanie wysłany.")
       }

       let audioURL = "\(baseURL)/audio"
       audioRecorder.uploadAudioFile(to: audioURL, additionalData: formData) { result in
           DispatchQueue.main.async {
               isLoading = false
               switch result {
               case .success(let responseJSON):
                   processResponse(responseJSON)
               case .failure(let error):
                   messages.append(Message(sender: "error", message: "Błąd: \(error.localizedDescription)"))
               }
           }
       }
   }

   private func sendText() {
       guard !userInput.isEmpty else {
           print("Pole tekstowe jest puste, anulowano wysyłanie.")
           return
       }

       print("Rozpoczynam wysyłanie tekstu...")
       isLoading = true

       let textURL = "\(baseURL)/text"
       var request = URLRequest(url: URL(string: textURL)!)
       request.httpMethod = "POST"
       request.setValue("application/json", forHTTPHeaderField: "Content-Type")
       request.setValue("454c341e-b59d-4681-ab2d-697b3a40e4e5", forHTTPHeaderField: "X-API-KEY") // Dodanie klucza API do nagłówków



       var json: [String: Any] = ["message": userInput]

       // Debugowanie: sprawdź warunki dla conversation_id
       if let conversationID = conversationID {
           if conversationExpirationDate == nil {
               print("conversation_id: \(conversationID) zostanie wysłany (expirationDate: nil).")
               json["conversation_id"] = conversationID
           } else if conversationExpirationDate! > Date() {
               print("conversation_id: \(conversationID) zostanie wysłany (expirationDate: \(conversationExpirationDate!)).")
               json["conversation_id"] = conversationID
           } else {
               print("conversation_id: \(conversationID) NIE zostanie wysłany, ponieważ expirationDate wygasło (\(conversationExpirationDate!)).")
           }
       } else {
           print("conversation_id jest nil, nie zostanie wysłany.")
       }

       let jsonData = try! JSONSerialization.data(withJSONObject: json)

       URLSession.shared.uploadTask(with: request, from: jsonData) { data, response, error in
           DispatchQueue.main.async {
               isLoading = false
               if let error = error {
                   self.messages.append(Message(sender: "error", message: "Błąd: \(error.localizedDescription)"))
                   return
               }

               if let data = data, let responseJSON = String(data: data, encoding: .utf8) {
                   processResponse(responseJSON)
               }
           }
       }.resume()

       userInput = ""
   }
    private func toggleRecording() {
           if isRecording {
               audioRecorder.stopRecording()
               print("Zatrzymano nagrywanie...")
               sendAudio()
           } else {
               audioRecorder.startRecording()
               print("Rozpoczęto nagrywanie...")
           }
           isRecording.toggle()
       }
    private func processResponse(_ responseJSON: String) {
        let data = Data(responseJSON.utf8)
        do {
            if let jsonObject = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                print("Odpowiedź JSON: \(jsonObject)")

                // Debug: Sprawdź, czy serwer zwraca conversation_id
                if let newConversationID = jsonObject["conversation_id"] as? String {
                    conversationID = newConversationID
                    print("Zaktualizowano conversation_id: \(newConversationID)")
                } else {
                    print("Brak conversation_id w odpowiedzi serwera.")
                }

                // Debug: Sprawdź, czy serwer zwraca expiration_date
                if let expirationDateString = jsonObject["conversation_expiration_date"] as? String {
                    let sanitizedExpirationDateString = String(expirationDateString.split(separator: ".").first!) + "Z"
                    if let expirationDate = ISO8601DateFormatter().date(from: sanitizedExpirationDateString) {
                        conversationExpirationDate = expirationDate
                        print("Zaktualizowano expirationDate: \(expirationDate)")
                    } else {
                        print("Nie udało się sparsować expirationDate: \(sanitizedExpirationDateString)")
                    }
                } else {
                    print("Brak conversation_expiration_date w odpowiedzi serwera.")
                }

                // Aktualizacja wiadomości
                if let newMessages = parseMessages(from: jsonObject) {
                    messages.append(contentsOf: newMessages)

                    // Odczyt wiadomości od AI
                    if let source = jsonObject["source"] as? String, source == "audio" {
                        
                        for message in newMessages {
                            if message.sender == "ai" {
                                textToSpeech.speak(message.message)
                            }
                        }
                    }
                }
            } else {
                print("Nieprawidłowy format JSON.")
                messages.append(Message(sender: "error", message: "Błąd: Nieprawidłowy format odpowiedzi serwera"))
            }
        } catch {
            print("Błąd dekodowania JSON: \(error.localizedDescription)")
            messages.append(Message(sender: "error", message: "Błąd dekodowania odpowiedzi serwera"))
        }
    }
    
//   private func processResponse(_ responseJSON: String) {
//       let data = Data(responseJSON.utf8)
//       do {
//           if let jsonObject = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
//               print("Odpowiedź JSON: \(jsonObject)")
//
//               // Debug: Sprawdź, czy serwer zwraca conversation_id
//               if let newConversationID = jsonObject["conversation_id"] as? String {
//                   conversationID = newConversationID
//                   print("Zaktualizowano conversation_id: \(newConversationID)")
//               } else {
//                   print("Brak conversation_id w odpowiedzi serwera.")
//               }
//
//               // Debug: Sprawdź, czy serwer zwraca expiration_date
//               if let expirationDateString = jsonObject["conversation_expiration_date"] as? String {
//                   // Usuń nadmiarowe cyfry w części sekundy, jeśli istnieją
//                   let sanitizedExpirationDateString = String(expirationDateString.split(separator: ".").first!) + "Z"
//
//                   if let expirationDate = ISO8601DateFormatter().date(from: sanitizedExpirationDateString) {
//                       conversationExpirationDate = expirationDate
//                       print("Zaktualizowano expirationDate: \(expirationDate)")
//                   } else {
//                       print("Nie udało się sparsować expirationDate: \(sanitizedExpirationDateString)")
//                   }
//               } else {
//                   print("Brak conversation_expiration_date w odpowiedzi serwera.")
//               }
//
//               // Aktualizacja wiadomości
//               if let newMessages = parseMessages(from: jsonObject) {
//                   messages.append(contentsOf: newMessages)
//               }
//           } else {
//               print("Nieprawidłowy format JSON.")
//               messages.append(Message(sender: "error", message: "Błąd: Nieprawidłowy format odpowiedzi serwera"))
//           }
//       } catch {
//           print("Błąd dekodowania JSON: \(error.localizedDescription)")
//           messages.append(Message(sender: "error", message: "Błąd dekodowania odpowiedzi serwera"))
//       }
//   }
    
    struct AudioWave: View {
        @State private var heights: [CGFloat] = Array(repeating: 10, count: 10)

        var body: some View {
            HStack(spacing: 4) {
                ForEach(0..<heights.count, id: \.self) { index in
                    Capsule()
                        .frame(width: 5, height: heights[index])
                        .foregroundColor(.blue)
                }
            }
            .onAppear {
                startAnimating()
            }
        }

        private func startAnimating() {
            Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
                withAnimation(.easeInOut(duration: 0.2)) {
                    for i in 0..<heights.count {
                        heights[i] = CGFloat.random(in: 10...100)
                    }
                }
            }
        }
    }
    
    
   private func parseMessages(from jsonObject: [String: Any]) -> [Message]? {
       guard let messageArray = jsonObject["messages"] as? [[String: String]] else { return nil }
       return messageArray.compactMap { message in
           if let userMessage = message["user"] {
               return Message(sender: "user", message: userMessage)
           }
           if let aiMessage = message["ai"] {
               return Message(sender: "ai", message: aiMessage)
           }
           return nil
       }
   }
    


    class TextToSpeech: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
        private let synthesizer = AVSpeechSynthesizer()
        @Published var isSpeaking = false
        @Published var isPaused = false

        override init() {
            super.init()
            synthesizer.delegate = self
        }

        func speak(_ text: String) {
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: "pl-PL")
            utterance.rate = 0.5
            synthesizer.speak(utterance)
            isSpeaking = true
            isPaused = false
        }

        func stopSpeaking() {
            synthesizer.stopSpeaking(at: .immediate)
            isSpeaking = false
            isPaused = false
        }

        func togglePlayPause() {
            if isPaused {
                synthesizer.continueSpeaking()
                isSpeaking = true
                isPaused = false
            } else if synthesizer.isSpeaking {
                synthesizer.pauseSpeaking(at: .immediate)
                isPaused = true
            }
        }

        // MARK: - AVSpeechSynthesizerDelegate Methods

        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
            // Odczyt zakończony
            DispatchQueue.main.async {
                self.isSpeaking = false
                self.isPaused = false
            }
        }

        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
            // Odczyt anulowany
            DispatchQueue.main.async {
                self.isSpeaking = false
                self.isPaused = false
            }
        }
    }
    @ViewBuilder
    private func messageBubble(for message: Message) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.sender == "ai" {
                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundColor(.blue)
            } else if message.sender == "error" {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.red) // Kolor błędu
            } else {
                Spacer()
            }

            Text(message.message)
                .padding()
                .background(
                    ChatBubble(isFromUser: message.sender == "user")
                        .fill(
                            message.sender == "user" ? Color.green.opacity(0.3) :
                            message.sender == "ai" ? Color.blue.opacity(0.3) :
                            Color.red.opacity(0.3) // Kolor dla błędu
                        )
                )
                .foregroundColor(Color.primary)

            if message.sender == "user" {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 45))
                    .foregroundColor(.green)
            } else {
                Spacer()
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 10)
    }

}

