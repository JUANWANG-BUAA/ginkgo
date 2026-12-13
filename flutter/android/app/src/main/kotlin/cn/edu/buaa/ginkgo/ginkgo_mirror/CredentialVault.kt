package cn.edu.buaa.ginkgo.ginkgo_mirror

import android.content.Context
import android.content.SharedPreferences
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import android.util.Log
import org.json.JSONArray
import java.security.InvalidKeyException
import java.security.KeyStore
import java.security.MessageDigest
import java.security.UnrecoverableKeyException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Android Keystore-backed credential vault.
 *
 * Rust owns the session and calls these static methods through JNI. Ciphertext
 * lives in private SharedPreferences; the AES-GCM key never leaves the Android
 * Keystore. Account names are hashed for preference keys, and the account is
 * stored inside the encrypted payload.
 */
object CredentialVault {
    private const val TAG = "GinkgoVault"
    private const val PREFS = "ginkgo_secure_credentials"
    private const val KEY_ALIAS = "ginkgo_credentials_aes_v1"
    private const val SESSION_PREFS = "ginkgo_secure_session"
    private const val SESSION_KEY_ALIAS = "ginkgo_session_aes_v1"
    private const val SESSION_SLOT = "active"
    private val SESSION_AAD = "ginkgo-session-v1".toByteArray(Charsets.UTF_8)
    private const val TRANSFORMATION = "AES/GCM/NoPadding"
    private const val PROVIDER = "AndroidKeyStore"
    private const val IV_BYTES = 12
    private const val TAG_BITS = 128

    private var appContext: Context? = null

    @JvmStatic
    @Synchronized
    fun initialize(context: Context) {
        appContext = context.applicationContext
        try {
            key()
            sessionKey()
        } catch (t: Throwable) {
            Log.e(TAG, "Android Keystore initialization failed")
        }
    }

    private fun isKeyInvalidated(t: Throwable): Boolean =
        t is KeyPermanentlyInvalidatedException ||
            t is UnrecoverableKeyException ||
            t is InvalidKeyException

    @JvmStatic
    @Synchronized
    fun save(account: String, payload: String): Boolean {
        val context = appContext ?: return false
        return try {
            encryptAndSaveCredential(context, account, payload)
        } catch (t: Throwable) {
            if (!isKeyInvalidated(t)) {
                Log.e(TAG, "credential save failed")
                return false
            }
            resetKey(KEY_ALIAS)
            try {
                encryptAndSaveCredential(context, account, payload)
            } catch (_: Throwable) {
                Log.e(TAG, "credential save failed")
                false
            }
        }
    }

    private fun encryptAndSaveCredential(context: Context, account: String, payload: String): Boolean {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, key())
        val iv = cipher.iv
        if (iv.size != IV_BYTES) return false
        val ciphertext = cipher.doFinal("$account\n$payload".toByteArray(Charsets.UTF_8))
        val blob = Base64.encodeToString(iv + ciphertext, Base64.NO_WRAP)
        return prefs(context).edit().putString(hash(account), blob).commit()
    }

    @JvmStatic
    @Synchronized
    fun load(account: String): String? = try {
        val context = checkNotNull(appContext)
        val blob = prefs(context).getString(hash(account), null) ?: return null
        val plaintext = decrypt(blob) ?: throw IllegalStateException("Corrupt credential blob")
        val separator = plaintext.indexOf('\n')
        if (separator <= 0 || plaintext.substring(0, separator) != account) {
            throw IllegalStateException("Corrupt credential record")
        }
        plaintext.substring(separator + 1)
    } catch (t: Throwable) {
        Log.e(TAG, "credential load failed: ${t.javaClass.simpleName}")
        // JNI translates this sanitized exception to CredentialStore. Null
        // means only "no saved credential", never a Keystore/prefs failure.
        throw IllegalStateException("Credential storage unavailable")
    }

    @JvmStatic
    @Synchronized
    fun delete(account: String): Boolean = try {
        val context = appContext ?: return false
        prefs(context).edit().remove(hash(account)).commit()
    } catch (t: Throwable) {
        Log.e(TAG, "credential delete failed")
        false
    }

    @JvmStatic
    @Synchronized
    fun accounts(): String? = try {
        val context = appContext ?: return null
        val names = JSONArray()
        for (value in prefs(context).all.values) {
            val blob = value as? String ?: continue
            val plaintext = decrypt(blob) ?: continue
            val separator = plaintext.indexOf('\n')
            if (separator > 0) names.put(plaintext.substring(0, separator))
        }
        names.toString()
    } catch (t: Throwable) {
        Log.e(TAG, "credential listing failed")
        null
    }

    /** Store Rust's opaque, versioned cookie snapshot with its own Keystore key. */
    @JvmStatic
    @Synchronized
    fun saveSession(payload: String): Boolean {
        val context = appContext ?: return false
        if (payload.isEmpty() || payload.length > 262_144) return false
        return try {
            encryptAndSaveSession(context, payload)
        } catch (t: Throwable) {
            if (!isKeyInvalidated(t)) {
                Log.e(TAG, "session save failed")
                return false
            }
            resetKey(SESSION_KEY_ALIAS)
            try {
                encryptAndSaveSession(context, payload)
            } catch (_: Throwable) {
                Log.e(TAG, "session save failed")
                false
            }
        }
    }

    private fun encryptAndSaveSession(context: Context, payload: String): Boolean {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, sessionKey())
        cipher.updateAAD(SESSION_AAD)
        val iv = cipher.iv
        if (iv.size != IV_BYTES) return false
        val blob = Base64.encodeToString(
            iv + cipher.doFinal(payload.toByteArray(Charsets.UTF_8)),
            Base64.NO_WRAP,
        )
        return sessionPrefs(context).edit().putString(SESSION_SLOT, blob).commit()
    }

    @JvmStatic
    @Synchronized
    fun loadSession(): String? = try {
        val context = checkNotNull(appContext)
        val blob = sessionPrefs(context).getString(SESSION_SLOT, null) ?: return null
        val bytes = Base64.decode(blob, Base64.NO_WRAP)
        check(bytes.size > IV_BYTES)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(
            Cipher.DECRYPT_MODE,
            sessionKey(),
            GCMParameterSpec(TAG_BITS, bytes.copyOfRange(0, IV_BYTES)),
        )
        cipher.updateAAD(SESSION_AAD)
        String(cipher.doFinal(bytes.copyOfRange(IV_BYTES, bytes.size)), Charsets.UTF_8)
    } catch (t: Throwable) {
        Log.e(TAG, "session load failed")
        // JNI translates this sanitized exception to CredentialStore. Null
        // means only "no saved session", never a transient Keystore failure.
        throw IllegalStateException("Session storage unavailable")
    }

    @JvmStatic
    @Synchronized
    fun deleteSession(): Boolean = try {
        val context = appContext ?: return false
        sessionPrefs(context).edit().remove(SESSION_SLOT).commit()
    } catch (t: Throwable) {
        Log.e(TAG, "session delete failed")
        false
    }

    @JvmStatic
    @Synchronized
    fun hasSession(): Boolean = try {
        val context = checkNotNull(appContext)
        sessionPrefs(context).contains(SESSION_SLOT)
    } catch (t: Throwable) {
        Log.e(TAG, "session check failed")
        throw IllegalStateException("Session storage unavailable")
    }

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun sessionPrefs(context: Context): SharedPreferences =
        context.getSharedPreferences(SESSION_PREFS, Context.MODE_PRIVATE)

    @Synchronized
    private fun key(): SecretKey {
        return loadOrCreateKey(KEY_ALIAS)
    }

    @Synchronized
    private fun sessionKey(): SecretKey = loadOrCreateKey(SESSION_KEY_ALIAS)

    @Synchronized
    private fun resetKey(alias: String) {
        try {
            val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
            if (store.containsAlias(alias)) store.deleteEntry(alias)
        } catch (_: Throwable) {
            Log.e(TAG, "keystore reset failed")
        }
    }

    private fun loadOrCreateKey(alias: String): SecretKey {
        val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
        (store.getKey(alias, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, PROVIDER)
        generator.init(
            KeyGenParameterSpec.Builder(
                alias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setUserAuthenticationRequired(false)
                .build(),
        )
        return generator.generateKey()
    }

    private fun decrypt(blob: String): String? {
        val bytes = Base64.decode(blob, Base64.NO_WRAP)
        if (bytes.size <= IV_BYTES) return null
        val iv = bytes.copyOfRange(0, IV_BYTES)
        val ciphertext = bytes.copyOfRange(IV_BYTES, bytes.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(TAG_BITS, iv))
        return String(cipher.doFinal(ciphertext), Charsets.UTF_8)
    }

    private fun hash(account: String): String {
        val digest = MessageDigest.getInstance("SHA-256")
        return digest.digest(account.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
    }
}
