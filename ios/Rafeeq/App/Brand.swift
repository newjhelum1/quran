/// Which app this build is: Rafeeq, or the Quran app made from it ("Quran: Qibla & Prayer Times"),
/// set by the QURAN flag of the Quran target (project.yml), as BuildConfig.QURAN on Android.
enum Brand {
    #if QURAN
    static let quran = true
    #else
    static let quran = false
    #endif
}
