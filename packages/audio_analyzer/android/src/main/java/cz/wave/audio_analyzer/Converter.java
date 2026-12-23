package cz.wave.audio_analyzer;

import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.media.MediaMuxer;

import java.io.File;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/** Prevod do AAC (nebo HE-AAC) v M4A. Vraci "ok", "skip" nebo "fail". */
final class Converter implements Pcm.Sink {
    private final String out;
    private final int bitrate;
    private final boolean he;

    private MediaCodec enc;
    private MediaMuxer mux;
    private boolean muxing = false;
    private int track = -1;
    private int rate, channels, factor;
    private long written = 0;
    private short[] pending = new short[0];
    private final MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();

    // Zmenseni vzorkovani nad 48 kHz (prumer nekolika vzorku).
    private int phase = 0;
    private float sumL = 0, sumR = 0;

    private Converter(String out, int bitrate, boolean he) {
        this.out = out;
        this.bitrate = bitrate;
        this.he = he;
    }

    static String run(String src, String out, int bitrate, boolean he) {
        MediaExtractor ex = new MediaExtractor();
        try {
            ex.setDataSource(src);
            int t = Pcm.audioTrack(ex);
            if (t < 0) return "fail";
            MediaFormat f = ex.getTrackFormat(t);
            int br = Pcm.intOf(f, MediaFormat.KEY_BIT_RATE, 0);
            if ("audio/mp4a-latm".equals(f.getString(MediaFormat.KEY_MIME)) && br > 0 && br <= bitrate * 1.15) {
                return "skip";
            }
            int ch = Math.min(2, Pcm.intOf(f, MediaFormat.KEY_CHANNEL_COUNT, 2));
            int target = ch == 1 ? Math.max(48000, bitrate / 2) : bitrate;
            if (f.containsKey(MediaFormat.KEY_DURATION)) {
                double seconds = f.getLong(MediaFormat.KEY_DURATION) / 1e6;
                // Kdyz by vysledek nebyl znatelne mensi, nema cenu prevadet.
                if (seconds > 0 && seconds * target / 8.0 > new File(src).length() * 0.88) return "skip";
            }
        } catch (Exception e) {
            return "fail";
        } finally {
            ex.release();
        }

        Converter c = new Converter(out, bitrate, he);
        boolean ok = false;
        try {
            if (Pcm.decode(src, c)) ok = c.finish();
        } catch (Exception e) {
            ok = false;
        } finally {
            c.release();
        }
        if (!ok) new File(out).delete();
        return ok ? "ok" : "fail";
    }

    private void open(int srcRate, int srcChannels) throws Exception {
        channels = Math.min(2, srcChannels);
        factor = Math.max(1, (srcRate + 47999) / 48000);
        rate = srcRate / factor;
        MediaFormat f = MediaFormat.createAudioFormat("audio/mp4a-latm", rate, channels);
        f.setInteger(MediaFormat.KEY_AAC_PROFILE,
            he ? MediaCodecInfo.CodecProfileLevel.AACObjectHE : MediaCodecInfo.CodecProfileLevel.AACObjectLC);
        f.setInteger(MediaFormat.KEY_BIT_RATE, channels == 1 ? Math.max(48000, bitrate / 2) : bitrate);
        f.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 1 << 16);
        enc = MediaCodec.createEncoderByType("audio/mp4a-latm");
        enc.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
        enc.start();
        new File(out).delete();
        mux = new MediaMuxer(out, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
    }

    @Override
    public boolean data(float[] s, int frames, int ch, int srcRate) throws Exception {
        if (enc == null) open(srcRate, ch);
        if (pending.length < frames * channels) pending = new short[frames * channels];
        int n = 0;
        for (int i = 0; i < frames; i++) {
            sumL += s[i * ch];
            if (channels == 2) sumR += s[i * ch + 1];
            if (++phase < factor) continue;
            pending[n++] = pcm(sumL / factor);
            if (channels == 2) pending[n++] = pcm(sumR / factor);
            sumL = 0;
            sumR = 0;
            phase = 0;
        }
        feed(pending, n);
        return true;
    }

    private static short pcm(float v) {
        return (short) Math.max(-32768, Math.min(32767, Math.round(v * 32767)));
    }

    private void feed(short[] data, int count) throws Exception {
        int at = 0;
        while (at < count) {
            int in = enc.dequeueInputBuffer(5000);
            if (in >= 0) {
                ByteBuffer b = enc.getInputBuffer(in);
                b.clear();
                b.order(ByteOrder.nativeOrder());
                int room = b.remaining() / 2;
                int n = Math.min(count - at, room - room % channels);
                b.asShortBuffer().put(data, at, n);
                enc.queueInputBuffer(in, 0, n * 2, written * 1000000L / rate, 0);
                at += n;
                written += n / channels;
            }
            drain(false);
        }
    }

    private boolean drain(boolean end) throws Exception {
        int idle = 0;
        while (true) {
            int i = enc.dequeueOutputBuffer(info, end ? 10000 : 0);
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = mux.addTrack(enc.getOutputFormat());
                mux.start();
                muxing = true;
            } else if (i >= 0) {
                idle = 0;
                ByteBuffer b = enc.getOutputBuffer(i);
                boolean config = (info.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0;
                if (b != null && info.size > 0 && !config && muxing) {
                    b.position(info.offset);
                    b.limit(info.offset + info.size);
                    mux.writeSampleData(track, b, info);
                }
                enc.releaseOutputBuffer(i, false);
                if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) return true;
            } else {
                if (!end) return true;
                if (++idle > 500) return false;
            }
        }
    }

    private boolean finish() throws Exception {
        if (enc == null) return false;
        while (true) {
            int in = enc.dequeueInputBuffer(5000);
            if (in >= 0) {
                enc.queueInputBuffer(in, 0, 0, written * 1000000L / rate, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                break;
            }
            drain(false);
        }
        if (!drain(true) || !muxing) return false;
        mux.stop();
        muxing = false;
        return true;
    }

    private void release() {
        try {
            if (enc != null) enc.release();
        } catch (Exception ignored) {
        }
        try {
            if (mux != null) mux.release();
        } catch (Exception ignored) {
        }
    }
}
