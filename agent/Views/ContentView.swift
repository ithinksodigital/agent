import SwiftUI

struct ContentView: View {
   @StateObject private var audioRecorder = AudioRecorder()
   @State private var messages: [Message] = []
   @State private var isRecording = false
   @State private var isLoading = false
   @State private var userInput = ""
   
   @State private var conversationID: String? = nil // Przechowywanie conversation_id
   @State private var conversationExpirationDate: Date? = nil // Przechowywanie expiration_date

   private let baseURL = "https://ccf6-83-9-129-181.ngrok-free.app"

   var body: some View {
       ZStack {
           if isRecording {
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
                               Button(action: sendText) {
                                   Image(systemName: "paperplane.fill")
                                       .font(.title2)
                                       .foregroundColor(userInput.isEmpty ? Color.gray : Color.blue)
                               }
                               .padding(.trailing, 10)
                               .disabled(userInput.isEmpty)
                           }
                       )
                       .padding(.horizontal, 10)
                       .onSubmit(sendText)

                   Button(action: {
                       if isRecording {
                           audioRecorder.stopRecording()
                           isRecording = false
                           sendAudio()
                       } else {
                           audioRecorder.startRecording()
                           isRecording = true
                       }
                   }) {
                       Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle.fill")
                           .font(.title2)
                           .frame(width: 44, height: 44)
                           .background(isRecording ? Color.red : Color.green)
                           .foregroundColor(.white)
                           .clipShape(Circle())
                   }
               }

               Text("© 2024 its.digital with ❤️ driven with AI")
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
                   // Usuń nadmiarowe cyfry w części sekundy, jeśli istnieją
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
   @ViewBuilder
   private func messageBubble(for message: Message) -> some View {
       HStack(alignment: .bottom, spacing: 8) {
           if message.sender == "ai" {
               Image(systemName: "sparkles")
                   .font(.system(size: 40)) // Zwiększona wielkość
                   .foregroundColor(.blue)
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
                           Color.red.opacity(0.3)
                       )
               )
               .foregroundColor(Color.primary)
           
           if message.sender == "user" {
               Image(systemName: "person.crop.circle.fill")
                   .font(.system(size: 45)) // Również zwiększona wielkość
                   .foregroundColor(.green)
           } else {
               Spacer()
           }
       }
       .padding(.vertical, 4)
       .padding(.horizontal, 10)
   }

}

