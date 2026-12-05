import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

// Aero: Settings > TelegramAero, one switch per client option (AeroSettings in TelegramCore).

private enum AeroOption: Int32, CaseIterable {
    case keepDeleted
    case showSeconds
    case sendOnSpace
    case showPeerId
    case showRegistrationDate

    var title: String {
        switch self {
        case .keepDeleted: return "Удалённые сообщения"
        case .showSeconds: return "Время с секундами"
        case .sendOnSpace: return "Отправка по пробелу"
        case .showPeerId: return "ID в профиле"
        case .showRegistrationDate: return "Дата регистрации в профиле"
        }
    }

    var value: Bool {
        get {
            switch self {
            case .keepDeleted: return AeroSettings.keepDeletedMessages
            case .showSeconds: return AeroSettings.showSeconds
            case .sendOnSpace: return AeroSettings.sendOnSpace
            case .showPeerId: return AeroSettings.showPeerId
            case .showRegistrationDate: return AeroSettings.showRegistrationDate
            }
        }
        nonmutating set {
            switch self {
            case .keepDeleted: AeroSettings.keepDeletedMessages = newValue
            case .showSeconds: AeroSettings.showSeconds = newValue
            case .sendOnSpace: AeroSettings.sendOnSpace = newValue
            case .showPeerId: AeroSettings.showPeerId = newValue
            case .showRegistrationDate: AeroSettings.showRegistrationDate = newValue
            }
        }
    }
}

private final class AeroSettingsArguments {
    let update: (AeroOption, Bool) -> Void

    init(update: @escaping (AeroOption, Bool) -> Void) {
        self.update = update
    }
}

private enum AeroSettingsEntry: ItemListNodeEntry {
    case header
    case option(AeroOption, Bool)
    case footer

    var section: ItemListSectionId {
        return 0
    }

    var stableId: Int32 {
        switch self {
        case .header:
            return 0
        case let .option(option, _):
            return 1 + option.rawValue
        case .footer:
            return 100
        }
    }

    static func <(lhs: AeroSettingsEntry, rhs: AeroSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! AeroSettingsArguments
        switch self {
        case .header:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "TELEGRAMAERO", sectionId: self.section)
        case let .option(option, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: option.title, value: value, sectionId: self.section, style: .blocks, updated: { value in
                arguments.update(option, value)
            })
        case .footer:
            return ItemListTextItem(presentationData: presentationData, text: .plain("Удалённые: сообщения, которые собеседник удалил после включения, остаются в чате с пометкой «удалено», и ответы на них показывают оригинал. Дата регистрации берётся от Telegram, если он её прислал, иначе оценивается по ID (≈). Время с секундами и ID видны после повторного открытия чата или профиля."), sectionId: self.section)
        }
    }
}

func aeroSettingsController(context: AccountContext) -> ViewController {
    let revision = ValuePromise<Int>(0, ignoreRepeated: false)
    var currentRevision = 0
    let arguments = AeroSettingsArguments(update: { option, value in
        option.value = value
        currentRevision += 1
        revision.set(currentRevision)
    })

    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, revision.get())
    |> map { presentationData, _ -> (ItemListControllerState, (ItemListNodeState, Any)) in
        var entries: [AeroSettingsEntry] = [.header]
        for option in AeroOption.allCases {
            entries.append(.option(option, option.value))
        }
        entries.append(.footer)
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("TelegramAero"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, animateChanges: false)
        return (controllerState, (listState, arguments))
    }

    return ItemListController(context: context, state: signal)
}
