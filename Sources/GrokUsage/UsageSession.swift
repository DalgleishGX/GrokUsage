import AppKit
import Foundation
import WebKit

@MainActor
final class UsageSession: NSObject, WKNavigationDelegate {
    static let homeURL = URL(string: "https://grok.com/")!
    static let usageURL = URL(string: "https://grok.com/?_s=usage")!
    static let signInURL = URL(string: "https://grok.com/sign-in?return_to=%2F")!

    private let webView: WKWebView
    private let signInWebView: WKWebView
    private let hostWindow: NSWindow
    private var navigationWaiter: CheckedContinuation<Void, Error>?
    private var timeoutTask: Task<Void, Never>?

    override init() {
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1100, height: 800), configuration: Self.makeConfiguration())
        signInWebView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1100, height: 800), configuration: Self.makeConfiguration())
        hostWindow = NSWindow(
            contentRect: NSRect(x: -2000, y: -2000, width: 1100, height: 800),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        super.init()
        webView.navigationDelegate = self
        let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        webView.customUserAgent = userAgent
        signInWebView.customUserAgent = userAgent
        hostWindow.isReleasedWhenClosed = false
        hostWindow.contentView = webView
        hostWindow.orderOut(nil)
    }

    private static func makeConfiguration() -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        return config
    }

    var signInView: WKWebView { signInWebView }

    func loadSignInPage() {
        signInWebView.load(URLRequest(url: Self.signInURL))
    }

    func fetchUsage() async throws -> UsageFetchResult {
        try await load(Self.homeURL)
        if isSignedOutURL(webView.url) {
            return .signedOut
        }

        if let apiResult = try? await fetchFromAPI() {
            switch apiResult {
            case .ready, .signedOut:
                return apiResult
            case .failed:
                break
            }
        }

        try await load(Self.usageURL)
        if isSignedOutURL(webView.url) {
            return .signedOut
        }
        try await Task.sleep(for: .milliseconds(1400))
        let text = try await pageText()
        if UsageParser.looksSignedOut(text) {
            return .signedOut
        }
        if let snapshot = UsageParser.parse(pageText: text) {
            return .ready(snapshot)
        }
        return .failed("Couldn’t read usage from Grok.")
    }

    private func fetchFromAPI() async throws -> UsageFetchResult {
        let raw = try await webView.callAsyncJavaScript(
            Self.fetchScript,
            arguments: [:],
            in: nil,
            contentWorld: .page
        )
        guard let json = raw as? String, let data = json.data(using: .utf8) else {
            return .failed("Grok returned an empty usage response.")
        }
        return CreditsParser.snapshot(fromNormalizedJSON: data) ?? .failed("Couldn’t parse Grok usage.")
    }

    private func load(_ url: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            finishNavigation(with: .failure(UsageSessionError.cancelled))
            navigationWaiter = continuation
            timeoutTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(20))
                self?.finishNavigation(with: .failure(UsageSessionError.timedOut))
            }
            webView.load(URLRequest(url: url))
        }
    }

    private func pageText() async throws -> String {
        let result = try await webView.evaluateJavaScript("document.body ? document.body.innerText : ''")
        return (result as? String) ?? ""
    }

    private func isSignedOutURL(_ url: URL?) -> Bool {
        guard let url else { return false }
        let path = url.path.lowercased()
        return path.contains("sign-in") || path.contains("login")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishNavigation(with: .success(()))
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finishNavigation(with: .failure(error))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finishNavigation(with: .failure(error))
    }

    private func finishNavigation(with result: Result<Void, Error>) {
        timeoutTask?.cancel()
        timeoutTask = nil
        guard let navigationWaiter else { return }
        self.navigationWaiter = nil
        navigationWaiter.resume(with: result)
    }

    private static let fetchScript = """
    const origin = location.origin;
    if (!origin.includes('grok.com')) {
      return JSON.stringify({ signedOut: true });
    }
    const href = location.href.toLowerCase();
    if (href.includes('sign-in') || href.includes('/login')) {
      return JSON.stringify({ signedOut: true });
    }

    const paths = [
      '/prod_mc_billing.ConsumerUiSvc/GetGrokUsageInfo',
      '/grok_api_v2.GrokBuildBilling/GetGrokCreditsConfig'
    ];
    const jsonInit = {
      method: 'POST',
      credentials: 'include',
      headers: {
        'content-type': 'application/json',
        'accept': 'application/json',
        'connect-protocol-version': '1'
      },
      body: '{}'
    };
    const protoBytes = new Uint8Array([0, 0, 0, 0, 2, 8, 0]);
    const protoInit = {
      method: 'POST',
      credentials: 'include',
      headers: {
        'content-type': 'application/grpc-web+proto',
        'x-grpc-web': '1',
        'x-user-agent': 'connect-es/2.1.1'
      },
      body: protoBytes
    };

    function asNumber(value) {
      if (typeof value === 'number' && Number.isFinite(value)) return value;
      if (typeof value === 'string' && value.trim() && Number.isFinite(Number(value))) return Number(value);
      return null;
    }

    function productName(raw) {
      if (typeof raw === 'number') {
        return ({1:'API',2:'Build',3:'Plugins',4:'Chat',5:'Imagine',6:'Voice',7:'App Builder',8:'Automations',9:'Grok Bot',10:'Cursor'})[raw] || ('Product ' + raw);
      }
      const text = String(raw || '');
      const key = text.replace(/^PRODUCT_/, '').replace(/_/g, '').toUpperCase();
      const map = {API:1,GROKAPI:1,BUILD:1,GROKBUILD:1,PLUGINS:1,GROKPLUGINS:1,CHAT:1,GROKCHAT:1,IMAGINE:1,GROKIMAGINE:1,VOICE:1,GROKVOICE:1,APPBUILDER:1,GROKAPPBUILDER:1,AUTOMATIONS:1,GROKAUTOMATIONS:1,BOT:1,GROKBOT:1,CURSOR:1};
      if (map[key]) {
        return ({API:'API',GROKAPI:'API',BUILD:'Build',GROKBUILD:'Build',PLUGINS:'Plugins',GROKPLUGINS:'Plugins',CHAT:'Chat',GROKCHAT:'Chat',IMAGINE:'Imagine',GROKIMAGINE:'Imagine',VOICE:'Voice',GROKVOICE:'Voice',APPBUILDER:'App Builder',GROKAPPBUILDER:'App Builder',AUTOMATIONS:'Automations',GROKAUTOMATIONS:'Automations',BOT:'Grok Bot',GROKBOT:'Grok Bot',CURSOR:'Cursor'})[key];
      }
      if (key === 'PRODUCT9' || key === '9') return 'Grok Bot';
      if (key === 'PRODUCT10' || key === '10') return 'Cursor';
      return text.replace(/^PRODUCT_/, '').replace(/_/g, ' ').replace(/Grok/ig, '').trim() || 'Usage';
    }

    function isoFromAny(value) {
      if (!value) return null;
      if (typeof value === 'string' || typeof value === 'number') {
        const date = new Date(value);
        return Number.isNaN(date.getTime()) ? null : date.toISOString();
      }
      if (typeof value === 'object' && value.seconds != null) {
        const seconds = asNumber(value.seconds);
        const nanos = asNumber(value.nanos) || 0;
        if (seconds == null) return null;
        return new Date(seconds * 1000 + nanos / 1e6).toISOString();
      }
      return null;
    }

    function normalize(payload) {
      if (!payload || typeof payload !== 'object') return null;
      const config = payload.config && typeof payload.config === 'object' ? payload.config : payload;
      const used = asNumber(config.creditUsagePercent ?? config.credit_usage_percent ?? config.usedPercent);
      const period = config.currentPeriod || config.current_period || {};
      const rawProducts = config.productUsage || config.product_usage || config.products || [];
      const products = [];
      if (Array.isArray(rawProducts)) {
        for (const entry of rawProducts) {
          if (!entry || typeof entry !== 'object') continue;
          const percent = asNumber(entry.usagePercent ?? entry.usage_percent ?? entry.percent);
          if (percent == null || percent <= 0) continue;
          products.push({ name: productName(entry.name ?? entry.product), percent });
        }
      }
      const prepaid = config.prepaidBalance || config.prepaid_balance;
      let extraCredits = null;
      if (prepaid && typeof prepaid === 'object' && asNumber(prepaid.val ?? prepaid.value) != null) {
        extraCredits = asNumber(prepaid.val ?? prepaid.value);
      } else if (asNumber(prepaid) != null) {
        extraCredits = asNumber(prepaid);
      }
      const resetsAt = isoFromAny(period.end) || isoFromAny(config.billingPeriodEnd || config.billing_period_end || config.resetsAt);
      if (used == null && products.length === 0 && !resetsAt) return null;
      return {
        usedPercent: used == null ? products.reduce((sum, item) => sum + item.percent, 0) : used,
        resetsAt,
        products,
        extraCreditsText: extraCredits == null ? null : ('$' + extraCredits),
        planName: config.planName || config.subscriptionTier || config.subscription_tier_display || null
      };
    }

    function decodeVarint(buf, offset) {
      let result = 0, shift = 0, pos = offset;
      while (pos < buf.length) {
        const byte = buf[pos++];
        result |= (byte & 0x7f) << shift;
        if ((byte & 0x80) === 0) break;
        shift += 7;
      }
      return { value: result, next: pos };
    }

    function parseTimestamp(buf, offset, length) {
      const end = offset + length;
      let pos = offset, seconds = 0, nanos = 0;
      while (pos < end) {
        const tag = buf[pos++];
        const field = tag >> 3;
        const wire = tag & 7;
        if (wire === 0) {
          const decoded = decodeVarint(buf, pos);
          pos = decoded.next;
          if (field === 1) seconds = decoded.value;
          else if (field === 2) nanos = decoded.value;
        } else {
          break;
        }
      }
      if (!seconds) return null;
      return new Date(seconds * 1000 + nanos / 1e6).toISOString();
    }

    function parseProtobuf(buffer) {
      const buf = buffer instanceof Uint8Array ? buffer : new Uint8Array(buffer);
      if (buf.length < 10) return null;
      let usagePercent = null;
      const products = [];
      let resetsAt = null;
      for (let i = 0; i < buf.length - 5; i++) {
        if (buf[i] === 0x0d) {
          const view = new DataView(buf.buffer, buf.byteOffset + i + 1, 4);
          const value = view.getFloat32(0, true);
          if (value >= 0 && value <= 100) { usagePercent = value; break; }
        }
      }
      for (let i = 0; i < buf.length - 7; i++) {
        if (buf[i] === 0x3a && buf[i + 1] === 0x07 && buf[i + 2] === 0x08) {
          const product = buf[i + 3];
          if (buf[i + 4] === 0x15) {
            const view = new DataView(buf.buffer, buf.byteOffset + i + 5, 4);
            const percent = view.getFloat32(0, true);
            if (percent > 0 && percent <= 100) products.push({ name: productName(product), percent });
          }
        }
      }
      for (let i = 0; i < buf.length - 4; i++) {
        if (buf[i] === 0x42 && buf[i + 1] > 0 && buf[i + 1] < 40) {
          const blockLen = buf[i + 1];
          const blockStart = i + 2;
          const blockEnd = blockStart + blockLen;
          if (blockEnd > buf.length) continue;
          let pos = blockStart;
          while (pos < blockEnd - 1) {
            const tag = buf[pos++];
            const field = tag >> 3;
            const wire = tag & 7;
            if (wire === 2) {
              const len = buf[pos++];
              if (field === 3 && !resetsAt) resetsAt = parseTimestamp(buf, pos, len);
              pos += len;
            } else if (wire === 0) {
              pos = decodeVarint(buf, pos).next;
            } else {
              break;
            }
          }
          if (resetsAt) break;
        }
      }
      if (usagePercent == null && products.length === 0 && !resetsAt) return null;
      return { usedPercent: usagePercent == null ? 0 : usagePercent, resetsAt, products, extraCreditsText: null, planName: null };
    }

    async function readResponse(response) {
      const grpcStatus = response.headers.get('grpc-status');
      if (grpcStatus && grpcStatus !== '0') {
        if (grpcStatus === '16' || grpcStatus === '7') return { signedOut: true };
        return null;
      }
      if (response.status === 401 || response.status === 403) return { signedOut: true };
      const type = (response.headers.get('content-type') || '').toLowerCase();
      if (type.includes('json')) {
        try { return normalize(await response.clone().json()); } catch (e) { return null; }
      }
      const buffer = await response.clone().arrayBuffer().catch(() => null);
      if (!buffer) return null;
      const proto = parseProtobuf(buffer);
      if (proto) return proto;
      try {
        const text = new TextDecoder().decode(buffer).trim();
        if (text.startsWith('{')) return normalize(JSON.parse(text));
      } catch (e) {}
      return null;
    }

    let lastError = 'Couldn’t reach Grok usage.';
    for (const path of paths) {
      for (const init of [jsonInit, protoInit]) {
        try {
          const response = await fetch(origin + path, init);
          const parsed = await readResponse(response);
          if (parsed && parsed.signedOut) return JSON.stringify({ signedOut: true });
          if (parsed && typeof parsed.usedPercent === 'number') return JSON.stringify(parsed);
          lastError = 'Grok usage response was empty.';
        } catch (error) {
          lastError = String(error && error.message ? error.message : error);
        }
      }
    }
    return JSON.stringify({ error: lastError });
    """
}

enum UsageSessionError: LocalizedError {
    case timedOut
    case cancelled

    var errorDescription: String? {
        switch self {
        case .timedOut: "Grok took too long to load."
        case .cancelled: "The usage check was cancelled."
        }
    }
}
