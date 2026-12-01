// Windows-only child-window host. Uses documented WebView2 COM interfaces.
// No scripts injected, host objects exposed, DOM extraction, or model downloads.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#define _WIN32_WINNT 0x0A00
#define WINVER 0x0A00
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <shellapi.h>
#include <shlwapi.h>
#include <WebView2.h>
#include "webview_guids.h"
#include <atomic>
#include <functional>
#include <string>
#include <vector>
#include <sstream>
#include <algorithm>

static SOCKET channel = INVALID_SOCKET;
static HWND parent_window = nullptr, child = nullptr;
static DWORD parent_pid = 0;
static HANDLE parent_process = nullptr;
static ICoreWebView2Environment* environment = nullptr;
static ICoreWebView2Controller* controller = nullptr;
static ICoreWebView2* web = nullptr;
static std::vector<IUnknown*> callbacks;
static std::string incoming, outgoing, test_origin;
static bool loading = false, closing = false, ready = false;
static std::wstring initial_url;
static std::wstring capture_directory;

static std::string utf8(const std::wstring& s) {
    if (s.empty()) return {};
    int n = WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0, nullptr, nullptr);
    std::string result(n, 0);
    WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), result.data(), n, nullptr, nullptr);
    return result;
}
static std::wstring wide(const std::string& s) {
    if (s.empty()) return {};
    int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s.data(), (int)s.size(), nullptr, 0);
    std::wstring result(n, 0);
    MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s.data(), (int)s.size(), result.data(), n);
    return result;
}
static std::string clean(std::string s, size_t limit = 8192) {
    if (s.size() > limit) {
        while (limit > 0 && ((unsigned char)s[limit] & 0xc0) == 0x80) --limit;
        s.resize(limit);
    }
    for (char& c : s) if ((unsigned char)c < 32 || c == 127) c = ' ';
    return s;
}
static void emit(const std::string& line) {
    if (outgoing.size() + line.size() > 65536) { closing = true; return; }
    outgoing += line + "\n";
}
static void error(const std::string& message) { emit("error\t" + clean(message)); }
static bool safe_url(const std::string& url) {
    if (url.empty() || url.size() > 8192 || clean(url) != url || url.find('\\') != std::string::npos) return false;
    if (url.rfind("https://", 0) == 0) {
        auto end = url.find_first_of("/?#", 8);
        auto authority = url.substr(8, end == std::string::npos ? end : end - 8);
        return !authority.empty() && authority.find('@') == std::string::npos;
    }
    return !test_origin.empty() && url.rfind(test_origin + "/", 0) == 0;
}
template<class Interface, class... Args>
class Callback final : public Interface {
    std::atomic<ULONG> refs{1};
    std::function<HRESULT(Args...)> fn;
public:
    explicit Callback(std::function<HRESULT(Args...)> f) : fn(std::move(f)) {}
    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID id, void** out) override {
        if (!out) return E_POINTER;
        *out = nullptr;
        if (IsEqualIID(id, IID_IUnknown) || IsEqualIID(id, interface_id<Interface>())) { *out = static_cast<Interface*>(this); AddRef(); return S_OK; }
        return E_NOINTERFACE;
    }
    ULONG STDMETHODCALLTYPE AddRef() override { return ++refs; }
    ULONG STDMETHODCALLTYPE Release() override { ULONG n = --refs; if (!n) delete this; return n; }
    HRESULT STDMETHODCALLTYPE Invoke(Args... args) override {
        try { return fn(args...); } catch (...) { error("Browser callback failed."); return E_FAIL; }
    }
};
template<class Interface, class... Args, class Fn>
static Interface* callback(Fn fn) {
    auto* value = new Callback<Interface, Args...>(fn); callbacks.push_back(value); return value;
}
static std::string source() {
    LPWSTR value = nullptr;
    if (!web || FAILED(web->get_Source(&value))) return {};
    std::string out = value ? utf8(value) : ""; CoTaskMemFree(value); return out;
}
static std::string title() {
    LPWSTR value = nullptr;
    if (!web || FAILED(web->get_DocumentTitle(&value))) return {};
    std::string out = value ? utf8(value) : ""; CoTaskMemFree(value); return clean(out, 512);
}
static void report_page() { emit("page\t" + clean(source()) + "\t" + title()); }
static void navigate(const std::string& url) {
    if (!safe_url(url)) { error("Only HTTPS website navigation is supported."); return; }
    if (web) web->Navigate(wide(url).c_str()); else initial_url = wide(url);
}
static void bounds(int x, int y, int width, int height, bool visible) {
    if (!child || !controller) return;
    // Coordinates are already in the native parent's client space. Using screen
    // coordinates here double-subtracted the window position under Godot stretch.
    MoveWindow(child, x, y, std::clamp(width, 1, 12000), std::clamp(height, 1, 12000), TRUE);
    RECT rect; GetClientRect(child, &rect);
    controller->put_Bounds(rect); controller->NotifyParentWindowPositionChanged();
    controller->put_IsVisible(visible); ShowWindow(child, visible ? SW_SHOWNA : SW_HIDE);
    emit(std::string("visibility\t") + (IsWindowVisible(child) ? "1" : "0"));
}
static void command(const std::string& line) {
    if (line == "close") { closing = true; return; }
    if (line.rfind("bounds\t", 0) == 0) {
        std::istringstream in(line.substr(7)); int x, y, w, h, visible;
        if (in >> x >> y >> w >> h >> visible) bounds(x, y, w, h, visible != 0);
        return;
    }
    if (line.rfind("navigate\t", 0) == 0) { navigate(line.substr(9)); return; }
    if (!ready || !web) return;
    if (line.rfind("capture\t", 0) == 0 && !test_origin.empty()) {
        auto name = line.substr(8);
        if (name.empty() || name.size() > 80 || name.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789-_.") != std::string::npos || name.find("..") != std::string::npos) return;
        auto path = capture_directory + L"\\" + wide(name);
        IStream* stream = nullptr;
        if (FAILED(SHCreateStreamOnFileEx(path.c_str(), STGM_CREATE | STGM_WRITE | STGM_SHARE_EXCLUSIVE, FILE_ATTRIBUTE_NORMAL, TRUE, nullptr, &stream))) { error("Native fixture capture could not open."); return; }
        HRESULT hr = web->CapturePreview(COREWEBVIEW2_CAPTURE_PREVIEW_IMAGE_FORMAT_PNG, stream,
            callback<ICoreWebView2CapturePreviewCompletedHandler, HRESULT>([stream](HRESULT result) { stream->Release(); emit(SUCCEEDED(result) ? "captured" : "error\tNative fixture capture failed."); return S_OK; }));
        if (FAILED(hr)) { stream->Release(); error("Native fixture capture could not start."); }
        return;
    }
    if (line == "back") web->GoBack();
    else if (line == "forward") web->GoForward();
    else if (line == "reload") web->Reload();
    else if (line == "stop") web->Stop();
    else if (line == "focus\t1" || line == "focus\t0") {
        // User-requested local presentation only. No page text or links returned.
        const wchar_t* script = line.back() == '1' ? LR"JS((() => {
          if (location.hostname !== 'sketchfab.com') return 'No tested focus layout for this website. Its normal page is unchanged.';
          const old = document.getElementById('has-user-focus'); if (old) old.remove();
          const frame = [...document.querySelectorAll('iframe')].find(f => { try { const u = new URL(f.src); return u.hostname === 'sketchfab.com' && /^\/models\/[a-f0-9]{32}\/embed/.test(u.pathname); } catch (_) { return false; } });
          if (!frame) return 'No recognized embedded model viewer here. Login and access-check pages are unchanged.';
          frame.dataset.hasUserFocus = '1';
          const style = document.createElement('style'); style.id = 'has-user-focus';
          style.textContent = 'iframe[data-has-user-focus="1"] { position:fixed!important;inset:0!important;width:100vw!important;height:100vh!important;z-index:2147483646!important;border:0!important }';
          document.head.appendChild(style); return 'Focused the embedded viewer. Turn Focus preview off to restore the page.';
        })())JS" : LR"JS((() => { document.getElementById('has-user-focus')?.remove(); return 'Normal website layout restored.'; })())JS";
        web->ExecuteScript(script, callback<ICoreWebView2ExecuteScriptCompletedHandler, HRESULT, LPCWSTR>(
            [](HRESULT result, LPCWSTR) { if (FAILED(result)) error("Website focus layout was unavailable."); else emit("focus\tFocus layout requested. It applies only to a recognized Sketchfab iframe; other pages remain unchanged."); return S_OK; }));
    }
    else if (line == "use") {
        auto url = source();
        if (loading || !safe_url(url)) error("Wait for a supported website page to finish loading.");
        else emit("used\t" + clean(url) + "\t" + title());
    }
}
static void tick() {
    if (!IsWindow(parent_window) || !parent_process || WaitForSingleObject(parent_process, 0) != WAIT_TIMEOUT) closing = true;
    static RECT last_parent{}; RECT parent_rect{};
    if (controller && GetWindowRect(parent_window, &parent_rect) && !EqualRect(&last_parent, &parent_rect)) {
        last_parent = parent_rect; controller->NotifyParentWindowPositionChanged();
    }
    if (!outgoing.empty()) {
        int n = send(channel, outgoing.data(), (int)outgoing.size(), 0);
        if (n > 0) outgoing.erase(0, n);
        else if (WSAGetLastError() != WSAEWOULDBLOCK) closing = true;
    }
    char data[4096];
    for (int i = 0; i < 16; ++i) {
        int n = recv(channel, data, sizeof(data), 0);
        if (n == 0) { closing = true; break; }
        if (n < 0) { if (WSAGetLastError() != WSAEWOULDBLOCK) closing = true; break; }
        incoming.append(data, n);
        if (incoming.size() > 65536) { closing = true; break; }
        size_t end;
        while ((end = incoming.find('\n')) != std::string::npos) { auto line = incoming.substr(0, end); incoming.erase(0, end + 1); command(line); }
    }
}
static HRESULT controller_created(HRESULT result, ICoreWebView2Controller* value) {
    if (FAILED(result) || !value) { error("Could not create the installed WebView2 controller."); return S_OK; }
    controller = value; controller->AddRef();
    controller->get_CoreWebView2(&web);
    if (!web) { error("WebView2 returned no browser."); return S_OK; }
    ICoreWebView2_4* downloads = nullptr;
    if (FAILED(web->QueryInterface(interface_id<ICoreWebView2_4>(), (void**)&downloads))) {
        error("WebView2 is too old to disable downloads. Browser unavailable."); return S_OK;
    }
    EventRegistrationToken token;
    downloads->add_DownloadStarting(callback<ICoreWebView2DownloadStartingEventHandler, ICoreWebView2*, ICoreWebView2DownloadStartingEventArgs*>(
        [](auto*, auto* args) { args->put_Cancel(TRUE); args->put_Handled(TRUE); error("Downloads are disabled in discovery. Use the source website in your default browser for retrieval."); return S_OK; }), &token);
    downloads->Release();
    ICoreWebView2_18* external = nullptr;
    if (FAILED(web->QueryInterface(interface_id<ICoreWebView2_18>(), (void**)&external))) {
        error("WebView2 is too old to control external application links. Browser unavailable."); return S_OK;
    }
    external->add_LaunchingExternalUriScheme(callback<ICoreWebView2LaunchingExternalUriSchemeEventHandler, ICoreWebView2*, ICoreWebView2LaunchingExternalUriSchemeEventArgs*>(
        [](auto*, auto* args) { args->put_Cancel(TRUE); error("External application launches are disabled in discovery."); return S_OK; }), &token);
    external->Release();
    web->add_NavigationStarting(callback<ICoreWebView2NavigationStartingEventHandler, ICoreWebView2*, ICoreWebView2NavigationStartingEventArgs*>(
        [](auto*, auto* args) {
            LPWSTR uri = nullptr; args->get_Uri(&uri); std::string url = uri ? utf8(uri) : ""; CoTaskMemFree(uri);
            if (!safe_url(url)) { args->put_Cancel(TRUE); error("Blocked a non-HTTPS or external-application link."); }
            else { loading = true; emit("loading\t1"); }
            return S_OK;
        }), &token);
    web->add_NavigationCompleted(callback<ICoreWebView2NavigationCompletedEventHandler, ICoreWebView2*, ICoreWebView2NavigationCompletedEventArgs*>(
        [](auto*, auto* args) { loading = false; emit("loading\t0"); BOOL success = FALSE; args->get_IsSuccess(&success); report_page(); if (!success) error("The website did not finish loading. Retry or open it in your default browser."); return S_OK; }), &token);
    web->add_SourceChanged(callback<ICoreWebView2SourceChangedEventHandler, ICoreWebView2*, ICoreWebView2SourceChangedEventArgs*>(
        [](auto*, auto*) { report_page(); return S_OK; }), &token);
    web->add_DocumentTitleChanged(callback<ICoreWebView2DocumentTitleChangedEventHandler, ICoreWebView2*, IUnknown*>(
        [](auto*, auto*) { report_page(); return S_OK; }), &token);
    web->add_NewWindowRequested(callback<ICoreWebView2NewWindowRequestedEventHandler, ICoreWebView2*, ICoreWebView2NewWindowRequestedEventArgs*>(
        [](auto*, auto* args) { args->put_Handled(TRUE); BOOL user = FALSE; args->get_IsUserInitiated(&user); LPWSTR uri = nullptr; args->get_Uri(&uri); auto url = uri ? utf8(uri) : ""; CoTaskMemFree(uri); if (user) navigate(url); else error("An automatic popup was blocked."); return S_OK; }), &token);
    web->add_PermissionRequested(callback<ICoreWebView2PermissionRequestedEventHandler, ICoreWebView2*, ICoreWebView2PermissionRequestedEventArgs*>(
        [](auto*, auto* args) { args->put_State(COREWEBVIEW2_PERMISSION_STATE_DENY); error("Device, location and notification permissions are disabled in discovery."); return S_OK; }), &token);
    ICoreWebView2Settings* settings = nullptr;
    if (SUCCEEDED(web->get_Settings(&settings))) { settings->put_AreDevToolsEnabled(FALSE); settings->put_IsStatusBarEnabled(FALSE); settings->put_AreHostObjectsAllowed(FALSE); settings->put_IsWebMessageEnabled(FALSE); settings->Release(); }
    controller->put_IsVisible(FALSE);
    ready = true; emit("ready");
    if (!initial_url.empty() && initial_url != L"about:blank") web->Navigate(initial_url.c_str());
    return S_OK;
}
int WINAPI wWinMain(HINSTANCE instance, HINSTANCE, PWSTR, int) {
    int argc = 0; LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (!argv || (argc != 8 && argc != 9)) return 2;
    parent_window = (HWND)(uintptr_t)_wcstoui64(argv[1], nullptr, 10);
    parent_pid = wcstoul(argv[2], nullptr, 10);
    int port = _wtoi(argv[3]); std::string secret = utf8(argv[4]);
    std::wstring loader_path = argv[5], profile_path = argv[6]; initial_url = argv[7];
    capture_directory = profile_path.substr(0, profile_path.find_last_of(L"\\/"));
    if (argc == 9) test_origin = utf8(argv[8]);
    if (!test_origin.empty()) {
        const std::string prefix = "http://127.0.0.1:";
        if (test_origin.rfind(prefix, 0) != 0 || test_origin.size() > prefix.size() + 5 || test_origin.size() <= prefix.size()) return 2;
        for (char c : test_origin.substr(prefix.size())) if (c < '0' || c > '9') return 2;
    }
    LocalFree(argv);
    DWORD actual_pid = 0; GetWindowThreadProcessId(parent_window, &actual_pid);
    if (!IsWindow(parent_window) || actual_pid != parent_pid || port < 1 || port > 65535 || secret.size() != 64) return 3;
    parent_process = OpenProcess(SYNCHRONIZE, FALSE, parent_pid);
    if (!parent_process) return 4;
    WSADATA ws; if (WSAStartup(MAKEWORD(2, 2), &ws)) return 5;
    channel = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    sockaddr_in address{}; address.sin_family = AF_INET; address.sin_port = htons((u_short)port); inet_pton(AF_INET, "127.0.0.1", &address.sin_addr);
    if (connect(channel, (sockaddr*)&address, sizeof(address)) != 0) return 6;
    u_long nonblocking = 1; ioctlsocket(channel, FIONBIO, &nonblocking);
    emit("hello\t" + secret);
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    HRESULT hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    if (FAILED(hr)) { error("Browser COM initialization failed."); tick(); return 7; }
    child = CreateWindowExW(0, L"STATIC", L"HAS website preview", WS_CHILD | WS_CLIPSIBLINGS | WS_CLIPCHILDREN, 0, 0, 1, 1, parent_window, nullptr, instance, nullptr);
    HMODULE loader = LoadLibraryExW(loader_path.c_str(), nullptr, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
    using CreateEnvironment = HRESULT(STDAPICALLTYPE*)(PCWSTR, PCWSTR, ICoreWebView2EnvironmentOptions*, ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler*);
    auto create = loader ? (CreateEnvironment)GetProcAddress(loader, "CreateCoreWebView2EnvironmentWithOptions") : nullptr;
    if (!create) error("Microsoft's native WebView2 loader is unavailable.");
    else {
        hr = create(nullptr, profile_path.c_str(), nullptr, callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler, HRESULT, ICoreWebView2Environment*>(
            [](HRESULT result, auto* value) { if (FAILED(result) || !value) { error("WebView2 Runtime is unavailable or its profile could not open. Use your default browser."); return S_OK; } environment = value; environment->AddRef(); return environment->CreateCoreWebView2Controller(child, callback<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler, HRESULT, ICoreWebView2Controller*>(controller_created)); }));
        if (FAILED(hr)) error("Could not start the installed WebView2 Runtime.");
    }
    MSG message;
    while (!closing) {
        while (PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE)) { if (message.message == WM_QUIT) closing = true; TranslateMessage(&message); DispatchMessageW(&message); }
        tick(); MsgWaitForMultipleObjects(0, nullptr, FALSE, 16, QS_ALLINPUT);
    }
    if (controller) controller->Close();
    if (web) web->Release();
    if (controller) controller->Release();
    if (environment) environment->Release();
    for (auto* item : callbacks) item->Release();
    if (child) DestroyWindow(child);
    CoUninitialize(); if (loader) FreeLibrary(loader);
    closesocket(channel); WSACleanup(); CloseHandle(parent_process);
    return 0;
}
