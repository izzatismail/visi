import SwiftUI
import VisiDesign
import VisiDomain

/// The empty Month screen: year and month only. Its content comes with B05.
struct MonthScreen: View {
    let viewModel: MonthViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VisiSpace.l) {
                Text(verbatim: String(viewModel.month.year))
                    .visiText(.heading)
                Text(MonthNames.resource(for: viewModel.month.month))
                    .visiText(.display)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(VisiSpace.m)
        }
        .foregroundStyle(VisiColor.text)
        .background(VisiColor.background)
    }
}
