import UIKit

final class TransitInformationViewController: UITableViewController {
    private let messages: [String]

    init(line: String, messages: [String]) {
        self.messages = messages
        super.init(style: .insetGrouped)
        let title = String(localized: "Travel information", bundle: .module)
        navigationItem.title = "\(title) · \(line)"
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "transit.info.close"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.accessibilityIdentifier = "transit.info"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "message")
        tableView.allowsSelection = false
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { messages.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "message", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = messages[indexPath.row]
        content.textProperties.numberOfLines = 0
        cell.contentConfiguration = content
        return cell
    }

    nonisolated deinit {}
}

#Preview("Train amenities") {
    let details = TransitInformationViewController(line: "RB31", messages: ["Rampe im Zug", "Rollstuhlstellplatz", "Fahrradmitnahme begrenzt möglich"])
    return UINavigationController(rootViewController: details)
}
