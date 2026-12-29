//
//  CameraViewController.swift
//  Moers
//
//  Created by Lennart Fischer on 21.07.18.
//  Copyright © 2018 Lennart Fischer. All rights reserved.
//

import UIKit
import WebKit

final class CameraViewController: UIViewController, WKNavigationDelegate {

    let webView = WKWebView()
    var panoID: PanoID?

    override func viewDidLoad() {
        super.viewDidLoad()

        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "MapCameraCloseButton"

        view.backgroundColor = .systemBackground
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        // The tour has its own controls in the corners. Keep them clear of the system bars.
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            webView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])

        loadPanorama()
    }

    private func loadPanorama() {
        guard let panoID,
              let url = URL(string: "https://moers-stadtrundgang.telepano.de/tour.html?s=pano\(panoID)&skipintro&html5=only")
        else { return }
        navigationItem.leftBarButtonItem = nil
        contentUnavailableConfiguration = UIContentUnavailableConfiguration.loading()
        webView.load(URLRequest(url: url))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        navigationItem.leftBarButtonItem = nil
        contentUnavailableConfiguration = nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        showError(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        showError(error)
    }

    private func showError(_ error: Error) {
        guard (error as? URLError)?.code != .cancelled else { return }
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: "exclamationmark.triangle")
        configuration.text = error.localizedDescription
        contentUnavailableConfiguration = configuration
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .refresh, primaryAction: UIAction { [weak self] _ in
            self?.loadPanorama()
        })
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .allButUpsideDown
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}
}
