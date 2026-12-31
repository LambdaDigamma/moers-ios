import AppIntents
import Foundation

// Before iOS 27.3 each property type has its own title-only initializer. Use the same
// entity IDs and properties on every OS and include Siri descriptions in the metadata.
nonisolated extension EntityProperty where Value.ValueType == String {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType == Date {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType == Bool {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType == Double {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType == Int {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType == URL {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType: AppEnum {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}

nonisolated extension EntityProperty where Value.ValueType: AppEntity {
    convenience init(title: LocalizedStringResource, description: LocalizedStringResource) {
        #if compiler(>=6.4.4)
        if #available(iOS 27.3, *) {
            self.init(title: title, description: description, authenticationPolicy: nil)
            return
        }
        #endif
        self.init(title: title)
    }
}
