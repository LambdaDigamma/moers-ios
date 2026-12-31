import Foundation

/// Echo the requested coordinates so the test can check them without a shared request recorder.
nonisolated final class CityFuelPricesProtocol: URLProtocol, @unchecked Sendable {
    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, url.host == "creativecommons.tankerkoenig.de", url.path == "/json/list.php",
              let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              query.contains(URLQueryItem(name: "type", value: "all")),
              !query.contains(where: { $0.name == "sort" }),
              query.first(where: { $0.name == "rad" })?.value.flatMap(Double.init) == 10,
              let lat = query.first(where: { $0.name == "lat" })?.value,
              let lng = query.first(where: { $0.name == "lng" })?.value else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let json = """
        {"ok":true,"license":"fixture","data":"test","status":"ok","stations":[
            {"id":"moers","name":"Station","brand":"Test","street":"Markt","place":"Moers","isOpen":true,
             "lat":\(lat),"lng":\(lng),"diesel":1.509,"e5":1.699,"e10":1.649}
        ]}
        """
        let data = Data(json.utf8)
        let response = URLResponse(url: url, mimeType: "application/json", expectedContentLength: data.count, textEncodingName: "utf-8")
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
