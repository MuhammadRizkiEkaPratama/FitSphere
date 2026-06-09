import HealthKit
import SwiftUI

class HealthKitService: ObservableObject {
    @Published var isAuthorized: Bool = false
    @Published var todayActiveEnergy: Double = 0
    @Published var todaySteps: Int = 0
    @Published var todayBasalEnergy: Double = 0

    var todayTotalEnergy: Double { todayActiveEnergy + todayBasalEnergy }

    private let store = HKHealthStore()
    private var hasStartedObserving = false

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }
        let shareTypes: Set<HKSampleType> = [HKObjectType.workoutType()]
        let readTypes: Set<HKObjectType> = [
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.basalEnergyBurned),
            HKQuantityType(.stepCount),
            HKQuantityType(.heartRate),
            HKCategoryType(.sleepAnalysis),
        ]
        try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
        await MainActor.run { isAuthorized = true }
    }

    func fetchTodayStats() async {
        async let active = fetchActiveEnergy()
        async let basal  = fetchBasalEnergy()
        async let steps  = fetchSteps()
        let (a, b, s) = await (active, basal, steps)
        await MainActor.run {
            todayActiveEnergy = a
            todayBasalEnergy  = b
            todaySteps        = s
        }
    }

    func fetchActiveEnergy() async -> Double {
        await fetchSum(type: HKQuantityType(.activeEnergyBurned), unit: .kilocalorie())
    }

    func fetchBasalEnergy() async -> Double {
        await fetchSum(type: HKQuantityType(.basalEnergyBurned), unit: .kilocalorie())
    }

    func fetchSteps() async -> Int {
        Int(await fetchSum(type: HKQuantityType(.stepCount), unit: .count()))
    }

    // MARK: – Write

    func saveWorkout(exercise: String, start: Date, end: Date, calories: Double) async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = workoutActivityType(for: exercise)

        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
        do {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.beginCollection(withStart: start) { _, error in
                    if let e = error { c.resume(throwing: e) } else { c.resume() }
                }
            }
            if calories > 0 {
                let sample = HKQuantitySample(
                    type: HKQuantityType(.activeEnergyBurned),
                    quantity: HKQuantity(unit: .kilocalorie(), doubleValue: calories),
                    start: start, end: end
                )
                try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                    builder.add([sample]) { _, error in
                        if let e = error { c.resume(throwing: e) } else { c.resume() }
                    }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.endCollection(withEnd: end) { _, error in
                    if let e = error { c.resume(throwing: e) } else { c.resume() }
                }
            }
            let _: HKWorkout? = try await withCheckedThrowingContinuation { c in
                builder.finishWorkout { workout, error in
                    if let e = error { c.resume(throwing: e) } else { c.resume(returning: workout) }
                }
            }
        } catch {
            // Non-critical — silently discard write failures
        }
    }

    // MARK: – Heart Rate & Sleep

    func fetchHeartRate() async -> Double {
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: HKQuantityType(.heartRate),
                quantitySamplePredicate: predicate,
                options: .discreteAverage
            ) { _, stats, _ in
                let bpm = stats?.averageQuantity()?.doubleValue(
                    for: HKUnit.count().unitDivided(by: .minute())
                ) ?? 0
                continuation.resume(returning: bpm)
            }
            store.execute(query)
        }
    }

    func fetchSleepHours() async -> Double {
        let yesterday = Calendar.current.date(byAdding: .day, value: -1,
                                              to: Calendar.current.startOfDay(for: Date()))!
        let predicate = HKQuery.predicateForSamples(withStart: yesterday, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKCategoryType(.sleepAnalysis),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, _ in
                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                ]
                let seconds = (samples as? [HKCategorySample])?.filter {
                    asleepValues.contains($0.value)
                }.reduce(0.0) {
                    $0 + $1.endDate.timeIntervalSince($1.startDate)
                } ?? 0
                continuation.resume(returning: seconds / 3600)
            }
            store.execute(query)
        }
    }

    // MARK: – Helpers

    private func workoutActivityType(for exercise: String) -> HKWorkoutActivityType {
        switch exercise.lowercased() {
        case "plank": return .coreTraining
        default:      return .traditionalStrengthTraining
        }
    }

    func startObserving() {
        guard !hasStartedObserving else { return }
        hasStartedObserving = true
        let type = HKQuantityType(.activeEnergyBurned)
        let query = HKObserverQuery(sampleType: type, predicate: nil) { [weak self] _, _, error in
            guard error == nil else { return }
            guard let self = self else { return }
            Task { await self.fetchTodayStats() }
        }
        store.execute(query)
    }

    private func fetchSum(type: HKQuantityType, unit: HKUnit) async -> Double {
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(
            withStart: start, end: Date(), options: .strictStartDate
        )
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, stats, _ in
                continuation.resume(returning: stats?.sumQuantity()?.doubleValue(for: unit) ?? 0)
            }
            store.execute(query)
        }
    }
}

enum HealthKitError: LocalizedError {
    case notAvailable
    var errorDescription: String? { "HealthKit is not available on this device." }
}
