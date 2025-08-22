import SwiftUI

struct LoginView: View {
    @ObservedObject var vm: AuthViewModel

    var body: some View {
        VStack(spacing: 16) {
            Text("Sign in").font(.title)
            
            TextField("Username", text: $vm.username)
                .textContentType(.username)
                .keyboardType(.emailAddress) // or UIKeyboardType.emailAddress
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            SecureField("Password", text: $vm.password)
                .textContentType(.password)
                .textFieldStyle(RoundedBorderTextFieldStyle())

            Button("Login") {
                Task { await vm.login() }
            }
            .buttonStyle(.borderedProminent)
            
            if let e = vm.error {
                Text(e).foregroundStyle(.red)
            }
        }
        .padding()
    }
}
