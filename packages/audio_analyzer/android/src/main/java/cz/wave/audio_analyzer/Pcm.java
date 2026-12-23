package cz.wave.audio_analyzer;

import android.media.AudioFormat;
import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaFormat;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/** Dekodovani zvukoveho souboru (MP3, FLAC, M4A, WAV...) na vzorky -1 az 1. */
final class Pcm {
    interface Sink {
        /** Prolozene vzorky, [frames] krat [channels]. Vraci false = prestat. */
        boolean data(float[] samples, int frames, int channels, int rate) throws Exception;
    }

    static int audioTrack(MediaExtractor ex) {
        for (int i = 0; i < ex.getTrackCount(); i++) {
            String mime = ex.getTrackFormat(i).getString(MediaFormat.KEY_MIME);
            if (mime != null && mime.startsWith("audio/")) return i;
        }
        return -1;
    }

    static int intOf(MediaFormat f, String key, int fallback) {
        return f.containsKey(key) ? f.getInteger(key) : fallback;
    }

    static boolean decode(String path, Sink sink) throws Exception {
        MediaExtractor ex = new MediaExtractor();
        MediaCodec codec = null;
        try {
            ex.setDataSource(path);
            int track = audioTrack(ex);
            if (track < 0) return false;
            ex.selectTrack(track);
            MediaFormat format = ex.getTrackFormat(track);
            codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME));
            codec.configure(format, null, null, 0);
            codec.start();

            int rate = intOf(format, MediaFormat.KEY_SAMPLE_RATE, 44100);
            int channels = intOf(format, MediaFormat.KEY_CHANNEL_COUNT, 2);
            int encoding = AudioFormat.ENCODING_PCM_16BIT;
            MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
            boolean inputDone = false;
            float[] buf = new float[0];
            int idle = 0;

            while (true) {
                if (!inputDone) {
                    int in = codec.dequeueInputBuffer(5000);
                    if (in >= 0) {
                        ByteBuffer b = codec.getInputBuffer(in);
                        int n = b == null ? -1 : ex.readSampleData(b, 0);
                        if (n < 0) {
                            codec.queueInputBuffer(in, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                            inputDone = true;
                        } else {
                            codec.queueInputBuffer(in, 0, n, Math.max(0, ex.getSampleTime()), 0);
                            ex.advance();
                        }
                    }
                }
                int out = codec.dequeueOutputBuffer(info, 5000);
                if (out == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    MediaFormat f = codec.getOutputFormat();
                    rate = intOf(f, MediaFormat.KEY_SAMPLE_RATE, rate);
                    channels = intOf(f, MediaFormat.KEY_CHANNEL_COUNT, channels);
                    encoding = intOf(f, MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_16BIT);
                } else if (out >= 0) {
                    idle = 0;
                    if (info.size > 0) {
                        ByteBuffer b = codec.getOutputBuffer(out);
                        if (b != null) {
                            b.order(ByteOrder.nativeOrder());
                            b.position(info.offset);
                            b.limit(info.offset + info.size);
                            int width = width(encoding);
                            int count = info.size / width;
                            if (buf.length < count) buf = new float[count];
                            read(b, encoding, buf, count);
                            if (!sink.data(buf, count / channels, channels, rate)) {
                                codec.releaseOutputBuffer(out, false);
                                return false;
                            }
                        }
                    }
                    codec.releaseOutputBuffer(out, false);
                    if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) return true;
                } else if (inputDone && ++idle > 1000) {
                    // Nektere dekodery konec proudu nikdy neohlasi (asi 5 s ticha staci).
                    return true;
                }
            }
        } finally {
            if (codec != null) {
                try {
                    codec.stop();
                } catch (Exception ignored) {
                }
                codec.release();
            }
            ex.release();
        }
    }

    private static int width(int encoding) {
        switch (encoding) {
            case AudioFormat.ENCODING_PCM_8BIT:
                return 1;
            case 21: // ENCODING_PCM_24BIT_PACKED
                return 3;
            case AudioFormat.ENCODING_PCM_FLOAT:
            case 22: // ENCODING_PCM_32BIT
                return 4;
            default:
                return 2;
        }
    }

    private static void read(ByteBuffer b, int encoding, float[] to, int count) {
        for (int i = 0; i < count; i++) {
            switch (encoding) {
                case AudioFormat.ENCODING_PCM_8BIT:
                    to[i] = ((b.get() & 0xff) - 128) / 128f;
                    break;
                case 21: {
                    int lo = b.get() & 0xff;
                    int mid = b.get() & 0xff;
                    int hi = b.get();
                    to[i] = ((hi << 16) | (mid << 8) | lo) / 8388608f;
                    break;
                }
                case AudioFormat.ENCODING_PCM_FLOAT:
                    to[i] = b.getFloat();
                    break;
                case 22:
                    to[i] = b.getInt() / 2147483648f;
                    break;
                default:
                    to[i] = b.getShort() / 32768f;
            }
        }
    }

    private Pcm() {}
}
