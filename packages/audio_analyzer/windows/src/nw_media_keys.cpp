// Multimedialni klavesy a prehled prehravani ve Windows (obdoba ovladani
// na zamcene obrazovce iPhonu).
#include <windows.h>
#include <systemmediatransportcontrolsinterop.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.h>

#define NW_API extern "C" __declspec(dllexport)

HWND NwMainWindow();

using winrt::Windows::Media::MediaPlaybackStatus;
using winrt::Windows::Media::MediaPlaybackType;
using winrt::Windows::Media::SystemMediaTransportControls;
using winrt::Windows::Media::SystemMediaTransportControlsButton;

namespace {
SystemMediaTransportControls g_controls{nullptr};
// 1 prehrat, 2 pauza, 3 dalsi, 4 predchozi
void (*g_callback)(int) = nullptr;
}  // namespace

NW_API int nw_media_init(void (*callback)(int)) {
  try {
    HWND w = NwMainWindow();
    if (!w) return 0;
    g_callback = callback;
    if (g_controls) return 1;
    auto interop = winrt::get_activation_factory<SystemMediaTransportControls, ISystemMediaTransportControlsInterop>();
    winrt::check_hresult(interop->GetForWindow(
        w, winrt::guid_of<winrt::Windows::Media::ISystemMediaTransportControls>(), winrt::put_abi(g_controls)));
    g_controls.IsPlayEnabled(true);
    g_controls.IsPauseEnabled(true);
    g_controls.IsNextEnabled(true);
    g_controls.IsPreviousEnabled(true);
    g_controls.ButtonPressed([](auto&&, auto&& args) {
      if (!g_callback) return;
      switch (args.Button()) {
        case SystemMediaTransportControlsButton::Play:
          g_callback(1);
          break;
        case SystemMediaTransportControlsButton::Pause:
          g_callback(2);
          break;
        case SystemMediaTransportControlsButton::Next:
          g_callback(3);
          break;
        case SystemMediaTransportControlsButton::Previous:
          g_callback(4);
          break;
        default:
          break;
      }
    });
    return 1;
  } catch (...) {
    g_controls = nullptr;
    return 0;
  }
}

NW_API void nw_media_update(const wchar_t* title, const wchar_t* artist, int playing) {
  if (!g_controls) return;
  try {
    g_controls.IsEnabled(true);
    g_controls.PlaybackStatus(playing ? MediaPlaybackStatus::Playing : MediaPlaybackStatus::Paused);
    auto u = g_controls.DisplayUpdater();
    u.Type(MediaPlaybackType::Music);
    u.MusicProperties().Title(title);
    u.MusicProperties().Artist(artist);
    u.Update();
  } catch (...) {
  }
}
