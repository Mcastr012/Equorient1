import SwiftUI //MAIN

struct ProgressHeader: View {
    let step: Int
    let total: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("EQuorient Onboarding Progress")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(AppColors.subtext)

            GeometryReader { geo in
                let p = CGFloat(step) / CGFloat(max(1, total))
                let w = max(0, min(1, p)) * geo.size.width
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppColors.navy)
                        .frame(height: 12)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppColors.teal)
                        .frame(width: w, height: 12)
                        .animation(.easeInOut(duration: 0.25), value: step)
                }
            }
            .frame(height: 12)
        }
    }
}

struct OptionCard: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(AppColors.text)
                Spacer()
            }
            .padding(.vertical, 22)
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? AppColors.teal : AppColors.border, lineWidth: isSelected ? 2.5 : 1.2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: Color.black.opacity(0.03), radius: 5, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct CapsuleButton: View {
    let title: String
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Color.black.opacity(disabled ? 0.35 : 0.85))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(AppColors.teal.opacity(disabled ? 0.35 : 1.0))
                .clipShape(Capsule())
        }
        .disabled(disabled)
    }
}

struct SecondPage: View {
    @EnvironmentObject private var flow: OnboardingFlow

    private let options = [
        "Pressure or overload",
        "Needing clarity",
        "Conflict or tension",
        "Decision-making",
        "Burnout signs",
        "Something else"
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 10)

            EQLogoSimple()
                .scaleEffect(0.72)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 16) {
                ProgressHeader(step: 1, total: flow.totalSteps)
                    .padding(.top, 12)

                Text("Step 1 of 10")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(AppColors.text)

                Text("What brought you here today?")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(AppColors.text)
                    .padding(.top, 4)

                Text("Select 1:")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(AppColors.subtext)

                VStack(spacing: 16) {
                    ForEach(options, id: \.self) { opt in
                        OptionCard(title: opt, isSelected: flow.broughtYouHere == opt) {
                            flow.broughtYouHere = opt
                        }
                    }
                }
                .padding(.top, 8)

                Text("Thank you – this helps me tailor your\ncoaching.")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(AppColors.subtext)
                    .padding(.top, 10)

                HStack(spacing: 18) {
                    CapsuleButton(title: "Back") {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            flow.currentScreen = 0
                        }
                    }

                    CapsuleButton(title: "Next", disabled: flow.broughtYouHere == nil) {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            flow.currentScreen = 2
                        }
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 22)
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 10)
        }
        .background(Color.white)
    }
}
