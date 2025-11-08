package com.Qride.QrideApp

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.telephony.TelephonyManager
import android.telephony.SmsManager
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.util.Log
import android.net.Uri
import android.content.Intent
import android.telephony.SubscriptionManager
import android.os.Handler
import android.os.Looper
import android.content.SharedPreferences

class MainActivity : FlutterActivity() {
    private val CHANNEL = "qride/balance_detection"
    private val REQUEST_CODE_PERMISSIONS = 1001

    // Balance SMS storage constants
    private val PREFS_NAME = "qride_balance_prefs"
    private val KEY_LAST_BALANCE_SMS = "last_balance_sms"
    private val KEY_BALANCE_TIMESTAMP = "balance_timestamp"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getCarrierName" -> {
                    try {
                        val carrierName = getCarrierName()
                        Log.d("QRideBalance", "Detected carrier: $carrierName")
                        result.success(carrierName)
                    } catch (e: Exception) {
                        Log.e("QRideBalance", "Error getting carrier name: ${e.message}")
                        result.error(
                            "CARRIER_ERROR",
                            "Failed to get carrier name: ${e.message}",
                            null
                        )
                    }
                }

                "executeUSSD" -> {
                    val code = call.argument<String>("code")
                    val timeout = call.argument<Int>("timeout") ?: 10000

                    if (code != null) {
                        try {
                            executeUSSDCode(code, timeout, result)
                        } catch (e: Exception) {
                            Log.e("QRideBalance", "Error executing USSD: ${e.message}")
                            result.error("USSD_ERROR", "Failed to execute USSD: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "USSD code is required", null)
                    }
                }

                "sendSMS" -> {
                    val address = call.argument<String>("address")
                    val message = call.argument<String>("message")

                    if (address != null && message != null) {
                        try {
                            sendBalanceSMS(address, message, result)
                        } catch (e: Exception) {
                            Log.e("QRideBalance", "Error sending SMS: ${e.message}")
                            result.error("SMS_ERROR", "Failed to send SMS: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "Address and message are required", null)
                    }
                }

                "getStoredBalanceSMS" -> {
                    try {
                        val smsData = getStoredBalanceSMS()
                        if (smsData != null) {
                            val resultMap = mapOf(
                                "sender" to smsData.first,
                                "message" to smsData.second
                            )
                            result.success(resultMap)
                        } else {
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        Log.e("QRideBalance", "Error getting stored SMS: ${e.message}")
                        result.error(
                            "STORAGE_ERROR",
                            "Failed to get stored SMS: ${e.message}",
                            null
                        )
                    }
                }

                "clearStoredBalanceSMS" -> {
                    try {
                        clearStoredBalanceSMS()
                        result.success("Balance SMS cleared")
                    } catch (e: Exception) {
                        Log.e("QRideBalance", "Error clearing stored SMS: ${e.message}")
                        result.error(
                            "STORAGE_ERROR",
                            "Failed to clear stored SMS: ${e.message}",
                            null
                        )
                    }
                }

                "checkLoadBalance" -> {
                    try {
                        checkLoadBalanceAsync(result)
                    } catch (e: Exception) {
                        Log.e("QRideBalance", "Error checking balance: ${e.message}")
                        result.error(
                            "BALANCE_CHECK_ERROR",
                            "Failed to check balance: ${e.message}",
                            null
                        )
                    }
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    /// Get carrier name from TelephonyManager
    private fun getCarrierName(): String? {
        return try {
            val telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager

            // Check permissions first
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE)
                != PackageManager.PERMISSION_GRANTED
            ) {
                Log.w("QRideBalance", "READ_PHONE_STATE permission not granted")
                return null
            }

            // Try multiple methods to get carrier info
            var carrierName: String? = null

            // Method 1: Network operator name
            carrierName = telephonyManager.networkOperatorName
            if (!carrierName.isNullOrEmpty()) {
                Log.d("QRideBalance", "Carrier from networkOperatorName: $carrierName")
                return carrierName
            }

            // Method 2: SIM operator name
            carrierName = telephonyManager.simOperatorName
            if (!carrierName.isNullOrEmpty()) {
                Log.d("QRideBalance", "Carrier from simOperatorName: $carrierName")
                return carrierName
            }

            // Method 3: Try subscription manager (Android 5.5+)
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.LOLLIPOP_MR1) {
                val subscriptionManager = SubscriptionManager.from(this)
                val activeSubscriptions = subscriptionManager.activeSubscriptionInfoList

                if (activeSubscriptions != null && activeSubscriptions.isNotEmpty()) {
                    carrierName = activeSubscriptions[0].carrierName?.toString()
                    Log.d("QRideBalance", "Carrier from subscription: $carrierName")
                    return carrierName
                }
            }

            Log.w("QRideBalance", "Could not detect carrier name")
            return null

        } catch (e: Exception) {
            Log.e("QRideBalance", "Exception getting carrier name: ${e.message}")
            null
        }
    }

    /// Execute USSD code for balance check
    private fun executeUSSDCode(code: String, timeout: Int, result: MethodChannel.Result) {
        try {
            Log.d("QRideBalance", "Executing USSD: $code")

            // Check call permission
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.CALL_PHONE)
                != PackageManager.PERMISSION_GRANTED
            ) {
                result.error("PERMISSION_DENIED", "CALL_PHONE permission required for USSD", null)
                return
            }

            // For Android 8.0+ (API 26+), USSD execution is restricted
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                Log.w("QRideBalance", "USSD execution restricted on Android 8.0+")
                result.error(
                    "USSD_RESTRICTED",
                    "USSD codes are restricted on this Android version. Please check balance manually: $code",
                    null
                )
                return
            }

            // Try to execute USSD using Intent (older Android versions)
            val ussdUri = Uri.parse("tel:${Uri.encode(code)}")
            val callIntent = Intent(Intent.ACTION_CALL, ussdUri)

            if (callIntent.resolveActivity(packageManager) != null) {
                startActivity(callIntent)

                // We cannot directly capture USSD response due to Android restrictions
                // Return guidance for user
                Handler(Looper.getMainLooper()).postDelayed({
                    result.success("USSD code $code executed. Check your screen for balance information.")
                }, 2000)
            } else {
                result.error("USSD_UNAVAILABLE", "USSD not supported on this device", null)
            }

        } catch (e: Exception) {
            Log.e("QRideBalance", "USSD execution failed: ${e.message}")
            result.error("USSD_FAILED", "Failed to execute USSD: ${e.message}", null)
        }
    }

    /// Send SMS for balance inquiry
    private fun sendBalanceSMS(address: String, message: String, result: MethodChannel.Result) {
        try {
            // Check SMS permission
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS)
                != PackageManager.PERMISSION_GRANTED
            ) {
                result.error("PERMISSION_DENIED", "SEND_SMS permission required", null)
                return
            }

            val smsManager = SmsManager.getDefault()
            smsManager.sendTextMessage(address, null, message, null, null)

            Log.d("QRideBalance", "SMS sent to $address: $message")
            result.success("SMS sent successfully to $address")

        } catch (e: Exception) {
            Log.e("QRideBalance", "SMS sending failed: ${e.message}")
            result.error("SMS_FAILED", "Failed to send SMS: ${e.message}", null)
        }
    }

    /// Get stored balance SMS from shared preferences
    private fun getStoredBalanceSMS(): Pair<String, String>? {
        return try {
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val smsData = prefs.getString(KEY_LAST_BALANCE_SMS, null)
            val timestamp = prefs.getLong(KEY_BALANCE_TIMESTAMP, 0)

            // Only return if SMS is recent (within 5 minutes)
            if (smsData != null && (System.currentTimeMillis() - timestamp) < 300000) {
                val parts = smsData.split("|", limit = 2)
                if (parts.size == 2) {
                    Pair(parts[0], parts[1]) // sender, message
                } else null
            } else null
        } catch (e: Exception) {
            Log.e("QRideBalance", "Error retrieving stored balance SMS: ${e.message}")
            null
        }
    }

    /// Clear stored balance SMS
    private fun clearStoredBalanceSMS() {
        try {
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
            editor.remove(KEY_LAST_BALANCE_SMS)
            editor.remove(KEY_BALANCE_TIMESTAMP)
            editor.apply()
            Log.d("QRideBalance", "Stored balance SMS cleared")
        } catch (e: Exception) {
            Log.e("QRideBalance", "Error clearing stored balance SMS: ${e.message}")
            throw e
        }
    }

    /// Check load balance with multiple methods
    private fun checkLoadBalanceAsync(result: MethodChannel.Result) {
        // Get carrier first
        val carrierName = getCarrierName()
        if (carrierName == null) {
            result.success(
                mapOf(
                    "hasBalance" to false,
                    "message" to "Cannot detect your mobile carrier. Please check balance manually.",
                    "carrierHelp" to "Try *143# (Globe), *214# (Smart/TNT), or *155# (DITO)",
                    "isValid" to false
                )
            )
            return
        }

        // Map carrier name to known carriers
        val knownCarrier = when {
            carrierName.contains("Globe", ignoreCase = true) -> "Globe"
            carrierName.contains("Smart", ignoreCase = true) -> "Smart"
            carrierName.contains("TNT", ignoreCase = true) -> "TNT"
            carrierName.contains("DITO", ignoreCase = true) -> "DITO"
            carrierName.contains("Sun", ignoreCase = true) -> "Sun"
            else -> null
        }

        if (knownCarrier == null) {
            result.success(
                mapOf(
                    "hasBalance" to false,
                    "message" to "Carrier $carrierName not supported yet.",
                    "carrierHelp" to "Please check balance manually using your carrier's USSD code",
                    "isValid" to false
                )
            )
            return
        }

        // Get USSD code for the carrier
        val ussdCode = when (knownCarrier) {
            "Globe" -> "*143#"
            "Smart", "TNT" -> "*214#"
            "DITO" -> "*155#"
            "Sun" -> "*123#"
            else -> "*143#"
        }

        // Try USSD first (will likely fail on modern Android)
        executeUSSDCode(ussdCode, 10000, object : MethodChannel.Result {
            override fun success(ussdResult: Any?) {
                // USSD worked, but we can't parse the response easily
                result.success(
                    mapOf(
                        "hasBalance" to true,
                        "message" to "Balance check sent via USSD. Please check your screen.",
                        "carrier" to knownCarrier,
                        "isValid" to false, // Can't determine actual balance
                        "ussdCode" to ussdCode
                    )
                )
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                // USSD failed, try SMS method
                trySMSBalanceCheck(knownCarrier, result)
            }

            override fun notImplemented() {
                trySMSBalanceCheck(knownCarrier, result)
            }
        })
    }

    /// Try SMS balance check as fallback
    private fun trySMSBalanceCheck(carrier: String, result: MethodChannel.Result) {
        val smsNumber = when (carrier) {
            "Globe" -> "8080"
            "Smart", "TNT" -> "214"
            "DITO" -> "155"
            "Sun" -> "123"
            else -> "8080"
        }

        val smsKeyword = when (carrier) {
            "Globe" -> "BAL"
            "Smart", "TNT" -> "BALANCE"
            "DITO" -> "BAL"
            "Sun" -> "BAL"
            else -> "BAL"
        }

        // Send SMS balance request
        sendBalanceSMS(smsNumber, smsKeyword, object : MethodChannel.Result {
            override fun success(smsResult: Any?) {
                result.success(
                    mapOf(
                        "hasBalance" to false, // Unknown until we get response
                        "message" to "Balance request sent via SMS. Check your messages for response from $smsNumber",
                        "carrier" to carrier,
                        "isValid" to false,
                        "smsNumber" to smsNumber,
                        "waitingForResponse" to true
                    )
                )
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                result.success(
                    mapOf(
                        "hasBalance" to false,
                        "message" to "Cannot check balance automatically. Please check manually.",
                        "carrier" to carrier,
                        "isValid" to false,
                        "carrierHelp" to "Manual check: Send '$smsKeyword' to $smsNumber"
                    )
                )
            }

            override fun notImplemented() {
                error("NOT_IMPLEMENTED", "SMS not implemented", null)
            }
        })
    }
}