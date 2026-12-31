//
//  FileLoader.swift
//  
//
//  Created by Lennart Fischer on 09.12.21.
//

import Foundation
import ModernNetworking
import OSLog

public class FileLoader: MockLoader {

    private(set) var lastRequest: HTTPRequest?

    func queryValue(_ name: String) -> String? {
        lastRequest?.queryItems.first { $0.name == name }?.value
    }
    
    private let logger: Logger
    private let statusCode: HTTPStatusCode
    private let resource: String
    private let fileExtension: String
    private let bundle: Bundle
    
    public init(
        statusCode: HTTPStatusCode = .ok,
        resource: String,
        fileExtension: String,
        bundle: Bundle
    ) {
        self.logger = Logger(subsystem: "com.lambdadigamma.modernnetworking", category: "FileLoader")
        self.statusCode = statusCode
        self.resource = resource
        self.fileExtension = fileExtension
        self.bundle = bundle
    }
    
    public convenience init(
        statusCode: HTTPStatusCode = .ok,
        resource: String,
        fileExtension: String
    ) {
        self.init(statusCode: statusCode, resource: resource, fileExtension: fileExtension, bundle: Bundle.module)
    }
    
    public override func load(_ request: HTTPRequest) async -> HTTPResult {
        lastRequest = request

        let urlResponse = HTTPURLResponse(
            url: request.url ?? URL(string: "https://fixtures.invalid")!,
            statusCode: statusCode.value,
            httpVersion: "1.1",
            headerFields: [:]
        )
        
        var data = Data()
        
        if let path = bundle.path(forResource: resource, ofType: fileExtension) {
            
            do {
                
                let content = try String(contentsOfFile: path, encoding: .utf8)
                data = content.data(using: .utf8) ?? Data()
                
            } catch {
                self.logger.error("An error occured: \(error.localizedDescription)")
            }
            
        } else {
            self.logger.error("Could not find a file for the provided information.")
        }
        
        let response = HTTPResponse(request, urlResponse!, data)
        
        return .success(response)
        
    }
    
}
