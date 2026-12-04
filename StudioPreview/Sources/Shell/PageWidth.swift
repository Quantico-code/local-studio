import SwiftUI

/// Reports the width a page actually has inside the window. Pages use it to
/// switch fixed two-column layouts to one column when the right panel takes the
/// room, instead of squeezing a 280 pt card next to a 100 pt detail.
private struct PageWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 900

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

extension View {
    func measurePageWidth(into binding: Binding<CGFloat>) -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(key: PageWidthKey.self, value: proxy.size.width)
            }
        )
        .onPreferenceChange(PageWidthKey.self) { width in
            binding.wrappedValue = width
        }
    }
}
