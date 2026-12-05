import Foundation

/// TelegramAero client options. Stored in the main app's UserDefaults.standard: the share/notification
/// extensions read their own defaults and see every option off.
public enum AeroSettings {
    public static let keepDeletedMessagesKey = "aero_keep_deleted"
    public static let showSecondsKey = "aero_show_seconds"
    public static let sendOnSpaceKey = "aero_send_on_space"
    public static let showPeerIdKey = "aero_show_peer_id"
    public static let showRegistrationDateKey = "aero_show_reg_date"

    private static let deletedIdsKey = "aero_deleted_ids"
    // shortcut: keeps at most this many marked ids, oldest dropped first; raise if users keep years of history
    private static let deletedIdsLimit = 50000

    public static var keepDeletedMessages: Bool {
        get { UserDefaults.standard.bool(forKey: keepDeletedMessagesKey) }
        set { UserDefaults.standard.set(newValue, forKey: keepDeletedMessagesKey) }
    }
    public static var showSeconds: Bool {
        get { UserDefaults.standard.bool(forKey: showSecondsKey) }
        set { UserDefaults.standard.set(newValue, forKey: showSecondsKey) }
    }
    public static var sendOnSpace: Bool {
        get { UserDefaults.standard.bool(forKey: sendOnSpaceKey) }
        set { UserDefaults.standard.set(newValue, forKey: sendOnSpaceKey) }
    }
    public static var showPeerId: Bool {
        get { UserDefaults.standard.bool(forKey: showPeerIdKey) }
        set { UserDefaults.standard.set(newValue, forKey: showPeerIdKey) }
    }
    public static var showRegistrationDate: Bool {
        get { UserDefaults.standard.bool(forKey: showRegistrationDateKey) }
        set { UserDefaults.standard.set(newValue, forKey: showRegistrationDateKey) }
    }

    // MARK: messages deleted by others, kept locally

    private static let lock = NSLock()
    private static var deletedOrder: [String]?
    private static var deletedSet = Set<String>()

    static func deletedKey(peerId: Int64, namespace: Int32, id: Int32) -> String {
        return "\(peerId):\(namespace):\(id)"
    }

    private static func loadLocked() {
        if deletedOrder == nil {
            let stored = UserDefaults.standard.stringArray(forKey: deletedIdsKey) ?? []
            deletedOrder = stored
            deletedSet = Set(stored)
        }
    }

    /// Marks messages as "deleted by the other side but kept here".
    static func markDeleted(_ keys: [String]) {
        if keys.isEmpty {
            return
        }
        lock.lock()
        loadLocked()
        var order = deletedOrder ?? []
        var changed = false
        for key in keys where !deletedSet.contains(key) {
            deletedSet.insert(key)
            order.append(key)
            changed = true
        }
        if order.count > deletedIdsLimit {
            let drop = order.count - deletedIdsLimit
            for key in order.prefix(drop) {
                deletedSet.remove(key)
            }
            order.removeFirst(drop)
        }
        deletedOrder = order
        lock.unlock()
        if changed {
            UserDefaults.standard.set(order, forKey: deletedIdsKey)
        }
    }

    public static func isMarkedDeleted(peerId: Int64, namespace: Int32, id: Int32) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        loadLocked()
        return deletedSet.contains(deletedKey(peerId: peerId, namespace: namespace, id: id))
    }
}
