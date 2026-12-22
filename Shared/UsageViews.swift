import SwiftUI

struct UsageCardView: View {
    var snapshot: UsageSnapshot
    var compact: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Weekly SuperGrok Limit")
                    .font(.system(size: compact ? 12 : 15, weight: .semibold))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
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
                Text(compact ? UsageFormat.shortResetLabel(snapshot.resetsAt) : UsageFormat.resetLabel(snapshot.resetsAt))
                    .font(.system(size: compact ? 11 : 13, weight: .medium))
                    .foregroundStyle(UsageTheme.secondaryText(scheme))
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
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

    private var visibleProducts: [ProductUsage] {
        compact ? Array(snapshot.products.prefix(4)) : snapshot.products
    }

    private var productGrid: some View {
        let rows = stride(from: 0, to: visibleProducts.count, by: 2).map { start in
            Array(visibleProducts[start..<min(start + 2, visibleProducts.count)])
        }
        return VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 10) {
                    ForEach(row) { product in
                        productChip(product)
                    }
                    if row.count == 1 { Spacer(minLength: 0) }
                }
            }
        }
    }

    private var productList: some View {
        VStack(spacing: 0) {
            ForEach(Array(snapshot.products.enumerated()), id: \.element.id) { index, product in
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
                if index < snapshot.products.count - 1 {
                    Divider()
                }
            }
        }
    }

    private func productChip(_ product: ProductUsage) -> some View {
        let index = snapshot.products.firstIndex(of: product) ?? 0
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
            let gap: CGFloat = snapshot.products.count > 1 ? 3 : 0
            let used = min(max(snapshot.usedPercent, 0), 100)
            let gaps = gap * CGFloat(max(snapshot.products.count - 1, 0))
            let usable = max(width - gaps, 0)
            let productTotal = snapshot.products.reduce(0) { $0 + $1.percent }
            HStack(spacing: gap) {
                if snapshot.products.isEmpty || productTotal <= 0 {
                    Capsule()
                        .fill(UsageTheme.blue)
                        .frame(width: max(usable * used / 100, used > 0 ? 4 : 0))
                } else {
                    ForEach(Array(snapshot.products.enumerated()), id: \.element.id) { index, product in
                        // Each product percent is a share of the same weekly pool, so the
                        // segments together equal the used percentage.
                        let fraction = min(max(product.percent, 0), 100) / 100
                        RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                            .fill(UsageTheme.segmentColor(at: index))
                            .frame(width: max(usable * fraction, 4))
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
