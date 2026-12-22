// Rozbor zvuku, delky a prevod do AAC pres Windows Media Foundation.
// Stejne pocty jako AudioEngine.swift (iPhone, Mac) a Analyzer.java (Android).
#include <windows.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mfreadwrite.h>
#include <propvarutil.h>
#include <wrl/client.h>

#include <algorithm>
#include <cmath>
#include <complex>
#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>

#define NW_API extern "C" __declspec(dllexport)

using Microsoft::WRL::ComPtr;

namespace {

constexpr double kPi = 3.14159265358979323846;

struct Mf {
  bool com = false;
  bool ok = false;
  Mf() {
    com = SUCCEEDED(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
    ok = SUCCEEDED(MFStartup(MF_VERSION, MFSTARTUP_LITE));
  }
  ~Mf() {
    if (ok) MFShutdown();
    if (com) CoUninitialize();
  }
};

bool HasExtension(const std::wstring& path, const wchar_t* ext) {
  const size_t n = wcslen(ext);
  return path.size() > n && _wcsicmp(path.c_str() + path.size() - n, ext) == 0;
}

ComPtr<IMFSourceReader> OpenReader(const std::wstring& path) {
  ComPtr<IMFSourceReader> reader;
  // Priponu .m4b (audiokniha) Windows neznaji: rict jim, ze je to MP4.
  if (HasExtension(path, L".m4b")) {
    ComPtr<IMFByteStream> stream;
    if (FAILED(MFCreateFile(MF_ACCESSMODE_READ, MF_OPENMODE_FAIL_IF_NOT_EXIST, MF_FILEFLAGS_NONE, path.c_str(),
                            &stream))) {
      return nullptr;
    }
    ComPtr<IMFAttributes> attrs;
    if (SUCCEEDED(stream.As(&attrs))) attrs->SetString(MF_BYTESTREAM_CONTENT_TYPE, L"audio/mp4");
    if (FAILED(MFCreateSourceReaderFromByteStream(stream.Get(), nullptr, &reader))) return nullptr;
    return reader;
  }
  if (FAILED(MFCreateSourceReaderFromURL(path.c_str(), nullptr, &reader))) return nullptr;
  return reader;
}

double Seconds(IMFSourceReader* reader) {
  PROPVARIANT v;
  PropVariantInit(&v);
  double s = 0;
  if (SUCCEEDED(reader->GetPresentationAttribute(static_cast<DWORD>(MF_SOURCE_READER_MEDIASOURCE), MF_PD_DURATION,
                                                 &v))) {
    LONGLONG t = 0;
    if (SUCCEEDED(PropVariantToInt64(v, &t))) s = t / 1e7;
  }
  PropVariantClear(&v);
  return s;
}

constexpr DWORD kAudio = static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM);

// Vystup jako float v puvodnim vzorkovani; prevzorkovani si delame sami.
bool SetFloatOutput(IMFSourceReader* reader, UINT32* rate, UINT32* channels) {
  reader->SetStreamSelection(static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS), FALSE);
  if (FAILED(reader->SetStreamSelection(kAudio, TRUE))) return false;
  ComPtr<IMFMediaType> type;
  if (FAILED(MFCreateMediaType(&type))) return false;
  type->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio);
  type->SetGUID(MF_MT_SUBTYPE, MFAudioFormat_Float);
  if (FAILED(reader->SetCurrentMediaType(kAudio, nullptr, type.Get()))) return false;
  ComPtr<IMFMediaType> actual;
  if (FAILED(reader->GetCurrentMediaType(kAudio, &actual))) return false;
  actual->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, rate);
  actual->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, channels);
  return *rate > 0 && *channels > 0;
}

// Projde cely soubor a kazdy kus vzorku preda dal. Vraci false pri chybe.
template <typename F>
bool ReadAll(IMFSourceReader* reader, UINT32* rate, UINT32* channels, F&& sink) {
  while (true) {
    DWORD flags = 0;
    ComPtr<IMFSample> sample;
    if (FAILED(reader->ReadSample(kAudio, 0, nullptr, &flags, nullptr, &sample))) return false;
    if (flags & MF_SOURCE_READERF_ERROR) return false;
    if (flags & MF_SOURCE_READERF_CURRENTMEDIATYPECHANGED) {
      ComPtr<IMFMediaType> t;
      if (SUCCEEDED(reader->GetCurrentMediaType(kAudio, &t))) {
        t->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, rate);
        t->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, channels);
      }
    }
    if (sample) {
      ComPtr<IMFMediaBuffer> buffer;
      if (FAILED(sample->ConvertToContiguousBuffer(&buffer))) return false;
      BYTE* data = nullptr;
      DWORD size = 0;
      if (FAILED(buffer->Lock(&data, nullptr, &size))) return false;
      const size_t frames = size / sizeof(float) / *channels;
      const bool more = sink(reinterpret_cast<const float*>(data), frames);
      buffer->Unlock();
      if (!more) return false;
    }
    if (flags & MF_SOURCE_READERF_ENDOFSTREAM) return true;
  }
}

class Analyzer {
 public:
  static constexpr int kBands = 16;
  static constexpr int kN = 1024;
  static constexpr int kRate = 22050;

  Analyzer(FILE* out, int fps) : out_(out), hop_(kRate / (std::max)(1, fps)), window_(kN), spec_(kN), tw_(kN / 2) {
    for (int i = 0; i < kN; i++) window_[i] = static_cast<float>(0.5 * (1 - std::cos(2 * kPi * i / kN)));
    for (int i = 0; i < kN / 2; i++) tw_[i] = std::polar(1.0, -2 * kPi * i / kN);
    const double hz = kRate / static_cast<double>(kN);
    for (int b = 0; b <= kBands; b++) {
      edges_[b] = static_cast<int>(std::lround(40.0 * std::pow(11000.0 / 40.0, b / static_cast<double>(kBands)) / hz));
    }
    edges_[0] = (std::max)(1, edges_[0]);
    for (int b = 1; b <= kBands; b++) {
      if (edges_[b] <= edges_[b - 1]) edges_[b] = edges_[b - 1] + 1;
    }
    edges_[kBands] = (std::min)(edges_[kBands], kN / 2);
  }

  void Add(const float* s, size_t frames, int ch, int rate) {
    const double step = rate / static_cast<double>(kRate);
    if (need_ < 0) need_ = step;
    for (size_t i = 0; i < frames; i++) {
      const double l = s[i * ch];
      const double r = ch > 1 ? s[i * ch + 1] : l;
      double avail = 1;
      while (avail >= need_) {
        left_.push_back(static_cast<float>((acc_l_ + l * need_) / step));
        right_.push_back(static_cast<float>((acc_r_ + r * need_) / step));
        avail -= need_;
        acc_l_ = acc_r_ = 0;
        need_ = step;
      }
      acc_l_ += l * avail;
      acc_r_ += r * avail;
      need_ -= avail;
    }
    while (left_.size() - start_ >= kN) {
      Emit();
      start_ += hop_;
    }
    if (start_ > (1 << 16)) {
      left_.erase(left_.begin(), left_.begin() + start_);
      right_.erase(right_.begin(), right_.begin() + start_);
      start_ = 0;
    }
  }

 private:
  static uint8_t Byte(double v) { return static_cast<uint8_t>((std::max)(0.0, (std::min)(255.0, v))); }
  static uint8_t Level(double rms) { return Byte((20 * std::log10((std::max)(rms, 1e-7)) + 48) / 48 * 255); }

  void Emit() {
    double sl = 0, sr = 0;
    for (int i = 0; i < hop_; i++) {
      sl += left_[start_ + i] * left_[start_ + i];
      sr += right_[start_ + i] * right_[start_ + i];
    }
    uint8_t frame[2 + kBands];
    frame[0] = Level(std::sqrt(sl / hop_));
    frame[1] = Level(std::sqrt(sr / hop_));
    for (int i = 0; i < kN; i++) spec_[i] = (left_[start_ + i] + right_[start_ + i]) * 0.5 * window_[i];
    Fft();
    for (int b = 0; b < kBands; b++) {
      double peak = 0;
      for (int k = edges_[b]; k < edges_[b + 1]; k++) peak = (std::max)(peak, std::norm(spec_[k]));
      const double amp = 2 * std::sqrt(peak) / (kN / 2.0);
      frame[2 + b] = Byte((20 * std::log10((std::max)(amp, 1e-7)) + b * 1.6 + 66) / 60 * 255);
    }
    fwrite(frame, 1, sizeof(frame), out_);
  }

  void Fft() {
    for (int i = 1, j = 0; i < kN; i++) {
      int bit = kN >> 1;
      for (; j & bit; bit >>= 1) j ^= bit;
      j ^= bit;
      if (i < j) std::swap(spec_[i], spec_[j]);
    }
    for (int size = 2; size <= kN; size <<= 1) {
      const int half = size / 2, stride = kN / size;
      for (int i = 0; i < kN; i += size) {
        for (int k = 0; k < half; k++) {
          const auto x = spec_[i + k + half] * tw_[k * stride];
          spec_[i + k + half] = spec_[i + k] - x;
          spec_[i + k] += x;
        }
      }
    }
  }

  FILE* out_;
  int hop_;
  std::vector<float> window_;
  std::vector<std::complex<double>> spec_, tw_;
  int edges_[kBands + 1] = {};
  std::vector<float> left_, right_;
  size_t start_ = 0;
  double acc_l_ = 0, acc_r_ = 0, need_ = -1;
};

// Zapis AAC do M4A.
class Writer {
 public:
  bool Open(const wchar_t* path, UINT32 rate, UINT32 channels, UINT32 bitrate) {
    rate_ = rate;
    channels_ = channels;
    ComPtr<IMFAttributes> attrs;
    MFCreateAttributes(&attrs, 1);
    attrs->SetGUID(MF_TRANSCODE_CONTAINERTYPE, MFTranscodeContainerType_MPEG4);
    if (FAILED(MFCreateSinkWriterFromURL(path, nullptr, attrs.Get(), &writer_))) return false;
    // Kodovani AAC ve Windows umi jen tyto datove toky (v bajtech za sekundu).
    UINT32 bytes = 12000;
    for (UINT32 b : {12000u, 16000u, 20000u, 24000u}) {
      if (b * 8 <= bitrate) bytes = b;
    }
    ComPtr<IMFMediaType> out;
    MFCreateMediaType(&out);
    out->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio);
    out->SetGUID(MF_MT_SUBTYPE, MFAudioFormat_AAC);
    out->SetUINT32(MF_MT_AUDIO_BITS_PER_SAMPLE, 16);
    out->SetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, rate);
    out->SetUINT32(MF_MT_AUDIO_NUM_CHANNELS, channels);
    out->SetUINT32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, bytes);
    if (FAILED(writer_->AddStream(out.Get(), &stream_))) return false;
    ComPtr<IMFMediaType> in;
    MFCreateMediaType(&in);
    in->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio);
    in->SetGUID(MF_MT_SUBTYPE, MFAudioFormat_PCM);
    in->SetUINT32(MF_MT_AUDIO_BITS_PER_SAMPLE, 16);
    in->SetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, rate);
    in->SetUINT32(MF_MT_AUDIO_NUM_CHANNELS, channels);
    in->SetUINT32(MF_MT_AUDIO_BLOCK_ALIGNMENT, channels * 2);
    in->SetUINT32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, rate * channels * 2);
    in->SetUINT32(MF_MT_ALL_SAMPLES_INDEPENDENT, TRUE);
    if (FAILED(writer_->SetInputMediaType(stream_, in.Get(), nullptr))) return false;
    return SUCCEEDED(writer_->BeginWriting());
  }

  bool Put(const std::vector<int16_t>& pcm) {
    if (pcm.empty()) return true;
    const DWORD size = static_cast<DWORD>(pcm.size() * sizeof(int16_t));
    ComPtr<IMFMediaBuffer> buffer;
    if (FAILED(MFCreateMemoryBuffer(size, &buffer))) return false;
    BYTE* data = nullptr;
    if (FAILED(buffer->Lock(&data, nullptr, nullptr))) return false;
    memcpy(data, pcm.data(), size);
    buffer->Unlock();
    buffer->SetCurrentLength(size);
    ComPtr<IMFSample> sample;
    if (FAILED(MFCreateSample(&sample))) return false;
    sample->AddBuffer(buffer.Get());
    const LONGLONG frames = static_cast<LONGLONG>(pcm.size() / channels_);
    sample->SetSampleTime(written_ * 10000000LL / rate_);
    sample->SetSampleDuration(frames * 10000000LL / rate_);
    written_ += frames;
    return SUCCEEDED(writer_->WriteSample(stream_, sample.Get()));
  }

  bool Finish() { return written_ > 0 && SUCCEEDED(writer_->Finalize()); }

 private:
  ComPtr<IMFSinkWriter> writer_;
  DWORD stream_ = 0;
  UINT32 rate_ = 44100, channels_ = 2;
  LONGLONG written_ = 0;
};

long long FileSize(const wchar_t* path) {
  WIN32_FILE_ATTRIBUTE_DATA d;
  if (!GetFileAttributesExW(path, GetFileExInfoStandard, &d)) return 0;
  return (static_cast<long long>(d.nFileSizeHigh) << 32) | d.nFileSizeLow;
}

}  // namespace

NW_API double nw_duration(const wchar_t* path) {
  Mf mf;
  if (!mf.ok) return 0;
  auto reader = OpenReader(path);
  return reader ? Seconds(reader.Get()) : 0;
}

NW_API int nw_analyze(const wchar_t* path, const wchar_t* out, int fps) {
  Mf mf;
  if (!mf.ok) return 0;
  auto reader = OpenReader(path);
  UINT32 rate = 0, channels = 0;
  if (!reader || !SetFloatOutput(reader.Get(), &rate, &channels)) return 0;
  const std::wstring tmp = std::wstring(out) + L".tmp";
  FILE* f = nullptr;
  if (_wfopen_s(&f, tmp.c_str(), L"wb") != 0 || !f) return 0;
  const uint8_t header[8] = {0x4E, 0x57, 0x56, 0x31, static_cast<uint8_t>(fps), Analyzer::kBands, 0, 0};
  fwrite(header, 1, sizeof(header), f);
  Analyzer an(f, fps);
  const bool ok = ReadAll(reader.Get(), &rate, &channels, [&](const float* s, size_t frames) {
    an.Add(s, frames, static_cast<int>(channels), static_cast<int>(rate));
    return true;
  });
  const bool written = ferror(f) == 0;
  fclose(f);
  if (!ok || !written) {
    DeleteFileW(tmp.c_str());
    return 0;
  }
  return MoveFileExW(tmp.c_str(), out, MOVEFILE_REPLACE_EXISTING) ? 1 : 0;
}

// 1 = prevedeno, 2 = nema cenu prevadet, 0 = chyba.
NW_API int nw_convert(const wchar_t* path, const wchar_t* out, int bitrate) {
  Mf mf;
  if (!mf.ok) return 0;
  auto reader = OpenReader(path);
  if (!reader) return 0;
  const double seconds = Seconds(reader.Get());
  const double kbps = seconds > 0 ? FileSize(path) * 8.0 / seconds : 0;
  if (kbps > 0 && bitrate > kbps * 0.88) return 2;

  UINT32 rate = 0, channels = 0;
  if (!SetFloatOutput(reader.Get(), &rate, &channels)) return 0;
  const UINT32 out_ch = (std::min)(2u, channels);
  // Kodovac bere jen 44,1 a 48 kHz.
  const UINT32 out_rate = rate % 48000 == 0 ? 48000 : 44100;

  bool ok = false;
  {
    Writer writer;
    if (writer.Open(out, out_rate, out_ch, static_cast<UINT32>(bitrate))) {
      std::vector<int16_t> pcm;
      std::vector<double> acc(out_ch, 0.0), prev(out_ch, 0.0);
      const double step = rate / static_cast<double>(out_rate);
      double need = step;   // pri zmensovani vzorkovani: prumer
      double pos = 0;       // pri zvetsovani: linearni prolozeni
      auto to16 = [](double v) {
        return static_cast<int16_t>((std::max)(-32768.0, (std::min)(32767.0, std::round(v * 32767))));
      };
      ok = ReadAll(reader.Get(), &rate, &channels, [&](const float* s, size_t frames) {
        pcm.clear();
        for (size_t i = 0; i < frames; i++) {
          const float* x = s + i * channels;
          if (step >= 1) {
            double avail = 1;
            while (avail >= need) {
              for (UINT32 c = 0; c < out_ch; c++) {
                pcm.push_back(to16((acc[c] + x[c] * need) / step));
                acc[c] = 0;
              }
              avail -= need;
              need = step;
            }
            for (UINT32 c = 0; c < out_ch; c++) acc[c] += x[c] * avail;
            need -= avail;
          } else {
            while (pos < 1) {
              for (UINT32 c = 0; c < out_ch; c++) pcm.push_back(to16(prev[c] + (x[c] - prev[c]) * pos));
              pos += step;
            }
            pos -= 1;
            for (UINT32 c = 0; c < out_ch; c++) prev[c] = x[c];
          }
        }
        return writer.Put(pcm);
      });
      ok = ok && writer.Finish();
    }
  }
  if (!ok) DeleteFileW(out);
  return ok ? 1 : 0;
}

namespace {
BOOL CALLBACK FindMain(HWND w, LPARAM p) {
  DWORD pid = 0;
  GetWindowThreadProcessId(w, &pid);
  wchar_t cls[64] = {};
  GetClassNameW(w, cls, 64);
  if (pid == GetCurrentProcessId() && wcscmp(cls, L"FLUTTER_RUNNER_WIN32_WINDOW") == 0) {
    *reinterpret_cast<HWND*>(p) = w;
    return FALSE;
  }
  return TRUE;
}
}  // namespace

HWND NwMainWindow() {
  HWND w = nullptr;
  EnumWindows(FindMain, reinterpret_cast<LPARAM>(&w));
  return w;
}

// Ikona okna a na hlavnim panelu, dokud aplikace bezi. Obrazek je PNG.
NW_API int nw_set_icon(const uint8_t* png, int size) {
  HWND w = NwMainWindow();
  if (!w) return 0;
  static HICON big = nullptr;
  HICON icon = nullptr;
  if (png && size > 0) {
    icon = CreateIconFromResourceEx(const_cast<BYTE*>(png), static_cast<DWORD>(size), TRUE, 0x00030000, 0, 0,
                                    LR_DEFAULTCOLOR);
    if (!icon) return 0;
  }
  SendMessageW(w, WM_SETICON, ICON_BIG, reinterpret_cast<LPARAM>(icon));
  SendMessageW(w, WM_SETICON, ICON_SMALL, reinterpret_cast<LPARAM>(icon));
  if (big) DestroyIcon(big);
  big = icon;
  return 1;
}

// Okno pres celou obrazovku (bez ramecku) a zpet na puvodni misto.
NW_API void nw_full_screen(int on) {
  HWND w = NwMainWindow();
  if (!w) return;
  static WINDOWPLACEMENT placement = {sizeof(WINDOWPLACEMENT)};
  static bool full = false;
  if ((on != 0) == full) return;
  const LONG_PTR style = GetWindowLongPtrW(w, GWL_STYLE);
  if (on) {
    MONITORINFO mi = {sizeof(mi)};
    if (!GetWindowPlacement(w, &placement) || !GetMonitorInfoW(MonitorFromWindow(w, MONITOR_DEFAULTTOPRIMARY), &mi)) return;
    SetWindowLongPtrW(w, GWL_STYLE, style & ~static_cast<LONG_PTR>(WS_OVERLAPPEDWINDOW));
    SetWindowPos(w, HWND_TOP, mi.rcMonitor.left, mi.rcMonitor.top, mi.rcMonitor.right - mi.rcMonitor.left,
                 mi.rcMonitor.bottom - mi.rcMonitor.top, SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
  } else {
    SetWindowLongPtrW(w, GWL_STYLE, style | WS_OVERLAPPEDWINDOW);
    SetWindowPlacement(w, &placement);
    SetWindowPos(w, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
  }
  full = on != 0;
}
