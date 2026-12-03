//
//  SearchView.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 05/06/2025.
//

import SwiftUI
import DesignLibrary

struct SearchView: View {
    @Binding var searchText: String
    var focusState: FocusState<ViewFocusState?>.Binding
    var hasCancelButton: Bool = true
    
    var body: some View {
        ZStack(alignment: .trailing) {
            if focusState.wrappedValue != .search {
                HStack {
                    Image(.search)
                        .padding(.trailing, .empty)
                    
                    Text(searchText.nilIfEmpty ?? String(localized: "Search for events in Welly"))
                        .foregroundStyle(.searchText)
                    
                    Spacer()
                }
                .frame(height: 44)
                .padding(.horizontal, .medium)
                .searchFieldGlass(isTinted: hasCancelButton)
                .onTapGesture {
                    focusState.wrappedValue = .search
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier(AccessibilityID.searchPlaceholder)
            }
            ZStack(alignment: .trailing) {
                HStack(alignment: .center) {
                    TextField("", text: $searchText)
                        .accessibilityIdentifier(AccessibilityID.searchField)
                        .frame(height: 44)
                        .frame(maxWidth: .infinity)
                        .focused(focusState, equals: .search)
                        .padding(.horizontal, .medium)
                        .searchFieldGlass(isTinted: hasCancelButton)
                    
                    if searchText.isEmpty, focusState.wrappedValue == .search, hasCancelButton {
                        HStack {
                            Button {
                                focusState.wrappedValue = nil
                            } label: {
                                Text("Cancel")
                            }
                        }
                        .padding(.trailing, .medium)
                    }
                }
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .renderingMode(.template)
                            .foregroundStyle(.accent)
                    }
                    .padding(.trailing, .xSmall)
                }
            }
            .opacity(focusState.wrappedValue == .search ? 1 : 0)
            
        }
        .animation(.default, value: focusState.wrappedValue)
        .animation(.default, value: searchText)
        .interactiveDismissDisabled(true)
        .task {
            focusState.wrappedValue = nil
        }
        .padding(.bottom, .xSmall)
    }
}

private extension View {
    func searchFieldGlass(isTinted: Bool) -> some View {
        conditionalGlass(
            tint: isTinted ? .cardBackground : nil,
            isInteractive: true,
            in: RoundedRectangle(cornerRadius: 20),
            legacyColor: .cardBackground,
            hasLegacyShadow: true
        )
    }
}
