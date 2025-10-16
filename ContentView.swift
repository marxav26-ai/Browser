import SwiftUI
import WebKit

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var selectedFile: String? = nil
    @State private var htmlFiles: [String] = []
    @State private var htmlContent: String = ""
    @State private var showingSidebar = true
    @AppStorage("lastSelectedFile") private var lastSelectedFile: String = ""
    
    var body: some View {
        NavigationSplitView(sidebar: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("HTML Files")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding()
                .background(Color(UIColor.systemGray6))
                
                List(htmlFiles, id: \.self, selection: $selectedFile) { fileName in
                    HStack {
                        Image(systemName: "doc.text")
                            .foregroundColor(.blue)
                        Text(fileName)
                            .font(.body)
                        Spacer()
                    }
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                }
                .listStyle(SidebarListStyle())
                
                Spacer()
                
                HStack {
                    Button(action: refreshFiles) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Refresh")
                        }
                    }
                    .buttonStyle(BorderedButtonStyle())
                    Spacer()
                }
                .padding()
            }
        }, detail: {
            ZStack {
                if let selectedFile = selectedFile {
                    VStack(spacing: 0) {
                        HStack {
                            Text(selectedFile)
                                .font(.title2)
                                .fontWeight(.medium)
                            Spacer()
                            Button("Reload") {
                                loadHTMLContent(fileName: selectedFile)
                            }
                            .buttonStyle(BorderedButtonStyle())
                        }
                        .padding()
                        .background(Color(UIColor.systemGray6))
                        
                        WebView(htmlContent: htmlContent)
                    }
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("Select an HTML file")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Choose an HTML file from the sidebar to preview it")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        })
        .navigationSplitViewStyle(.balanced)
        .onAppear {
            loadHTMLFiles()
            restoreLastSelection()
        }
        .onChange(of: selectedFile) { _, newFile in
            if let fileName = newFile {
                loadHTMLContent(fileName: fileName)
                saveSelection(fileName: fileName)
            }
        }
    }
    
    private func loadHTMLFiles() {
        guard let resourcePath = Bundle.main.resourcePath else {
            print("Could not find resource path")
            return
        }
        
        do {
            let files = try FileManager.default.contentsOfDirectory(atPath: resourcePath)
            htmlFiles = files.filter { $0.lowercased().hasSuffix(".html") }.sorted()
        } catch {
            print("Error loading HTML files: \(error)")
            htmlFiles = []
        }
    }
    
    private func restoreLastSelection() {
        // Try to restore the last selected file
        if !lastSelectedFile.isEmpty && htmlFiles.contains(lastSelectedFile) {
            selectedFile = lastSelectedFile
        } else if let firstFile = htmlFiles.first {
            // Fall back to first file if saved selection doesn't exist
            selectedFile = firstFile
        }
    }
    
    private func saveSelection(fileName: String) {
        lastSelectedFile = fileName
    }
    
    private func refreshFiles() {
        let currentSelection = selectedFile
        loadHTMLFiles()
        
        // Try to restore the previous selection if it still exists
        if let current = currentSelection, htmlFiles.contains(current) {
            selectedFile = current
        } else if let firstFile = htmlFiles.first {
            selectedFile = firstFile
        }
    }
    
    private func loadHTMLContent(fileName: String) {
        guard let path = Bundle.main.path(forResource: fileName.replacingOccurrences(of: ".html", with: ""), ofType: "html") else {
            htmlContent = "<html><body><h1>File not found</h1><p>Could not load \(fileName)</p></body></html>"
            return
        }
        
        do {
            let content = try String(contentsOfFile: path, encoding: .utf8)
            htmlContent = content
        } catch {
            htmlContent = "<html><body><h1>Error loading file</h1><p>\(error.localizedDescription)</p></body></html>"
        }
    }
}

struct WebView: UIViewRepresentable {
    let htmlContent: String
    
    func makeUIView(context: Context) -> WKWebView {
        // Create configuration with JavaScript enabled
        let config = WKWebViewConfiguration()
        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true
        config.defaultWebpagePreferences = preferences
        config.allowsInlineMediaPlayback = true
        
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        
        // Set a desktop Safari user agent - Google is less restrictive with desktop
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Safari/605.1.15"
        
        return webView
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString(htmlContent, baseURL: Bundle.main.resourceURL)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            print("Web view failed to load: \(error.localizedDescription)")
        }
    }
}
