package com.mudoo.player

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.StatFs
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

enum class GemmaCapabilityLevel(val label: String) {
    NONE("NONE"),
    LIGHT("LIGHT"),
    GEMMA_E2B("GEMMA_E2B"),
    GEMMA_E4B("GEMMA_E4B"),
}

enum class BenchmarkResult(val label: String) {
    FAST("FAST"),
    OK("OK"),
    SLOW("SLOW"),
    UNSUPPORTED("UNSUPPORTED"),
}

data class CompatibilityReport(
    val level: GemmaCapabilityLevel,
    val recommendedModel: String?,
    val warning: String?,
    val benchmarkResult: BenchmarkResult,
    val ramTotalGb: Double,
    val ramAvailableGb: Double,
    val freeStorageGb: Double,
    val cpuCores: Int,
    val cpuAbi: String,
    val androidVersion: Int,
)

object GemmaCompatibilityChecker {

    private const val MIN_RAM_GB = 4.0
    private const val MIN_STORAGE_GB = 2.0
    private const val WEAK_CPU_CORES = 4
    private const val MIN_ANDROID_VERSION = Build.VERSION_CODES.Q // API 29

    suspend fun check(context: Context): CompatibilityReport = withContext(Dispatchers.IO) {
        val ramInfo = getRamInfo(context)
        val storage = getFreeStorageGb(context)
        val cores = Runtime.getRuntime().availableProcessors()
        val abi = Build.SUPPORTED_ABIS.firstOrNull() ?: "unknown"
        val androidVersion = Build.VERSION.SDK_INT

        val warnings = mutableListOf<String>()
        var level = determineLevel(ramInfo.totalGb, androidVersion)

        if (storage < MIN_STORAGE_GB) {
            warnings.add("Low storage: ${String.format("%.1f", storage)}GB free (2GB required for download).")
        }

        if (cores <= WEAK_CPU_CORES && level != GemmaCapabilityLevel.NONE) {
            level = GemmaCapabilityLevel.LIGHT
            warnings.add("CPU limited ($cores cores). Downgraded to LIGHT.")
        }

        if (androidVersion < MIN_ANDROID_VERSION) {
            level = GemmaCapabilityLevel.NONE
            warnings.add("Android API $androidVersion too old. Requires API $MIN_ANDROID_VERSION+.")
        }

        val recommended = recommendedModel(level)
        val benchmark = withContext(Dispatchers.Default) { runBenchmark(level) }

        CompatibilityReport(
            level = level,
            recommendedModel = recommended,
            warning = warnings.takeIf { it.isNotEmpty() }?.joinToString("; "),
            benchmarkResult = benchmark,
            ramTotalGb = ramInfo.totalGb,
            ramAvailableGb = ramInfo.availableGb,
            freeStorageGb = storage,
            cpuCores = cores,
            cpuAbi = abi,
            androidVersion = androidVersion,
        )
    }

    private fun determineLevel(ramGb: Double, androidVersion: Int): GemmaCapabilityLevel {
        if (androidVersion < MIN_ANDROID_VERSION) return GemmaCapabilityLevel.NONE
        if (ramGb < MIN_RAM_GB) return GemmaCapabilityLevel.NONE
        if (ramGb >= 8.0) return GemmaCapabilityLevel.GEMMA_E4B
        if (ramGb >= 6.0) return GemmaCapabilityLevel.GEMMA_E2B
        return GemmaCapabilityLevel.LIGHT
    }

    fun recommendedModel(level: GemmaCapabilityLevel): String? = when (level) {
        GemmaCapabilityLevel.NONE -> null
        GemmaCapabilityLevel.LIGHT,
        GemmaCapabilityLevel.GEMMA_E2B -> "gemma-2b-it-q4_k_m.task"
        GemmaCapabilityLevel.GEMMA_E4B -> "gemma-4b-it-q4_k_m.task"
    }

    private fun runBenchmark(level: GemmaCapabilityLevel): BenchmarkResult {
        if (level == GemmaCapabilityLevel.NONE) return BenchmarkResult.UNSUPPORTED
        val start = System.currentTimeMillis()
        var sum = 0L
        repeat(500_000) { sum += it.toLong() }
        val elapsed = System.currentTimeMillis() - start
        return when {
            elapsed < 50 -> BenchmarkResult.FAST
            elapsed < 150 -> BenchmarkResult.OK
            elapsed < 400 -> BenchmarkResult.SLOW
            else -> BenchmarkResult.UNSUPPORTED
        }
    }

    private data class RamInfo(val totalGb: Double, val availableGb: Double)

    private fun getRamInfo(context: Context): RamInfo {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val info = ActivityManager.MemoryInfo()
        am.getMemoryInfo(info)
        val toGb = { bytes: Long -> bytes.toDouble() / (1024.0 * 1024.0 * 1024.0) }
        return RamInfo(totalGb = toGb(info.totalMem), availableGb = toGb(info.availMem))
    }

    private fun getFreeStorageGb(context: Context): Double {
        val stat = StatFs(context.filesDir.absolutePath)
        val freeBytes = stat.availableBlocksLong * stat.blockSizeLong
        return freeBytes.toDouble() / (1024.0 * 1024.0 * 1024.0)
    }

    fun toMap(report: CompatibilityReport): Map<String, Any?> = mapOf(
        "level" to report.level.label,
        "recommendedModel" to report.recommendedModel,
        "warning" to report.warning,
        "benchmarkResult" to report.benchmarkResult.label,
        "ramTotalGb" to report.ramTotalGb,
        "ramAvailableGb" to report.ramAvailableGb,
        "freeStorageGb" to report.freeStorageGb,
        "cpuCores" to report.cpuCores,
        "cpuAbi" to report.cpuAbi,
        "androidVersion" to report.androidVersion,
    )
}
