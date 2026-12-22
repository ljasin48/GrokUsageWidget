import AppIntents
import SwiftUI

struct UsageCardView: View {
    var snapshot: UsageSnapshot
    var compact: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if compact {
            widgetBody
        } else {
            appBody
        }
    }

    private var appBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(weeklyLimitTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                    Text(UsageFormat.shortResetLabel(snapshot.resetsAt))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if snapshot.isSample {
                    Text("Sample")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(UsageTheme.blue)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(UsageFormat.wholePercent(snapshot.usedPercent))%")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(UsageTheme.totalUsageColor(snapshot.usedPercent))
                Text("used")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
                Spacer(minLength: 6)
            }

            SegmentedUsageBar(snapshot: snapshot, height: 16)

            if snapshot.products.isEmpty {
                Text(snapshot.statusMessage ?? "No product breakdown yet.")
                    .font(.system(size: 13))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
            } else {
                productList
            }

            if let message = snapshot.statusMessage, !snapshot.products.isEmpty {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
                    .lineLimit(2)
            }
        }
    }

    private var widgetBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .center, spacing: 8) {
                    Text(weeklyLimitTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Button(intent: RefreshUsageIntent()) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(UsageTheme.secondaryText(scheme))
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Refresh")
                    Link(destination: URL(string: "grokusage://grok-usage")!) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(UsageTheme.secondaryText(scheme))
                            .frame(width: 24, height: 24)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Usage")
                }
                Text(UsageFormat.weekdayResetLabel(snapshot.resetsAt))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
                    .lineLimit(1)
            }

            SegmentedUsageBar(snapshot: snapshot, height: 12)

            HStack(alignment: .center, spacing: 10) {
                if snapshot.products.isEmpty {
                    Text(snapshot.statusMessage ?? "No product breakdown yet.")
                        .font(.system(size: 11))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                    Spacer(minLength: 8)
                } else {
                    widgetProductList
                    Spacer(minLength: 8)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(UsageFormat.wholePercent(snapshot.usedPercent))%")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(UsageTheme.totalUsageColor(snapshot.usedPercent))
                    Text("used")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                }
            }
        }
    }

    private var weeklyLimitTitle: String {
        return "Weekly Limit: \(UsageFormat.displayPlanName(snapshot.planName))"
    }

    private var visibleProducts: [ProductUsage] {
        compact ? Array(snapshot.productsByUsage.prefix(4)) : snapshot.productsByUsage
    }

    private var widgetProductList: some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 3) {
            ForEach(visibleProducts) { product in
                let index = snapshot.productsByUsage.firstIndex(of: product) ?? 0
                GridRow {
                    Circle()
                        .fill(UsageTheme.segmentColor(at: index))
                        .frame(width: 7, height: 7)
                    Text(product.name)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(UsageTheme.primaryText(scheme))
                        .lineLimit(1)
                    Text("\(UsageFormat.wholePercent(product.percent))%")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                        .gridColumnAlignment(.trailing)
                }
            }
        }
    }

    private var productList: some View {
        VStack(spacing: 0) {
            ForEach(Array(snapshot.productsByUsage.enumerated()), id: \.element.id) { index, product in
                HStack(spacing: 10) {
                    Circle()
                        .fill(UsageTheme.segmentColor(at: index))
                        .frame(width: 8, height: 8)
                    Text(product.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(UsageTheme.primaryText(scheme))
                    Spacer()
                    Text("\(UsageFormat.wholePercent(product.percent))%")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(UsageTheme.primaryText(scheme))
                }
                .padding(.vertical, 10)
                if index < snapshot.productsByUsage.count - 1 {
                    Divider()
                }
            }
        }
    }
}

struct SegmentedUsageBar: View {
    var snapshot: UsageSnapshot
    var height: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let used = min(max(snapshot.usedPercent, 0), 100)
            let products = snapshot.productsByUsage
            let productTotal = products.reduce(0) { $0 + $1.percent }
            HStack(spacing: 0) {
                if snapshot.products.isEmpty || productTotal <= 0 {
                    Rectangle()
                        .fill(UsageTheme.segmentColor(at: 0))
                        .frame(width: max(width * used / 100, used > 0 ? 4 : 0))
                } else {
                    ForEach(Array(products.enumerated()), id: \.element.id) { index, product in
                        // Each product percent is a share of the same weekly pool, so the
                        // segments together equal the used percentage. Square edges meet flush.
                        let fraction = min(max(product.percent, 0), 100) / 100
                        Rectangle()
                            .fill(UsageTheme.segmentColor(at: index))
                            .frame(width: max(width * fraction, 4))
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(width: width, height: height, alignment: .leading)
            .background(UsageTheme.track(scheme))
            .clipShape(Capsule())
        }
        .frame(height: height)
    }
}
