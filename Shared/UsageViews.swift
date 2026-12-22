import SwiftUI

struct UsageCardView: View {
    var snapshot: UsageSnapshot
    var compact: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: compact ? 1 : 2) {
                    Text(weeklyLimitTitle)
                        .font(.system(size: compact ? 12 : 15, weight: .semibold))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                    Text(UsageFormat.shortResetLabel(snapshot.resetsAt))
                        .font(.system(size: compact ? 10 : 12, weight: .medium))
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
                    .font(.system(size: compact ? 28 : 40, weight: .bold))
                    .foregroundStyle(UsageTheme.primaryText(scheme))
                Text("used")
                    .font(.system(size: compact ? 16 : 22, weight: .semibold))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
                Spacer(minLength: 6)
            }

            SegmentedUsageBar(snapshot: snapshot, height: compact ? 12 : 16)

            if snapshot.products.isEmpty {
                Text(snapshot.statusMessage ?? "No product breakdown yet.")
                    .font(.system(size: compact ? 11 : 13))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
            } else if compact {
                productGrid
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

    private var weeklyLimitTitle: String {
        let plan = snapshot.planName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return "Weekly Limit: \(plan.isEmpty ? "SuperGrok" : plan)"
    }

    private var visibleProducts: [ProductUsage] {
        compact ? Array(snapshot.productsByUsage.prefix(4)) : snapshot.productsByUsage
    }

    private var productGrid: some View {
        let rows = stride(from: 0, to: visibleProducts.count, by: 2).map { start in
            Array(visibleProducts[start..<min(start + 2, visibleProducts.count)])
        }
        return VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 10) {
                    productChip(row[0])
                    if row.count > 1 {
                        productChip(row[1])
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                    }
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

    private func productChip(_ product: ProductUsage) -> some View {
        let index = snapshot.productsByUsage.firstIndex(of: product) ?? 0
        return HStack(spacing: 6) {
            Circle()
                .fill(UsageTheme.segmentColor(at: index))
                .frame(width: 7, height: 7)
            Text(product.name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(UsageTheme.primaryText(scheme))
                .lineLimit(1)
            Spacer(minLength: 2)
            Text("\(UsageFormat.wholePercent(product.percent))%")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(UsageTheme.secondaryText(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
