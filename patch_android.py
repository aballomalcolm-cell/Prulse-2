"""Prépare le dossier android/ fabriqué par `flutter create` pour Prulse.

- ajoute les autorisations Bluetooth / Wi-Fi / localisation (Nearby Connections)
- donne le nom "Prulse" à l'app
- met la version minimale d'Android à 23 (demandée par Nearby)
- ajoute un service Android au premier plan (la liaison continue écran éteint)
- installe une clé de signature FIXE (tool/debug.keystore) pour que chaque nouvelle
  version s'installe PAR-DESSUS l'ancienne, sans désinstaller
"""
import pathlib
import re
import shutil
import subprocess
import sys

APP = pathlib.Path("android/app")
MANIFEST = APP / "src/main/AndroidManifest.xml"

PERMISSIONS = [
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.BLUETOOTH",
    "android.permission.BLUETOOTH_ADMIN",
    "android.permission.BLUETOOTH_SCAN",
    "android.permission.BLUETOOTH_ADVERTISE",
    "android.permission.BLUETOOTH_CONNECT",
    "android.permission.ACCESS_WIFI_STATE",
    "android.permission.CHANGE_WIFI_STATE",
    "android.permission.NEARBY_WIFI_DEVICES",
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_CONNECTED_DEVICE",
    "android.permission.FOREGROUND_SERVICE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.WAKE_LOCK",
]

MAIN_ACTIVITY_KT = '''package __PKG__

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "prulse/service")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        try {
                            val intent = Intent(this, PrulseService::class.java)
                            intent.putExtra("title", call.argument<String>("title"))
                            intent.putExtra("text", call.argument<String>("text"))
                            startService(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("service", e.message, null)
                        }
                    }
                    "stop" -> {
                        try {
                            stopService(Intent(this, PrulseService::class.java))
                        } catch (e: Exception) {
                            // rien a faire
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
'''

SERVICE_KT = '''package __PKG__

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Service au premier plan : garde Prulse a l'ecoute des telephones autour,
 * meme quand l'ecran est eteint ou qu'on change d'appli.
 */
class PrulseService : Service() {

    companion object {
        const val CHANNEL_ID = "prulse_liaison"
        const val NOTIFICATION_ID = 4242
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra("title") ?: "Prulse"
        val text = intent?.getStringExtra("text") ?: "Prulse reste a l'ecoute des telephones autour de toi"
        try {
            createChannel()
            val launch = packageManager.getLaunchIntentForPackage(packageName) ?: Intent()
            val pending = PendingIntent.getActivity(
                this,
                0,
                launch,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, CHANNEL_ID)
            } else {
                Notification.Builder(this)
            }
            val notification = builder
                .setContentTitle(title)
                .setContentText(text)
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentIntent(pending)
                .setOngoing(true)
                .build()

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                var type = 0
                if (allowed(Manifest.permission.ACCESS_FINE_LOCATION) ||
                    allowed(Manifest.permission.ACCESS_COARSE_LOCATION)
                ) {
                    type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                }
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                    allowed(Manifest.permission.BLUETOOTH_CONNECT) ||
                    allowed(Manifest.permission.BLUETOOTH_SCAN) ||
                    allowed(Manifest.permission.BLUETOOTH_ADVERTISE)
                ) {
                    type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
                }
                if (type == 0) {
                    stopSelf()
                    return START_NOT_STICKY
                }
                startForeground(NOTIFICATION_ID, notification, type)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    private fun allowed(permission: String): Boolean {
        return checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Liaison Prulse",
                NotificationManager.IMPORTANCE_LOW
            )
            channel.description = "Garde Prulse a l'ecoute des telephones autour de toi"
            manager.createNotificationChannel(channel)
        }
    }
}
'''


def patch_manifest() -> None:
    text = MANIFEST.read_text(encoding="utf-8")
    missing = [p for p in PERMISSIONS if f'android:name="{p}"' not in text]
    block = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in missing)
    if "<application" not in text:
        sys.exit("ERREUR : pas de balise <application> dans AndroidManifest.xml")
    text = text.replace("<application", block + "    <application", 1)
    text = re.sub(r'android:label="[^"]*"', 'android:label="Prulse"', text, count=1)
    MANIFEST.write_text(text, encoding="utf-8")
    print(f"Manifest : {len(missing)} autorisation(s) ajoutée(s), nom = Prulse")


def patch_min_sdk() -> None:
    pattern = re.compile(r"minSdk(Version)?(\s*=\s*|\s+)flutter\.minSdkVersion")

    def replace(match: "re.Match[str]") -> str:
        if match.group(1):  # ancien style Groovy : minSdkVersion flutter.minSdkVersion
            return "minSdkVersion 23"
        return "minSdk = 23"

    for name in ("build.gradle.kts", "build.gradle"):
        path = APP / name
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        new_text, count = pattern.subn(replace, text)
        if count:
            path.write_text(new_text, encoding="utf-8")
            print(f"{name} : minSdk fixé à 23")
            return
    print("ATTENTION : minSdk non trouvé, valeur par défaut de Flutter conservée")


def install_foreground_service() -> None:
    """Service Android au premier plan : la liaison continue écran éteint.
    Ne fait jamais échouer le script (sans lui, l'appli marche comme avant)."""
    try:
        candidates = sorted(APP.glob("src/main/**/MainActivity.kt"))
        if not candidates:
            print("MainActivity.kt introuvable : service au premier plan ignoré")
            return
        main_activity = candidates[0]
        match = re.search(r"^\s*package\s+([\w.]+)", main_activity.read_text(encoding="utf-8"), re.M)
        if not match:
            print("package introuvable : service au premier plan ignoré")
            return
        package = match.group(1)
        main_activity.write_text(MAIN_ACTIVITY_KT.replace("__PKG__", package), encoding="utf-8")
        (main_activity.parent / "PrulseService.kt").write_text(
            SERVICE_KT.replace("__PKG__", package), encoding="utf-8"
        )
        manifest = MANIFEST.read_text(encoding="utf-8")
        if "PrulseService" not in manifest:
            service = (
                "        <service\n"
                f'            android:name="{package}.PrulseService"\n'
                '            android:exported="false"\n'
                '            android:stopWithTask="true"\n'
                '            android:foregroundServiceType="connectedDevice|location" />\n'
            )
            manifest = manifest.replace("</application>", service + "    </application>", 1)
            MANIFEST.write_text(manifest, encoding="utf-8")
        print(f"Service au premier plan installé (package {package})")
    except Exception as error:  # noqa: BLE001 - jamais bloquant
        print("Service au premier plan ignoré :", error)


def install_signing_key() -> None:
    """Copie la clé fixe là où Gradle signe les APK. Ne fait jamais échouer le build."""
    try:
        source = pathlib.Path("tool/debug.keystore")
        if not source.exists():
            print("Clé fixe absente : Gradle en fabriquera une (mise à jour = désinstaller d'abord)")
            return
        target = pathlib.Path.home() / ".android" / "debug.keystore"
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
        keytool = shutil.which("keytool")
        if keytool:
            check = subprocess.run(
                [keytool, "-list", "-keystore", str(target), "-storepass", "android"],
                capture_output=True,
                text=True,
            )
            if check.returncode != 0:
                target.unlink()
                print("Clé fixe illisible, ignorée :", (check.stdout + check.stderr)[-200:])
                return
        print(f"Clé de signature fixe installée : {target}")
    except Exception as error:  # noqa: BLE001 - jamais bloquant
        print("Clé de signature ignorée :", error)


if __name__ == "__main__":
    patch_manifest()
    patch_min_sdk()
    install_foreground_service()
    install_signing_key()
