package cz.wave.audio_analyzer;

import java.io.BufferedOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;

/**
 * Hlasitost L/R a 16 pasem spektra, 25 snimku za sekundu. Stejne pocty jako
 * v AudioEngine.swift (iPhone, Mac) a nw_audio.cpp (Windows).
 */
final class Analyzer implements Pcm.Sink {
    static final int BANDS = 16;
    static final int N = 1024;
    static final int RATE = 22050;

    private final int hop;
    private final int[] edges = bandEdges();
    private final float[] window = new float[N];
    private final double[] re = new double[N];
    private final double[] im = new double[N];
    private final double[] cos = new double[N / 2];
    private final double[] sin = new double[N / 2];
    private final byte[] frame = new byte[2 + BANDS];
    private final OutputStream out;

    // Prevzorkovani na 22050 Hz prumerem.
    private double accL, accR, need = -1;

    private final float[] left = new float[1 << 15];
    private final float[] right = new float[1 << 15];
    private int len = 0;
    private int start = 0;

    private Analyzer(OutputStream out, int fps) {
        this.out = out;
        hop = RATE / Math.max(1, fps);
        for (int i = 0; i < N; i++) window[i] = (float) (0.5 * (1 - Math.cos(2 * Math.PI * i / N)));
        for (int i = 0; i < N / 2; i++) {
            cos[i] = Math.cos(2 * Math.PI * i / N);
            sin[i] = -Math.sin(2 * Math.PI * i / N);
        }
    }

    static boolean run(String src, String dst, int fps) {
        File tmp = new File(dst + ".tmp");
        try {
            boolean ok;
            try (OutputStream o = new BufferedOutputStream(new FileOutputStream(tmp), 1 << 16)) {
                o.write(new byte[] {0x4E, 0x57, 0x56, 0x31, (byte) fps, (byte) BANDS, 0, 0});
                ok = Pcm.decode(src, new Analyzer(o, fps));
            }
            File to = new File(dst);
            if (!ok) {
                tmp.delete();
                return false;
            }
            if (to.exists()) to.delete();
            return tmp.renameTo(to);
        } catch (Exception e) {
            tmp.delete();
            return false;
        }
    }

    @Override
    public boolean data(float[] s, int frames, int ch, int rate) throws Exception {
        final double step = rate / (double) RATE;
        if (need < 0) need = step;
        for (int i = 0; i < frames; i++) {
            double l = s[i * ch];
            double r = ch > 1 ? s[i * ch + 1] : l;
            double avail = 1;
            while (avail >= need) {
                push((float) ((accL + l * need) / step), (float) ((accR + r * need) / step));
                avail -= need;
                accL = 0;
                accR = 0;
                need = step;
            }
            accL += l * avail;
            accR += r * avail;
            need -= avail;
        }
        return true;
    }

    private void push(float l, float r) throws Exception {
        left[len] = l;
        right[len] = r;
        len++;
        if (len - start >= N) {
            emit();
            start += hop;
        }
        if (len == left.length) {
            int keep = Math.max(0, len - start);
            System.arraycopy(left, len - keep, left, 0, keep);
            System.arraycopy(right, len - keep, right, 0, keep);
            start -= len - keep;
            len = keep;
        }
    }

    private void emit() throws Exception {
        double sl = 0, sr = 0;
        for (int i = 0; i < hop; i++) {
            sl += left[start + i] * left[start + i];
            sr += right[start + i] * right[start + i];
        }
        frame[0] = level(Math.sqrt(sl / hop));
        frame[1] = level(Math.sqrt(sr / hop));
        for (int i = 0; i < N; i++) {
            re[i] = (left[start + i] + right[start + i]) * 0.5 * window[i];
            im[i] = 0;
        }
        fft();
        for (int b = 0; b < BANDS; b++) {
            double peak = 0;
            for (int k = edges[b]; k < edges[b + 1]; k++) {
                peak = Math.max(peak, re[k] * re[k] + im[k] * im[k]);
            }
            // Dvojka: vDSP na iPhonu vraci dvojnasobek, at jsou hodnoty stejne.
            double amp = 2 * Math.sqrt(peak) / (N / 2.0);
            double db = 20 * Math.log10(Math.max(amp, 1e-7)) + b * 1.6;
            frame[2 + b] = clamp((db + 66) / 60 * 255);
        }
        out.write(frame);
    }

    private static byte level(double rms) {
        double db = 20 * Math.log10(Math.max(rms, 1e-7));
        return clamp((db + 48) / 48 * 255);
    }

    private static byte clamp(double v) {
        return (byte) (int) Math.max(0, Math.min(255, v));
    }

    private void fft() {
        for (int i = 1, j = 0; i < N; i++) {
            int bit = N >> 1;
            for (; (j & bit) != 0; bit >>= 1) j ^= bit;
            j ^= bit;
            if (i < j) {
                double t = re[i];
                re[i] = re[j];
                re[j] = t;
            }
        }
        for (int size = 2; size <= N; size <<= 1) {
            int half = size / 2;
            int stride = N / size;
            for (int i = 0; i < N; i += size) {
                for (int k = 0; k < half; k++) {
                    double wr = cos[k * stride], wi = sin[k * stride];
                    int a = i + k, b = a + half;
                    double xr = re[b] * wr - im[b] * wi;
                    double xi = re[b] * wi + im[b] * wr;
                    re[b] = re[a] - xr;
                    im[b] = im[a] - xi;
                    re[a] += xr;
                    im[a] += xi;
                }
            }
        }
    }

    static int[] bandEdges() {
        double hz = RATE / (double) N;
        int[] e = new int[BANDS + 1];
        for (int b = 0; b <= BANDS; b++) {
            e[b] = (int) Math.round(40.0 * Math.pow(11000.0 / 40.0, b / (double) BANDS) / hz);
        }
        e[0] = Math.max(1, e[0]);
        for (int b = 1; b <= BANDS; b++) if (e[b] <= e[b - 1]) e[b] = e[b - 1] + 1;
        e[BANDS] = Math.min(e[BANDS], N / 2);
        return e;
    }
}
