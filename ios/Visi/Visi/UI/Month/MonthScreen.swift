import SwiftUI
import VisiDomain

/// The empty Month screen: year and month only. Its content comes with B05.
struct MonthScreen: View {
    let viewModel: MonthViewModel

    // Sizes that follow the phone's text size. The full text styles come with B02.
    @ScaledMetric(relativeTo: .headline) private var yearSize: CGFloat = 18
    @ScaledMetric(relativeTo: .title2) private var monthSize: CGFloat = 24

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(verbatim: String(viewModel.month.year))
                    .font(.system(size: yearSize, weight: .semibold))
                Text(MonthNames.resource(for: viewModel.month.month))
                    .font(.system(size: monthSize, weight: .bold))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .foregroundStyle(Color(.colorText))
        .background(Color(.colorBackground))
    }
}
