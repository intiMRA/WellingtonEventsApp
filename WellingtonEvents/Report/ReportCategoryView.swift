//
//  ReportCategoryView.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 10/08/2026.
//

import SwiftUI
import DesignLibrary

struct ReportCategoryView: View {
    @State private var viewModel: ReportCategoryViewModel

    init(viewModel: ReportCategoryViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        List {
            currentCategorySection
            correctCategorySection
            noteSection
        }
        .navigationTitle(String(localized: "Report category"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "Cancel")) {
                    viewModel.dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                if viewModel.isSending {
                    ProgressView()
                } else {
                    Button(String(localized: "Send")) {
                        Task { await viewModel.submit() }
                    }
                    .disabled(!viewModel.canSubmit)
                }
            }
        }
        .alert(
            String(localized: "Couldn’t send report"),
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.route = nil } })
        ) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            if let message = viewModel.errorMessage {
                Text(message)
            }
        }
    }
}

private extension ReportCategoryView {
    var currentCategorySection: some View {
        Section {
            Text(viewModel.event.name)
                .font(.body.bold())
                .foregroundStyle(.text)
            Text(viewModel.event.labels.isEmpty
                 ? String(localized: "No category")
                 : viewModel.event.labels.joined(separator: ", "))
                .font(.subheadline)
                .foregroundStyle(.textSecondary)
        } header: {
            Text(String(localized: "Currently categorised as"))
        }
    }

    @ViewBuilder
    var correctCategorySection: some View {
        if !viewModel.eventTypes.isEmpty {
            Section {
                ForEach(viewModel.eventTypes, id: \.self) { category in
                    Button {
                        viewModel.toggle(category)
                    } label: {
                        HStack {
                            Text(category)
                                .font(.body)
                                .foregroundStyle(.text)
                            Spacer()
                            if viewModel.isSelected(category) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
            } header: {
                Text(String(localized: "What should it be?"))
            }
        }
    }

    var noteSection: some View {
        @Bindable var viewModel = viewModel
        return Section {
            TextField(
                String(localized: "Add a note (optional)"),
                text: $viewModel.note,
                axis: .vertical)
            .lineLimit(3...6)
        } header: {
            Text(String(localized: "Note"))
        }
    }
}
