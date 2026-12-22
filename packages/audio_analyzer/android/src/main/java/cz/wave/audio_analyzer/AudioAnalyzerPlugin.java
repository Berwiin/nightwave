package cz.wave.audio_analyzer;

import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;

import androidx.annotation.NonNull;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class AudioAnalyzerPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    /** Aktivity-aliasy v AndroidManifest.xml, kazdy ma jinou ikonu. */
    private static final String ALIAS = "cz.wave.nightwave.Icon";
    private static final String[] ICONS = {"Default", "Ember", "Emerald", "Glacier", "Twilight", "Miami", "Amber",
        "Chrome", "BoxRust", "BoxBlue", "BoxOrange", "BoxGreen"};

    private Context context;
    private MethodChannel channel;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService analyzer = Executors.newSingleThreadExecutor();
    private final ExecutorService converter = Executors.newSingleThreadExecutor();

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "nightwave/analyzer");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "analyze": {
                String src = call.argument("path");
                String out = call.argument("out");
                Integer fps = call.argument("fps");
                analyzer.execute(() -> {
                    boolean ok = Analyzer.run(src, out, fps == null ? 25 : fps);
                    main.post(() -> result.success(ok));
                });
                break;
            }
            case "convert": {
                String src = call.argument("path");
                String out = call.argument("out");
                Integer bitrate = call.argument("bitrate");
                Boolean he = call.argument("he");
                converter.execute(() -> {
                    String r = Converter.run(src, out, bitrate == null ? 192000 : bitrate, he != null && he);
                    main.post(() -> result.success(r));
                });
                break;
            }
            case "durations": {
                List<String> paths = call.argument("paths");
                analyzer.execute(() -> {
                    List<Double> list = new ArrayList<>();
                    if (paths != null) for (String p : paths) list.add(duration(p));
                    main.post(() -> result.success(list));
                });
                break;
            }
            case "storage":
                result.success(storage());
                break;
            case "openStorageSettings":
                result.success(openStorageSettings());
                break;
            case "getIcon":
                result.success(getIcon());
                break;
            case "setIcon":
                result.success(setIcon(call.argument("name")));
                break;
            default:
                result.notImplemented();
        }
    }

    private static double duration(String path) {
        MediaExtractor ex = new MediaExtractor();
        try {
            ex.setDataSource(path);
            int t = Pcm.audioTrack(ex);
            if (t < 0) return 0;
            MediaFormat f = ex.getTrackFormat(t);
            return f.containsKey(MediaFormat.KEY_DURATION) ? f.getLong(MediaFormat.KEY_DURATION) / 1e6 : 0;
        } catch (Exception e) {
            return 0;
        } finally {
            ex.release();
        }
    }

    /**
     * Slozka Nightwave primo v ulozisti telefonu (viditelna ve spravci souboru).
     * Cesta = pristup povolen, "" = zatim nepovolen, null = starsi Android,
     * kde to neni potreba.
     */
    private String storage() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null;
        if (!Environment.isExternalStorageManager()) return "";
        return Environment.getExternalStorageDirectory().getAbsolutePath() + "/Nightwave";
    }

    private boolean openStorageSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false;
        try {
            Intent i = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                Uri.parse("package:" + context.getPackageName()));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(i);
            return true;
        } catch (Exception e) {
            try {
                Intent i = new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION);
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                context.startActivity(i);
                return true;
            } catch (Exception e2) {
                return false;
            }
        }
    }

    private ComponentName alias(String icon) {
        return new ComponentName(context.getPackageName(), ALIAS + icon);
    }

    private String getIcon() {
        PackageManager pm = context.getPackageManager();
        for (int i = 1; i < ICONS.length; i++) {
            if (pm.getComponentEnabledSetting(alias(ICONS[i])) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) {
                return "AppIcon-" + ICONS[i];
            }
        }
        return null;
    }

    private boolean setIcon(String name) {
        String want = name == null ? "Default" : name.replace("AppIcon-", "");
        PackageManager pm = context.getPackageManager();
        try {
            // Nejdriv zapnout novou ikonu, pak vypnout ostatni: vzdy je aspon jedna.
            pm.setComponentEnabledSetting(alias(want), PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                PackageManager.DONT_KILL_APP);
            for (String i : ICONS) {
                if (i.equals(want)) continue;
                pm.setComponentEnabledSetting(alias(i), PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                    PackageManager.DONT_KILL_APP);
            }
            return true;
        } catch (Exception e) {
            return false;
        }
    }
}
