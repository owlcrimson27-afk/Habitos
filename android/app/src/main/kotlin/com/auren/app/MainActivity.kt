package com.auren.app

import android.util.AtomicFile
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.auren.app/local_storage")
            .setMethodCallHandler { call, result ->
                val stateFile = AtomicFile(File(filesDir, "auren_local_state.json"))
                when (call.method) {
                    "read" -> try {
                        result.success(
                            stateFile.openRead().bufferedReader().use { it.readText() }
                        )
                    } catch (_: FileNotFoundException) {
                        result.success(null)
                    } catch (error: IOException) {
                        result.error("storage_error", error.message ?: "No se pudieron leer los datos locales.", null)
                    }
                    "write" -> {
                        val value = call.arguments as? String
                        if (value == null) {
                            result.error("invalid_state", "El estado local debe ser texto.", null)
                        } else {
                            try {
                                val output = stateFile.startWrite()
                                try {
                                    output.write(value.toByteArray(Charsets.UTF_8))
                                    stateFile.finishWrite(output)
                                    result.success(null)
                                } catch (error: IOException) {
                                    stateFile.failWrite(output)
                                    throw error
                                }
                            } catch (error: IOException) {
                                result.error("storage_error", error.message ?: "No se pudieron guardar los datos locales.", null)
                            }
                        }
                    }
                    "clear" -> {
                        try {
                            stateFile.delete()
                            if (stateFile.baseFile.exists()) {
                                result.error("storage_error", "No se pudieron borrar los datos locales.", null)
                            } else {
                                result.success(null)
                            }
                        } catch (error: IOException) {
                            result.error("storage_error", error.message ?: "No se pudieron borrar los datos locales.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
