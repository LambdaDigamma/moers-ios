//
//  BaseModel.swift
//
//
//  Created by Lennart Fischer on 09.12.21.
//

import Foundation
import ModernNetworking
import XMLCoder

nonisolated internal protocol BaseModel: Model {

}

public extension HTTPResult {

    @concurrent
    nonisolated func decodingXML<M: Model & Sendable>(
        _ model: M.Type,
        request: HTTPRequest,
        decoder: sending XMLDecoder? = nil
    ) async throws -> M {
        try Task.checkCancellation()
        let response = try get()
        guard (200..<300).contains(response.statusCode.value), let data = response.body else {
            throw HTTPError(.invalidResponse, request, response)
        }

        do {
            let decoder = decoder ?? DefaultTransitService.defaultDecoder()
            return try decoder.decode(M.self, from: data)
        } catch let error as DecodingError {
            throw HTTPError(.decodingError, request, response, error)
        } catch {
            throw HTTPError(.unknown, request, response, error)
        }

    }

}
