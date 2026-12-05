import Foundation
import Postbox

/// The ids of a deletion that came from the server (an update, or history validation finding them gone) that must
/// really be deleted. With `AeroSettings.keepDeletedMessages` on, stored cloud messages are kept and marked instead,
/// so the chat shows them with a "deleted" mark. Deletions the user makes go through other paths and are not filtered.
func aeroFilterReceivedDeletion(transaction: Transaction, ids: [MessageId]) -> [MessageId] {
    if ids.isEmpty || !AeroSettings.keepDeletedMessages {
        return ids
    }
    var remove: [MessageId] = []
    var keep: [String] = []
    for id in ids {
        if id.namespace == Namespaces.Message.Cloud && id.peerId.namespace != Namespaces.Peer.SecretChat && transaction.messageExists(id: id) {
            keep.append(AeroSettings.deletedKey(peerId: id.peerId.toInt64(), namespace: id.namespace, id: id.id))
        } else {
            remove.append(id)
        }
    }
    AeroSettings.markDeleted(keep)
    return remove
}
