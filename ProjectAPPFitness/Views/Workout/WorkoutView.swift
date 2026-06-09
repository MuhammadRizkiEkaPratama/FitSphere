import SwiftUI

struct WorkoutView: View {
    @Binding var selectedTab: Int

    var body: some View {
        WorkoutRecommendationView(selectedTab: $selectedTab)
    }
}
