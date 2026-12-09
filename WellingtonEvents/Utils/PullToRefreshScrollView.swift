//
//  PullToRefreshScrollView.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 09/06/2025.
//
import SwiftUI
import DesignLibrary

enum PullToRefreshTrigger {
    static let refreshDistance: CGFloat = 80

    static func shouldRefresh(from oldPhase: ScrollPhase, to newPhase: ScrollPhase, pullDistance: CGFloat) -> Bool {
        oldPhase == .interacting && newPhase != .interacting && pullDistance >= refreshDistance
    }
}

struct PullToRefreshScrollView<Content: View>: View {
    private let onRefresh: () -> Void
    private let content: Content

    @State private var pullDistance: CGFloat = .zero

    init(onRefresh: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.onRefresh = onRefresh
        self.content = content()
    }

    var body: some View {
        ScrollView {
            content
                .padding(.top, .xSmall)
                .overlay(alignment: .top) {
                    LottieView(lottieFile: .standardLoading)
                        .squareFrame(size: .medium)
                        .opacity(pullDistance >= PullToRefreshTrigger.refreshDistance ? 1 : 0)
                        .alignmentGuide(.top) { $0[.bottom] }
                }
        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            -(geometry.contentOffset.y + geometry.contentInsets.top)
        } action: { _, newValue in
            pullDistance = newValue
        }
        .onScrollPhaseChange { oldPhase, newPhase in
            guard PullToRefreshTrigger.shouldRefresh(from: oldPhase, to: newPhase, pullDistance: pullDistance) else {
                return
            }
            onRefresh()
        }
    }
}
